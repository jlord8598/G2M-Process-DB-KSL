-- ============================================================================
-- BUILD 30 PROMOTION RUNBOOK (owner-run, in order). Run as G2M_SYSADMIN.
-- NEWBURY and BEAUMIER rebuilt (D-44). Nothing here is run by the build (D-03).
-- Each step says what to expect; a STOP line means do not continue until the
-- cause is understood. Build 29 lessons L1-L4 apply (CLAUDE.md section 7).
-- LESSONS FROM THE DEV1 RUN (2026-12-02):
-- L5. Run a procedure DROP as its own statement and confirm it with SHOW PROCEDURES
--     before the CREATE. In step 1 the first CREATE failed "Cannot overload ...
--     ambiguous" because the drop had not run; drop, then create, succeeded.
-- L6. Step 6: DEV1 NEWBURY with a department is 793, not 794. Site 3338 has three
--     keys with no department: the old ~BLANK~ key plus ROOMS and REVENUE.
-- Order note: the ALLHZZ removal (step 2) runs BEFORE the D-47 merge (step 3),
-- so the NEWBURY merge never offers the 6,118 ALLHZZ keys (owner Q-05).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Master backup. No pipeline run may be in progress (lock free).
-- ----------------------------------------------------------------------------
select HOLDER, STARTED_AT, RELEASED_AT from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: RELEASED_AT set (or STARTED_AT null). STOP if a run holds the lock.
create table CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B30 clone CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B30) as backup_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'NEWBURY') as newbury
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'BEAUMIER') as beaumier;
-- expect: equal; NEWBURY 782, BEAUMIER 1231 (as measured 2026-12-02)

-- ----------------------------------------------------------------------------
-- 1. Deploy SPROC_RETIRE_KEYS with the SNAPSHOT_ONLY scope (lessons L1, L2).
--    The new signature adds P_SCOPE VARCHAR DEFAULT 'MASTER'. With the old
--    four-argument signature in place, the create fails "ambiguous" (L1).
-- ----------------------------------------------------------------------------
-- 1a. record the old signature's grants
show grants on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN);
-- expect: OWNERSHIP G2M_SYSADMIN; MONITOR G2M_DATAADMIN (owner-only since build 29)
-- 1b. drop, then create from findings/deploy/CLN_UTIL_SPROC_RETIRE_KEYS.sql (as the file is)
drop procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN);   -- run on its own (L5)
show procedures like 'SPROC_RETIRE_KEYS' in schema CLN.UTIL;
-- expect: no rows. STOP until the drop shows; only then create:
--   run: findings/deploy/CLN_UTIL_SPROC_RETIRE_KEYS.sql
show procedures like 'SPROC_RETIRE_KEYS' in schema CLN.UTIL;
-- expect: one row, SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, DEFAULT BOOLEAN, DEFAULT VARCHAR)
-- 1c. re-check grants and revoke what CLN.UTIL future grants added (L2)
show grants on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR);
revoke usage on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR) from role G2M_CLN_READER;
revoke usage on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR) from role G2M_DATAADMIN;
revoke usage on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR) from role SVC_KSL_API;
show grants on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR);
-- expect: exactly OWNERSHIP G2M_SYSADMIN and MONITOR G2M_DATAADMIN (as on the old
-- signature in 1a). If MONITOR is missing, grant it:
--   grant monitor on procedure CLN.UTIL.SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR) to role G2M_DATAADMIN;
-- STOP if any USAGE grant remains.

-- ----------------------------------------------------------------------------
-- 2. ALLHZZ removal, DEV_G2M_AI snapshot only (owner Q-05; N-79). BEFORE step 3.
-- ----------------------------------------------------------------------------
-- 2a. pre-check
select count(*) as candidates
     , count_if(s.SOURCE_SITE_CODE = 'ALLHZZ') as allhzz
     , count_if(s.REVIEW_STATUS <> 'UNREVIEWED') as reviewed
