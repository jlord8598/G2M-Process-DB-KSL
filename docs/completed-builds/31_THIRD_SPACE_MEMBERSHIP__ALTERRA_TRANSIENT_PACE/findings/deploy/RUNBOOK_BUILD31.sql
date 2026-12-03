-- ============================================================================
-- BUILD 31 PROMOTION RUNBOOK (owner-run, in order). Run as G2M_SYSADMIN.
-- THIRD_SPACE membership (4 tables) and ALTERRA transient pace (1 table).
-- Nothing here is run by the build (D-03). Each step says what to expect; a STOP
-- line means do not continue until the cause is understood. Lessons L1-L6
-- (CLAUDE.md section 7) apply. No re-key and no retirement in this build, so
-- there is no SPROC_RETIRE_KEYS step and no DROP.
-- NOTE FROM THE DEV1 RUN (2026-12-03):
-- L7. Run SPROC_RUN_PIPELINE as G2M_SYSADMIN. The 2026-12-02 NEWBURY single-lane
--     run was made as ACCOUNTADMIN (lock holder JLORD / ACCOUNTADMIN); DEV1 table
--     ownership was checked and is all G2M_SYSADMIN, so no harm, but a run as another
--     role can leave objects it creates owned by that role.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Master backup. No pipeline run may be in progress (lock free).
-- ----------------------------------------------------------------------------
select HOLDER, STARTED_AT, RELEASED_AT from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: RELEASED_AT set (or STARTED_AT null). STOP if a run holds the lock.
create table CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B31 clone CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B31) as backup_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'THIRD_SPACE') as third_space
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'ALTERRA') as alterra;
-- expect: equal; THIRD_SPACE 813, ALTERRA 1370 (as measured 2026-12-03)

-- ----------------------------------------------------------------------------
-- 1. D-47 guarded merge ("Claude outputs/MASTER_MERGE_D47.sql"), with
--      set MERGE_LANES = 'THIRD_SPACE,ALTERRA';
-- ----------------------------------------------------------------------------
-- expect, step 2a: INSERT 132 (THIRD_SPACE: the membership keys; 103 Statistic,
--   29 Unclassified source totals; every SEED_SOURCE starts 'membership').
--   ALTERRA 0. UPDATE 0.
-- expect, step 2b: no rows. Step 2c: no rows (0 reviewed rows in either lane).
-- STOP if any UPDATE, any ALLHZZ or other-lane key, or a 2c row appears.
select SOURCE_LANE, count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE in ('THIRD_SPACE','ALTERRA') group by 1;
-- expect after: THIRD_SPACE 945, ALTERRA 1370
select AGGREGATION_TYPE, METRIC_UNIT, H1, count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
where SOURCE_LANE = 'THIRD_SPACE' and SEED_SOURCE like 'membership%' group by 1, 2, 3 order by 1, 2, 3;
-- expect: FLOW / null / Statistic 28; STOCK / null / Statistic 53; STOCK / ratio / Statistic 22;
--         null / null / Unclassified 29

-- ----------------------------------------------------------------------------
-- 2. Promote the code.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', true);   -- dry run
-- expect: 217 procedures (build 30's 212 + 5 new staging models), 18
--         classification-source swaps, 2 lanes with no classification.
--         (DEV_G2M_AI.UTIL's 2 test copies are not promoted: 219 deployed - 2.)
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', false);
-- expect: the same counts
select procedure_name from DEV1.INFORMATION_SCHEMA.PROCEDURES
where procedure_name in ('SPROC_STG_THIRD_SPACE_MEMBERSHIP_STATUS', 'SPROC_STG_THIRD_SPACE_MEMBERSHIP_SALES',
    'SPROC_STG_THIRD_SPACE_MEMBERSHIP_LEAVERS', 'SPROC_STG_THIRD_SPACE_MEMBERSHIP_FREEZES', 'SPROC_STG_ALTERRA_PACE_TRANSIENT')
order by 1;
-- expect: 5 rows. STOP if fewer: the MAINs call them.

-- ----------------------------------------------------------------------------
-- 3. Expected new keys for the first run (lesson L3: a guide, not the gate).
-- ----------------------------------------------------------------------------
--   THIRD_SPACE 0 and ALTERRA 0: step 1 inserted every key of today's extract.
--   Other lanes: 0 unless a source reloaded since their last DEV1 run.

-- ----------------------------------------------------------------------------
-- 4. First DEV1 run, then the per-lane gate.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1');
-- expect: 20 lanes, 61 MAINs (no new MAIN), duplicate check 0 exact; COMPLETE.
select m.SOURCE_LANE, count(*) as inserted_by_this_run
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
where m.PROMOTED_AT >= (select STARTED_AT from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE')
group by 1;
-- expect: no THIRD_SPACE or ALTERRA row. STOP if either appears, or any lane is not
--   explained by a reload (L3). Pre-run master: ..._BK_B31.
select SOURCE_LANE, count(*) as keys from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
where SOURCE_LANE in ('THIRD_SPACE','ALTERRA') group by 1;
-- expect: THIRD_SPACE 945, ALTERRA 1370
select (select count(*) from DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS where SOURCE_LANE = 'THIRD_SPACE' and SOURCE_TABLE like '%OPS_MEMBERSHIP%') as om_membership
     , (select count_if(IS_SUBTOTAL) from DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS where SOURCE_LANE = 'THIRD_SPACE' and SOURCE_TABLE like '%OPS_MEMBERSHIP%') as om_flagged
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_UNKNOWN where SOURCE_LANE = 'THIRD_SPACE' and SOURCE_TABLE like '%OPS_MEMBERSHIP%' and UNKNOWN_REASON = 'SOURCE_ROLLUP') as unknown_rollup
     , (select count(*) from DEV1.SEMANTIC.SEM_AI_PACING where SOURCE_LANE = 'ALTERRA' and SOURCE_TABLE like '%PACE_TRANSIENT_MONTHLY') as pacing_transient;
-- expect: 26544, 0, 9304, 97210 (on the frozen 2026-12-03 extract; a reload changes them,
--         check against reconcile step 5)

-- ----------------------------------------------------------------------------
-- 5. Reconciles against DEV1 (scripts in the build 31 archive).
-- ----------------------------------------------------------------------------
--   reconcile_THIRD_SPACE.sql and reconcile_ALTERRA.sql with DEV_G2M_AI. replaced by DEV1.
--     expect: TOTAL FAILURES 0 (DEV_G2M_AI: THIRD_SPACE 29 / 29, ALTERRA 18 / 18).
--   reconcile_PACING.sql with v_db 'DEV1'. expect: TOTAL FAILURES 0 (DEV_G2M_AI 1,727 / 1,727).
--   build31_check2n.sql with DEV_G2M_AI. replaced by DEV1. expect: 0 in every lane.

-- ----------------------------------------------------------------------------
-- 6. SEM grants after the rebuild (COPY GRANTS, build 29): OWNERSHIP + the 4 SELECT
--    roles on each table this build changed.
-- ----------------------------------------------------------------------------
show grants on table DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS;
show grants on table DEV1.SEMANTIC.SEM_AI_UNKNOWN;
show grants on table DEV1.SEMANTIC.SEM_AI_PACING;
-- expect: the same grantees on all three as before the run. STOP if a SELECT role is missing.

-- ----------------------------------------------------------------------------
-- 7. Notes (after step 5 is clean): Ingestion (open items N-87 to N-89) and Izzy
--    (findings/M6.md, Notes to send).
-- ----------------------------------------------------------------------------
