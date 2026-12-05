-- ============================================================================
-- findings/deploy/RETIRE_RENAMED_LANES_B34.sql  (build 34, Owner-run; D-54 exception, Q-04 B)
-- Retires the four pre-rename lanes' keys, each with its exact successor (only SOURCE_LANE
-- changes):  HHG -> HERITAGE_GOLF, JW_VENICE -> JW_MARRIOTT_VENICE, NEWBURY -> NEWBURY_BOSTON,
-- THE_PIG -> PIG_HOTELS.  Expected: 20,702 keys (16,455 + 2,408 + 795 + 1,044).
-- Run AFTER the D-47 merge has inserted the new lanes, SPROC_PROMOTE has moved the code,
-- the old lanes' objects are dropped in the env, and SPROC_RUN_PIPELINE(env) has run.
-- Guards, all checked before anything changes; any failure changes nothing and raises
-- RETIRE_RENAMED_GUARD: ... :
--   G1 per old lane, master keys = the expected count; total 20,702
--   G2 none reviewed (REVIEWED_BY / REVIEWED_AT null)
--   G3 the env has no SPROC_XREF_<OLD>_MAIN (no old-lane MAIN left there)
--   G4 every old key's exact successor (new lane, same site, department, account key,
--      record type) is in the master
--   G5 every old key that WAS seen in its old lane's latest env run has its successor seen
--      in the new lane's latest env run (a live key stays live under the new name)
--   G7 old keys dead under the old name whose successor is also dead ("dead pairs": a dead
--      key copied as a dead key) number exactly v_dead_pairs_expected. They are retired
--      too: the successor row keeps the key, and its dead status, in the master
--   G6 the env snapshot's old-lane row count is recorded (it is deleted, and asserted)
-- (count_if over no rows is null: every guard read is coalesced, so a rerun refuses with its counts)
-- Then ONE transaction: history row per key (the master row + ARCHIVED_AT + reason), delete
-- from the master, from the env snapshot and from DEV_G2M_AI's snapshot; commits only if
-- history = master deleted = 20,702, DEV_G2M_AI snapshot deleted = 20,702 and env snapshot
-- deleted = G6's count; otherwise it rolls back (RETIRE_RENAMED_ROLLBACK: ...).
-- No snapshot-only part: N_new = 0 (build 34 M2), so every old snapshot key is a master key.
-- Tested on copies in DEV_G2M_AI (build 34 M6): CONFIG lines below are the only difference.
-- Before the run: confirm v_dead_pairs_expected with the preview query in the stop 4 runbook
-- (DEV_G2M_AI: 30, all HERITAGE_GOLF; DEV1's own figure may differ and is the one to use).
-- ============================================================================
execute immediate $$
declare
    -- CONFIG BEGIN: the only lines that differ between the DEV_G2M_AI test and the Owner run
    v_env        varchar default 'DEV1';
    v_master     varchar default 'CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY';
    v_history    varchar default 'CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY';
    v_env_snap   varchar default 'DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION';
    v_build_snap varchar default 'DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION';
    v_procs      varchar default 'DEV1.INFORMATION_SCHEMA.PROCEDURES';
    v_expected   integer default 20702;
    v_dead_pairs_expected integer default 30;
    -- CONFIG END
    v_map    varchar default '(select column1 as old_lane, column2 as new_lane, column3 as expected from values '
                          || '(''HHG'', ''HERITAGE_GOLF'', 16455), (''JW_VENICE'', ''JW_MARRIOTT_VENICE'', 2408), '
                          || '(''NEWBURY'', ''NEWBURY_BOSTON'', 795), (''THE_PIG'', ''PIG_HOTELS'', 1044))';
    v_sql    varchar;
    v_note   varchar;
    v_bad_count  integer;
    v_total      integer;
    v_reviewed   integer;
    v_old_mains  integer;
    v_no_succ    integer;
    v_not_seen   integer;
    v_dead_pairs integer;
    v_env_old    integer;
    v_hist   integer;
    v_del_m  integer;
    v_del_e  integer;
    v_del_b  integer;
    v_reason varchar default 'Build 34 lane rename (D-54 exception, Q-04 B): retired; successor = same key under the SOURCE_FOLDER lane name';
begin
    -- ------------------------------------------------------------------------
    -- guards (read only)
    -- ------------------------------------------------------------------------
    v_sql := 'select count_if(coalesce(c.n, 0) <> m.expected), coalesce(sum(c.n), 0) from ' || v_map || ' m '
          || 'left join (select source_lane, count(*) n from ' || v_master || ' group by 1) c on c.source_lane = m.old_lane';
    execute immediate :v_sql;
    select coalesce($1, 0), coalesce($2, 0) into :v_bad_count, :v_total from table(result_scan(last_query_id()));

    v_sql := 'select count(*) from ' || v_master || ' where source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'') '
          || 'and (reviewed_by is not null or reviewed_at is not null)';
    execute immediate :v_sql;
    select coalesce($1, 0) into :v_reviewed from table(result_scan(last_query_id()));

    v_sql := 'select count(*) from ' || v_procs || ' where procedure_schema = ''XREF_SNAPSHOT'' and procedure_name in '
          || '(''SPROC_XREF_HHG_MAIN'', ''SPROC_XREF_JW_VENICE_MAIN'', ''SPROC_XREF_NEWBURY_MAIN'', ''SPROC_XREF_THE_PIG_MAIN'')';
    execute immediate :v_sql;
    select coalesce($1, 0) into :v_old_mains from table(result_scan(last_query_id()));

    -- successor in the master (G4); live-stays-live (G5); dead pairs (G7)
    v_sql := 'with k as ( '
          || '  select o.source_lane, s.source_lane as succ '
          || '       , coalesce(eo.last_seen_run_id = lo.latest, false) as old_seen '
          || '       , coalesce(en.last_seen_run_id = ln.latest, false) as new_seen '
          || '  from ' || v_master || ' o join ' || v_map || ' m on m.old_lane = o.source_lane '
          || '  left join ' || v_master || ' s on s.source_lane = m.new_lane and s.source_site_code = o.source_site_code '
          || '   and s.department = o.department and s.account_key = o.account_key and s.record_type = o.record_type '
          || '  left join ' || v_env_snap || ' eo on eo.source_lane = o.source_lane and eo.source_site_code = o.source_site_code '
          || '   and eo.department = o.department and eo.account_key = o.account_key and eo.record_type = o.record_type '
          || '  left join ' || v_env_snap || ' en on en.source_lane = m.new_lane and en.source_site_code = o.source_site_code '
          || '   and en.department = o.department and en.account_key = o.account_key and en.record_type = o.record_type '
          || '  left join (select source_lane, max(last_seen_run_id) latest from ' || v_env_snap || ' group by 1) lo on lo.source_lane = m.old_lane '
          || '  left join (select source_lane, max(last_seen_run_id) latest from ' || v_env_snap || ' group by 1) ln on ln.source_lane = m.new_lane ) '
          || 'select count_if(succ is null), count_if(succ is not null and old_seen and not new_seen), count_if(succ is not null and not old_seen and not new_seen) from k';
    execute immediate :v_sql;
    select coalesce($1, 0), coalesce($2, 0), coalesce($3, 0) into :v_no_succ, :v_not_seen, :v_dead_pairs from table(result_scan(last_query_id()));

    v_sql := 'select count(*) from ' || v_env_snap || ' where source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'')';
    execute immediate :v_sql;
    select coalesce($1, 0) into :v_env_old from table(result_scan(last_query_id()));

    v_note := 'RETIRE_RENAMED ' || v_env || ': old-lane master keys ' || v_total || ' (expected ' || v_expected || ', lanes off count ' || v_bad_count
           || '), reviewed ' || v_reviewed || ', old XREF MAINs in env ' || v_old_mains || ', without successor in master ' || v_no_succ
           || ', live old key with successor not seen ' || v_not_seen || ', dead pairs ' || v_dead_pairs || ' (expected ' || v_dead_pairs_expected
           || '), env snapshot old-lane rows ' || v_env_old;
    if (v_bad_count > 0 or v_total <> v_expected or v_reviewed > 0 or v_old_mains > 0 or v_no_succ > 0 or v_not_seen > 0
        or v_dead_pairs <> v_dead_pairs_expected) then
        v_note := 'RETIRE_RENAMED_GUARD: REFUSED, nothing changed. ' || v_note;
        execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
    end if;

    -- ------------------------------------------------------------------------
    -- one transaction: history, master, env snapshot, DEV_G2M_AI snapshot
    -- ------------------------------------------------------------------------
    begin transaction;
    begin
        v_sql := 'insert into ' || v_history || ' select m.*, current_timestamp(), ? from ' || v_master || ' m '
              || 'where m.source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'')';
        execute immediate :v_sql using (v_reason);
        v_hist := SQLROWCOUNT;
        execute immediate 'delete from ' || v_master || ' where source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'')';
        v_del_m := SQLROWCOUNT;
        execute immediate 'delete from ' || v_env_snap || ' where source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'')';
        v_del_e := SQLROWCOUNT;
        execute immediate 'delete from ' || v_build_snap || ' where source_lane in (''HHG'', ''JW_VENICE'', ''NEWBURY'', ''THE_PIG'')';
        v_del_b := SQLROWCOUNT;
        if (v_hist <> v_expected or v_del_m <> v_expected or v_del_b <> v_expected or v_del_e <> v_env_old) then
            v_note := 'RETIRE_RENAMED_ROLLBACK: ROLLED BACK, nothing changed: history ' || v_hist || ', master ' || v_del_m
                   || ', env snapshot ' || v_del_e || ' (expected ' || v_env_old || '), DEV_G2M_AI snapshot ' || v_del_b || ', expected ' || v_expected;
            execute immediate 'select to_number(''' || replace(v_note, '''', '') || ''')';
        end if;
        commit;
    exception
        when other then
            rollback;
            raise;
    end;
    return v_note || ' | RETIRED ' || v_del_m || ': history ' || v_hist || ', master ' || v_del_m
        || ', ' || v_env || ' snapshot ' || v_del_e || ', DEV_G2M_AI snapshot ' || v_del_b;
end;
$$;
