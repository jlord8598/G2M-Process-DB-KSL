-- ============================================================================
-- LESSONS FROM THE DEV1 RUN (2026-12-01), for the next utility deploy:
-- L1. Drop an old procedure signature BEFORE creating one that would overload it
--     ambiguously. CREATE of SPROC_RUN_PIPELINE(VARCHAR, VARCHAR DEFAULT NULL)
--     fails "Cannot overload ... ambiguous" while SPROC_RUN_PIPELINE(VARCHAR)
--     exists. As run: step 3 (record grants and callers), then step 4 (drop),
--     then step 2 (create). Steps 2-4 below are in the order first written.
-- L2. CLN.UTIL has future grants on procedures: every new procedure inherits
--     USAGE (G2M_CLN_READER, G2M_DATAADMIN, SVC_KSL_API) and MONITOR
--     (G2M_DATAADMIN). After creating an Owner-only procedure, revoke what it
--     inherited:
--       revoke usage on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN)
--         from role G2M_CLN_READER;   -- and G2M_DATAADMIN, SVC_KSL_API
--       show grants on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN);
--       -- expect: OWNERSHIP, plus G2M_DATAADMIN MONITOR only
--     A hand grant on the old signature is not inherited: re-grant it (MONITOR to
--     G2M_MCP_AGENT_FILE_INGESTION on SPROC_RUN_PIPELINE).
-- L3. Step 6 counts only keys in DEV1's LAST snapshot run. A source reload since
--     then raises the step-7 figure (2026-12-01: step 6 = 0, step 7 = 56, all from
--     the 08:44 PT reload, allowed by Q-12). The step-7 per-lane inserted-by-run
--     check is the real gate: every lane and count must be explained by a reload.
-- L4. Lock reset, for a crash that leaves the lock held (e.g. the session is
--     killed, so the exception handler never runs). Confirm first that no run is
--     active (the HOLDER_QUERY_ID is not running in QUERY_HISTORY):
--       update CLN.UTIL.PIPELINE_RUN_LOCK set RELEASED_AT = current_timestamp(), LAST_RESULT = 'RESET BY OWNER' where LOCK_NAME = 'SPROC_RUN_PIPELINE' and RELEASED_AT is null;
--     Without it, the lock frees itself 4 hours after STARTED_AT.
-- ============================================================================

-- ============================================================================
-- BUILD 29 PROMOTION RUNBOOK (owner-run, in order). Run as G2M_SYSADMIN (Q-08).
-- Nothing here is run by the build (D-03). Each step says what to expect; a STOP
-- line means do not continue until the cause is understood.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Backup of the master. No pipeline run may be in progress.
-- ----------------------------------------------------------------------------
create table CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B29 clone CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B29) as backup_rows;
-- expect: equal

-- ----------------------------------------------------------------------------
-- 1. The run lock table (new). One row; the new pipeline refuses to run without it.
-- ----------------------------------------------------------------------------
create table if not exists CLN.UTIL.PIPELINE_RUN_LOCK (
    LOCK_NAME varchar, HOLDER varchar, HOLDER_QUERY_ID varchar, ENV varchar, LANE varchar,
    STARTED_AT timestamp_ltz, RELEASED_AT timestamp_ltz, LAST_RESULT varchar);
insert into CLN.UTIL.PIPELINE_RUN_LOCK (LOCK_NAME)
select 'SPROC_RUN_PIPELINE' where not exists (select 1 from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE');
select count(*) from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: 1

-- ----------------------------------------------------------------------------
-- 2. The two new CLN.UTIL procedures: run the files as they are (build 29 archive,
--    findings/deploy/). They differ from the tested DEV_G2M_AI.UTIL versions only in
--    the marked CONFIG block and the qualified name (findings/deploy_vs_tested.diff).
-- ----------------------------------------------------------------------------
--   run: findings/deploy/CLN_UTIL_SPROC_RUN_PIPELINE.sql   -> SPROC_RUN_PIPELINE(VARCHAR, VARCHAR)
--   run: findings/deploy/CLN_UTIL_SPROC_RETIRE_KEYS.sql    -> SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN)
-- Until step 4, a one-argument call still resolves to the OLD SPROC_RUN_PIPELINE(VARCHAR):
-- do not run the pipeline between steps 2 and 4.

