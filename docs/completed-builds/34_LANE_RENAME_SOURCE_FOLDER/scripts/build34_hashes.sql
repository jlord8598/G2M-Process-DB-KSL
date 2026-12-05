-- scripts/build34_hashes.sql (build 34): test harness, never deployed.
-- Hashes every STAGING / TRANSFORMATION table, every lane's classification rows and
-- every lane's rows in the seven SEMANTIC tables into DEV_G2M_AI.UTIL.BUILD34_HASHES
-- under one PHASE. Old and new names of the four renamed lanes are recorded under the
-- NEW name (OBJ and CANON_LANE), so a phase taken before the rename compares with one
-- taken after by OBJ alone; ACTUAL_LANE keeps the name the row was hashed under.
-- Excluded from every hash: RUN_ID, LAST_SEEN_RUN_ID, SOURCE_LANE, and the SOURCE_LANE
-- key inside SEM_AI_PACING.ATTRIBUTES. Source date columns (FILE_DATE, *_TS) stay in.
-- Session variables: B34_PHASE (required), B34_FILTER (regex on schema.table, '.*' = all;
-- SNAPSHOT and SEMANTIC.* entries are selected the same way).
-- Usage:  set (B34_PHASE, B34_FILTER) = ('B0', '.*');  then run this file.
execute immediate $$
declare
    v_phase  varchar default getvariable('B34_PHASE');
    v_filter varchar default getvariable('B34_FILTER');
    v_canon  varchar default 'case source_lane when ''HHG'' then ''HERITAGE_GOLF'' when ''JW_VENICE'' then ''JW_MARRIOTT_VENICE'' when ''NEWBURY'' then ''NEWBURY_BOSTON'' when ''THE_PIG'' then ''PIG_HOTELS'' else source_lane end';
    v_ex     varchar default '''RUN_ID'', ''LAST_SEEN_RUN_ID'', ''SOURCE_LANE''';
    v_sql    varchar;
    v_obj    varchar;
    v_lane   varchar;
    v_cl     varchar;
    v_n      integer default 0;
begin
    create table if not exists DEV_G2M_AI.UTIL.BUILD34_HASHES (
          PHASE varchar, OBJ varchar, CANON_LANE varchar, ACTUAL_LANE varchar
        , N number, H number, TAKEN_AT timestamp_ltz);
    delete from DEV_G2M_AI.UTIL.BUILD34_HASHES where PHASE = :v_phase and regexp_like(OBJ, :v_filter);

    -- ------------------------------------------------------------------------
    -- staging and transformation tables; lane = longest lane prefix of the name
    -- ------------------------------------------------------------------------
    let rs resultset := (
        with lanes as (
            select regexp_substr(procedure_name, '^SPROC_XREF_(.+)_MAIN$', 1, 1, 'e', 1) as lane
            from DEV_G2M_AI.INFORMATION_SCHEMA.PROCEDURES
            where procedure_schema = 'XREF_SNAPSHOT' and regexp_like(procedure_name, '^SPROC_XREF_.+_MAIN$')
        )
        , t as (
            select t.table_schema, t.table_name, l.lane
            from DEV_G2M_AI.INFORMATION_SCHEMA.TABLES t
            left join lanes l
              on startswith(t.table_name, 'STG_' || l.lane || '_') or startswith(t.table_name, 'XFRM_' || l.lane || '_')
            where t.table_schema in ('STAGING', 'TRANSFORMATION') and t.table_type = 'BASE TABLE'
            qualify row_number() over (partition by t.table_schema, t.table_name order by length(l.lane) desc nulls last) = 1
        )
        select table_schema, table_name, coalesce(lane, '?') as lane
             , case lane when 'HHG' then 'HERITAGE_GOLF' when 'JW_VENICE' then 'JW_MARRIOTT_VENICE'
                         when 'NEWBURY' then 'NEWBURY_BOSTON' when 'THE_PIG' then 'PIG_HOTELS' else coalesce(lane, '?') end as canon
        from t
        where regexp_like(table_schema || '.' || table_name, :v_filter)
        order by 1, 2
    );
    let c1 cursor for rs;
    for r in c1 do
        v_obj  := r.table_schema || '.' || replace(r.table_name, '_' || r.lane || '_', '_' || r.canon || '_');
        v_lane := r.lane;
        v_cl   := r.canon;
        v_sql  := 'insert into DEV_G2M_AI.UTIL.BUILD34_HASHES select ?, ?, ?, ?, count(*), '
               || 'hash_agg(object_delete(object_construct_keep_null(*), ' || v_ex || ')), current_timestamp() '
               || 'from DEV_G2M_AI.' || r.table_schema || '.' || r.table_name;
        execute immediate :v_sql using (v_phase, v_obj, v_cl, v_lane);
        v_n := v_n + 1;
    end for;

    -- ------------------------------------------------------------------------
    -- classification rows, per lane
    -- ------------------------------------------------------------------------
    if (regexp_like('SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION', v_filter)) then
        v_sql := 'insert into DEV_G2M_AI.UTIL.BUILD34_HASHES select ?, ''SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION|'' || ' || v_canon
              || ', ' || v_canon || ', source_lane, count(*), '
              || 'hash_agg(object_delete(object_construct_keep_null(*), ' || v_ex || ')), current_timestamp() '
              || 'from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION group by source_lane';
        execute immediate :v_sql using (v_phase);
        v_n := v_n + 1;
    end if;

    -- ------------------------------------------------------------------------
    -- the seven semantic tables, per lane
    -- ------------------------------------------------------------------------
    let rs2 resultset := (
        select column1 as t from values ('SEM_AI_INCOME_STATEMENT_ACTUAL'), ('SEM_AI_INCOME_STATEMENT_BUDGET')
             , ('SEM_AI_INCOME_STATEMENT_FORECAST'), ('SEM_AI_BALANCE_SHEET'), ('SEM_AI_OPERATING_METRICS')
             , ('SEM_AI_UNKNOWN'), ('SEM_AI_PACING')
        where regexp_like('SEMANTIC.' || column1, :v_filter)
    );
    let c2 cursor for rs2;
    for r in c2 do
        v_sql := 'insert into DEV_G2M_AI.UTIL.BUILD34_HASHES select ?, ''SEMANTIC.' || r.t || '|'' || ' || v_canon
              || ', ' || v_canon || ', source_lane, count(*), hash_agg('
              || iff(r.t = 'SEM_AI_PACING'
                   , 'object_delete(object_insert(object_construct_keep_null(*), ''ATTRIBUTES'', object_delete(attributes, ''SOURCE_LANE''), true), ' || v_ex || ')'
                   , 'object_delete(object_construct_keep_null(*), ' || v_ex || ')')
              || '), current_timestamp() from DEV_G2M_AI.SEMANTIC.' || r.t || ' group by source_lane';
        execute immediate :v_sql using (v_phase);
        v_n := v_n + 1;
    end for;

    return 'BUILD34_HASHES phase ' || v_phase || ' filter ' || v_filter || ': ' || v_n || ' statements';
end;
$$;
