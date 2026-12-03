-- ============================================================================
-- BUILD 32 PROMOTION RUNBOOK (owner-run, in order). Run as G2M_SYSADMIN (L7).
-- New lane TORTUGA (tranche 3): CLN.DATA_SHARE.CLN_TORTUGA_INCOME_STATEMENT and
-- CLN_TORTUGA_OPERATIONAL_PACING. Nothing here is run by the build (D-03).
-- Each step says what to expect; a STOP line means do not continue until the
-- cause is understood. Lessons L1-L7 apply. Standard steps only: no retirement,
-- no re-key, nothing to drop.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Master backup. No pipeline run may be in progress (lock free).
-- ----------------------------------------------------------------------------
select HOLDER, STARTED_AT, RELEASED_AT from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: RELEASED_AT set (or STARTED_AT null). STOP if a run holds the lock.
create table CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B32 clone CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B32) as backup_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'TORTUGA') as tortuga;
-- expect: equal; TORTUGA 0

-- ----------------------------------------------------------------------------
-- 1. D-47 guarded merge ("Claude outputs/MASTER_MERGE_D47.sql"), with
--      set MERGE_LANES = 'TORTUGA';
-- ----------------------------------------------------------------------------
-- expect, step 2a: INSERT 10891 (every TORTUGA key). UPDATE 0.
-- expect, step 2b: no rows. Step 2c: no rows (0 reviewed rows).
-- STOP if any UPDATE or any other lane's key appears.
select H1, count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'TORTUGA' group by 1 order by 1;
-- expect after: Below the Line 1079, Expense 7963, Revenue 1507, Statistic 340, Unclassified 2 (10891)

-- ----------------------------------------------------------------------------
-- 2. Promote the code.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', true);   -- dry run
-- expect: 223 procedures (217 + 6 new), 19 classification-source swaps (18 +
--         SPROC_XFRM_TORTUGA), 2 lanes with no classification.
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', false);
-- expect: the same counts
select procedure_name from DEV1.INFORMATION_SCHEMA.PROCEDURES where procedure_name like '%TORTUGA%' order by 1;
-- expect: 6 rows: SPROC_STG_TORTUGA_INCOME_STATEMENT, SPROC_STG_TORTUGA_MAIN,
--   SPROC_STG_TORTUGA_OPERATIONAL_PACING, SPROC_XFRM_TORTUGA, SPROC_XFRM_TORTUGA_MAIN,
--   SPROC_XREF_TORTUGA_MAIN

-- ----------------------------------------------------------------------------
-- 3. Expected new keys for the first run (lesson L3: a guide, not the gate).
-- ----------------------------------------------------------------------------
--   TORTUGA 0: step 1 inserted every key of today's extract.
--   Other lanes: 0 unless a source reloaded since their last DEV1 run.

-- ----------------------------------------------------------------------------
-- 4. First DEV1 run, then the per-lane gate.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1');
-- expect: 21 lanes, 64 MAINs, duplicate check 0 exact; COMPLETE.
--   SEM_AI_PACING gains 43,153,641 rows (TORTUGA, k = 81): about 15 s more per run
--   on X-Small in DEV_G2M_AI.
select m.SOURCE_LANE, count(*) as inserted_by_this_run
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
where m.PROMOTED_AT >= (select STARTED_AT from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE')
group by 1;
-- expect: no TORTUGA row. STOP if it appears, or any lane is not explained by a
--   reload (L3). Pre-run master: ..._BK_B32.
select count(*) as keys from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'TORTUGA';
-- expect: 10891
select (select count(*) from DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where SOURCE_LANE = 'TORTUGA') as is_actual
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where SOURCE_LANE = 'TORTUGA') as is_forecast
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS where SOURCE_LANE = 'TORTUGA') as om
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_UNKNOWN where SOURCE_LANE = 'TORTUGA') as unknown
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_PACING where SOURCE_LANE = 'TORTUGA') as pacing;
-- expect: 87466, 108621, 8515, 400411, 43153641 (frozen 2026-12-03 extract; a
--   reload changes them, check against step 5)

-- ----------------------------------------------------------------------------
-- 5. Reconciles against DEV1 (scripts in the build 32 archive).
-- ----------------------------------------------------------------------------
--   reconcile_TORTUGA.sql with DEV_G2M_AI. replaced by DEV1.
--     expect: TOTAL FAILURES 0 (DEV_G2M_AI: 115 / 115).
--   reconcile_PACING.sql with v_db 'DEV1'. expect: TOTAL FAILURES 0 (DEV_G2M_AI 9,990 / 9,990).
--   build32_check2n.sql with DEV_G2M_AI. replaced by DEV1. expect: 0 in every lane.

-- ----------------------------------------------------------------------------
-- 6. SEM grants after the rebuild (COPY GRANTS, build 29): OWNERSHIP + the 4
--    SELECT roles on each table this build changed.
-- ----------------------------------------------------------------------------
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL;
show grants on table DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST;
show grants on table DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS;
show grants on table DEV1.SEMANTIC.SEM_AI_UNKNOWN;
show grants on table DEV1.SEMANTIC.SEM_AI_PACING;
-- expect: the same grantees on all five as before the run. STOP if a SELECT role is missing.
