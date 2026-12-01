CREATE OR REPLACE PROCEDURE CLN.UTIL.SPROC_RETIRE_KEYS(P_ENV VARCHAR, P_LANE VARCHAR, P_EXPECTED_COUNT NUMBER, P_ALLOW_NO_SUCCESSOR BOOLEAN DEFAULT FALSE)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS
$$
-- ============================================================================
-- SPROC_RETIRE_KEYS (build 29; D-54): the only way master and snapshot rows are
-- deleted. Owner-run, never by a build. Replaces the build 28 one-off script.
-- Candidates: the lane's master keys whose row in <P_ENV>'s snapshot was not seen
-- in the lane's latest run there (LAST_SEEN_RUN_ID below the lane's maximum).
-- Master keys absent from <P_ENV>'s snapshot are counted and reported, never
-- retired. Guards, checked before anything changes; any failure changes nothing
-- and raises an error starting RETIRE_KEYS_GUARD: (RETIRE_KEYS_ROLLBACK: if the
-- transaction's counts disagree), also left in session variable RETIRE_KEYS_STEP:
--   1 the candidate count equals P_EXPECTED_COUNT;
--   2 none is reviewed (REVIEWED_BY null);
--   3 none is seen in the current extract: neither its <P_ENV> snapshot row nor
--     its master row carries the lane's latest RUN_ID;
--   4 every candidate has a successor: a master key of the lane with the same
--     site, account key and record type under another department, seen in the
--     latest run; unless P_ALLOW_NO_SUCCESSOR is true (explicit opt-in).
-- Then, in one transaction: a history row per key (master row + time + reason),
-- delete from the master, from <P_ENV>'s snapshot and from DEV_G2M_AI's snapshot.
-- The transaction commits only if history = master deleted = <P_ENV> snapshot
-- deleted = P_EXPECTED_COUNT; otherwise it rolls back. DEV_G2M_AI's snapshot
-- deletes whatever of the keys it holds (reported).
-- Runs with the caller's rights: INSERT on the history table; DELETE on the
-- master and both snapshots.
-- Usage:
--   call <UTIL>.SPROC_RETIRE_KEYS('DEV1', 'UNDER_CANVAS', 1146);
--   call <UTIL>.SPROC_RETIRE_KEYS('DEV1', '<LANE>', <n>, true);  -- allow keys with no successor
-- ============================================================================
declare
    -- CONFIG BEGIN: the only lines that differ between DEV_G2M_AI.UTIL (test) and CLN.UTIL
    v_allowed    varchar default ',DEV1,DEV2,TEST,PROD,';
    v_master     varchar default 'CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY';
    v_history    varchar default 'CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY';
    v_env_snap   varchar default '<ENV>.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION';
    v_build_snap varchar default 'DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION';
    v_tmp        varchar default 'CLN.UTIL.TMP_RETIRE_KEYS';
    -- CONFIG END
    v_env        varchar default upper(trim(P_ENV));
    v_lane       varchar default upper(trim(P_LANE));
    v_allow      boolean default coalesce(P_ALLOW_NO_SUCCESSOR, false);
    v_sql        varchar;
    v_note       varchar;
    v_latest     varchar;
    v_master_n   integer;
    v_cand       integer;
    v_reviewed   integer;
    v_seen       integer;
    v_no_succ    integer;
    v_absent     integer;
    v_hist       integer;
    v_del_m      integer;
    v_del_e      integer;
    v_del_b      integer;
    v_reason     varchar;
    e_args   exception (-20201, 'SPROC_RETIRE_KEYS: env not allowed, or lane / expected count missing.');
    e_lane   exception (-20202, 'SPROC_RETIRE_KEYS: the lane has no master rows or no snapshot run in this env.');
begin
    if (position(',' || v_env || ',' in v_allowed) = 0 or v_lane is null or P_EXPECTED_COUNT is null or P_EXPECTED_COUNT < 1) then
        raise e_args;
    end if;
    v_env_snap := replace(v_env_snap, '<ENV>', v_env);
    execute immediate 'set RETIRE_KEYS_STEP = ''CHECKING''';

    v_sql := 'select count(*) from ' || v_master || ' where SOURCE_LANE = ?';
    execute immediate :v_sql using (v_lane);
    v_master_n := (select $1 from table(result_scan(last_query_id())));
    v_sql := 'select max(LAST_SEEN_RUN_ID) from ' || v_env_snap || ' where SOURCE_LANE = ?';
    execute immediate :v_sql using (v_lane);
    v_latest := (select $1 from table(result_scan(last_query_id())));
    if (v_master_n = 0 or v_latest is null) then
        raise e_lane;
    end if;

    -- ------------------------------------------------------------------------
    -- candidates and guards (read only)
    -- ------------------------------------------------------------------------
    let v_cands varchar := 'select m.* from ' || v_master || ' m join ' || v_env_snap || ' s '
        || ' on s.SOURCE_LANE = m.SOURCE_LANE and s.SOURCE_SITE_CODE = m.SOURCE_SITE_CODE '
        || ' and s.DEPARTMENT = m.DEPARTMENT and s.ACCOUNT_KEY = m.ACCOUNT_KEY and s.RECORD_TYPE = m.RECORD_TYPE '
        || ' where m.SOURCE_LANE = ''' || replace(v_lane, '''', '') || ''' '
        || ' and s.LAST_SEEN_RUN_ID < ''' || v_latest || '''';
    v_sql := 'select count(*), count_if(REVIEWED_BY is not null), count_if(LAST_SEEN_RUN_ID = ''' || v_latest || '''), '
          || 'count_if(not exists (select 1 from ' || v_master || ' n join ' || v_env_snap || ' ns '
          || '   on ns.SOURCE_LANE = n.SOURCE_LANE and ns.SOURCE_SITE_CODE = n.SOURCE_SITE_CODE and ns.DEPARTMENT = n.DEPARTMENT '
          || '  and ns.ACCOUNT_KEY = n.ACCOUNT_KEY and ns.RECORD_TYPE = n.RECORD_TYPE and ns.LAST_SEEN_RUN_ID = ''' || v_latest || ''' '
          || '  where n.SOURCE_LANE = c.SOURCE_LANE and n.SOURCE_SITE_CODE = c.SOURCE_SITE_CODE '
          || '    and n.ACCOUNT_KEY = c.ACCOUNT_KEY and n.RECORD_TYPE = c.RECORD_TYPE and n.DEPARTMENT <> c.DEPARTMENT)) '
          || 'from (' || v_cands || ') c';
    execute immediate :v_sql;
    let rs_g resultset := (select $1 as n, $2 as rv, $3 as seen, $4 as nosucc from table(result_scan(last_query_id())));
    let c_g cursor for rs_g;
    for r in c_g do
        -- count_if over no rows is null: a zero-candidate run must still refuse with its counts
        v_cand := coalesce(r.n, 0); v_reviewed := coalesce(r.rv, 0); v_seen := coalesce(r.seen, 0); v_no_succ := coalesce(r.nosucc, 0);
    end for;
    v_sql := 'select count(*) from ' || v_master || ' m where m.SOURCE_LANE = ? and not exists (select 1 from ' || v_env_snap
          || ' s where s.SOURCE_LANE = m.SOURCE_LANE and s.SOURCE_SITE_CODE = m.SOURCE_SITE_CODE and s.DEPARTMENT = m.DEPARTMENT '
          || ' and s.ACCOUNT_KEY = m.ACCOUNT_KEY and s.RECORD_TYPE = m.RECORD_TYPE)';
    execute immediate :v_sql using (v_lane);
    v_absent := coalesce((select $1 from table(result_scan(last_query_id()))), 0);

    v_note := 'SPROC_RETIRE_KEYS ' || v_env || ' ' || v_lane || ': candidates ' || v_cand || ' (expected ' || P_EXPECTED_COUNT
           || '), reviewed ' || v_reviewed || ', seen in latest run ' || v_latest || ': ' || v_seen
           || ', without successor ' || v_no_succ || iff(v_allow, ' (allowed)', '')
           || ', master keys absent from the ' || v_env || ' snapshot (not retired) ' || v_absent;
    if (v_cand <> P_EXPECTED_COUNT or v_reviewed > 0 or v_seen > 0 or (v_no_succ > 0 and not v_allow)) then
        -- refused, nothing changed; exception messages are literals, so raise through a failing cast
        v_note := 'RETIRE_KEYS_GUARD: REFUSED, nothing changed. ' || v_note;
        execute immediate 'set RETIRE_KEYS_STEP = ''' || left(replace(v_note, '''', ''), 250) || '''';
        execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
    end if;

    -- ------------------------------------------------------------------------
    -- one transaction: history, master, both snapshots
    -- ------------------------------------------------------------------------
    -- the key list is fixed before the transaction (DDL would commit it)
    execute immediate 'create or replace temporary table ' || v_tmp || ' as ' || v_cands;
    begin transaction;
    begin

        v_sql := 'insert into ' || v_history || ' select k.*, current_timestamp(), ? from ' || v_tmp || ' k';
        v_reason := 'SPROC_RETIRE_KEYS ' || v_env || ' ' || v_lane || ': not seen in ' || v_latest
                 || iff(v_allow, ' (no-successor keys allowed)', '');
        execute immediate :v_sql using (v_reason);
        v_hist := SQLROWCOUNT;

        let v_match varchar := ' using ' || v_tmp || ' k where t.SOURCE_LANE = k.SOURCE_LANE '
            || 'and t.SOURCE_SITE_CODE = k.SOURCE_SITE_CODE and t.DEPARTMENT = k.DEPARTMENT '
            || 'and t.ACCOUNT_KEY = k.ACCOUNT_KEY and t.RECORD_TYPE = k.RECORD_TYPE';
        execute immediate 'delete from ' || v_master || ' t' || v_match;
        v_del_m := SQLROWCOUNT;
        execute immediate 'delete from ' || v_env_snap || ' t' || v_match;
        v_del_e := SQLROWCOUNT;
        execute immediate 'delete from ' || v_build_snap || ' t' || v_match;
        v_del_b := SQLROWCOUNT;

        if (v_hist <> P_EXPECTED_COUNT or v_del_m <> P_EXPECTED_COUNT or v_del_e <> P_EXPECTED_COUNT) then
            v_note := 'RETIRE_KEYS_ROLLBACK: ROLLED BACK, nothing changed: history ' || v_hist || ', master ' || v_del_m || ', '
                   || v_env || ' snapshot ' || v_del_e || ', expected ' || P_EXPECTED_COUNT;
            execute immediate 'set RETIRE_KEYS_STEP = ''' || left(replace(v_note, '''', ''), 250) || '''';
            execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
        end if;
        commit;
        execute immediate 'set RETIRE_KEYS_STEP = ''COMPLETE''';
        execute immediate 'drop table if exists ' || v_tmp;
        return v_note || ' | RETIRED ' || v_del_m || ': history ' || v_hist || ', master ' || v_del_m || ', '
            || v_env || ' snapshot ' || v_del_e || ', DEV_G2M_AI snapshot ' || v_del_b;
    exception
        when other then
            rollback;
            execute immediate 'drop table if exists ' || v_tmp;
            raise;
    end;
end;
$$;
