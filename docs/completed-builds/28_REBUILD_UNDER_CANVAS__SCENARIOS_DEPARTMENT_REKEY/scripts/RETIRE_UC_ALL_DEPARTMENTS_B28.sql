-- ============================================================================
-- RETIRE_UC_ALL_DEPARTMENTS_B28.sql  (build 28, owner-run; never run by the build, D-03)
-- Retires the 1,146 dead UNDER_CANVAS master rows keyed on the pooled department
-- "All Departments (Excl. SC, A&G, Eng)". Since the 2026-11-30 load the source books these
-- lines per department ("NN - Name"); every one has a code-keyed successor already in the
-- master with the same classification (build 28 M1 f, M4). Run as G2M_SYSADMIN after build
-- 28 is approved, in DEV1 (or the target holding CLN.XREF), after the D-47 merge.
-- Steps: 1 counts (review) -> 2 guarded transaction: history row per key, then delete.
-- Nothing is deleted unless exactly 1,146 rows qualify and none is reviewed.
-- ============================================================================

-- 1. counts: expect 1,146 rows, 0 reviewed, 0 seen on or after 2026-11-30
select count(*)                                        as rows_to_retire
     , count_if(REVIEWED_BY is not null)               as reviewed
     , count_if(LAST_SEEN_RUN_ID >= 'RUN_20261130')    as seen_since_1130
     , count(distinct SOURCE_SITE_CODE)                as sites
     , min(PROMOTED_FROM_RUN_ID)                       as promoted_from
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
where SOURCE_LANE = 'UNDER_CANVAS'
  and DEPARTMENT  = 'All Departments (Excl. SC, A&G, Eng)';

-- 1b. every retiring key has a code-keyed successor (same site, account key, record type)
select count(*) as without_successor
from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY o
where o.SOURCE_LANE = 'UNDER_CANVAS'
  and o.DEPARTMENT  = 'All Departments (Excl. SC, A&G, Eng)'
  and not exists (
      select 1 from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY n
      where n.SOURCE_LANE = o.SOURCE_LANE and n.SOURCE_SITE_CODE = o.SOURCE_SITE_CODE
        and n.ACCOUNT_KEY = o.ACCOUNT_KEY and n.RECORD_TYPE = o.RECORD_TYPE
        and n.DEPARTMENT <> o.DEPARTMENT and regexp_like(n.DEPARTMENT, '^[0-9]+$'));
-- expect: 0

-- 2. guarded retirement: history first, then delete; all or nothing
execute immediate $$
declare
    v_n        integer;
    v_reviewed integer;
    v_hist     integer;
    v_del      integer;
    bad_count  exception (-20001, 'retirement set is not 1,146 unreviewed rows; nothing changed');
    bad_hist   exception (-20002, 'history rows written <> rows to retire; rolled back');
begin
    v_n := (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
            where SOURCE_LANE = 'UNDER_CANVAS' and DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)');
    v_reviewed := (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
            where SOURCE_LANE = 'UNDER_CANVAS' and DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)'
              and REVIEWED_BY is not null);
    if (v_n <> 1146 or v_reviewed <> 0) then
        raise bad_count;
    end if;

    begin transaction;
    insert into CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY
    select m.*, current_timestamp(), 'Build 28 retirement: UNDER_CANVAS pooled department "All Departments (Excl. SC, A&G, Eng)" replaced by per-department code keys (source re-key, 2026-11-30 load; N-78)'
    from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY m
    where m.SOURCE_LANE = 'UNDER_CANVAS' and m.DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)'
      and m.REVIEWED_BY is null;
    v_hist := SQLROWCOUNT;
    if (v_hist <> v_n) then
        rollback;
        raise bad_hist;
    end if;

    delete from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
    where SOURCE_LANE = 'UNDER_CANVAS' and DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)'
      and REVIEWED_BY is null;
    v_del := SQLROWCOUNT;
    commit;
    return 'retired ' || v_del || ' rows; history rows ' || v_hist;
end;
$$;

-- 3. after: expect 0 rows left, 1,146 history rows with the build 28 reason,
--    and UNDER_CANVAS master rows = 4,496 - 1,146 = 3,350
select (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY
        where SOURCE_LANE = 'UNDER_CANVAS' and DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)') as left_in_master
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY h
        where h.SOURCE_LANE = 'UNDER_CANVAS' and h.DEPARTMENT = 'All Departments (Excl. SC, A&G, Eng)') as history_rows
     , (select count(*) from CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY where SOURCE_LANE = 'UNDER_CANVAS') as uc_master_rows;