-- ----------------------------------------------------------------------------
-- 3. Before dropping the old signature (Q-13): its grants, and who calls it.
-- ----------------------------------------------------------------------------
-- 3a. grants on the old procedure
show grants on procedure CLN.UTIL.SPROC_RUN_PIPELINE(VARCHAR);
-- 3b. re-apply every USAGE grant to the new signature: this generates the statements
select 'grant usage on procedure CLN.UTIL.SPROC_RUN_PIPELINE(VARCHAR, VARCHAR) to ' || "granted_to" || ' ' || "grantee_name" || ';' as stmt
from table(result_scan(last_query_id()))
where "privilege" = 'USAGE';
--     run each generated statement, then:
show grants on procedure CLN.UTIL.SPROC_RUN_PIPELINE(VARCHAR, VARCHAR);
-- expect: every grantee that had USAGE on the old signature has USAGE on the new one
--         (ownership G2M_SYSADMIN, from the deploy in step 2)
-- 3c. tasks that call it (a task calling SPROC_RUN_PIPELINE('<env>') would resolve to
--     the new signature once the old one is dropped, with lane null = every lane: the
--     same behaviour, but check each one)
show tasks in account;
select "database_name", "schema_name", "name", "owner", "state", "schedule", "definition"
from table(result_scan(last_query_id()))
where "definition" ilike '%SPROC_RUN_PIPELINE%';
-- expect: none. If any: note each one, and confirm its owner role has USAGE on the new
--         signature (3b) before step 4. STOP if a task's owner cannot be granted.

-- ----------------------------------------------------------------------------
-- 4. Drop the old signature, so nothing can reach the unhardened version.
-- ----------------------------------------------------------------------------
drop procedure if exists CLN.UTIL.SPROC_RUN_PIPELINE(VARCHAR);
show procedures like 'SPROC_%' in schema CLN.UTIL;
-- expect: SPROC_PROMOTE, SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN),
--         SPROC_RUN_PIPELINE(VARCHAR, VARCHAR); no SPROC_RUN_PIPELINE(VARCHAR)

-- ----------------------------------------------------------------------------
-- 5. Promote the code (the seven SEM procedures now rebuild with COPY GRANTS),
--    then check the SEM grants before the first rebuild.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', true);   -- dry run
-- expect: 214 procedures, 18 classification-source swaps, 2 lanes with no
--         classification. DEV_G2M_AI.UTIL holds the 2 test procedures, but
--         SPROC_PROMOTE copies only STAGING / XREF_SNAPSHOT / TRANSFORMATION /
--         SEMANTIC, so they are not promoted.
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', false);  -- promote
-- expect: the same counts as the dry run
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL;
-- expect: OWNERSHIP G2M_SYSADMIN; SELECT G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY,
--         KSL_USER, SVC_SIGMA. If any of the 7 SEM tables lacks one, grant it now:
--         from the next rebuild COPY GRANTS keeps exactly each table's own list.

-- ----------------------------------------------------------------------------
-- 6. Expected new keys: THE STEP-6 FIGURE (read only). Record the total.
-- ----------------------------------------------------------------------------
select s.SOURCE_LANE, count(*) as keys_not_in_master
from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s
where s.LAST_SEEN_RUN_ID = (select max(x.LAST_SEEN_RUN_ID) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION x where x.SOURCE_LANE = s.SOURCE_LANE)
  and not exists (select 1 from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
      where m.SOURCE_LANE = s.SOURCE_LANE and m.SOURCE_SITE_CODE = s.SOURCE_SITE_CODE and m.DEPARTMENT = s.DEPARTMENT
        and m.ACCOUNT_KEY = s.ACCOUNT_KEY and m.RECORD_TYPE = s.RECORD_TYPE)
group by 1;
-- expect: 0, or 56 (INVITED_CLUBS 6, KSL_SELECT_SERVICE 16, PEREGRINE_RESORTS 34: the
--         2026-12-01 08:44 PT reload, if DEV1 has staged it). Never the 1,146
--         UNDER_CANVAS keys, never NEWBURY ALLHZZ keys.
-- This counts the keys DEV1's latest snapshot run saw. The run in step 7 re-stages first,
-- so if a source reloads between steps 6 and 7 the figure can move: keep the freeze.

