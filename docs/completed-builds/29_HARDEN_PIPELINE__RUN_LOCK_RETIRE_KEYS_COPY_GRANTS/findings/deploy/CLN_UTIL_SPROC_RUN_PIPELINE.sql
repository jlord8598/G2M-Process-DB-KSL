CREATE OR REPLACE PROCEDURE CLN.UTIL.SPROC_RUN_PIPELINE(P_DB VARCHAR, P_LANE VARCHAR DEFAULT NULL)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS
$$
-- ============================================================================
-- SPROC_RUN_PIPELINE (build 29: pipeline hardening)
-- Runs this process's lanes in one promoted environment, in layer order:
--   1 STAGING        SPROC_STG_{LANE}_MAIN
--   2 XREF_SNAPSHOT  SPROC_XREF_{LANE}_MAIN; each one's RUN_ID is read from its
--                    full return value (the run fails if a lane's is missing)
--   3 master: (a) fail on any exact duplicate five-part key, among this
--     execution's snapshot keys or in the master; (b) insert this execution's
--     snapshot keys not yet in the master (keys whose LAST_SEEN_RUN_ID is the
--     RUN_ID its lane's XREF MAIN returned in this execution; N-84); (c) refresh
--     LAST_SEEN_RUN_ID on master keys seen in this execution, and nothing else
--     (D-47 as amended in build 29)
--   4 TRANSFORMATION SPROC_XFRM_{LANE}_MAIN
--   5 SEMANTIC.SPROC_SEM_AI_MAIN, always: semantic unions every lane
-- P_LANE null runs every lane, as before build 29. P_LANE = one lane runs that
-- lane's three MAINs and its master step, then semantic (N-77, Q-10).
-- Lanes: distinct SOURCE_LANE in the master plus every SPROC_XREF_{LANE}_MAIN()
-- in the environment. A lane with 1 or 2 of its 3 MAINs is an error; with none,
-- it is skipped and listed.
-- Run lock (Q-09): one row in the lock table. A second run while it is held is
-- refused with the holder, its session, start time and env in the error text,
-- which starts RUN_PIPELINE_LOCKED: (a duplicate key: RUN_PIPELINE_DUPLICATE_KEYS:).
-- A lock older than 4 hours is stale and is taken over (logged). Every failure
-- after the lock is taken releases it and re-raises the original error.
-- The step that was running is left in session variable RUN_PIPELINE_STEP.
-- Runs with the caller's rights: the caller needs USAGE on the env's procs, read
-- on the sources, SELECT / INSERT / UPDATE on the master, UPDATE on the lock.
-- Usage:  call <UTIL>.SPROC_RUN_PIPELINE('DEV1');          -- every lane
--         call <UTIL>.SPROC_RUN_PIPELINE('DEV1', 'HHG');   -- one lane
-- ============================================================================
declare
    -- CONFIG BEGIN: the only lines that differ between DEV_G2M_AI.UTIL (test) and CLN.UTIL
    v_allowed     varchar default ',DEV1,DEV2,TEST,PROD,';
    v_master      varchar default 'CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY';
    v_lock        varchar default 'CLN.UTIL.PIPELINE_RUN_LOCK';
    -- CONFIG END
    v_stale_hours integer default 4;
    v_db          varchar default upper(trim(P_DB));
    v_lane        varchar default nullif(upper(trim(P_LANE)), '');
    v_holder      varchar default current_user() || ' / ' || current_role() || ' / session ' || current_session();
    v_session     varchar default current_session();
    v_fail        varchar;
    v_plan_sql    varchar;
    v_sql         varchar;
    v_ret         varchar;
    v_rid         varchar;
    v_runs        varchar default '';
    v_lanes_run   integer default 0;
    v_mains       integer default 0;
    v_partial     integer default 0;
    v_sem         integer default 0;
    v_new_keys    integer default 0;
    v_refreshed   integer default 0;
    v_dup_snap    integer default 0;
    v_dup_master  integer default 0;
    v_folded      integer default 0;
    v_got         integer default 0;
    v_skipped     varchar default '';
    v_log         varchar default '';
    v_note        varchar default '';
    v_prev_holder varchar;
    v_prev_qid    varchar;
    v_prev_env    varchar;
    v_prev_start  timestamp_ltz;
    v_prev_rel    timestamp_ltz;
    v_master_done boolean default false;
    v_started     timestamp_ltz default current_timestamp();
    e_db      exception (-20101, 'SPROC_RUN_PIPELINE: database not allowed.');
    e_partial exception (-20102, 'SPROC_RUN_PIPELINE: a lane has only some of its STG/XREF/XFRM MAINs in this environment. Run the plan query to see which.');
    e_none    exception (-20103, 'SPROC_RUN_PIPELINE: no requested lane is promoted to this environment.');
    e_sem     exception (-20104, 'SPROC_RUN_PIPELINE: SEMANTIC.SPROC_SEM_AI_MAIN not found.');
    e_lockrow exception (-20105, 'SPROC_RUN_PIPELINE: the lock table has no SPROC_RUN_PIPELINE row.');
    e_runid   exception (-20106, 'SPROC_RUN_PIPELINE: an XREF MAIN returned no RUN_ID; no master step was run.');
begin
    if (position(',' || v_db || ',' in v_allowed) = 0) then
        raise e_db;
    end if;

    -- ------------------------------------------------------------------------
    -- run lock: refuse while held; take over a stale one
    -- ------------------------------------------------------------------------
    execute immediate 'set RUN_PIPELINE_STEP = ''LOCK''';
    v_sql := 'select HOLDER, HOLDER_QUERY_ID, ENV, STARTED_AT, RELEASED_AT from ' || v_lock
          || ' where LOCK_NAME = ''SPROC_RUN_PIPELINE''';
    let rs_lk resultset := (execute immediate :v_sql);
    let c_lk cursor for rs_lk;
    for r in c_lk do
        v_got := v_got + 1;
        v_prev_holder := r.HOLDER;
        v_prev_qid := r.HOLDER_QUERY_ID;
        v_prev_env := r.ENV;
        v_prev_start := r.STARTED_AT;
        v_prev_rel := r.RELEASED_AT;
    end for;
    if (v_got <> 1) then
        raise e_lockrow;
    end if;

    v_sql := 'update ' || v_lock || ' set HOLDER = ?, HOLDER_QUERY_ID = ?, ENV = ?, LANE = ?'
          || ', STARTED_AT = ?, RELEASED_AT = null, LAST_RESULT = null'
          || ' where LOCK_NAME = ''SPROC_RUN_PIPELINE'''
          || ' and (STARTED_AT is null or RELEASED_AT is not null'
          || '      or STARTED_AT < dateadd(hour, -' || v_stale_hours || ', current_timestamp()))';
    execute immediate :v_sql using (v_holder, v_session, v_db, v_lane, v_started);
    if (SQLROWCOUNT = 0) then
        -- refused: the holder may have changed since the read, so read it again
        v_sql := 'select HOLDER, HOLDER_QUERY_ID, ENV, STARTED_AT from ' || v_lock
              || ' where LOCK_NAME = ''SPROC_RUN_PIPELINE''';
        let rs_h resultset := (execute immediate :v_sql);
        let c_h cursor for rs_h;
        for r in c_h do
            v_prev_holder := r.HOLDER;
            v_prev_qid := r.HOLDER_QUERY_ID;
            v_prev_env := r.ENV;
            v_prev_start := r.STARTED_AT;
        end for;
        v_note := 'RUN_PIPELINE_LOCKED: SPROC_RUN_PIPELINE refused, run lock held by ' || coalesce(v_prev_holder, '?')
               || ' (session ' || coalesce(v_prev_qid, '?') || ') since '
               || coalesce(to_varchar(v_prev_start, 'YYYY-MM-DD HH24:MI:SS TZH:TZM'), '?')
               || ' on ' || coalesce(v_prev_env, '?')
               || '; it is stale after ' || v_stale_hours || ' hours';
        -- Snowflake exception messages are literals: raise through a failing cast;
        -- the step variable carries the same text (a session variable holds 256 bytes)
        execute immediate 'set RUN_PIPELINE_STEP = ''' || left(replace(v_note, '''', ''), 250) || '''';
        execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
    end if;
    if (v_prev_start is not null and v_prev_rel is null) then
        v_log := v_log || '\n  STALE LOCK CLEARED: held by ' || coalesce(v_prev_holder, '?')
              || ' since ' || to_varchar(v_prev_start, 'YYYY-MM-DD HH24:MI:SS TZH:TZM')
              || ' on ' || coalesce(v_prev_env, '?');
    end if;

    -- ------------------------------------------------------------------------
    -- everything below runs under the lock; any failure releases it
    -- ------------------------------------------------------------------------
    begin
        v_plan_sql :=
               'with lanes as ( '
            || '  select distinct SOURCE_LANE as lane from ' || v_master || ' '
            || '  union '
            || '  select regexp_substr(procedure_name, ''^SPROC_XREF_(.+)_MAIN$'', 1, 1, ''e'', 1) '
            || '  from ' || v_db || '.INFORMATION_SCHEMA.PROCEDURES '
            || '  where procedure_schema = ''XREF_SNAPSHOT'' and argument_signature = ''()'' '
            || '    and regexp_like(procedure_name, ''^SPROC_XREF_.+_MAIN$'') ) '
            || ', layers as ( '
            || '  select column1 as layer, column2 as schema_name, column3 as pfx '
            || '  from values (1, ''STAGING'', ''STG''), (2, ''XREF_SNAPSHOT'', ''XREF''), (4, ''TRANSFORMATION'', ''XFRM'') ) '
            || ', mains as ( '
            || '  select l.lane, y.layer, y.schema_name, ''SPROC_'' || y.pfx || ''_'' || l.lane || ''_MAIN'' as proc_name '
            || '  from lanes l cross join layers y '
            || '  where ' || iff(v_lane is null, '1=1', 'l.lane = ''' || replace(v_lane, '''', '') || '''') || ' ) '
            || ', found as ( '
            || '  select m.*, iff(p.procedure_name is null, 0, 1) as present '
            || '  from mains m '
            || '  left join ' || v_db || '.INFORMATION_SCHEMA.PROCEDURES p '
            || '    on p.procedure_schema = m.schema_name '
            || '   and p.procedure_name = m.proc_name '
            || '   and p.argument_signature = ''()'' ) '
            || 'select lane, layer, schema_name, proc_name, present '
            || '     , sum(present) over (partition by lane) as lane_present '
            || 'from found '
            || 'order by layer, lane';

        -- validate the plan before running anything
        let rs_chk resultset := (execute immediate :v_plan_sql);
        let c_chk cursor for rs_chk;
        for r in c_chk do
            if (r.lane_present between 1 and 2) then
                v_partial := v_partial + 1;
            end if;
            if (r.lane_present = 3 and r.layer = 1) then
                v_lanes_run := v_lanes_run + 1;
            end if;
            if (r.lane_present = 0 and r.layer = 1) then
                v_skipped := v_skipped || ' ' || r.lane;
            end if;
        end for;
        if (v_partial > 0) then
            raise e_partial;
        end if;
        if (v_lanes_run = 0) then
            raise e_none;
        end if;

        v_sql := 'select count(*) from ' || v_db || '.INFORMATION_SCHEMA.PROCEDURES '
              || 'where procedure_schema = ''SEMANTIC'' and procedure_name = ''SPROC_SEM_AI_MAIN'' '
              || 'and argument_signature = ''()''';
        execute immediate :v_sql;
        v_sem := (select $1 from table(result_scan(last_query_id())));
        if (v_sem <> 1) then
            raise e_sem;
        end if;

        -- run: lanes present in full, layer by layer; the master step between
        -- XREF and XFRM; semantic last
        let rs_run resultset := (execute immediate :v_plan_sql);
        let c_run cursor for rs_run;
        for r in c_run do
            if (r.lane_present = 3) then
                if (r.layer = 4 and not v_master_done) then
                    -- this execution's (lane, RUN_ID) pairs, from the XREF MAINs' returns
                    let v_keys varchar := 'select s.* from ' || v_db || '.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s '
                        || 'join (select column1 as lane, column2 as run_id from values ' || v_runs || ') x '
                        || '  on x.lane = s.SOURCE_LANE and x.run_id = s.LAST_SEEN_RUN_ID';

                    execute immediate 'set RUN_PIPELINE_STEP = ''DUPLICATE KEY CHECK''';
                    v_sql := 'select count(*) from (select SOURCE_LANE, SOURCE_SITE_CODE, DEPARTMENT, ACCOUNT_KEY, RECORD_TYPE '
                          || 'from (' || v_keys || ') group by all having count(*) > 1)';
                    execute immediate :v_sql;
                    v_dup_snap := (select $1 from table(result_scan(last_query_id())));
                    v_sql := 'select count(*) from (select SOURCE_LANE, SOURCE_SITE_CODE, DEPARTMENT, ACCOUNT_KEY, RECORD_TYPE '
                          || 'from ' || v_master || ' group by all having count(*) > 1)';
                    execute immediate :v_sql;
                    v_dup_master := (select $1 from table(result_scan(last_query_id())));
                    if (v_dup_snap > 0 or v_dup_master > 0) then
                        v_note := 'RUN_PIPELINE_DUPLICATE_KEYS: SPROC_RUN_PIPELINE failed the duplicate-key check before the master step: '
                               || v_dup_snap || ' duplicate five-part key(s) among this execution''s snapshot keys, '
                               || v_dup_master || ' in the master';
                        execute immediate 'set RUN_PIPELINE_STEP = ''' || left(replace(v_note, '''', ''), 250) || '''';
                        execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
                    end if;
                    -- information only: keys equal but for case or surrounding spaces (Q-05)
                    v_sql := 'select count(*) from (select SOURCE_LANE, upper(trim(SOURCE_SITE_CODE)), upper(trim(DEPARTMENT)), '
                          || 'upper(trim(ACCOUNT_KEY)), upper(trim(RECORD_TYPE)) from (' || v_keys || ') group by all having count(*) > 1)';
                    execute immediate :v_sql;
                    v_folded := (select $1 from table(result_scan(last_query_id())));
                    v_log := v_log || '\n  DUPLICATE KEY CHECK: 0 exact; ' || v_folded || ' case-only key groups (information)';

                    execute immediate 'set RUN_PIPELINE_STEP = ''NEW KEYS TO MASTER''';
                    v_sql := 'insert into ' || v_master || ' ( '
                          || '  SOURCE_LANE, SOURCE_SITE_CODE, DEPARTMENT, ACCOUNT_KEY, RECORD_TYPE '
                          || ', ASSET_NAME, DEPARTMENT_NAME, ACCOUNT_NUMBER, STAT_ACCOUNT, ACCOUNT_DESC '
                          || ', H1, H2, H3, H4, H5, P_L_SECTION, NORMAL_BALANCE, VALUE_SIGN '
                          || ', METRIC_UNIT, AGGREGATION_TYPE, REVIEW_STATUS, SEED_SOURCE '
                          || ', FIRST_SEEN_RUN_ID, LAST_SEEN_RUN_ID, PROMOTED_FROM_RUN_ID, PROMOTED_AT, LAST_UPDATED_AT ) '
                          || 'select s.SOURCE_LANE, s.SOURCE_SITE_CODE, s.DEPARTMENT, s.ACCOUNT_KEY, s.RECORD_TYPE '
                          || ', s.ASSET_NAME, s.DEPARTMENT_NAME, s.ACCOUNT_NUMBER, s.STAT_ACCOUNT, s.ACCOUNT_DESC '
                          || ', s.H1, s.H2, s.H3, s.H4, s.H5, s.P_L_SECTION, s.NORMAL_BALANCE, s.VALUE_SIGN '
                          || ', s.METRIC_UNIT, s.AGGREGATION_TYPE, s.REVIEW_STATUS, s.SEED_SOURCE '
                          || ', s.FIRST_SEEN_RUN_ID, s.LAST_SEEN_RUN_ID, s.LAST_SEEN_RUN_ID, current_timestamp(), current_timestamp() '
                          || 'from (' || v_keys || ') s '
                          || 'where not exists ( select 1 from ' || v_master || ' m '
                          || '  where m.SOURCE_LANE = s.SOURCE_LANE and m.SOURCE_SITE_CODE = s.SOURCE_SITE_CODE '
                          || '    and m.DEPARTMENT = s.DEPARTMENT and m.ACCOUNT_KEY = s.ACCOUNT_KEY '
                          || '    and m.RECORD_TYPE = s.RECORD_TYPE )';
                    execute immediate :v_sql;
                    v_new_keys := SQLROWCOUNT;
                    v_log := v_log || '\n  NEW KEYS TO MASTER: ' || v_new_keys;

                    execute immediate 'set RUN_PIPELINE_STEP = ''LAST_SEEN REFRESH''';
                    v_sql := 'update ' || v_master || ' m set LAST_SEEN_RUN_ID = s.LAST_SEEN_RUN_ID '
                          || 'from (' || v_keys || ') s '
                          || 'where m.SOURCE_LANE = s.SOURCE_LANE and m.SOURCE_SITE_CODE = s.SOURCE_SITE_CODE '
                          || '  and m.DEPARTMENT = s.DEPARTMENT and m.ACCOUNT_KEY = s.ACCOUNT_KEY '
                          || '  and m.RECORD_TYPE = s.RECORD_TYPE '
                          || '  and m.LAST_SEEN_RUN_ID is distinct from s.LAST_SEEN_RUN_ID';
                    execute immediate :v_sql;
                    v_refreshed := SQLROWCOUNT;
                    v_log := v_log || '\n  LAST_SEEN REFRESHED: ' || v_refreshed;
                    v_master_done := true;
                end if;

                execute immediate 'set RUN_PIPELINE_STEP = ''' || r.schema_name || '.' || r.proc_name || '''';
                v_sql := 'call ' || v_db || '.' || r.schema_name || '.' || r.proc_name || '()';
                execute immediate :v_sql;
                v_ret := (select $1::varchar from table(result_scan(last_query_id())));
                v_mains := v_mains + 1;
                v_log := v_log || '\n  ' || r.schema_name || '.' || r.proc_name || ': ' || left(v_ret, 200);
                if (r.layer = 2) then
                    v_rid := regexp_substr(v_ret, 'RUN_[0-9]{8}_[0-9]{6}_[0-9]{3}');
                    if (v_rid is null) then
                        raise e_runid;
                    end if;
                    v_runs := v_runs || iff(v_runs = '', '', ', ') || '(''' || r.lane || ''', ''' || v_rid || ''')';
                end if;
            end if;
        end for;

        execute immediate 'set RUN_PIPELINE_STEP = ''SEMANTIC.SPROC_SEM_AI_MAIN''';
        v_sql := 'call ' || v_db || '.SEMANTIC.SPROC_SEM_AI_MAIN()';
        execute immediate :v_sql;
        v_ret := (select $1::varchar from table(result_scan(last_query_id())));
        v_mains := v_mains + 1;
        v_log := v_log || '\n  SEMANTIC.SPROC_SEM_AI_MAIN: ' || left(v_ret, 200);

        v_note := 'RUN_PIPELINE ' || v_db || iff(v_lane is null, '', ' lane ' || v_lane) || ' COMPLETE: '
            || v_lanes_run || ' lanes, ' || v_mains || ' MAINs, ' || v_new_keys || ' new keys to master, '
            || v_refreshed || ' LAST_SEEN refreshed, '
            || datediff('second', v_started, current_timestamp()) || 's';
        v_sql := 'update ' || v_lock || ' set RELEASED_AT = current_timestamp(), LAST_RESULT = ? '
              || 'where LOCK_NAME = ''SPROC_RUN_PIPELINE'' and HOLDER = ? and STARTED_AT = ?';
        execute immediate :v_sql using (v_note, v_holder, v_started);
        execute immediate 'set RUN_PIPELINE_STEP = ''COMPLETE''';
        return v_note
            || iff(v_skipped = '', '', '\n  skipped (not promoted here):' || v_skipped)
            || v_log;
    exception
        when other then
            -- release this run's lock (only if still ours), then re-raise the original error
            v_sql := 'update ' || v_lock || ' set RELEASED_AT = current_timestamp(), LAST_RESULT = ? '
                  || 'where LOCK_NAME = ''SPROC_RUN_PIPELINE'' and HOLDER = ? and STARTED_AT = ?';
            v_fail := 'FAILED: ' || left(sqlerrm, 900);
            execute immediate :v_sql using (v_fail, v_holder, v_started);
            raise;
    end;
end;
$$;
