-- ============================================================================
-- BUILD 34 PROMOTION RUNBOOK (owner-run, in order). Run as G2M_SYSADMIN.
-- Four lanes renamed to their SOURCE_FOLDER names (D-32 as amended; D-44 exception,
-- Q-02); no logic change:
--   HHG -> HERITAGE_GOLF (16,455 keys)     JW_VENICE -> JW_MARRIOTT_VENICE (2,408)
--   NEWBURY -> NEWBURY_BOSTON (795)        THE_PIG -> PIG_HOTELS (1,044)   = 20,702
-- Nothing here is run by the build (D-03). Each step says what to expect; a STOP
-- line means do not continue until the cause is understood. Lessons L1-L6 apply.
-- Order: merge the new keys (2) -> promote (3) -> drop the old objects (4) ->
-- run (5) -> preview (6) -> retire the old keys (7). The drops come BEFORE the run so
-- the pipeline never calls an old lane, and retirement guard G3 can pass.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. No pipeline run in progress; master backup.
-- ----------------------------------------------------------------------------
select HOLDER, STARTED_AT, RELEASED_AT from CLN.UTIL.PIPELINE_RUN_LOCK;
-- expect: RELEASED_AT set (or STARTED_AT null). STOP if a run holds the lock.
create table CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B34 clone CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
select SOURCE_LANE, count(*) as keys, count_if(REVIEWED_BY is not null or REVIEWED_AT is not null) as reviewed
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG','HERITAGE_GOLF','JW_MARRIOTT_VENICE','NEWBURY_BOSTON','PIG_HOTELS')
group by 1 order by 1;
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B34) as backup_rows;
-- expect: HHG 16455, JW_VENICE 2408, NEWBURY 795, THE_PIG 1044, each reviewed 0;
--         no row for the four new names; master_rows = backup_rows = 417127
--         (as measured 2026-12-05). STOP if any new-name row exists already.

-- ----------------------------------------------------------------------------
-- 1. Owner pre-checks from Q-07 (before anything changes).
-- ----------------------------------------------------------------------------
--   DEV1.REPORTING views / filters naming 'HHG', 'JW_VENICE', 'NEWBURY', 'THE_PIG';
--   the iLevel mapping by lane name. Each needs the new name after step 7 (N-95).

-- ----------------------------------------------------------------------------
-- 2. D-47 guarded merge ("Claude outputs/MASTER_MERGE_D47.sql"), with
--      set MERGE_LANES = 'HERITAGE_GOLF,JW_MARRIOTT_VENICE,NEWBURY_BOSTON,PIG_HOTELS';
--    The DEV_G2M_AI snapshot holds the relabel copy (Q-03 A): every new key equals
--    its old key in every column except SOURCE_LANE (and LAST_SEEN).
-- ----------------------------------------------------------------------------
-- expect, step 2a: INSERT 20702 (16455 + 2408 + 795 + 1044). UPDATE 0.
-- expect, step 2b: no rows. Step 2c: no rows (0 reviewed rows in these lanes).
-- STOP if any UPDATE, or INSERT is not 20702.
select SOURCE_LANE, count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
where SOURCE_LANE in ('HERITAGE_GOLF','JW_MARRIOTT_VENICE','NEWBURY_BOSTON','PIG_HOTELS') group by 1 order by 1;
select count(*) as master_rows from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
-- expect: HERITAGE_GOLF 16455, JW_MARRIOTT_VENICE 2408, NEWBURY_BOSTON 795,
--         PIG_HOTELS 1044; master_rows 437829 (417127 + 20702)
-- Every new key is its old key relabelled (classification identical):
select count(*) as pairs
     , count_if(not (equal_null(n.H1, o.H1) and equal_null(n.H2, o.H2) and equal_null(n.H3, o.H3)
           and equal_null(n.H4, o.H4) and equal_null(n.H5, o.H5)
           and equal_null(n.P_L_SECTION, o.P_L_SECTION) and equal_null(n.NORMAL_BALANCE, o.NORMAL_BALANCE)
           and equal_null(n.VALUE_SIGN, o.VALUE_SIGN) and equal_null(n.METRIC_UNIT, o.METRIC_UNIT)
           and equal_null(n.AGGREGATION_TYPE, o.AGGREGATION_TYPE))) as classification_differs
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY o
join (select column1 as old_lane, column2 as new_lane from values ('HHG','HERITAGE_GOLF'), ('JW_VENICE','JW_MARRIOTT_VENICE'),
      ('NEWBURY','NEWBURY_BOSTON'), ('THE_PIG','PIG_HOTELS')) m on m.old_lane = o.SOURCE_LANE
join CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY n
  on n.SOURCE_LANE = m.new_lane and n.SOURCE_SITE_CODE = o.SOURCE_SITE_CODE and n.DEPARTMENT = o.DEPARTMENT
 and n.ACCOUNT_KEY = o.ACCOUNT_KEY and n.RECORD_TYPE = o.RECORD_TYPE;
-- expect: 20702, 0. STOP if not.

-- ----------------------------------------------------------------------------
-- 3. Promote the code (promotion never deletes).
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', true);   -- dry run
-- expect: 223 procedures, 19 classification-source swaps, 2 lanes with no classification.
-- The 4 renamed lanes swap under their new names (one marked CTE each, D-23).
call CLN.UTIL.SPROC_PROMOTE('DEV_G2M_AI', 'DEV1', false);
-- expect: the same counts

-- ----------------------------------------------------------------------------
-- 4. Drop the old lanes' objects in DEV1: 48 procedures, 52 tables (Q-02).
--    The SEM tables are shared and are not dropped. Run the procedure drops on
--    their own and confirm with SHOW (L5).
-- ----------------------------------------------------------------------------
-- 4a. procedures (36 STAGING, 8 TRANSFORMATION, 4 XREF_SNAPSHOT MAINs)
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_ASSET_CODES(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_BUDGET_BY_CLUB(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_CHART_OF_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_CLUB_LIST(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_DEPARTMENT_KEY(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_FORECAST_ANAPLAN(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_MAIN();
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_MEMBERSHIP_MONTHLY(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_REFERENCES(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_ROUNDS_DETAIL(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_TR12_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_HHG_TR12_DATA(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_CAPEX(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_FCAST_ACT_FORECAST(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_FCAST_BY_PERIOD(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_FTE(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_HEADCOUNT(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_MAIN();
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_MONTHLY_PL_DEPT(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_PACE_OTB_DAILY(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_JW_VENICE_PACE_SEGMENT_MONTHLY(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_MAIN();
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPERATING_STATS_EVENTSANDOOO(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPERATING_STATS_SHOPS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OPS_STATS_DAILY(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OTB_1DAY_PICKUP(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_OTB_3DAY_PICKUP(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_NEWBURY_TRIAL_BALANCE(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_THE_PIG_ACCOUNTS(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_THE_PIG_MAIN();
drop procedure if exists DEV1.STAGING.SPROC_STG_THE_PIG_PACE_NEXT_YEAR(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_THE_PIG_PACE_THIS_YEAR(VARCHAR);
drop procedure if exists DEV1.STAGING.SPROC_STG_THE_PIG_PL_MONTHLY(VARCHAR);
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_HHG(VARCHAR);
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_HHG_MAIN();
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_JW_VENICE(VARCHAR);
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_JW_VENICE_MAIN();
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_NEWBURY(VARCHAR);
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_NEWBURY_MAIN();
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_THE_PIG(VARCHAR);
drop procedure if exists DEV1.TRANSFORMATION.SPROC_XFRM_THE_PIG_MAIN();
drop procedure if exists DEV1.XREF_SNAPSHOT.SPROC_XREF_HHG_MAIN();
drop procedure if exists DEV1.XREF_SNAPSHOT.SPROC_XREF_JW_VENICE_MAIN();
drop procedure if exists DEV1.XREF_SNAPSHOT.SPROC_XREF_NEWBURY_MAIN();
drop procedure if exists DEV1.XREF_SNAPSHOT.SPROC_XREF_THE_PIG_MAIN();
select procedure_schema, procedure_name from DEV1.INFORMATION_SCHEMA.PROCEDURES
where regexp_like(procedure_name, '^SPROC_(STG|XREF|XFRM)_(HHG|JW_VENICE|NEWBURY|THE_PIG)(_.*)?$')
  and not regexp_like(procedure_name, '^SPROC_(STG|XREF|XFRM)_NEWBURY_BOSTON(_.*)?$');
-- expect: no rows. STOP if an old procedure remains (L5: re-run its drop on its own).
-- 4b. tables (32 STAGING, 20 TRANSFORMATION)
drop table if exists DEV1.STAGING.STG_HHG_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_HHG_ASSET_CODES;
drop table if exists DEV1.STAGING.STG_HHG_BUDGET_BY_CLUB;
drop table if exists DEV1.STAGING.STG_HHG_CHART_OF_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_HHG_CLUB_LIST;
drop table if exists DEV1.STAGING.STG_HHG_DEPARTMENT_KEY;
drop table if exists DEV1.STAGING.STG_HHG_FORECAST_ANAPLAN;
drop table if exists DEV1.STAGING.STG_HHG_MEMBERSHIP_MONTHLY;
drop table if exists DEV1.STAGING.STG_HHG_REFERENCES;
drop table if exists DEV1.STAGING.STG_HHG_ROUNDS_DETAIL;
drop table if exists DEV1.STAGING.STG_HHG_TR12_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_HHG_TR12_DATA;
drop table if exists DEV1.STAGING.STG_JW_VENICE_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_JW_VENICE_CAPEX;
drop table if exists DEV1.STAGING.STG_JW_VENICE_FCAST_ACT_FORECAST;
drop table if exists DEV1.STAGING.STG_JW_VENICE_FCAST_BY_PERIOD;
drop table if exists DEV1.STAGING.STG_JW_VENICE_FTE;
drop table if exists DEV1.STAGING.STG_JW_VENICE_HEADCOUNT;
drop table if exists DEV1.STAGING.STG_JW_VENICE_MONTHLY_PL_DEPT;
drop table if exists DEV1.STAGING.STG_JW_VENICE_PACE_OTB_DAILY;
drop table if exists DEV1.STAGING.STG_JW_VENICE_PACE_SEGMENT_MONTHLY;
drop table if exists DEV1.STAGING.STG_NEWBURY_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_NEWBURY_OPERATING_STATS_EVENTSANDOOO;
drop table if exists DEV1.STAGING.STG_NEWBURY_OPERATING_STATS_SHOPS;
drop table if exists DEV1.STAGING.STG_NEWBURY_OPS_STATS_DAILY;
drop table if exists DEV1.STAGING.STG_NEWBURY_OTB_1DAY_PICKUP;
drop table if exists DEV1.STAGING.STG_NEWBURY_OTB_3DAY_PICKUP;
drop table if exists DEV1.STAGING.STG_NEWBURY_TRIAL_BALANCE;
drop table if exists DEV1.STAGING.STG_THE_PIG_ACCOUNTS;
drop table if exists DEV1.STAGING.STG_THE_PIG_PACE_NEXT_YEAR;
drop table if exists DEV1.STAGING.STG_THE_PIG_PACE_THIS_YEAR;
drop table if exists DEV1.STAGING.STG_THE_PIG_PL_MONTHLY;
drop table if exists DEV1.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET;
drop table if exists DEV1.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT;
drop table if exists DEV1.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS;
drop table if exists DEV1.TRANSFORMATION.XFRM_HHG_PACING;
drop table if exists DEV1.TRANSFORMATION.XFRM_HHG_UNKNOWN;
drop table if exists DEV1.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET;
drop table if exists DEV1.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT;
drop table if exists DEV1.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS;
drop table if exists DEV1.TRANSFORMATION.XFRM_JW_VENICE_PACING;
drop table if exists DEV1.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN;
drop table if exists DEV1.TRANSFORMATION.XFRM_NEWBURY_BALANCE_SHEET;
drop table if exists DEV1.TRANSFORMATION.XFRM_NEWBURY_INCOME_STATEMENT;
drop table if exists DEV1.TRANSFORMATION.XFRM_NEWBURY_OPERATING_METRICS;
drop table if exists DEV1.TRANSFORMATION.XFRM_NEWBURY_PACING;
drop table if exists DEV1.TRANSFORMATION.XFRM_NEWBURY_UNKNOWN;
drop table if exists DEV1.TRANSFORMATION.XFRM_THE_PIG_BALANCE_SHEET;
drop table if exists DEV1.TRANSFORMATION.XFRM_THE_PIG_INCOME_STATEMENT;
drop table if exists DEV1.TRANSFORMATION.XFRM_THE_PIG_OPERATING_METRICS;
drop table if exists DEV1.TRANSFORMATION.XFRM_THE_PIG_PACING;
drop table if exists DEV1.TRANSFORMATION.XFRM_THE_PIG_UNKNOWN;
select listagg(table_name, ', ') as old_tables_left from DEV1.INFORMATION_SCHEMA.TABLES
where table_schema in ('STAGING','TRANSFORMATION')
  and regexp_like(table_name, '^(STG|XFRM)_(HHG|JW_VENICE|NEWBURY|THE_PIG)(_.*)?$')
  and not regexp_like(table_name, '^(STG|XFRM)_NEWBURY_BOSTON(_.*)?$');
-- expect: an empty string (no old table). STOP if any name is listed.

-- ----------------------------------------------------------------------------
-- 5. First DEV1 run, then the per-lane gate.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1');
-- expect: 21 lanes, 64 MAINs (the 4 old lanes are gone; the 4 new ones run),
--         duplicate check 0 exact; COMPLETE. New keys to master: 0 for the 4 new
--         lanes (step 2 inserted every key); other lanes 0 unless a source reloaded
--         since their last DEV1 run (L3: a guide, not the gate).
select m.SOURCE_LANE, count(*) as inserted_by_this_run
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
where m.PROMOTED_AT >= (select STARTED_AT from CLN.UTIL.PIPELINE_RUN_LOCK where LOCK_NAME = 'SPROC_RUN_PIPELINE')
group by 1;
-- expect: no row for HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS, and
--         none for the old names. STOP if any appears.
select SOURCE_LANE, count(*) as keys, max(LAST_SEEN_RUN_ID) as latest
from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG','HERITAGE_GOLF','JW_MARRIOTT_VENICE','NEWBURY_BOSTON','PIG_HOTELS')
group by 1 order by 1;
-- expect: the 4 new lanes present, latest = this run, with the keys DEV1's seeder took
--         from today's extract: HERITAGE_GOLF 16425 (the 30 dead keys are in the master
--         only, unless DEV1's seeder carries them: then 16455), JW_MARRIOTT_VENICE 2408,
--         NEWBURY_BOSTON 795, PIG_HOTELS 1044. The 4 old lanes still present at their
--         last DEV1 run (removed in step 7). Send these counts if they differ.

-- ----------------------------------------------------------------------------
-- 6. Retirement preview (read only): the counts guards G1-G7 will see in DEV1.
-- ----------------------------------------------------------------------------
with m as (select column1 as old_lane, column2 as new_lane from values ('HHG','HERITAGE_GOLF'),
           ('JW_VENICE','JW_MARRIOTT_VENICE'), ('NEWBURY','NEWBURY_BOSTON'), ('THE_PIG','PIG_HOTELS'))
, latest as (select SOURCE_LANE, max(LAST_SEEN_RUN_ID) as latest from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION group by 1)
, k as (
    select o.SOURCE_LANE as old_lane, s.SOURCE_LANE as succ
         , coalesce(eo.LAST_SEEN_RUN_ID = lo.latest, false) as old_seen
         , coalesce(en.LAST_SEEN_RUN_ID = ln.latest, false) as new_seen
    from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY o join m on m.old_lane = o.SOURCE_LANE
    left join CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY s on s.SOURCE_LANE = m.new_lane and s.SOURCE_SITE_CODE = o.SOURCE_SITE_CODE
     and s.DEPARTMENT = o.DEPARTMENT and s.ACCOUNT_KEY = o.ACCOUNT_KEY and s.RECORD_TYPE = o.RECORD_TYPE
    left join DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION eo on eo.SOURCE_LANE = o.SOURCE_LANE and eo.SOURCE_SITE_CODE = o.SOURCE_SITE_CODE
     and eo.DEPARTMENT = o.DEPARTMENT and eo.ACCOUNT_KEY = o.ACCOUNT_KEY and eo.RECORD_TYPE = o.RECORD_TYPE
    left join DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION en on en.SOURCE_LANE = m.new_lane and en.SOURCE_SITE_CODE = o.SOURCE_SITE_CODE
     and en.DEPARTMENT = o.DEPARTMENT and en.ACCOUNT_KEY = o.ACCOUNT_KEY and en.RECORD_TYPE = o.RECORD_TYPE
    left join latest lo on lo.SOURCE_LANE = m.old_lane
    left join latest ln on ln.SOURCE_LANE = m.new_lane)
select old_lane, count(*) as keys
     , count_if(succ is null) as without_successor
     , count_if(succ is not null and old_seen and not new_seen) as live_successor_not_seen
     , count_if(succ is not null and not old_seen and not new_seen) as dead_pairs
     , count_if(not old_seen and new_seen) as dead_old_live_new
from k group by rollup (old_lane) order by old_lane nulls last;
-- expect (DEV_G2M_AI figures): keys 16455 / 2408 / 795 / 1044, total 20702;
--   without_successor 0; live_successor_not_seen 0; dead_pairs HHG 30, others 0.
-- DEV1's own old-lane runs may predate today's reload, so its dead_pairs and
--   live_successor_not_seen can differ:
--   * live_successor_not_seen > 0: keys DEV1 saw as live in its last old-lane run and
--     today's extract no longer has. STOP and send the rows; the script refuses them.
--   * dead_pairs: set v_dead_pairs_expected in the script to this figure (Q-10 A).
select count(*) as dev1_old_lane_snapshot_rows from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG');
-- (G6 records this figure and asserts the delete equals it)

-- ----------------------------------------------------------------------------
-- 7. Retire the 20,702 old keys: findings/deploy/RETIRE_RENAMED_LANES_B34.sql
--    (D-54 exception, Q-04 B; tested on copies, findings/M6.md). CONFIG as shipped
--    (DEV1, CLN master and history, DEV1 and DEV_G2M_AI snapshots), with
--    v_dead_pairs_expected from step 6.
-- ----------------------------------------------------------------------------
--   run: findings/deploy/RETIRE_RENAMED_LANES_B34.sql
-- expect: "RETIRE_RENAMED DEV1: old-lane master keys 20702 (expected 20702, lanes off
--          count 0), reviewed 0, old XREF MAINs in env 0, without successor in master 0,
--          live old key with successor not seen 0, dead pairs <step 6> (expected <same>),
--          env snapshot old-lane rows <step 6> | RETIRED 20702: history 20702,
--          master 20702, DEV1 snapshot <step 6>, DEV_G2M_AI snapshot 20702"
-- A refusal starts RETIRE_RENAMED_GUARD: and changes nothing; a failed assert starts
-- RETIRE_RENAMED_ROLLBACK: and rolls back. Read the counts; do not edit the guards.
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY) as master_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG')) as old_master
     , (select count(*) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG')) as old_dev1
     , (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG')) as old_dev_g2m_ai
     , (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION) as dev_g2m_ai_snapshot
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY where ARCHIVE_REASON like 'Build 34 lane rename%') as history;
-- expect: 417127 (back to the pre-build count), 0, 0, 0, 416697 (437399 - 20702), 20702

-- ----------------------------------------------------------------------------
-- 8. Single-lane re-runs: no key may come back, under either name.
-- ----------------------------------------------------------------------------
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'HERITAGE_GOLF');
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'JW_MARRIOTT_VENICE');
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'NEWBURY_BOSTON');
call CLN.UTIL.SPROC_RUN_PIPELINE('DEV1', 'PIG_HOTELS');
-- expect each: 1 lanes, 4 MAINs (as in build 30 step 10), 0 new keys to master,
--         COMPLETE. STOP if new keys > 0.
select count(*) as master_rows from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY;
-- expect: 417127, unchanged from step 7.

-- ----------------------------------------------------------------------------
-- 9. Reconciles against DEV1 (build 34 scripts/, DEV_G2M_AI. replaced by DEV1.).
-- ----------------------------------------------------------------------------
--   reconcile_HERITAGE_GOLF.sql, reconcile_JW_MARRIOTT_VENICE.sql,
--   reconcile_NEWBURY_BOSTON.sql, reconcile_PIG_HOTELS.sql: TOTAL FAILURES 0
--     (DEV_G2M_AI: 20 / 24 / 44 / 71 rows, all PASS).
--   reconcile_PACING.sql with v_db 'DEV1': TOTAL FAILURES 0.
--   check 2(n) (scripts/build34_check2n.sql, DEV_G2M_AI. replaced by DEV1.): 0 in every lane.
select SOURCE_LANE, count(*) from DEV1.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL
where SOURCE_LANE in ('HHG','JW_VENICE','NEWBURY','THE_PIG','HERITAGE_GOLF','JW_MARRIOTT_VENICE','NEWBURY_BOSTON','PIG_HOTELS')
group by 1 order by 1;
-- expect: only the new names (DEV_G2M_AI: HERITAGE_GOLF 191956, JW_MARRIOTT_VENICE 1160,
--         NEWBURY_BOSTON 13092, PIG_HOTELS 12144). An old name means SEM still has
--         pre-rename rows: STOP.

-- ----------------------------------------------------------------------------
-- 10. SEM grants (COPY GRANTS, build 29): OWNERSHIP + the 4 SELECT roles.
-- ----------------------------------------------------------------------------
show grants on table DEV1.SEMANTIC.SEM_AI_OPERATING_METRICS;

-- ----------------------------------------------------------------------------
-- 11. After promotion (Q-07): DEV1.REPORTING filters and the iLevel mapping use the
--     new lane names; the build updates the `Claude outputs/` files (N-95).
--     The backup CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B34 can be dropped once
--     step 9 is clean.
-- ----------------------------------------------------------------------------