from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s
where s.SOURCE_LANE = 'NEWBURY'
  and s.LAST_SEEN_RUN_ID < (select max(LAST_SEEN_RUN_ID) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'NEWBURY')
  and not exists (select 1 from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
      where m.SOURCE_LANE = s.SOURCE_LANE and m.SOURCE_SITE_CODE = s.SOURCE_SITE_CODE and m.DEPARTMENT = s.DEPARTMENT
        and m.ACCOUNT_KEY = s.ACCOUNT_KEY and m.RECORD_TYPE = s.RECORD_TYPE);
-- expect: 6118, 6118, 0. STOP if not.
-- 2b. remove (no ALLHZZ key has a successor, so allow-no-successor is true)
call CLN.UTIL.SPROC_RETIRE_KEYS('DEV_G2M_AI', 'NEWBURY', 6118, true, 'SNAPSHOT_ONLY');
-- expect: "SPROC_RETIRE_KEYS SNAPSHOT_ONLY DEV_G2M_AI NEWBURY: candidates 6118 (expected 6118),
--          reviewed 0, seen in latest run RUN_...: 0, without successor 6118 (allowed),
--          not-seen keys in the master (not retired here) 1 | RETIRED (snapshot only) 6118:
--          history 6118, DEV_G2M_AI snapshot 6118, master 0"
-- (the 1 not-seen key in the master is the old ops key 3338 / ~BLANK~ / ~BLANK~ / AMOUNT, step 9b)
-- A refusal starts RETIRE_KEYS_GUARD: and changes nothing; read its counts.
select (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'NEWBURY') as nb_snapshot
     , (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_SITE_CODE = 'ALLHZZ') as allhzz
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'NEWBURY') as nb_master
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY where ARCHIVE_REASON like 'SPROC_RETIRE_KEYS SNAPSHOT_ONLY DEV_G2M_AI NEWBURY%') as history;
-- expect: 796, 0, 782, 6118

-- ----------------------------------------------------------------------------
-- 3. D-47 guarded merge ("Claude outputs/MASTER_MERGE_D47.sql"), with
--      set MERGE_LANES = 'NEWBURY,BEAUMIER';
-- ----------------------------------------------------------------------------
-- expect, step 2a: INSERT 1197 (BEAUMIER 1183: the department keys, each a copy of
--   its ~BLANK~ predecessor's classification; NEWBURY 14: the 12 new accounts and
--   3338 / ~BLANK~ / REVENUE / AMOUNT and ROOMS / STATISTIC). UPDATE 0.
-- expect, step 2b: no rows. Step 2c: no rows (0 reviewed rows in either lane).
-- STOP if any UPDATE, any ALLHZZ key, or a 2c row appears.
select SOURCE_LANE, count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE in ('NEWBURY','BEAUMIER') group by 1;
-- expect after: NEWBURY 796, BEAUMIER 2414