-- ----------------------------------------------------------------------------
-- 7. The first hardened run, then the stop check.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1');
-- expect: 20 lanes, 61 MAINs; DUPLICATE KEY CHECK: 0 exact, 73 case-only key groups
--         (information, N-85); NEW KEYS TO MASTER = the step-6 figure; LAST_SEEN
--         REFRESHED about 405,000; COMPLETE.
select HOLDER, STARTED_AT, RELEASED_AT, LAST_RESULT from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: RELEASED_AT set, LAST_RESULT = the COMPLETE line
select m.SOURCE_LANE, count(*) as inserted_by_this_run
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
where m.PROMOTED_AT >= (select STARTED_AT from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE')
group by 1;
-- expect: the step-6 rows exactly.
-- STOP if NEW KEYS TO MASTER (or the total above) exceeds the step-6 figure, or any lane
--      appears that step 6 did not list, in particular UNDER_CANVAS or NEWBURY. Do not
--      run steps 8-11. The pre-run master is CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B29;
--      the rows this run added are those with PROMOTED_AT >= the lock's STARTED_AT.
--      Send the run's return value and both counts for diagnosis.

-- ----------------------------------------------------------------------------
-- 8. Grants after the rebuild (Q-03 / Q-11): all 7 tables, the 4 DEV1 roles.
-- ----------------------------------------------------------------------------
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL;
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET;
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST;
show grants on table DEV1.SEMANTIC.SEM_AI_BALANCE_SHEET;
show grants on table DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS;
show grants on table DEV1.SEMANTIC.SEM_AI_UNKNOWN;
show grants on table DEV1.SEMANTIC.SEM_AI_PACING;
-- expect, on each of the 7: OWNERSHIP G2M_SYSADMIN and SELECT to exactly
-- G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY, KSL_USER, SVC_SIGMA (5 rows).
-- A role added to DEV1.SEMANTIC future grants later must ALSO be granted on these
-- 7 existing tables directly (COPY GRANTS keeps the table's own list).

-- ----------------------------------------------------------------------------
-- 9. Reconcile (DEV1): the build 28 per-scenario reconcile for UNDER_CANVAS and
--    check 2(n), as after build 28.
-- ----------------------------------------------------------------------------
--   expect: reconcile_UNDER_CANVAS 75 / 75, 0 failures; check 2(n) 0 in all 18 lanes.

-- ----------------------------------------------------------------------------
-- 10. Retire the 1,146 UNDER_CANVAS keys (N-78): pre-check first, then the call.
-- ----------------------------------------------------------------------------
select count(*) as candidates
     , count_if(m.REVIEWED_BY is not null) as reviewed
     , count_if(m.DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)') as pooled_department
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
join DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s
  on s.SOURCE_LANE = m.SOURCE_LANE and s.SOURCE_SITE_CODE = m.SOURCE_SITE_CODE and s.DEPARTMENT = m.DEPARTMENT
 and s.ACCOUNT_KEY = m.ACCOUNT_KEY and s.RECORD_TYPE = m.RECORD_TYPE
where m.SOURCE_LANE = 'UNDER_CANVAS'
  and s.LAST_SEEN_RUN_ID < (select max(LAST_SEEN_RUN_ID) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'UNDER_CANVAS');
-- expect: 1146, 0, 1146
call CLN.UTIL.SPROC_RETIRE_KEYS('DEV1', 'UNDER_CANVAS', 1146);
-- expect: "candidates 1146 (expected 1146), reviewed 0, seen in latest run ...: 0,
--          without successor 0, master keys absent from the DEV1 snapshot (not retired) 0
--          | RETIRED 1146: history 1146, master 1146, DEV1 snapshot 1146, DEV_G2M_AI snapshot 1146"
-- A refusal starts RETIRE_KEYS_GUARD: and changes nothing; read its counts.
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'UNDER_CANVAS') as master_uc
     , (select count(*) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'UNDER_CANVAS') as dev1_snapshot_uc
     , (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'UNDER_CANVAS') as dev_g2m_ai_snapshot_uc;
-- expect: 3350, 3350, 3350

-- ----------------------------------------------------------------------------
-- 11. The next run must not re-add them.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'UNDER_CANVAS');
-- expect: 1 lanes, 4 MAINs, 0 new keys to master, up to 3350 LAST_SEEN refreshed,
--         COMPLETE; master UNDER_CANVAS still 3350.
-- STOP if new keys > 0.