-- ----------------------------------------------------------------------------
-- 4. Promote the code; drop the retired objects by hand (promotion never deletes).
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', true);   -- dry run
-- expect: 212 procedures (214 - 3 retired + 1 new), 18 classification-source swaps,
--         2 lanes with no classification.
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', false);
-- expect: the same counts
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPERATING_STATS_BGT(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPERATING_STATS_PYACT(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPERATING_STATS_FCST(VARCHAR);
drop table if exists DEV1.STAGING.STG_NEWBURY_OPERATING_STATS_BGT;
drop table if exists DEV1.STAGING.STG_NEWBURY_OPERATING_STATS_PYACT;
drop table if exists DEV1.STAGING.STG_NEWBURY_OPERATING_STATS_FCST;
select procedure_name from DEV1.INFORMATION_SCHEMA.PROCEDURES where procedure_name like 'SPROC_STG_NEWBURY%' order by 1;
-- expect: ACCOUNTS, MAIN, OPERATING_STATS_EVENTSANDOOO, OPERATING_STATS_SHOPS,
--         OPS_STATS_DAILY, OTB_1DAY_PICKUP, OTB_3DAY_PICKUP, TRIAL_BALANCE (8)

-- ----------------------------------------------------------------------------
-- 5. Expected new keys for the first run (lesson L3: a guide, not the gate).
-- ----------------------------------------------------------------------------
--   NEWBURY 0 and BEAUMIER 0: step 3 inserted every key of today's extract.
--   Other lanes: 0 unless a source reloaded since their last DEV1 run.

-- ----------------------------------------------------------------------------
-- 6. First DEV1 run, then the per-lane gate.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1');
-- expect: 20 lanes, 61 MAINs, duplicate check 0 exact; COMPLETE.
select m.SOURCE_LANE, count(*) as inserted_by_this_run
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
where m.PROMOTED_AT >= (select STARTED_AT from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE')
group by 1;
-- expect: no NEWBURY or BEAUMIER row. STOP if either appears, or any lane is not
--   explained by a reload (L3). Pre-run master: ..._BK_B30.
-- DEV1's own snapshot after the run (its seeder carries Beaumier predecessors from DEV1's snapshot):
select SOURCE_LANE, count(*) as keys, count_if(DEPARTMENT <> '~BLANK~') as with_department
from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE in ('NEWBURY','BEAUMIER') group by 1;
-- expect: BEAUMIER 2414 keys / 1183 with a department; NEWBURY 796 / 793 (L6; + any
--         ALLHZZ keys DEV1 holds: owner measured 0).
select count(*) as new_keys
     , count_if(not (equal_null(d.H1, m.H1) and equal_null(d.H2, m.H2) and equal_null(d.H3, m.H3)
           and equal_null(d.P_L_SECTION, m.P_L_SECTION) and equal_null(d.NORMAL_BALANCE, m.NORMAL_BALANCE)
           and equal_null(d.VALUE_SIGN, m.VALUE_SIGN) and equal_null(d.METRIC_UNIT, m.METRIC_UNIT)
           and equal_null(d.AGGREGATION_TYPE, m.AGGREGATION_TYPE))) as differs_from_master
from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION d
join CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
  on m.SOURCE_LANE = d.SOURCE_LANE and m.SOURCE_SITE_CODE = d.SOURCE_SITE_CODE and m.DEPARTMENT = d.DEPARTMENT
 and m.ACCOUNT_KEY = d.ACCOUNT_KEY and m.RECORD_TYPE = d.RECORD_TYPE
where d.SOURCE_LANE = 'BEAUMIER' and d.DEPARTMENT <> '~BLANK~';
-- expect: 1183, 0

-- ----------------------------------------------------------------------------
-- 7. Reconciles against DEV1 (scripts in the build 30 archive).
-- ----------------------------------------------------------------------------
--   reconcile_NEWBURY.sql and reconcile_BEAUMIER.sql with DEV_G2M_AI. replaced by DEV1.
--     expect: TOTAL FAILURES 0 (DEV_G2M_AI: NEWBURY 43 / 43, BEAUMIER 41 / 41).
--   reconcile_PACING.sql with v_db 'DEV1'. expect: TOTAL FAILURES 0.
--   check 2(n) (sources.md list; NEWBURY ACTUAL = ACTUAL_AMOUNT). expect: 0 in every lane.

-- ----------------------------------------------------------------------------
-- 8. SEM grants after the rebuild (COPY GRANTS, build 29). One table is enough
--    unless a role changed: OWNERSHIP + the 4 SELECT roles.
-- ----------------------------------------------------------------------------
show grants on table DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS;

-- ----------------------------------------------------------------------------
-- 9. Retirements, only after step 6 inserted the successors.
-- ----------------------------------------------------------------------------
-- 9a. BEAUMIER: the 1183 ~BLANK~ department predecessors. Pre-check:
select count(*) as candidates
     , count_if(m.REVIEWED_BY is not null) as reviewed
     , count_if(m.DEPARTMENT = '~BLANK~') as blank_department
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
join DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s
  on s.SOURCE_LANE = m.SOURCE_LANE and s.SOURCE_SITE_CODE = m.SOURCE_SITE_CODE and s.DEPARTMENT = m.DEPARTMENT
 and s.ACCOUNT_KEY = m.ACCOUNT_KEY and s.RECORD_TYPE = m.RECORD_TYPE
where m.SOURCE_LANE = 'BEAUMIER'
  and s.LAST_SEEN_RUN_ID < (select max(LAST_SEEN_RUN_ID) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'BEAUMIER');
-- expect: 1183, 0, 1183
call CLN.UTIL.SPROC_RETIRE_KEYS('DEV1', 'BEAUMIER', 1183);
-- expect: "... candidates 1183 (expected 1183), reviewed 0, seen in latest run ...: 0,
--          without successor 0, master keys absent from the DEV1 snapshot (not retired) 0
--          | RETIRED 1183: history 1183, master 1183, DEV1 snapshot 1183, DEV_G2M_AI snapshot 1183"
-- (rehearsed on copies: findings/fault-tests/RETIRE_KEYS_SNAPSHOT_ONLY_on_copies.md)
-- 9b. NEWBURY: the old ops key 3338 / ~BLANK~ / ~BLANK~ / AMOUNT (no successor: its
--     replacements differ in account key, owner Q-03). Pre-check:
select m.SOURCE_SITE_CODE, m.DEPARTMENT, m.ACCOUNT_KEY, m.RECORD_TYPE, m.REVIEWED_BY, s.LAST_SEEN_RUN_ID
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
join DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION s
  on s.SOURCE_LANE = m.SOURCE_LANE and s.SOURCE_SITE_CODE = m.SOURCE_SITE_CODE and s.DEPARTMENT = m.DEPARTMENT
 and s.ACCOUNT_KEY = m.ACCOUNT_KEY and s.RECORD_TYPE = m.RECORD_TYPE
where m.SOURCE_LANE = 'NEWBURY'
  and s.LAST_SEEN_RUN_ID < (select max(LAST_SEEN_RUN_ID) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE = 'NEWBURY');
-- expect: exactly one row, 3338 / ~BLANK~ / ~BLANK~ / AMOUNT, REVIEWED_BY null
call CLN.UTIL.SPROC_RETIRE_KEYS('DEV1', 'NEWBURY', 1, true);
-- expect: RETIRED 1: history 1, master 1, DEV1 snapshot 1, DEV_G2M_AI snapshot 1
select SOURCE_LANE
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m where m.SOURCE_LANE = l.SOURCE_LANE) as master
     , (select count(*) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION d where d.SOURCE_LANE = l.SOURCE_LANE) as dev1_snapshot
     , (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION g where g.SOURCE_LANE = l.SOURCE_LANE) as dev_g2m_ai_snapshot
from (select 'NEWBURY' as SOURCE_LANE union all select 'BEAUMIER') l;
-- expect: NEWBURY 795 / 795 / 795; BEAUMIER 1231 / 1231 / 1231

-- ----------------------------------------------------------------------------
-- 10. Single-lane re-runs: neither may re-add a retired key.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'NEWBURY');
-- expect: 1 lanes, 4 MAINs, 0 new keys to master, COMPLETE. STOP if new keys > 0.
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'BEAUMIER');
-- expect: 1 lanes, 4 MAINs, 0 new keys to master, COMPLETE. STOP if new keys > 0.
-- After both: master NEWBURY 795, BEAUMIER 1231, unchanged from 9.

-- ----------------------------------------------------------------------------
-- 11. Ingestion (after step 10 is clean): the old Newbury ops tables can be dropped.
--   CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_ACTUAL
--   CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_BUDGET
--   CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_FORECAST
--   Nothing in DEV_G2M_AI or the promoted code reads them (findings/M6.md, grep).
-- ----------------------------------------------------------------------------
