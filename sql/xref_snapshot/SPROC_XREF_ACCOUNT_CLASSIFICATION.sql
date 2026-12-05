CREATE OR REPLACE PROCEDURE DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_ACCOUNT_CLASSIFICATION(P_RUN_ID VARCHAR, P_LANE VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_XREF_ACCOUNT_CLASSIFICATION
-- The build's one seeder (D-39). Seeds XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
-- for one lane (P_LANE) from that lane's four fact staging tables. Pacing and
-- the bookings dictionary never feed it (D-37).
--
-- Steps (CLAUDE.md section 5):
--   1 extract  one row per five-part key, every key part through
--              coalesce(nullif(trim(x),''),'~BLANK~'); attributes by MIN()
--   2 propose  RECORD_TYPE STATISTIC -> H1 Statistic before any digit is read;
--              otherwise the section digit (leading digit of segment 2 of a
--              well-formed DDD-DDDD-DDD account, docs/sources.md) seeds H1/H2
--              per the section 5 digit table. Anything else is Unclassified.
--              H3/H4/H5 UNCLASSIFIED (the chart states no Level 2).
--              P_L_SECTION, NORMAL_BALANCE from H2; VALUE_SIGN from
--              NORMAL_BALANCE.
--   3 merge    insert-only; an existing key gets LAST_SEEN_RUN_ID only (D-14).
--              Changing a branch never reaches existing rows: build 08 re-seeded
--              INVITED_CLUBS and NEWBURY once, by an approved D-44 UPDATE of the
--              classification columns (scripts/reseed_build08.sql).
-- One derivation branch per lane (DAVIDSON added in build 06; ALTERRA,
-- ATLANTIC_AVIATION and JW_VENICE in build 11; JW_VENICE rebuilt build 12; HICV added and
-- BEAUMIER rebuilt in build 23; TORTUGA added in build 32). No exception
-- is caught; an undeclared lane
-- raises.
-- Build 16: source-table literals use the new CLN.BOX_INVESTMENT_DATA names
-- (CLN_UTIL_TABLE_MAP); same tables, same rows, logic unchanged.
-- Build 34: lanes HHG, JW_VENICE, NEWBURY, THE_PIG renamed HERITAGE_GOLF, JW_MARRIOTT_VENICE,
-- NEWBURY_BOSTON, PIG_HOTELS (lane name from SOURCE_FOLDER, D-32): their four branches only;
-- other lanes' branches unchanged, including seed-source text citing the old names.
-- ============================================================================
declare
    v_before integer;
    v_after  integer;
    e_lane   exception (-20001, 'SPROC_XREF_ACCOUNT_CLASSIFICATION: undeclared lane');
begin
    -- ------------------------------------------------------------------------
    -- the table: issued every run, so the first MERGE of a build has a target
    -- ------------------------------------------------------------------------
    create table if not exists DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION (
          SOURCE_LANE        varchar
        , SOURCE_SITE_CODE   varchar
        , DEPARTMENT         varchar
        , ACCOUNT_KEY        varchar
        , RECORD_TYPE        varchar
        , ASSET_NAME         varchar
        , DEPARTMENT_NAME    varchar
        , ACCOUNT_NUMBER     varchar
        , STAT_ACCOUNT       varchar
        , ACCOUNT_DESC       varchar
        , H1                 varchar
        , H2                 varchar
        , H3                 varchar
        , H4                 varchar
        , H5                 varchar
        , P_L_SECTION        varchar
        , NORMAL_BALANCE     varchar
        , VALUE_SIGN         number(2,0)
        , METRIC_UNIT        varchar
        , AGGREGATION_TYPE   varchar
        , REVIEW_STATUS      varchar
        , SEED_SOURCE        varchar
        , FIRST_SEEN_RUN_ID  varchar
        , LAST_SEEN_RUN_ID   varchar
    );

    v_before := (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane = :P_LANE);

    if (:P_LANE = 'KSL_SELECT_SERVICE') then
        -- ====================================================================
        -- LANE KSL_SELECT_SERVICE (build 01; rebuilt builds 04, 05, 13, 18, D-44)
        -- Build 13 (owner Q-01, Q-05; D-46 account blocks, char 5-8 of the
        -- account): 1x Assets; 2x Assets (due-from); 30-38 and 3900-3955
        -- Liabilities; 3956-3999 Equity; 4x Revenue; 5x COGS; 6x Payroll; 7x
        -- Operating Expenses; 8704 / 8705 / 8712 / 8720 Below the Line /
        -- Depreciation & Amortization; other 8x
        -- Below the Line / Other Income / (Expense); 9x Allocations & Reserves.
        -- D-44 re-seed: an existing AMOUNT key in a changed block (2x, 3x, the
        -- D&A accounts) whose stored classification differs from
        -- this mapping is updated in H1-H5, section, balance, sign, unit,
        -- aggregation and seed source only. Keys never move.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows, key parts sentinel-coalesced
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_KSL_SELECT_SERVICE_DAILY_EXTENDED
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_KSL_SELECT_SERVICE_MONTHLY_EXTENDED
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_KSL_SELECT_SERVICE_LEDGER_BATCHES
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , true as is_labor
                from DEV_G2M_AI.STAGING.STG_KSL_SELECT_SERVICE_DAILY_LABOR
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_labor)                                    as is_labor
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')                                        as c_acct
                    , nullif(trim(ext.stat_account), '')                                          as c_stat
                    , regexp_like(nullif(trim(ext.account_number), ''), '[0-9]{3}-[0-9]{4}-[0-9]{3}') as acct_ok
                    , regexp_like(nullif(trim(ext.stat_account), ''), '[0-9]{3}-[0-9]{4}-[0-9]{3}')   as stat_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 5, 1))           as digit
                    , substr(nullif(trim(ext.account_number), ''), 5, 4)                          as main4
                    , substr(nullif(trim(ext.account_number), ''), 5, 2)                          as blk2
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when c_acct is null                   then 'Unclassified'
                          when not acct_ok                      then 'Unclassified'
                          when digit in (1, 2, 3)               then 'Balance Sheet'
                          when digit = 4                        then 'Revenue'
                          when digit in (5, 6, 7)               then 'Expense'
                          when digit = 8                        then 'Below the Line'
                          when digit = 9                        then 'Allocations & Reserves'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC' and stat_ok then 'STAT_' || substr(c_stat, 5, 2)
                          when k_rtype = 'STATISTIC'             then 'UNCLASSIFIED'
                          when c_acct is null or not acct_ok     then 'UNCLASSIFIED'
                          when digit = 1                         then 'Assets'
                          when digit = 2                         then 'Assets'
                          when digit = 3 and main4 between '3956' and '3999' then 'Equity'
                          when digit = 3                         then 'Liabilities'
                          when digit = 4                         then 'Revenue'
                          when digit = 5                         then 'Cost of Goods Sold'
                          when digit = 6                         then 'Payroll'
                          when digit = 7                         then 'Operating Expenses'
                          when main4 in ('8704', '8705', '8712', '8720') then 'Depreciation & Amortization'
                          when digit = 8                         then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC' and stat_ok then 'RECORD_TYPE STATISTIC; H2 = STAT_ + chars 5-6 of STAT_ACCOUNT'
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC; STAT_ACCOUNT malformed, no family (Q-12)'
                          when c_acct is null                    then 'no ACCOUNT_NUMBER: nothing to derive'
                          when not acct_ok                       then 'ACCOUNT_NUMBER malformed: not repaired (Q-12)'
                          when digit = 2                         then 'block 2x due-from: Assets (owner Q-01, build 13; D-46)'
                          when digit = 3 and main4 between '3956' and '3999' then 'block 3956-3999: Equity (owner Q-01, build 13; D-46)'
                          when digit = 3                         then 'block 30-38 / 3900-3955: Liabilities (owner Q-01, build 13; D-46)'
                          when main4 in ('8704', '8705', '8712', '8720') then 'D&A account ' || main4 || ': Depreciation & Amortization (owner Q-01, build 13; D-46)'
                          when digit between 1 and 9             then 'section digit ' || digit || ' (char 5 of ACCOUNT_NUMBER)'
                          else 'section digit ' || coalesce(to_char(digit), 'none') || ': not in digit table'
                      end as seed_source
                from prop
            )
            -- ----------------------------------------------------------------
            -- labor keys (build 18, owner Q-01 (A), Q-04): DAILY_LABOR rows only;
            -- no labor key is shared with a non-labor row (M1)
            -- ----------------------------------------------------------------
            , cls2 as (
                select * replace (
                      iff(is_labor, 'Statistic', h1)     as h1
                    , iff(is_labor, 'DAILY_LABOR', h2)   as h2
                    , iff(is_labor, 'DAILY_LABOR (build 18, owner Q-01 (A) / Q-04): labor never enters the P&L; H1 Statistic, wages kept as AMOUNT, METRIC_UNIT CURRENCY, hours as STAT_VALUE with STAT_UNIT_FAMILY HOURS (D-29; B09-D4 pattern)', seed_source) as seed_source
                )
                from cls
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                      when 'Depreciation & Amortization' then -1
                  end::number(2,0) as value_sign
                , iff(is_labor, 'CURRENCY', null)::varchar as metric_unit
                , case when h1 = 'Statistic' then iff(is_labor, 'FLOW', 'UNRATIFIED') end as aggregation_type
                , is_labor
                , seed_source
                , (k_rtype = 'AMOUNT' and acct_ok
                   and (digit in (2, 3) or main4 in ('8704', '8705', '8712', '8720'))) as reseed_block
            from cls2
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        -- D-44 re-seed (owner Q-01, Q-05, build 13): changed blocks only, and only
        -- where the stored classification differs from the approved mapping
        -- D-44 re-seed (owner Q-01 (A), Q-04, build 18): labor keys only, and only
        -- where the stored classification differs from the labor mapping
        when matched and src.is_labor
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.metric_unit is distinct from src.metric_unit
                          or tgt.aggregation_type is distinct from src.aggregation_type
                          or tgt.value_sign is distinct from src.value_sign
                          or tgt.seed_source is distinct from src.seed_source) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched and src.reseed_block
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.p_l_section is distinct from src.p_l_section
                          or tgt.normal_balance is distinct from src.normal_balance
                          or tgt.value_sign is distinct from src.value_sign) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'PEREGRINE_RESORTS') then
        -- ====================================================================
        -- LANE PEREGRINE_RESORTS (build 01; rebuilt builds 04, 05, 13, 18, D-44)
        -- Build 13 (owner Q-01, Q-05; D-46 account blocks, char 5-8 of the
        -- account): 1x Assets; 2x Assets (due-from); 30-38 and 3900-3955
        -- Liabilities; 3956-3999 Equity; 4x Revenue; 5x COGS; 6x Payroll; 7x
        -- Operating Expenses; 8704 / 8705 / 8712 / 8720 Below the Line /
        -- Depreciation & Amortization; 86xx Expense / Operating Expenses; other 8x
        -- Below the Line / Other Income / (Expense); 9x Allocations & Reserves.
        -- D-44 re-seed: an existing AMOUNT key in a changed block (2x, 3x, the
        -- D&A accounts, 86xx) whose stored classification differs from
        -- this mapping is updated in H1-H5, section, balance, sign, unit,
        -- aggregation and seed source only. Keys never move.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows, key parts sentinel-coalesced
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_PEREGRINE_RESORTS_DAILY_EXTENDED
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_PEREGRINE_RESORTS_MONTHLY_EXTENDED
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , false as is_labor
                from DEV_G2M_AI.STAGING.STG_PEREGRINE_RESORTS_LEDGER_BATCHES
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , true as is_labor
                from DEV_G2M_AI.STAGING.STG_PEREGRINE_RESORTS_DAILY_LABOR
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_labor)                                    as is_labor
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')                                        as c_acct
                    , nullif(trim(ext.stat_account), '')                                          as c_stat
                    , regexp_like(nullif(trim(ext.account_number), ''), '[0-9]{3}-[0-9]{4}-[0-9]{3}') as acct_ok
                    , regexp_like(nullif(trim(ext.stat_account), ''), '[0-9]{3}-[0-9]{4}-[0-9]{3}')   as stat_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 5, 1))           as digit
                    , substr(nullif(trim(ext.account_number), ''), 5, 4)                          as main4
                    , substr(nullif(trim(ext.account_number), ''), 5, 2)                          as blk2
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when c_acct is null                   then 'Unclassified'
                          when not acct_ok                      then 'Unclassified'
                          when digit in (1, 2, 3)               then 'Balance Sheet'
                          when digit = 8 and blk2 = '86'          then 'Expense'
                          when digit = 4                        then 'Revenue'
                          when digit in (5, 6, 7)               then 'Expense'
                          when digit = 8                        then 'Below the Line'
                          when digit = 9                        then 'Allocations & Reserves'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC' and stat_ok then 'STAT_' || substr(c_stat, 5, 2)
                          when k_rtype = 'STATISTIC'             then 'UNCLASSIFIED'
                          when c_acct is null or not acct_ok     then 'UNCLASSIFIED'
                          when digit = 1                         then 'Assets'
                          when digit = 2                         then 'Assets'
                          when digit = 3 and main4 between '3956' and '3999' then 'Equity'
                          when digit = 3                         then 'Liabilities'
                          when digit = 4                         then 'Revenue'
                          when digit = 5                         then 'Cost of Goods Sold'
                          when digit = 6                         then 'Payroll'
                          when digit = 7                         then 'Operating Expenses'
                          when main4 in ('8704', '8705', '8712', '8720') then 'Depreciation & Amortization'
                          when digit = 8 and blk2 = '86'         then 'Operating Expenses'
                          when digit = 8                         then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC' and stat_ok then 'RECORD_TYPE STATISTIC; H2 = STAT_ + chars 5-6 of STAT_ACCOUNT'
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC; STAT_ACCOUNT malformed, no family (Q-12)'
                          when c_acct is null                    then 'no ACCOUNT_NUMBER: nothing to derive'
                          when not acct_ok                       then 'ACCOUNT_NUMBER malformed: not repaired (Q-12)'
                          when digit = 2                         then 'block 2x due-from: Assets (owner Q-01, build 13; D-46)'
                          when digit = 3 and main4 between '3956' and '3999' then 'block 3956-3999: Equity (owner Q-01, build 13; D-46)'
                          when digit = 3                         then 'block 30-38 / 3900-3955: Liabilities (owner Q-01, build 13; D-46)'
                          when main4 in ('8704', '8705', '8712', '8720') then 'D&A account ' || main4 || ': Depreciation & Amortization (owner Q-01, build 13; D-46)'
                          when digit = 8 and blk2 = '86'         then 'block 86: Operating Expenses (owner Q-05, build 13; D-46)'
                          when digit between 1 and 9             then 'section digit ' || digit || ' (char 5 of ACCOUNT_NUMBER)'
                          else 'section digit ' || coalesce(to_char(digit), 'none') || ': not in digit table'
                      end as seed_source
                from prop
            )
            -- ----------------------------------------------------------------
            -- labor keys (build 18, owner Q-01 (A), Q-04): DAILY_LABOR rows only;
            -- no labor key is shared with a non-labor row (M1)
            -- ----------------------------------------------------------------
            , cls2 as (
                select * replace (
                      iff(is_labor, 'Statistic', h1)     as h1
                    , iff(is_labor, 'DAILY_LABOR', h2)   as h2
                    , iff(is_labor, 'DAILY_LABOR (build 18, owner Q-01 (A) / Q-04): labor never enters the P&L; H1 Statistic, wages kept as AMOUNT, METRIC_UNIT CURRENCY, hours as STAT_VALUE with STAT_UNIT_FAMILY HOURS (D-29; B09-D4 pattern)', seed_source) as seed_source
                )
                from cls
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                      when 'Depreciation & Amortization' then -1
                  end::number(2,0) as value_sign
                , iff(is_labor, 'CURRENCY', null)::varchar as metric_unit
                , case when h1 = 'Statistic' then iff(is_labor, 'FLOW', 'UNRATIFIED') end as aggregation_type
                , is_labor
                , seed_source
                , (k_rtype = 'AMOUNT' and acct_ok
                   and (digit in (2, 3) or main4 in ('8704', '8705', '8712', '8720') or (digit = 8 and blk2 = '86'))) as reseed_block
            from cls2
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        -- D-44 re-seed (owner Q-01, Q-05, build 13): changed blocks only, and only
        -- where the stored classification differs from the approved mapping
        -- D-44 re-seed (owner Q-01 (A), Q-04, build 18): labor keys only, and only
        -- where the stored classification differs from the labor mapping
        when matched and src.is_labor
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.metric_unit is distinct from src.metric_unit
                          or tgt.aggregation_type is distinct from src.aggregation_type
                          or tgt.value_sign is distinct from src.value_sign
                          or tgt.seed_source is distinct from src.seed_source) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched and src.reseed_block
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.p_l_section is distinct from src.p_l_section
                          or tgt.normal_balance is distinct from src.normal_balance
                          or tgt.value_sign is distinct from src.value_sign) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'HERITAGE_GOLF') then
        -- ====================================================================
        -- LANE HERITAGE_GOLF (build 02)
        -- Facts: TR12_DATA, FORECAST_ANAPLAN, ROUNDS_DETAIL, BUDGET_BY_CLUB (build 15).
        -- STATISTIC: H1 Statistic first. H2 'ROUNDS_COUNT' (ROUNDS_DETAIL,
        --   the source's column name) or 'STAT_9' (TR12 dept 999, the source's
        --   own section code; no family stated) (D-38, owner Q-01, Q-07).
        -- TR12 money: section digit = first digit of segment 3 of a
        --   well-formed 9999-999-99999 ACCOUNT_CODE (char 10).
        -- Anaplan: the LINE_ITEM name as the stated section, the map approved
        --   by the owner at stop 3 (Q-04). An unmapped item is Unclassified.
        -- Build 10 (D-46, owner Q-03, Q-04, Q-09, stop 2 correction): TR12 money
        --   H1/H2 from STG_HERITAGE_GOLF_CHART_OF_ACCOUNTS.ACCOUNT_TYPE on department +
        --   natural account (segments 2, 3). Where the department is not listed,
        --   the account's type if it has one type at every listed department;
        --   mixed-type accounts (49950, 51990, 52100) and accounts with no COA
        --   row keep the digit rule. Revenue -> Revenue (51050, 51060 -> COGS);
        --   Cost of Sales -> COGS; Labor -> Payroll; Operating Expense -> Opex;
        --   Other Income -> Below the Line / OI/E; Below EBITDA -> Below the Line,
        --   H2 D&A (82000, 82100, 82200), Income Taxes (84000), else OI/E.
        -- Build 15 (owner, stop 1): BUDGET_BY_CLUB added as a fact; its
        --   ACCOUNT_CODE is TR12's, so it takes the same COA / digit rules. A key
        --   both tables carry is extracted once (MIN(source_table) = BUDGET_BY_CLUB,
        --   same rules, same result).
        -- Build 19 (owner Q-03, D-44): MEMBERSHIP_MONTHLY added as a fact. Its
        --   coded rows carry the budget's 999-94xxx / 95xxx ACCOUNT_CODE (same key,
        --   MIN(source_table) = BUDGET_BY_CLUB, same result); its 'Ending Member
        --   Count' rows (no account, key MEMBER_LINE_KEY | CLUB_SEGMENT) are
        --   Statistic with H2 = the source's LINE_DESCRIPTION (D-38).
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_TR12_DATA
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_FORECAST_ANAPLAN
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_ROUNDS_DETAIL
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_BUDGET_BY_CLUB
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_MEMBERSHIP_MONTHLY
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(source_table)                                       as src_tbl
                    , min(stat_unit_family)                                   as unit_family
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- Anaplan line item map (owner Q-04, stop 3)
            -- ----------------------------------------------------------------
            , amap as (
                select column1 as line_item, column2 as h1, column3 as h2
                from values
                      ('Ala Carte Revenue', 'Revenue', 'Revenue')
                    , ('Banquet F&B Revenue', 'Revenue', 'Revenue')
                    , ('Lodging/Pool Revenue', 'Revenue', 'Revenue')
                    , ('Other Golf Revenue', 'Revenue', 'Revenue')
                    , ('Tennis/Fitness/Spa Revenue', 'Revenue', 'Revenue')
                    , ('Merchandise Sales', 'Revenue', 'Revenue')
                    , ('Cart Fees', 'Revenue', 'Revenue')
                    , ('Green Fees', 'Revenue', 'Revenue')
                    , ('Initiation Fees', 'Revenue', 'Revenue')
                    , ('Membership Dues', 'Revenue', 'Revenue')
                    , ('Timeshare Dues', 'Revenue', 'Revenue')
                    , ('Other F&B Income', 'Revenue', 'Revenue')
                    , ('Food & Beverage Cost of Sales', 'Expense', 'Cost of Goods Sold')
                    , ('Merchandise Cost of Sales', 'Expense', 'Cost of Goods Sold')
                    , ('Administrative Labor', 'Expense', 'Payroll')
                    , ('Course Maintenance Labor', 'Expense', 'Payroll')
                    , ('Food & Beverage Labor', 'Expense', 'Payroll')
                    , ('Golf Operations Labor', 'Expense', 'Payroll')
                    , ('Lodging/Pool Labor', 'Expense', 'Payroll')
                    , ('Membership & Marketing Labor', 'Expense', 'Payroll')
                    , ('Tennis/Fitness/Spa Labor', 'Expense', 'Payroll')
                    , ('Administrative Expense', 'Expense', 'Operating Expenses')
                    , ('Course Maintenance Expense', 'Expense', 'Operating Expenses')
                    , ('Fixed G&A Expense', 'Expense', 'Operating Expenses')
                    , ('Food & Beverage Expense', 'Expense', 'Operating Expenses')
                    , ('Golf Operations Expense', 'Expense', 'Operating Expenses')
                    , ('Lodging/Pool Expense', 'Expense', 'Operating Expenses')
                    , ('Membership & Marketing Expense', 'Expense', 'Operating Expenses')
                    , ('Tennis/Fitness/Spa Expense', 'Expense', 'Operating Expenses')
                    , ('Other Income', 'Below the Line', 'Other Income / (Expense)')
            )
            -- ----------------------------------------------------------------
            -- chart of accounts: type per department + natural account, and the
            -- type per natural account where it is single across departments
            -- ----------------------------------------------------------------
            , coa as (
                select department_code as c_dept, natural_account as c_nat, min(account_type) as c_type
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_CHART_OF_ACCOUNTS
                where 1=1
                group by 1, 2
            )
            , coa_nat as (
                select natural_account as c_nat, min(account_type) as c_type
                from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_CHART_OF_ACCOUNTS
                where 1=1
                group by 1
                having count(distinct account_type) = 1
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')                                          as c_acct
                    , regexp_like(nullif(trim(ext.account_number), ''), '[0-9]{4}-[0-9]{3}-[0-9]{5}') as acct_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 10, 1))           as digit
                    , amap.h1                                                                       as a_h1
                    , amap.h2                                                                       as a_h2
                    , split_part(nullif(trim(ext.account_number), ''), '-', 3)                      as nat
                    , coalesce(coa.c_type, coa_nat.c_type)                                          as t_type
                    , iff(coa.c_type is not null, 'department + natural account', 'natural account, single type') as t_how
                from ext
                left join amap
                    on  ext.src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
                    and amap.line_item = ext.k_acct
                left join coa
                    on  ext.src_tbl in ('CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY', 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY')
                    and coa.c_dept = split_part(nullif(trim(ext.account_number), ''), '-', 2)
                    and coa.c_nat  = split_part(nullif(trim(ext.account_number), ''), '-', 3)
                left join coa_nat
                    on  ext.src_tbl in ('CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY', 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY')
                    and coa_nat.c_nat = split_part(nullif(trim(ext.account_number), ''), '-', 3)
            )
            , prop2 as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC' or not acct_ok or t_type is null then null
                          when t_type = 'Revenue' and nat in ('51050', '51060')        then 'Expense|Cost of Goods Sold'
                          when t_type = 'Revenue'                                       then 'Revenue|Revenue'
                          when t_type = 'Cost of Sales'                                 then 'Expense|Cost of Goods Sold'
                          when t_type = 'Labor'                                         then 'Expense|Payroll'
                          when t_type = 'Operating Expense'                             then 'Expense|Operating Expenses'
                          when t_type = 'Other Income'                                  then 'Below the Line|Other Income / (Expense)'
                          when t_type = 'Below EBITDA' and nat in ('82000', '82100', '82200')
                                                                                        then 'Below the Line|Depreciation & Amortization'
                          when t_type = 'Below EBITDA' and nat = '84000'               then 'Below the Line|Income Taxes'
                          when t_type = 'Below EBITDA'                                  then 'Below the Line|Other Income / (Expense)'
                      end as t_map
                from prop
            )
            , cls as (
                select
                      prop2.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when t_map is not null                then split_part(t_map, '|', 1)
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
                              then coalesce(a_h1, 'Unclassified')
                          when c_acct is null                   then 'Unclassified'
                          when not acct_ok                      then 'Unclassified'
                          when digit = 4                        then 'Revenue'
                          when digit in (5, 6, 7)               then 'Expense'
                          when digit = 8                        then 'Below the Line'
                          when digit = 9                        then 'Allocations & Reserves'
                          when digit in (1, 2, 3)               then 'Balance Sheet'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'
                               and src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY' then 'ROUNDS_COUNT'
                          when k_rtype = 'STATISTIC'
                               and src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'
                               and account_number is null        then account_desc
                          when k_rtype = 'STATISTIC'             then 'STAT_9'
                          when t_map is not null                 then split_part(t_map, '|', 2)
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
                              then coalesce(a_h2, 'UNCLASSIFIED')
                          when c_acct is null or not acct_ok     then 'UNCLASSIFIED'
                          when digit = 1                         then 'Assets'
                          when digit = 2                         then 'Liabilities'
                          when digit = 3                         then 'Equity'
                          when digit = 4                         then 'Revenue'
                          when digit = 5                         then 'Cost of Goods Sold'
                          when digit = 6                         then 'Payroll'
                          when digit = 7                         then 'Operating Expenses'
                          when digit = 8                         then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'
                               and src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'
                              then 'RECORD_TYPE STATISTIC; H2 = ROUNDS_COUNT, the source column name (Q-07)'
                          when k_rtype = 'STATISTIC'
                               and src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'
                               and account_number is null
                              then 'RECORD_TYPE STATISTIC (member count, build 19 Q-03); H2 = LINE_DESCRIPTION, the source label (D-38)'
                          when k_rtype = 'STATISTIC'
                              then 'RECORD_TYPE STATISTIC (dept 999, owner Q-01); H2 = STAT_9, section code, no family stated'
                          when t_map is not null and nat in ('51050', '51060') and t_type = 'Revenue'
                              then 'COA ACCOUNT_TYPE Revenue overridden to COGS for ' || nat || ' (build 10 Q-03)'
                          when t_map is not null
                              then 'COA ACCOUNT_TYPE ' || t_type || ' by ' || t_how || ' (D-46, build 10 Q-03)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS' and a_h1 is not null
                              then 'LINE_ITEM name as stated section (owner Q-04, stop 3)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
                              then 'LINE_ITEM not in the approved map: nothing to derive'
                          when c_acct is null                    then 'no ACCOUNT_NUMBER: nothing to derive'
                          when not acct_ok                       then 'ACCOUNT_NUMBER malformed: not repaired'
                          when digit between 1 and 9             then 'section digit ' || digit || ' (char 10 of ACCOUNT_CODE)'
                          else 'section digit ' || coalesce(to_char(digit), 'none') || ': not in digit table'
                      end as seed_source
                from prop2
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Income Taxes'             then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Income Taxes'             then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'             then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'NEWBURY_BOSTON') then
        -- ====================================================================
        -- LANE NEWBURY_BOSTON (build 02)
        -- Facts: TRIAL_BALANCE, OPS_STATS_DAILY (build 30; was OPERATING_STATS_BGT / _PYACT).
        -- STATISTIC (VALUE_TYPE STAT): H1 Statistic first; H2 = the
        --   SUBACCOUNT label as stated, carried as STAT_UNIT_FAMILY (D-38).
        -- Money: section digit = first digit of the 6-digit account, segment
        --   2 of a well-formed 9999-999999-9999-999999-9999 key (char 6).
        --   Digit rule, except the 9 BU 9000 below-the-line accounts the owner
        --   named (build 08 Q-07): 870105 870110 870120 870125 870205 870210 870215
        --   880430 -> H2 Depreciation & Amortization; 890010 -> Income Taxes. H1 stays
        --   Below the Line (digit, D-46).
        -- BGT / PYACT carry no account: Unclassified (Q-19).
        -- Build 30 (D-44, owner Q-03): BGT / PYACT replaced by OPS_STATS_DAILY, keyed
        --   on LINE_ITEM. Both its keys are H1 Statistic, H2 = LINE_ITEM as stated
        --   (D-38), AGGREGATION_TYPE FLOW (daily). REVENUE keeps RECORD_TYPE AMOUNT
        --   with METRIC_UNIT currency (the dollar-KPI pattern, B09-D4), so it never
        --   reaches the income statement; ROOMS is a STATISTIC, unit null.
        -- Build 15 (owner Q-05, N-30): 870215 FF&E Reserve leaves the D&A list:
        --   H1 Allocations & Reserves, H2 UNCLASSIFIED (no section, sign null, so
        --   it carries no VALUE), with a guarded D-44 re-seed of the existing key.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_TRIAL_BALANCE
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, stat_unit_family
                from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(source_table)                                       as src_tbl
                    , min(stat_unit_family)                                   as unit_family
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')                                                              as c_acct
                    , regexp_like(nullif(trim(ext.account_number), ''), '[0-9]{4}-[0-9]{6}-[0-9]{4}-[0-9]{6}-[0-9]{4}') as acct_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 6, 1))                                as digit
                    , substr(nullif(trim(ext.account_number), ''), 6, 6)                                                as seg2
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY'  then 'Statistic'
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when c_acct is null                   then 'Unclassified'
                          when not acct_ok                      then 'Unclassified'
                          when digit = 4                        then 'Revenue'
                          when digit in (5, 6, 7)               then 'Expense'
                          when acct_ok and seg2 = '870215'      then 'Allocations & Reserves'
                          when digit = 8                        then 'Below the Line'
                          when digit = 9                        then 'Allocations & Reserves'
                          when digit in (1, 2, 3)               then 'Balance Sheet'
                          else 'Unclassified'
                      end as h1
                    , case
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY'  then k_acct
                          when k_rtype = 'STATISTIC'             then coalesce(nullif(trim(unit_family), ''), 'UNCLASSIFIED')
                          when c_acct is null or not acct_ok     then 'UNCLASSIFIED'
                          when seg2 = '870215'                   then 'UNCLASSIFIED'
                          when seg2 in ('870105', '870110', '870120', '870125', '870205', '870210', '880430')
                                                                 then 'Depreciation & Amortization'
                          when seg2 = '890010'                   then 'Income Taxes'
                          when digit = 1                         then 'Assets'
                          when digit = 2                         then 'Liabilities'
                          when digit = 3                         then 'Equity'
                          when digit = 4                         then 'Revenue'
                          when digit = 5                         then 'Cost of Goods Sold'
                          when digit = 6                         then 'Payroll'
                          when digit = 7                         then 'Operating Expenses'
                          when digit = 8                         then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY'
                              then 'OPS_STATS_DAILY LINE_ITEM ' || k_acct || ': Statistic, H2 = LINE_ITEM; REVENUE currency, AMOUNT kept (owner Q-03, B09-D4, build 30)'
                          when k_rtype = 'STATISTIC' and nullif(trim(unit_family), '') is not null
                              then 'RECORD_TYPE STATISTIC (VALUE_TYPE STAT); H2 = SUBACCOUNT label as stated'
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC; no SUBACCOUNT label'
                          when c_acct is null                    then 'no ACCOUNT_NUMBER: nothing to derive (Q-19)'
                          when not acct_ok                       then 'ACCOUNT_NUMBER malformed: not repaired'
                          when seg2 = '870215'
                              then 'FF&E Reserve funding, not depreciation: Allocations & Reserves (owner, build 15 Q-05; N-30)'
                          when seg2 in ('870105', '870110', '870120', '870125', '870205', '870210', '880430', '890010')
                              then 'section digit ' || digit || ' (H1); H2 by named account ' || seg2 || ' (owner, build 08 Q-07)'
                          when digit between 1 and 9             then 'section digit ' || digit || ' (char 6 of FULL_ACCOUNT_KEY)'
                          else 'section digit ' || coalesce(to_char(digit), 'none') || ': not in digit table'
                      end as seed_source
                from prop
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Income Taxes'             then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Income Taxes'             then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'             then -1
                  end::number(2,0) as value_sign
                , case when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' and k_acct = 'REVENUE' then 'currency' end::varchar as metric_unit
                , case when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' then 'FLOW' when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
                , (k_rtype = 'AMOUNT' and acct_ok and seg2 = '870215') as reseed_block
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        -- D-44 re-seed (owner Q-05, build 15): account 870215 only, and only
        -- where the stored classification differs from the approved mapping
        when matched and src.reseed_block
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.p_l_section is distinct from src.p_l_section
                          or tgt.normal_balance is distinct from src.normal_balance
                          or tgt.value_sign is distinct from src.value_sign) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'HERSHA') then
        -- ====================================================================
        -- LANE HERSHA (build 03)
        -- Facts: GL_ACTUAL, GL_STAT, and TB_ACTUAL (build 10 Q-05; its keys seed under
        --   the same rules, no mapping change).
        -- STATISTIC (GL_CODE Stat; GL_STAT, owner Q-02): H1 Statistic first; H2 = the
        --   account code (999999, ST10x0), the source's own code (D-38).
        -- Money: section digit = first digit of a 6-digit ACCOUNT_CODE, the section 5
        --   table throughout (owner Q-03: HERSHA_ACCOUNTS states no section, so no map;
        --   610000, 630000, 700000, 714000 listed for correction in the master).
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table
                from DEV_G2M_AI.STAGING.STG_HERSHA_GL_ACTUAL
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table
                from DEV_G2M_AI.STAGING.STG_HERSHA_GL_STAT
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table
                from DEV_G2M_AI.STAGING.STG_HERSHA_TB_ACTUAL
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')                       as c_acct
                    , regexp_like(nullif(trim(ext.account_number), ''), '[0-9]{6}') as acct_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 1, 1)) as digit
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when c_acct is null                   then 'Unclassified'
                          when not acct_ok                      then 'Unclassified'
                          when digit = 4                        then 'Revenue'
                          when digit in (5, 6, 7)               then 'Expense'
                          when digit = 8                        then 'Below the Line'
                          when digit = 9                        then 'Allocations & Reserves'
                          when digit in (1, 2, 3)               then 'Balance Sheet'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'             then k_acct
                          when c_acct is null or not acct_ok     then 'UNCLASSIFIED'
                          when digit = 1                         then 'Assets'
                          when digit = 2                         then 'Liabilities'
                          when digit = 3                         then 'Equity'
                          when digit = 4                         then 'Revenue'
                          when digit = 5                         then 'Cost of Goods Sold'
                          when digit = 6                         then 'Payroll'
                          when digit = 7                         then 'Operating Expenses'
                          when digit = 8                         then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC; H2 = account code as stated'
                          when c_acct is null                    then 'no ACCOUNT_NUMBER: nothing to derive'
                          when not acct_ok                       then 'ACCOUNT_NUMBER not 6 digits: not repaired'
                          when digit between 1 and 9             then 'section digit ' || digit || ' (char 1 of ACCOUNT_CODE; owner Q-03)'
                          else 'section digit ' || coalesce(to_char(digit), 'none') || ': not in digit table'
                      end as seed_source
                from prop
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'INVITED_CLUBS') then
        -- ====================================================================
        -- LANE INVITED_CLUBS (build 03)
        -- Fact: ESSBASE_EXTRACT. Section stated by META_ACCOUNT.ACCOUNT_TYPE, carried in
        --   staging as META_ACCOUNT_TYPE (owner Q-05). STATISTIC (DATA_TYPE
        --   non-currency): H1 Statistic first; H2 = the account member name (D-38).
        --   asset / liability / equity -> Balance Sheet; revenue -> Revenue; expense
        --   -> the A-code digit (A + 5 digits, char 2: 5 COGS, 7 Operating Expenses,
        --   8 Below the Line); 6 -> the A6 block mapping (build 08 Q-03/Q-05, table in
        --   docs/sources.md): 600-602 COGS, 603-606 Payroll, 607-633 and 638 Operating
        --   Expenses, 635 Other Income / (Expense), 636 D&A, 63004 63009 63010 63014
        --   63015 63019 63020 Income Taxes, 62824 62838 62839 62849 Other Income /
        --   (Expense), 63504 Operating Expenses, 63699 and anything else UNCLASSIFIED;
        --   OI/E, D&A and Income Taxes take H1 Below the Line, the rest H1 Expense.
        --   Block applies where it and the ACCTS parent disagree (Q-12). Expense
        --   without a digit, saved assumption
        --   (currency) and accounts not in META -> Unclassified.
        -- Build 09 rules (owner; docs/findings/M1.md, M4.md), applied after
        --   STATISTIC and in this order (r_class):
        --   IND      member name starts Ind (Ind-*, IndT*; primary META instance)
        --            -> Unclassified (Q-02, Q-07 / B09-D1)
        --   ACE      Adjusted Cash EBITDA (dynamic calc) -> Unclassified (Q-04)
        --   PLAN     site (ENTITY) starts 'Plan ' -> Unclassified, GL included (Q-05, Q-10)
        --   DUES     META expense dues roll-forward (MPLost, RMBase, XferOutBase,
        --            DMBase, PALost, XLSLost, LULost, PRMB*, PDMB*, AALost) -> H1
        --            Statistic, H2 member name (Q-06 / B09-D3)
        --   KPI      META revenue, not an A-code -> H1 Statistic, H2 member name (B09-D4)
        --   A5REV    META revenue A-code outside A4 -> Below the Line / Other Income /
        --            (Expense), Mixed, unsigned (Q-16)
        --   DUES/KPI rows keep RECORD_TYPE AMOUNT; METRIC_UNIT currency (META
        --   DATA_TYPE); AGGREGATION_TYPE STOCK for BegBase_* / EndBase_* (owner
        --   override, Q-13), else FLOW where META TIME_BALANCE is flow.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, meta_account_type
                from DEV_G2M_AI.STAGING.STG_INVITED_CLUBS_ESSBASE_EXTRACT
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(meta_account_type)                                  as m_type
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- META TIME_BALANCE, primary instance (not shared), one row per member
            -- ----------------------------------------------------------------
            , mtb as (
                select account, min(time_balance) as m_time_balance
                from DEV_G2M_AI.STAGING.STG_INVITED_CLUBS_META_ACCOUNT
                where 1=1
                  and lower(trim(data_storage)) <> 'shared'
                group by account
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , lower(trim(ext.m_type))                                                as c_type
                    , regexp_like(nullif(trim(ext.account_number), ''), 'A[0-9]{5}')         as acct_ok
                    , try_to_number(substr(nullif(trim(ext.account_number), ''), 2, 1))      as digit
                    , lower(trim(mtb.m_time_balance))                                        as c_tb
                    , case
                          when ext.k_rtype = 'STATISTIC'                                     then null
                          when startswith(ext.k_acct, 'Ind')                                 then 'IND'
                          when ext.k_acct = 'Adjusted Cash EBITDA'                           then 'ACE'
                          when startswith(ext.k_site, 'Plan ')                               then 'PLAN'
                          when lower(trim(ext.m_type)) = 'expense'
                           and regexp_like(ext.k_acct, '(MPLost|RMBase|XferOutBase|DMBase|PALost|XLSLost|LULost|PRMB|PDMB|AALost).*')
                                                                                             then 'DUES'
                          when lower(trim(ext.m_type)) = 'revenue'
                           and not regexp_like(nullif(trim(ext.account_number), ''), 'A[0-9]{5}') then 'KPI'
                          when lower(trim(ext.m_type)) = 'revenue'
                           and try_to_number(substr(trim(ext.account_number), 2, 1)) <> 4    then 'A5REV'
                      end                                                                    as r_class
                from ext
                left join mtb on mtb.account = ext.k_acct
            )
            , prop6 as (
                select
                      prop.*
                    , case
                          when not (c_type = 'expense' and acct_ok and digit = 6) then null
                          when substr(trim(account_number), 2, 5) in ('63004', '63009', '63010', '63014', '63015', '63019', '63020')
                                                                                   then 'Income Taxes'
                          when substr(trim(account_number), 2, 5) in ('62824', '62838', '62839', '62849')
                                                                                   then 'Other Income / (Expense)'
                          when substr(trim(account_number), 2, 5) = '63504'       then 'Operating Expenses'
                          when substr(trim(account_number), 2, 5) = '63699'       then 'UNCLASSIFIED'
                          when substr(trim(account_number), 2, 3) in ('600', '601', '602')        then 'Cost of Goods Sold'
                          when substr(trim(account_number), 2, 3) in ('603', '604', '605', '606') then 'Payroll'
                          when substr(trim(account_number), 2, 3) between '607' and '633'
                            or substr(trim(account_number), 2, 3) = '638'         then 'Operating Expenses'
                          when substr(trim(account_number), 2, 3) = '635'         then 'Other Income / (Expense)'
                          when substr(trim(account_number), 2, 3) = '636'         then 'Depreciation & Amortization'
                          else 'UNCLASSIFIED'
                      end as h2_6
                from prop
            )
            , cls as (
                select
                      prop6.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when r_class in ('IND', 'ACE', 'PLAN') then 'Unclassified'
                          when r_class in ('DUES', 'KPI')       then 'Statistic'
                          when r_class = 'A5REV'                then 'Below the Line'
                          when c_type = 'asset'                 then 'Balance Sheet'
                          when c_type = 'liability'             then 'Balance Sheet'
                          when c_type = 'equity'                then 'Balance Sheet'
                          when c_type = 'revenue'               then 'Revenue'
                          when h2_6 in ('Other Income / (Expense)', 'Depreciation & Amortization', 'Income Taxes')
                                                                                     then 'Below the Line'
                          when c_type = 'expense' and acct_ok and digit in (5, 6, 7) then 'Expense'
                          when c_type = 'expense' and acct_ok and digit = 8          then 'Below the Line'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'             then k_acct
                          when r_class in ('IND', 'ACE', 'PLAN')  then 'UNCLASSIFIED'
                          when r_class in ('DUES', 'KPI')        then k_acct
                          when r_class = 'A5REV'                 then 'Other Income / (Expense)'
                          when c_type = 'asset'                  then 'Assets'
                          when c_type = 'liability'              then 'Liabilities'
                          when c_type = 'equity'                 then 'Equity'
                          when c_type = 'revenue'                then 'Revenue'
                          when c_type = 'expense' and acct_ok and digit = 5 then 'Cost of Goods Sold'
                          when c_type = 'expense' and acct_ok and digit = 6 then h2_6
                          when c_type = 'expense' and acct_ok and digit = 7 then 'Operating Expenses'
                          when c_type = 'expense' and acct_ok and digit = 8 then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC (META DATA_TYPE non-currency); H2 = account member name'
                          when r_class = 'IND'                   then 'member name starts Ind (Indicated/planning or Ind-Total rollup): Unclassified (build 09 Q-02, Q-07)'
                          when r_class = 'ACE'                   then 'Adjusted Cash EBITDA, dynamic calc rollup: Unclassified (build 09 Q-04)'
                          when r_class = 'PLAN'                  then 'Plan entity ' || k_site || ': planning input, Unclassified (build 09 Q-05, Q-10)'
                          when r_class = 'DUES'                  then 'dues roll-forward, META expense currency: H1 Statistic, RECORD_TYPE AMOUNT kept (build 09 Q-06)'
                          when r_class = 'KPI' and regexp_like(k_acct, '(BegBase|EndBase)_.*')
                              then 'META revenue, not A4 GL: H1 Statistic (B09-D4); AGGREGATION_TYPE STOCK, owner override of META TIME_BALANCE (Q-13)'
                          when r_class = 'KPI'                   then 'META revenue, not A4 GL: H1 Statistic, RECORD_TYPE AMOUNT kept (B09-D4)'
                          when r_class = 'A5REV'                 then 'META revenue A-code outside A4: Other Income / (Expense) (build 09 Q-16)'
                          when c_type is null                    then 'account not in META_ACCOUNT: nothing to derive (owner Q-05)'
                          when c_type in ('asset', 'liability', 'equity', 'revenue')
                              then 'META_ACCOUNT.ACCOUNT_TYPE ' || c_type || ' (stated; owner Q-05)'
                          when c_type = 'expense' and acct_ok and digit = 6
                              then 'META ACCOUNT_TYPE expense; A6 block ' || substr(trim(account_number), 2, 3) || ' mapping (owner, build 08 Q-03/Q-05)'
                          when c_type = 'expense' and acct_ok and digit between 5 and 8
                              then 'META ACCOUNT_TYPE expense; section digit ' || digit || ' (char 2 of A-code; owner Q-05)'
                          when c_type = 'expense'                then 'META ACCOUNT_TYPE expense, no usable A-code digit: Unclassified (owner Q-05)'
                          else 'META ACCOUNT_TYPE ' || c_type || ': no standard section (owner Q-05)'
                      end as seed_source
                from prop6
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Income Taxes'             then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Income Taxes'             then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'             then -1
                  end::number(2,0) as value_sign
                , case when r_class in ('DUES', 'KPI') then 'currency' end::varchar as metric_unit
                , case
                      when r_class in ('DUES', 'KPI') and regexp_like(k_acct, '(BegBase|EndBase)_.*') then 'STOCK'
                      when r_class in ('DUES', 'KPI') and c_tb = 'flow'          then 'FLOW'
                      when h1 = 'Statistic'                                      then 'UNRATIFIED'
                  end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'BEAUMIER') then
        -- ====================================================================
        -- LANE BEAUMIER (build 03)
        -- Facts: BP, BUDGET. No account: ACCOUNT_KEY = LINE_ITEM. Section stated in
        --   words (owner Q-06): PL_SECTION Total Operating Revenue -> Revenue; COGS ->
        --   Cost of Goods Sold; * Payroll Expenses -> Payroll; Other Expenses -> Below
        --   the Line where any row of the key has PL_LINE Non-Operating Income &
        --   Expenses or EBITDA_GROUP NOI, else Operating Expenses.
        -- Build 23 (D-44 rebuild): USALI 2027 budget and OPS_STATS 2027 added to
        --   the extract. USALI states no PL_SECTION, so a key new from it alone
        --   seeds Unclassified, unless its key has no stated PL_SECTION, when the
        --   section is read from STG_BEAUMIER_HIERARCHY.PL_GROUP on LINE_ITEM and
        --   Below the Line from LEVEL_2 Non-Operating Income and Expenses (owner
        --   Q-24; a key with any stated PL_SECTION keeps it). OPS_STATS keys are STATISTIC: H2 = the measure,
        --   BUDGET_KEYS STOCK, the other three FLOW (owner Q-14), unit null (D-38).
        -- Build 30 (D-44 rebuild, owner Q-02): DEPARTMENT is in the key (the hierarchy
        --   label, staged). A key that gains a department carries the classification
        --   of its predecessor, the same site / account key / record type under
        --   ~BLANK~, column for column (owner stop 3); the derivation applies only
        --   where no predecessor exists. DERIVED_H1 / DERIVED_H2 / CARRIED expose
        --   the comparison; the merge reads neither.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, pl_section, pl_line, ebitda_group, null::varchar as h_section, null::integer as h_btl
                from DEV_G2M_AI.STAGING.STG_BEAUMIER_BP
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, pl_section, pl_line, ebitda_group, null::varchar as h_section, null::integer as h_btl
                from DEV_G2M_AI.STAGING.STG_BEAUMIER_BUDGET
                union all
                -- build 23: the 2027 USALI budget states no PL_SECTION; its section is
                -- read from the lane's hierarchy dictionary on LINE_ITEM (owner Q-24)
                select u.source_lane, u.source_site_code, u.department, u.account_key, u.record_type
                     , u.asset_name, u.department_name, u.account_number, u.stat_account, u.account_desc
                     , u.source_table, null::varchar as pl_section, null::varchar as pl_line, null::varchar as ebitda_group
                     , case h.pl_group
                           when 'Revenue'  then 'Total Operating Revenue'
                           when 'COGS'     then 'COGS'
                           when 'Payroll'  then '* Payroll Expenses'
                           when 'Expenses' then 'Other Expenses'
                       end::varchar as h_section
                     , iff(h.level_2 = 'Non-Operating Income and Expenses', 1, 0)::integer as h_btl
                from DEV_G2M_AI.STAGING.STG_BEAUMIER_BUDGET_USALI u
                left join DEV_G2M_AI.STAGING.STG_BEAUMIER_HIERARCHY h
                    on  h.line_item = u.line_item
                union all
                -- build 23: the 2027 operating statistics (owner Q-14)
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, null::varchar as pl_section, null::varchar as pl_line, null::varchar as ebitda_group, null::varchar as h_section, null::integer as h_btl
                from DEV_G2M_AI.STAGING.STG_BEAUMIER_OPS_STATS
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , iff(count(pl_section) > 0, min(pl_section), min(h_section))                   as m_section
                    , iff(count(pl_section) > 0, count(distinct pl_section), count(distinct h_section)) as n_section
                    , iff(count(pl_section) > 0
                        , max(iff(pl_line = 'Non-Operating Income & Expenses' or ebitda_group = 'NOI', 1, 0))
                        , max(coalesce(h_btl, 0)))                                as m_btl
                    , iff(count(pl_section) > 0, 'PL_SECTION', 'HIERARCHY')   as m_section_source
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , iff(ext.n_section = 1, ext.m_section, null)               as c_section
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when c_section = 'Total Operating Revenue' then 'Revenue'
                          when c_section = 'COGS'               then 'Expense'
                          when c_section = '* Payroll Expenses' then 'Expense'
                          when c_section = 'Other Expenses' and m_btl = 1 then 'Below the Line'
                          when c_section = 'Other Expenses'     then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'             then k_acct
                          when c_section = 'Total Operating Revenue' then 'Revenue'
                          when c_section = 'COGS'                then 'Cost of Goods Sold'
                          when c_section = '* Payroll Expenses'  then 'Payroll'
                          when c_section = 'Other Expenses' and m_btl = 1 then 'Other Income / (Expense)'
                          when c_section = 'Other Expenses'      then 'Operating Expenses'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC'
                          when c_section is null                 then 'PL_SECTION absent or not single-valued: nothing to derive'
                          when c_section = 'Other Expenses' and m_btl = 1
                              then 'PL_SECTION Other Expenses with Non-Operating PL_LINE or NOI group: Below the Line (owner Q-06)'
                          when m_section_source = 'HIERARCHY'
                              then 'STG_BEAUMIER_HIERARCHY.PL_GROUP on LINE_ITEM -> ' || c_section || ' (owner Q-24)'
                          else 'PL_SECTION ' || c_section || ' (stated; owner Q-06)'
                      end as seed_source
                from prop
            )
            , der as (
                select
                      k_lane, k_site, k_dept, k_acct, k_rtype
                    , asset_name, department_name, account_number, stat_account, account_desc
                    , h1, h2
                    , 'UNCLASSIFIED' as h3
                    , 'UNCLASSIFIED' as h4
                    , 'UNCLASSIFIED' as h5
                    , case h2
                          when 'Revenue'                  then 'Gross Profit'
                          when 'Cost of Goods Sold'       then 'Gross Profit'
                          when 'Payroll'                  then 'Operating'
                          when 'Operating Expenses'       then 'Operating'
                          when 'Other Income / (Expense)' then 'Non-Operating'
                      end as p_l_section
                    , case h2
                          when 'Revenue'                  then 'Credit'
                          when 'Cost of Goods Sold'       then 'Debit'
                          when 'Payroll'                  then 'Debit'
                          when 'Operating Expenses'       then 'Debit'
                          when 'Other Income / (Expense)' then 'Mixed'
                      end as normal_balance
                    , case h2
                          when 'Revenue'                  then 1
                          when 'Cost of Goods Sold'       then -1
                          when 'Payroll'                  then -1
                          when 'Operating Expenses'       then -1
                      end::number(2,0) as value_sign
                    , null::varchar as metric_unit
                    , case when h1 = 'Statistic' then case when k_acct = 'BUDGET_KEYS' then 'STOCK' when k_acct in ('BUDGET_ROOMS_SOLD', 'BUDGET_ROOMS_AVAILABLE', 'BUDGET_OPENING_DAYS') then 'FLOW' else 'UNRATIFIED' end end as aggregation_type
                    , seed_source
                from cls
            )
            -- ----------------------------------------------------------------
            -- build 30 re-key: the ~BLANK~ department predecessor of each key
            -- ----------------------------------------------------------------
            , pred as (
                select source_site_code, account_key, record_type
                     , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
                     , metric_unit, aggregation_type, seed_source
                from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
                where 1=1
                  and source_lane = 'BEAUMIER'
                  and department = '~BLANK~'
            )
            select
                  der.k_lane, der.k_site, der.k_dept, der.k_acct, der.k_rtype
                , der.asset_name, der.department_name, der.account_number, der.stat_account, der.account_desc
                , iff(p.account_key is not null, p.h1, der.h1) as h1
                , iff(p.account_key is not null, p.h2, der.h2) as h2
                , iff(p.account_key is not null, p.h3, der.h3) as h3
                , iff(p.account_key is not null, p.h4, der.h4) as h4
                , iff(p.account_key is not null, p.h5, der.h5) as h5
                , iff(p.account_key is not null, p.p_l_section, der.p_l_section) as p_l_section
                , iff(p.account_key is not null, p.normal_balance, der.normal_balance) as normal_balance
                , iff(p.account_key is not null, p.value_sign, der.value_sign) as value_sign
                , iff(p.account_key is not null, p.metric_unit, der.metric_unit) as metric_unit
                , iff(p.account_key is not null, p.aggregation_type, der.aggregation_type) as aggregation_type
                , iff(p.account_key is not null
                    , left(p.seed_source || ' | build 30 re-key: carried from the ~BLANK~ department predecessor (D-44)', 500)
                    , der.seed_source) as seed_source
                , der.h1 as derived_h1
                , der.h2 as derived_h2
                , (p.account_key is not null) as carried
            from der
            left join pred p
                on  p.source_site_code = der.k_site
                and p.account_key      = der.k_acct
                and p.record_type      = der.k_rtype
                and der.k_dept        <> '~BLANK~'
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'DAVIDSON') then
        -- ====================================================================
        -- LANE DAVIDSON (build 06; rebuilt build 19, D-44)
        -- Facts: HOTEL_MONTHLY_REPORT (MR), FULL_YEAR_PL (PL), HOTEL_BUDGET (build 19,
        --   owner Q-11: same account layout as MR, so its keys take the MR rules;
        --   for rule selection a budget row reads as MR).
        -- STATISTIC: H1 Statistic first. H2 is the source's own code: the MR
        --   natural account (9000-9990, owner Q-07), else the MR LINE_CLASS
        --   (ADR, Rooms) or the PL line text (D-38). 9990 is a stat-ledger
        --   offset and adds to no total (SEED_SOURCE says so).
        -- MR money: by natural account (segment 2 of a 6-segment ACCOUNT, staged
        --   as NATURAL_ACCOUNT), owner Q-09 (from data; source owner to
        --   confirm): 4xxx Revenue; 5000-5006 Payroll; 5100, 5110 Cost of Goods
        --   Sold; 5200-5204, 5900 Operating Expenses; 5990 Allocations &
        --   Reserves; 6xxx Payroll, 7xxx Operating Expenses, 8xxx Other Income
        --   / (Expense) (the section digit). Any other natural, and the
        --   one-segment x... strings, Unclassified.
        -- PL: no code. Worded sections only (owner Q-09): Operating Revenues and
        --   MISCELLANEOUS INCOME Revenue; Departmental Expenses and
        --   Undistributed Operating Expenses Operating Expenses; the two
        --   Non-Operating sections Other Income / (Expense). Department
        --   sections Unclassified.
        -- H2 values are from the standard hierarchy only; none is invented.
        -- Build 24 (D-44 rebuild, owner Q-01, Q-02, Q-08):
        --   one-segment ACCOUNT strings take their natural account from segment 2
        --   of their REF_ACCOUNTS alias (staged ALIAS_NATURAL_ACCOUNT), unless the
        --   alias is a 9xxx statistic ledger (left Unclassified; RECORD_TYPE is a
        --   key part and is not changed). 5990 Allocations -> Expense / Operating
        --   Expenses (inside GOP). 6000 Income - Non Operating, 7000 Management Fee,
        --   7100-7400 Non-Operating Rent / Insurance / Taxes / Other and 7600
        --   Interest, Depreciation and Amortization -> Below the Line / Other
        --   Income / (Expense). Other 6xxx / 7xxx unchanged.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, natural_account, alias_natural_account
                from DEV_G2M_AI.STAGING.STG_DAVIDSON_HOTEL_MONTHLY_REPORT
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , source_table, null::varchar as natural_account, null::varchar as alias_natural_account
                from DEV_G2M_AI.STAGING.STG_DAVIDSON_FULL_YEAR_PL
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY'::varchar as source_table
                     , natural_account, alias_natural_account
                from DEV_G2M_AI.STAGING.STG_DAVIDSON_HOTEL_BUDGET
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(source_table)                                       as src_tbl
                    , min(natural_account)                                    as nat_stated
                    , min(alias_natural_account)                              as nat_alias
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , prop as (
                select
                      ext.*
                    , coalesce(ext.nat_stated, iff(left(ext.nat_alias, 1) = '9', null, ext.nat_alias)) as nat
                    , try_to_number(coalesce(ext.nat_stated, iff(left(ext.nat_alias, 1) = '9', null, ext.nat_alias))) as n
                    , iff(ext.nat_stated is null and ext.nat_alias is not null and left(ext.nat_alias, 1) <> '9', 'ALIAS', 'STATED') as nat_source
                from ext
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'                 then 'Statistic'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' then
                              case
                                  when n between 4000 and 4999       then 'Revenue'
                                  when n between 5000 and 5006       then 'Expense'
                                  when n in (5100, 5110)             then 'Expense'
                                  when n between 5200 and 5204       then 'Expense'
                                  when n = 5900                      then 'Expense'
                                  when n = 5990                      then 'Expense'
                                  when n = 6000                      then 'Below the Line'
                                  when n in (7000, 7100, 7200, 7300, 7400, 7600) then 'Below the Line'
                                  when n between 6000 and 7999       then 'Expense'
                                  when n between 8000 and 8999       then 'Below the Line'
                                  else 'Unclassified'
                              end
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_SUMMARY' then
                              case
                                  when k_dept in ('Operating Revenues', 'MISCELLANEOUS INCOME')                            then 'Revenue'
                                  when k_dept in ('Departmental Expenses', 'Undistributed Operating Expenses')              then 'Expense'
                                  when k_dept in ('Non-Operating Income and Expenses', 'NON-OPERATING INCOME & EXPENSE')   then 'Below the Line'
                                  else 'Unclassified'
                              end
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'                 then coalesce(nat, k_acct)
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' then
                              case
                                  when n between 4000 and 4999       then 'Revenue'
                                  when n between 5000 and 5006       then 'Payroll'
                                  when n in (5100, 5110)             then 'Cost of Goods Sold'
                                  when n between 5200 and 5204       then 'Operating Expenses'
                                  when n = 5900                      then 'Operating Expenses'
                                  when n = 5990                      then 'Operating Expenses'
                                  when n = 6000                      then 'Other Income / (Expense)'
                                  when n in (7000, 7100, 7200, 7300, 7400, 7600) then 'Other Income / (Expense)'
                                  when n between 6000 and 6999       then 'Payroll'
                                  when n between 7000 and 7999       then 'Operating Expenses'
                                  when n between 8000 and 8999       then 'Other Income / (Expense)'
                                  else 'UNCLASSIFIED'
                              end
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_SUMMARY' then
                              case
                                  when k_dept in ('Operating Revenues', 'MISCELLANEOUS INCOME')                            then 'Revenue'
                                  when k_dept in ('Departmental Expenses', 'Undistributed Operating Expenses')              then 'Operating Expenses'
                                  when k_dept in ('Non-Operating Income and Expenses', 'NON-OPERATING INCOME & EXPENSE')   then 'Other Income / (Expense)'
                                  else 'UNCLASSIFIED'
                              end
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC' and nat = '9990'
                              then 'RECORD_TYPE STATISTIC; natural 9990 (LAOFF/STOFF) stat-ledger offset, adds to no total; H2 = the natural account (owner Q-07)'
                          when k_rtype = 'STATISTIC' and nat is not null
                              then 'RECORD_TYPE STATISTIC; H2 = the natural account, the source code (owner Q-07)'
                          when k_rtype = 'STATISTIC'
                              then 'RECORD_TYPE STATISTIC; H2 = the source line identifier (LINE_CLASS or PL line text; Q-06)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and n is null and left(nat_alias, 1) = '9'
                              then 'one-segment ACCOUNT; its REF_ACCOUNTS alias is a 9xxx statistic ledger on an AMOUNT key: not in landed data as money, nothing derived (build 24 Q-02)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and n is null
                              then 'no natural account (one-segment or blank ACCOUNT, no usable REF_ACCOUNTS alias): not in landed data, nothing derived (build 24 Q-02)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and n = 5990
                              then iff(nat_source = 'ALIAS', 'REF_ACCOUNTS alias ', '') || 'natural account 5990 Allocations: inside GOP as Operating Expenses (build 24 Q-08)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and (n = 6000 or n in (7000, 7100, 7200, 7300, 7400, 7600))
                              then iff(nat_source = 'ALIAS', 'REF_ACCOUNTS alias ', '') || 'natural account ' || nat || ': non-operating / below-GOP ledger, Other Income / (Expense) (build 24 Q-08; no management-fee Level 1 between GOP and EBITDA in the hierarchy or a peer lane)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and nat_source = 'ALIAS'
                              then 'REF_ACCOUNTS alias natural account ' || nat || ' of a one-segment ACCOUNT (build 24 Q-01; lane map)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and (n between 4000 and 5006 or n in (5100, 5110) or n between 5200 and 5204 or n = 5900)
                              then 'natural account ' || nat || ' (owner Q-09 map, from data; source owner to confirm)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY' and n between 6000 and 8999
                              then 'section digit ' || left(nat, 1) || ' of natural account ' || nat || ' (owner Q-09: as proposed)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY'
                              then 'natural account ' || nat || ': not in the owner map, nothing derived'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_SUMMARY' and h1 <> 'Unclassified'
                              then 'PL SECTION ' || k_dept || ' as stated section (owner Q-09)'
                          when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_SUMMARY'
                              then 'PL SECTION ' || k_dept || ': department section, mixes revenue and expense, not mapped (owner Q-09)'
                          else 'source table not in the lane: nothing to derive'
                      end as seed_source
                from prop
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'ALTERRA') then
        -- ====================================================================
        -- LANE ALTERRA (build 11)
        -- Facts: MONTHLY_FINANCIALS. No account: ACCOUNT_KEY = LINE_ITEM,
        --   DEPARTMENT = SECTION (stated in words; ACCOUNTS states the same).
        -- Order (owner, stop 1 and Q-15): a source subtotal / computed line is
        --   Unclassified (XFRM gives SOURCE_ROLLUP); STATISTIC -> Statistic, H2
        --   the section name; then the section: Revenue -> Revenue; Cost of
        --   Sales -> Cost of Goods Sold; Operating Labor -> Payroll; Operating
        --   Expenses, G&A, Expenses, Undistributed Expenses -> Operating
        --   Expenses, except Undistributed "Other - Commercial Properties" and
        --   "Other - Real Estate" -> Below the Line / Other Income / (Expense)
        --   (Q-07). Ski Butlers segment sections and the null section by line
        --   family (Q-08, Q-15 lone totals): Revenue..., Cost of Sales /
        --   Expenses - Cost of Sales..., Operating Labor / Expenses - Payroll...,
        --   Operating Expenses / Expenses - Departmental Direct... / Expenses -
        --   Other G&A. Ski Butlers "Alterra Resorts" is classified by family
        --   and loses to the resorts' lines in XFRM (D-48).
        -- Q-17: Revenue - Home Owners is a contra line: H2 Revenue, NORMAL_BALANCE
        --   Credit, VALUE_SIGN -1 so it reduces revenue (owner decision; the one
        --   exception to D-13 in this lane).
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows (pacing and dictionaries never feed the seeder)
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source
                from DEV_G2M_AI.STAGING.STG_ALTERRA_MONTHLY_FINANCIALS
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_subtotal)                                 as m_subtotal
                    , min(subtotal_source)                                    as m_subtotal_source
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- line family, for the Ski Butlers segments and the null section
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , case
                          when k_acct like 'Revenue%'                                                           then 'Revenue'
                          when k_acct = 'Cost of Sales' or k_acct like 'Expenses - Cost of Sales%'             then 'Cost of Goods Sold'
                          when k_acct = 'Operating Labor' or k_acct like 'Expenses - Payroll%'                 then 'Payroll'
                          when k_acct = 'Operating Expenses' or k_acct like 'Expenses - Departmental Direct%'
                            or k_acct = 'Expenses - Other G&A'                                                 then 'Operating Expenses'
                      end as c_family
                from ext
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , cls0 as (
                select
                      prop.*
                    , case
                          when m_subtotal                                           then 'UNCLASSIFIED'
                          when k_rtype = 'STATISTIC'                                then k_dept
                          when k_dept = 'Revenue'                                   then 'Revenue'
                          when k_dept = 'Cost of Sales'                             then 'Cost of Goods Sold'
                          when k_dept = 'Operating Labor'                           then 'Payroll'
                          when k_dept = 'Undistributed Expenses'
                           and k_acct in ('Other - Commercial Properties', 'Other - Real Estate') then 'Other Income / (Expense)'
                          when k_dept in ('Operating Expenses', 'G&A', 'Expenses', 'Undistributed Expenses') then 'Operating Expenses'
                          when k_dept in ('Alterra Resorts', 'Other Resorts', '~BLANK~')
                           and c_family is not null                                 then c_family
                          else 'UNCLASSIFIED'
                      end as h2
                from prop
            )
            , cls as (
                select
                      cls0.*
                    , case
                          when m_subtotal                        then 'Unclassified'
                          when k_rtype = 'STATISTIC'             then 'Statistic'
                          when h2 = 'Revenue'                    then 'Revenue'
                          when h2 = 'Other Income / (Expense)'   then 'Below the Line'
                          when h2 in ('Cost of Goods Sold', 'Payroll', 'Operating Expenses') then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when m_subtotal                        then 'source subtotal or computed line (' || m_subtotal_source || '): SOURCE_ROLLUP, not classified'
                          when k_rtype = 'STATISTIC'             then 'RECORD_TYPE STATISTIC; H2 = the source SECTION (D-38)'
                          when k_acct = 'Revenue - Home Owners' and h2 = 'Revenue' then 'SECTION Revenue; contra line, VALUE_SIGN -1 so it reduces revenue (owner Q-17)'
                          when m_subtotal_source = 'lone total (Q-15)' then 'lone total (Q-15): line family ' || h2
                          when k_dept in ('Alterra Resorts', 'Other Resorts', '~BLANK~') and h2 <> 'UNCLASSIFIED'
                                                                 then 'SECTION ' || k_dept || ': line family ' || h2 || ' (owner Q-08)'
                          when h2 = 'Other Income / (Expense)'   then 'SECTION Undistributed Expenses, ' || k_acct || ' (owner Q-07)'
                          when h2 <> 'UNCLASSIFIED'              then 'SECTION ' || k_dept || ' (stated; owner, stop 1)'
                          else 'SECTION ' || k_dept || ': nothing to derive'
                      end as seed_source
                from cls0
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case
                      when h2 = 'Revenue' and k_acct = 'Revenue - Home Owners' then -1
                      when h2 = 'Revenue'                  then 1
                      when h2 = 'Cost of Goods Sold'       then -1
                      when h2 = 'Payroll'                  then -1
                      when h2 = 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'ATLANTIC_AVIATION') then
        -- ====================================================================
        -- LANE ATLANTIC_AVIATION (build 11)
        -- Facts: OC_DATA. No account: ACCOUNT_KEY = LINE_ITEM. The 18 sites
        --   carry no usable section, so each line is mapped by the section the
        --   lane dictionary (STG_ATLANTIC_AVIATION_ACCOUNTS) states for it under
        --   Total Company (owner, stop 1).
        -- Order: source subtotal / computed / bridge line -> Unclassified (XFRM
        --   gives SOURCE_ROLLUP); Fuel Margin -> Statistic, currency, FLOW (Q-13,
        --   the B09-D4 pattern; RECORD_TYPE stays AMOUNT); STATISTIC -> Statistic,
        --   H2 KPIs - JetA Only; Salaries and Benefits (FBO and Corp) -> Payroll
        --   (Q-09); Corporate Other Income/Expense, the numbered GL lines and One
        --   Time Adjustments -> Below the Line / Other Income / (Expense) (Q-10);
        --   then the dictionary section: Revenue; Cost of Sales -> Cost of Goods
        --   Sold; FBO / Corporate Operating Expenses -> Operating Expenses; Debt
        --   Reporting, Debt Breakdown, Revolver, and Debt's Long-Term / Other
        --   Debt -> Balance Sheet / Liabilities, Cash (Ending Balance) -> Assets.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows (pacing and dictionaries never feed the seeder)
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source
                from DEV_G2M_AI.STAGING.STG_ATLANTIC_AVIATION_OC_DATA
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_subtotal)                                 as m_subtotal
                    , min(subtotal_source)                                    as m_subtotal_source
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- the lane dictionary: the section stated for each line under Total
            -- Company (one section per line, M1)
            -- ----------------------------------------------------------------
            , dict as (
                select full_account_string as d_line, min(department_description) as d_section
                from DEV_G2M_AI.STAGING.STG_ATLANTIC_AVIATION_ACCOUNTS
                where 1=1
                  and entity_code = 'Total Company'
                group by 1
            )
            , prop as (
                select ext.*, dict.d_section
                from ext
                left join dict
                    on dict.d_line = ext.k_acct
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , cls0 as (
                select
                      prop.*
                    , case
                          when m_subtotal                                                       then 'UNCLASSIFIED'
                          when k_acct = 'Fuel Margin'                                           then 'KPIs - JetA Only'
                          when k_rtype = 'STATISTIC'                                            then 'KPIs - JetA Only'
                          when k_acct in ('Salaries and Benefits', 'Salaries and Benefits - Corp') then 'Payroll'
                          when k_acct = 'Corporate Other Income/Expense'
                            or k_acct = 'One Time Adjustments'
                            or regexp_like(k_acct, '^[0-9]{6} - .*')                            then 'Other Income / (Expense)'
                          when d_section = 'Revenue'                                            then 'Revenue'
                          when d_section = 'Cost of Sales'                                      then 'Cost of Goods Sold'
                          when d_section in ('FBO Operating Expenses', 'Corporate Operating Expenses') then 'Operating Expenses'
                          when k_acct = 'Cash (Ending Balance)'                                 then 'Assets'
                          when d_section in ('Debt Reporting', 'Debt Breakdown', 'Revolver')
                            or (d_section = 'Debt' and k_acct in ('Long-Term Debt', 'Other Debt')) then 'Liabilities'
                          else 'UNCLASSIFIED'
                      end as h2
                from prop
            )
            , cls as (
                select
                      cls0.*
                    , case
                          when m_subtotal                                       then 'Unclassified'
                          when h2 = 'KPIs - JetA Only'                          then 'Statistic'
                          when h2 = 'Revenue'                                   then 'Revenue'
                          when h2 = 'Other Income / (Expense)'                  then 'Below the Line'
                          when h2 in ('Cost of Goods Sold', 'Payroll', 'Operating Expenses') then 'Expense'
                          when h2 in ('Assets', 'Liabilities')                  then 'Balance Sheet'
                          else 'Unclassified'
                      end as h1
                    , case
                          when m_subtotal                       then 'source subtotal, computed or bridge line (' || m_subtotal_source || '): SOURCE_ROLLUP, not classified'
                          when k_acct = 'Fuel Margin'           then 'Fuel Margin: operating metric, currency, FLOW; RECORD_TYPE AMOUNT kept (owner Q-13, B09-D4 pattern)'
                          when k_rtype = 'STATISTIC'            then 'RECORD_TYPE STATISTIC; H2 = the source section KPIs - JetA Only (D-38)'
                          when h2 = 'Payroll'                   then 'Salaries and Benefits: Payroll whatever the section (owner Q-09)'
                          when h2 = 'Other Income / (Expense)'  then k_acct || ': Below the Line (owner Q-10)'
                          when h2 <> 'UNCLASSIFIED'             then 'Total Company dictionary section ' || d_section || ' (owner, stop 1)'
                          when d_section is null                then 'line not in the Total Company dictionary: nothing to derive'
                          else 'dictionary section ' || d_section || ': nothing to derive'
                      end as seed_source
                from cls0
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , case when k_acct = 'Fuel Margin' and h1 = 'Statistic' then 'currency' end::varchar as metric_unit
                , case when k_acct = 'Fuel Margin' and h1 = 'Statistic' then 'FLOW' when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'JW_MARRIOTT_VENICE') then
        -- ====================================================================
        -- LANE JW_MARRIOTT_VENICE (build 11; rebuilt build 12, D-44)
        -- Facts: FCAST_ACT_FORECAST, FCAST_BY_PERIOD (DEPARTMENT = SECTION,
        --   ACCOUNT_KEY = LINE_ITEM); FTE, HEADCOUNT (DEPARTMENT = DEPARTMENT_LABEL,
        --   ACCOUNT_KEY = the table subject, Q-04).
        -- Order (owner, stop 1): source subtotal / computed line -> Unclassified
        --   (XFRM gives SOURCE_ROLLUP); STATISTIC -> Statistic, H2 = KEY
        --   STATISTICS or the table subject (FTE, HEADCOUNT); CREDIT CARD EXPENSE
        --   -> Operating Expenses; OPERATING REVENUE, SALES -> Revenue;
        --   UNDISTRIBUTED OPERATING EXP -> Operating Expenses, except NON-OP
        --   INC/EXP EXCL. OWNER EXP. and OWNER INTEREST & INCOME TAX (Q-11) ->
        --   Below the Line / Other Income / (Expense); Isolated / One off costs
        --   -> Below the Line / Other Income / (Expense).
        -- Build 12: + MONTHLY_PL_DEPT (DEPARTMENT = the sheet, ACCOUNT_KEY =
        --   LINE_ITEM). Its keys are all new (none overlap build 11's). Account
        --   blocks of the 6-digit GL code (owner Q-04): 3 Revenue; 4 Cost of
        --   Goods Sold; 51/52/54/56/58 Payroll; 6 Operating Expenses; 7
        --   Operating Expenses except 701110 (replacement reserve, below EBITDA)
        --   -> Below the Line / Other Income / (Expense). STATISTIC -> Statistic,
        --   H2 = the line text.
        -- Build 15 (owner Q-09): FCAST GOP MARGIN (a ratio, GOP / sales) ->
        --   Statistic, H2 = the source section; FCAST_BY_PERIOD's EBITDA EXCLUDING
        --   OWNER EXPENSES is a computed line in staging (Q-16 tie test) and takes
        --   the subtotal rule. Guarded D-44 re-seed of those 3 keys.
        -- Build 19 (owner Q-10): CAPEX added as a fact; its keys are Statistic,
        --   H2 FIN_CAPEX, METRIC_UNIT CURRENCY, AGGREGATION_TYPE FLOW.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows (pacing and dictionaries never feed the seeder)
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, false as is_mpd, false as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_FCAST_ACT_FORECAST
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, false as is_mpd, false as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_FCAST_BY_PERIOD
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, false as is_mpd, false as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_FTE
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, false as is_mpd, false as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_HEADCOUNT
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, true as is_mpd, false as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_MONTHLY_PL_DEPT
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, subtotal_source, false as is_mpd, true as is_capex
                from DEV_G2M_AI.STAGING.STG_JW_MARRIOTT_VENICE_CAPEX
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_subtotal)                                 as m_subtotal
                    , min(subtotal_source)                                    as m_subtotal_source
                    , boolor_agg(is_mpd)                                      as m_mpd
                    , boolor_agg(is_capex)                                    as is_capex
                    , split_part(min(account_key), ' | ', 1)                  as m_code
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , cls0 as (
                select
                      ext.*
                    , case
                          when m_subtotal                                         then 'UNCLASSIFIED'
                          when not m_mpd and k_acct = 'GOP MARGIN'                then k_dept
                          when m_mpd and k_rtype = 'STATISTIC'                    then k_acct
                          when m_mpd and m_code = '701110'                        then 'Other Income / (Expense)'
                          when m_mpd and left(m_code, 1) = '3'                    then 'Revenue'
                          when m_mpd and left(m_code, 1) = '4'                    then 'Cost of Goods Sold'
                          when m_mpd and left(m_code, 2) in ('51', '52', '54', '56', '58') then 'Payroll'
                          when m_mpd and left(m_code, 1) in ('6', '7')            then 'Operating Expenses'
                          when m_mpd                                              then 'UNCLASSIFIED'
                          when k_rtype = 'STATISTIC' and k_acct in ('FTE', 'HEADCOUNT') then k_acct
                          when k_rtype = 'STATISTIC'                              then k_dept
                          when k_dept = 'KEY STATISTICS' and k_acct = 'CREDIT CARD EXPENSE' then 'Operating Expenses'
                          when k_dept in ('OPERATING REVENUE', 'SALES')           then 'Revenue'
                          when k_dept = 'UNDISTRIBUTED OPERATING EXP'
                           and k_acct in ('NON-OP INC/EXP EXCL. OWNER EXP.', 'OWNER INTEREST & INCOME TAX') then 'Other Income / (Expense)'
                          when k_dept = 'UNDISTRIBUTED OPERATING EXP'             then 'Operating Expenses'
                          when k_dept = 'Isolated / One off costs (to be input by Marriott)' then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                from ext
            )
            , cls as (
                select
                      cls0.*
                    , case
                          when m_subtotal                       then 'Unclassified'
                          when not m_mpd and k_acct = 'GOP MARGIN' then 'Statistic'
                          when k_rtype = 'STATISTIC'            then 'Statistic'
                          when h2 = 'Revenue'                   then 'Revenue'
                          when h2 = 'Other Income / (Expense)'  then 'Below the Line'
                          when h2 = 'Operating Expenses'        then 'Expense'
                          when h2 = 'Cost of Goods Sold'        then 'Expense'
                          when h2 = 'Payroll'                   then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when m_subtotal                       then 'source subtotal or computed line (' || m_subtotal_source || '): SOURCE_ROLLUP, not classified'
                          when not m_mpd and k_acct = 'GOP MARGIN' then 'GOP MARGIN: a ratio (equals GOP / sales), Statistic; H2 = the source section (build 15 Q-09; RECORD_TYPE AMOUNT as stated)'
                          when m_mpd and k_rtype = 'STATISTIC'  then 'MONTHLY_PL_DEPT RECORD_TYPE STATISTIC; H2 = the line text (D-38; build 12)'
                          when m_mpd and m_code = '701110'      then 'MONTHLY_PL_DEPT 701110 replacement reserve: below EBITDA, Below the Line (owner, build 12 Q-04)'
                          when m_mpd and h2 <> 'UNCLASSIFIED'   then 'MONTHLY_PL_DEPT GL block ' || left(m_code, iff(left(m_code, 1) = '5', 2, 1)) || 'xxxxx: ' || h2 || ' (owner, build 12 Q-04)'
                          when m_mpd                            then 'MONTHLY_PL_DEPT ' || m_code || ': no approved block'
                          when k_rtype = 'STATISTIC'            then 'RECORD_TYPE STATISTIC; H2 = ' || h2 || ', the source section or table subject (D-38, Q-04)'
                          when k_acct = 'CREDIT CARD EXPENSE'   then 'KEY STATISTICS CREDIT CARD EXPENSE: money, Operating Expenses (owner, stop 1)'
                          when h2 = 'Other Income / (Expense)' and k_dept = 'UNDISTRIBUTED OPERATING EXP' then k_acct || ': Below the Line (owner Q-11)'
                          when h2 <> 'UNCLASSIFIED'             then 'SECTION ' || k_dept || ' (stated; owner, stop 1)'
                          else 'SECTION ' || k_dept || ': nothing to derive'
                      end as seed_source
                from cls0
            )
            -- ----------------------------------------------------------------
            -- capex keys (build 19, owner Q-10): CAPEX rows only; no capex key
            -- (site | ~BLANK~ | vendor | AMOUNT) is shared with another fact
            -- ----------------------------------------------------------------
            , cls2 as (
                select * replace (
                      iff(is_capex, 'Statistic', h1)  as h1
                    , iff(is_capex, 'FIN_CAPEX', h2)  as h2
                    , iff(is_capex, 'FIN_CAPEX (build 19, owner Q-10): capital spend never enters the P&L; H1 Statistic, amount kept as AMOUNT, METRIC_UNIT CURRENCY, AGGREGATION_TYPE FLOW (B09-D4 / build 18 pattern)', seed_source) as seed_source
                )
                from cls
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , iff(is_capex, 'CURRENCY', null)::varchar as metric_unit
                , case when h1 = 'Statistic' then iff(is_capex, 'FLOW', 'UNRATIFIED') end as aggregation_type
                , seed_source
                , (not m_mpd and k_rtype = 'AMOUNT'
                   and (k_acct = 'GOP MARGIN'
                        or (k_dept = 'UNDISTRIBUTED OPERATING EXP' and k_acct = 'EBITDA EXCLUDING OWNER EXPENSES'))) as reseed_block
            from cls2
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        -- D-44 re-seed (owner Q-09, build 15): the FCAST GOP MARGIN keys and
        -- EBITDA EXCLUDING OWNER EXPENSES only, and only where the stored
        -- classification differs from the approved mapping
        when matched and src.reseed_block
                     and (tgt.h1 is distinct from src.h1 or tgt.h2 is distinct from src.h2
                          or tgt.p_l_section is distinct from src.p_l_section
                          or tgt.normal_balance is distinct from src.normal_balance
                          or tgt.value_sign is distinct from src.value_sign) then update set
              tgt.h1               = src.h1
            , tgt.h2               = src.h2
            , tgt.h3               = src.h3
            , tgt.h4               = src.h4
            , tgt.h5               = src.h5
            , tgt.p_l_section      = src.p_l_section
            , tgt.normal_balance   = src.normal_balance
            , tgt.value_sign       = src.value_sign
            , tgt.metric_unit      = src.metric_unit
            , tgt.aggregation_type = src.aggregation_type
            , tgt.seed_source      = src.seed_source
            , tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'UNDER_CANVAS') then
        -- ====================================================================
        -- LANE UNDER_CANVAS (build 14)
        -- Facts: TOTAL_REVENUE, CAMP_OPERATING_EXPENSES, CAMP_NON_OPERATING_EXPENSES,
        --   STATISTICAL_ACCOUNTS (ACCOUNT_NUMBER = leading code of ACCOUNT) and
        --   CONSOLIDATED_PL (no account number; every row loses under D-48 in
        --   transformation). Pacing tables never feed the seeder (D-37).
        -- Order (owner Q-07, D-46 account blocks): STATISTIC -> Statistic, H2 =
        --   the account text (D-38); no account number -> Unclassified;
        --   72xx, 77xx, 6300, 6512, 7920 -> Payroll; 4xxx -> Revenue; 50xx and
        --   81xx -> Cost of Goods Sold; other 6xxx-7xxx -> Operating Expenses.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows (pacing and dictionaries never feed the seeder)
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_TOTAL_REVENUE
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_CAMP_OPERATING_EXPENSES
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_STATISTICAL_ACCOUNTS
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_CONSOLIDATED_PL
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , nullif(trim(ext.account_number), '')            as c_acct
                    , split_part(nullif(trim(ext.account_number), ''), '-', 1) as main4
                from ext
            )
            , cls as (
                select
                      prop.*
                    , case
                          when k_rtype = 'STATISTIC'                                    then 'Statistic'
                          when c_acct is null                                           then 'Unclassified'
                          when left(main4, 2) in ('72', '77') or main4 in ('6300', '6512', '7920') then 'Expense'
                          when left(main4, 1) = '4'                                      then 'Revenue'
                          when left(main4, 2) in ('50', '81')                           then 'Expense'
                          when left(main4, 1) in ('6', '7')                             then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'                                    then coalesce(account_desc, k_acct)
                          when c_acct is null                                           then 'UNCLASSIFIED'
                          when left(main4, 2) in ('72', '77') or main4 in ('6300', '6512', '7920') then 'Payroll'
                          when left(main4, 1) = '4'                                      then 'Revenue'
                          when left(main4, 2) in ('50', '81')                           then 'Cost of Goods Sold'
                          when left(main4, 1) in ('6', '7')                             then 'Operating Expenses'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'                                    then 'RECORD_TYPE STATISTIC; H2 = the account or line text (D-38)'
                          when c_acct is null                                           then 'no account number (CONSOLIDATED_PL line): nothing to derive'
                          when left(main4, 2) in ('72', '77') or main4 in ('6300', '6512', '7920') then 'account ' || main4 || ': Payroll (owner Q-07, build 14; D-46)'
                          when left(main4, 1) = '4'                                      then 'block 4xxx: Revenue (owner Q-07, build 14; D-46)'
                          when left(main4, 2) in ('50', '81')                           then 'block ' || left(main4, 2) || 'xx: Cost of Goods Sold (owner Q-07, build 14; D-46)'
                          when left(main4, 1) in ('6', '7')                             then 'block ' || left(main4, 1) || 'xxx: Operating Expenses (owner Q-07, build 14; D-46)'
                          else 'account ' || main4 || ': no approved block'
                      end as seed_source
                from prop
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'PIG_HOTELS') then
        -- ====================================================================
        -- LANE PIG_HOTELS (build 21; pacing-only before, D-44)
        -- Facts: PL_MONTHLY (CLN_PIG_HOTELS_FIN_PL_MONTHLY). Pacing never feeds
        -- the seeder (D-37). By line code (owner, build 21 M1, Q-03, Q-10):
        --   STATISTIC (C00001 / C00008 / C00010-050) -> Statistic, H2 = the line
        --     code (D-38), METRIC_UNIT null, UNRATIFIED; Occupancy % not additive.
        --   P2xxxx, C00200-050, C00200-400 -> Revenue / Revenue.
        --   P3xxxx -> Expense / Cost of Goods Sold.
        --   P4xxxx, P5xxxx, C00330-052 -> Expense / Payroll.
        --   P6xxxx, C00850-650 / -700 -> Expense / Operating Expenses.
        --   C00635-900 Rent, C00640-900 Property and Other Taxes, C00645-900
        --     Insurance -> Below the Line / Other Income / (Expense): non-operating,
        --     below GOP, above EBITDA (USALI), as BEAUMIER, DAVIDSON, NEWBURY.
        --   Anything else Unclassified.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                from DEV_G2M_AI.STAGING.STG_PIG_HOTELS_PL_MONTHLY
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , cls as (
                select
                      ext.*
                    , case
                          when k_rtype = 'STATISTIC'                                   then 'Statistic'
                          when k_acct in ('C00200-050', 'C00200-400')                  then 'Revenue'
                          when left(k_acct, 2) = 'P2'                                  then 'Revenue'
                          when left(k_acct, 2) in ('P3', 'P4', 'P5', 'P6')             then 'Expense'
                          when k_acct in ('C00330-052', 'C00850-650', 'C00850-700')    then 'Expense'
                          when k_acct in ('C00635-900', 'C00640-900', 'C00645-900')    then 'Below the Line'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'                                   then k_acct
                          when k_acct in ('C00200-050', 'C00200-400')                  then 'Revenue'
                          when left(k_acct, 2) = 'P2'                                  then 'Revenue'
                          when left(k_acct, 2) = 'P3'                                  then 'Cost of Goods Sold'
                          when left(k_acct, 2) in ('P4', 'P5')                         then 'Payroll'
                          when k_acct = 'C00330-052'                                   then 'Payroll'
                          when left(k_acct, 2) = 'P6'                                  then 'Operating Expenses'
                          when k_acct in ('C00850-650', 'C00850-700')                  then 'Operating Expenses'
                          when k_acct in ('C00635-900', 'C00640-900', 'C00645-900')    then 'Other Income / (Expense)'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'
                              then 'RECORD_TYPE STATISTIC; H2 = ' || k_acct || ', the line code (D-38, build 21 Q-10)'
                          when k_acct in ('C00635-900', 'C00640-900', 'C00645-900')
                              then k_acct || ': non-operating, below GOP above EBITDA (owner, build 21 Q-03)'
                          when left(k_acct, 1) = 'P' or left(k_acct, 1) = 'C'
                              then 'line code ' || k_acct || ' by prefix (owner, build 21 M1)'
                          else 'line code ' || k_acct || ': nothing to derive'
                      end as seed_source
                from ext
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'W_SHERATON_MALDIVES') then
        -- ====================================================================
        -- LANE W_SHERATON_MALDIVES (build 22, new lane)
        -- Facts: PL_MONTHLY, PL_OWNER, PL_SUMMARY (DEPARTMENT = SECTION, ACCOUNT_KEY
        --   = LINE_ITEM) and BALANCE_SHEET (ACCOUNT_KEY = ACCOUNT_CODE).
        -- Order, as JW_VENICE's report tables (owner, build 22 M1 / Q-04, Q-13):
        --   source subtotal / computed line -> Unclassified (XFRM gives
        --   SOURCE_ROLLUP); balance sheet -> Balance Sheet, H2 by code digit (1
        --   Assets; 2 Liabilities, or Equity for SECTION Equity); STATISTIC ->
        --   Statistic, H2 = the source section (D-38), GOP MARGIN included;
        --   OPERATING REVENUE -> Revenue; DEPARTMENT PROFIT lines are computed
        --   departmental profits -> Unclassified (as JW); UNDISTRIBUTED
        --   OPERATING EXP -> Operating Expenses, except non-operating lines,
        --   management-fee and owner lines below GOP as JW (NON-OP INC/EXP EXCL.
        --   OWNER EXP., Non-Operating Income-Expenses, OWNER INTEREST & INCOME
        --   TAX) -> Below the Line / Other Income / (Expense); the VALIDATION
        --   detail Fixed Rent Expense, Land Min Rent Exp 701101 and Liability
        --   Insurance -> Below the Line / Other Income / (Expense) (owner Q-13,
        --   as the peer lanes' rent / tax / insurance). Anything else Unclassified.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs
                from DEV_G2M_AI.STAGING.STG_W_SHERATON_MALDIVES_PL_MONTHLY
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs
                from DEV_G2M_AI.STAGING.STG_W_SHERATON_MALDIVES_PL_OWNER
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs
                from DEV_G2M_AI.STAGING.STG_W_SHERATON_MALDIVES_PL_SUMMARY
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, true as is_bs
                from DEV_G2M_AI.STAGING.STG_W_SHERATON_MALDIVES_BALANCE_SHEET
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_subtotal)                                 as m_subtotal
                    , boolor_agg(is_bs)                                       as m_bs
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , cls as (
                select
                      ext.*
                    , case
                          when k_dept = 'VALIDATION OF PROFIT CON' and k_acct in ('Fixed Rent Expense', 'Land Min Rent Exp 701101', 'Liability Insurance') then 'Below the Line'
                          when m_subtotal                                                          then 'Unclassified'
                          when m_bs                                                                then 'Balance Sheet'
                          when k_rtype = 'STATISTIC'                                               then 'Statistic'
                          when k_dept = 'OPERATING REVENUE'                                        then 'Revenue'
                          when k_acct in ('NON-OP INC/EXP EXCL. OWNER EXP.', 'Non-Operating Income-Expenses', 'OWNER INTEREST & INCOME TAX') then 'Below the Line'
                          when k_dept = 'UNDISTRIBUTED OPERATING EXP'                              then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_dept = 'VALIDATION OF PROFIT CON' and k_acct in ('Fixed Rent Expense', 'Land Min Rent Exp 701101', 'Liability Insurance') then 'Other Income / (Expense)'
                          when m_subtotal                                                          then 'UNCLASSIFIED'
                          when m_bs and left(k_acct, 1) = '1'                                      then 'Assets'
                          when m_bs and k_dept = 'Equity'                                          then 'Equity'
                          when m_bs and left(k_acct, 1) = '2'                                      then 'Liabilities'
                          when m_bs                                                                then 'UNCLASSIFIED'
                          when k_rtype = 'STATISTIC'                                               then k_dept
                          when k_dept = 'OPERATING REVENUE'                                        then 'Revenue'
                          when k_acct in ('NON-OP INC/EXP EXCL. OWNER EXP.', 'Non-Operating Income-Expenses', 'OWNER INTEREST & INCOME TAX') then 'Other Income / (Expense)'
                          when k_dept = 'UNDISTRIBUTED OPERATING EXP'                              then 'Operating Expenses'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_dept = 'VALIDATION OF PROFIT CON' and k_acct in ('Fixed Rent Expense', 'Land Min Rent Exp 701101', 'Liability Insurance') then k_acct || ': below the line as the peer lanes (owner Q-13; ahead of the subtotal rule, the SUMMARY lines of these names are rollups)'
                          when m_subtotal                                                          then 'source subtotal or computed line: SOURCE_ROLLUP, not classified (build 22)'
                          when m_bs                                                                then 'balance sheet account, code digit ' || left(k_acct, 1) || ' (build 22)'
                          when k_rtype = 'STATISTIC'                                               then 'RECORD_TYPE STATISTIC; H2 = the source section (D-38)'
                          when k_dept = 'DEPARTMENT PROFIT'                                        then 'DEPARTMENT PROFIT: computed departmental profit, not classified (as JW_VENICE)'
                          else 'SECTION ' || k_dept || ' (as JW_VENICE, owner build 22 M1)'
                      end as seed_source
                from ext
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'THIRD_SPACE') then
        -- ====================================================================
        -- LANE THIRD_SPACE (build 22, new lane)
        -- Facts: PL_MONTHLY (DEPARTMENT = SECTION, ACCOUNT_KEY = LINE_ITEM). By line
        -- name, not section (owner Q-09):
        --   source subtotal / computed line -> Unclassified (SOURCE_ROLLUP);
        --   KPIs (STATISTIC) -> Statistic, H2 = the line (D-38); Beginning
        --     Membership Count and Closing Members STOCK, the rest FLOW (Q-10);
        --   Revenue - ... -> Revenue / Revenue;
        --   Expenses - Cost of Sales - ... -> Expense / Cost of Goods Sold;
        --   Expenses - Payroll - Total -> Expense / Payroll;
        --   Undist. Op-Ex - ..., Expenses - Insurance / Legal / Technology /
        --     Property management, Corporate Adjustments, Other Adjustments ->
        --     Expense / Operating Expenses (adjustments are detail, Q-10);
        --   Operating Restricted / Unrestricted Cash, Total Cash, Total Debt ->
        --     Balance Sheet (cash Assets, debt Liabilities; owner Q-10);
        --   Total Capex -> Statistic, H2 Total Capex, CURRENCY, FLOW (as JW CAPEX);
        --   Total Head Office Costs, Total NFF Central Costs (group-only, kept) ->
        --     Expense / Operating Expenses.
        -- Build 31: the four membership tables (STATUS, SALES, LEAVERS, FREEZES).
        --   Keys: site = CLUB as written, ACCOUNT_KEY = the measure, LEAVERS
        --   DEPARTMENT = PLAN_TYPE. Statistic, H2 = the measure (D-38). Source
        --   totals (club Total, the Live/Deferred/Frozen block, plan TOTAL) are whole
        --   keys flagged IS_SUBTOTAL, so they seed Unclassified as above and route
        --   to UNKNOWN as SOURCE_ROLLUP (owner, build 31 stop 3). METRIC_UNIT 'ratio'
        --   on the two IS_RATIO blocks, else null; STATUS STOCK, the rest FLOW (Q-03).
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs, source_table
                from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_PL_MONTHLY
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs, source_table
                from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_STATUS
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs, source_table
                from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_SALES
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs, source_table
                from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_LEAVERS
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , is_subtotal, false as is_bs, source_table
                from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_FREEZES
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , boolor_agg(is_subtotal)                                 as m_subtotal
                    , boolor_agg(is_bs)                                       as m_bs
                    , min(source_table)                                       as src_tbl
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , cls as (
                select
                      ext.*
                    , case
                          when m_subtotal                                                          then 'Unclassified'
                          when k_rtype = 'STATISTIC'                                               then 'Statistic'
                          when k_acct = 'Total Capex'                                              then 'Statistic'
                          when k_acct in ('Operating Restricted Cash', 'Operating Unrestricted Cash', 'Total Cash', 'Total Debt') then 'Balance Sheet'
                          when left(k_acct, 10) = 'Revenue - '                                                               then 'Revenue'
                          when k_acct like 'Expenses - Cost of Sales - %'                     then 'Expense'
                          when left(k_acct, 15) = 'Undist. Op-Ex -' or k_acct in ('Expenses - Payroll - Total', 'Expenses - Insurance', 'Expenses - Legal', 'Expenses - Technology', 'Expenses - Property management', 'Corporate Adjustments', 'Other Adjustments', 'Total Head Office Costs', 'Total NFF Central Costs') then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when m_subtotal                                                          then 'UNCLASSIFIED'
                          when k_rtype = 'STATISTIC' or k_acct = 'Total Capex'                     then k_acct
                          when k_acct in ('Operating Restricted Cash', 'Operating Unrestricted Cash', 'Total Cash') then 'Assets'
                          when k_acct = 'Total Debt'                                               then 'Liabilities'
                          when left(k_acct, 10) = 'Revenue - '                                                               then 'Revenue'
                          when k_acct like 'Expenses - Cost of Sales - %'                     then 'Cost of Goods Sold'
                          when k_acct = 'Expenses - Payroll - Total'                               then 'Payroll'
                          when left(k_acct, 15) = 'Undist. Op-Ex -' or k_acct in ('Expenses - Insurance', 'Expenses - Legal', 'Expenses - Technology', 'Expenses - Property management', 'Corporate Adjustments', 'Other Adjustments', 'Total Head Office Costs', 'Total NFF Central Costs') then 'Operating Expenses'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when m_subtotal and src_tbl like '%_OPS_MEMBERSHIP_%'                    then 'membership source total (club Total, Live/Deferred/Frozen block or plan TOTAL): SOURCE_ROLLUP, not classified (owner, build 31)'
                          when m_subtotal                                                          then 'source subtotal or computed line: SOURCE_ROLLUP, not classified (build 22)'
                          when src_tbl like '%_OPS_MEMBERSHIP_%'                                   then 'membership ' || split_part(src_tbl, '.', 3) || ': Statistic, H2 = the measure (D-38, owner build 31 Q-03)'
                          when k_rtype = 'STATISTIC'                                               then 'KPIs line: Statistic, H2 = the line (D-38, owner Q-10)'
                          when k_acct = 'Total Capex'                                              then 'Total Capex: Statistic, CURRENCY, FLOW (as JW_VENICE CAPEX)'
                          else 'line name ' || k_acct || ' (owner Q-09, Q-10)'
                      end as seed_source
                from ext
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                  then 'Gross Profit'
                      when 'Cost of Goods Sold'       then 'Gross Profit'
                      when 'Payroll'                  then 'Operating'
                      when 'Operating Expenses'       then 'Operating'
                      when 'Other Income / (Expense)' then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                  then 'Credit'
                      when 'Cost of Goods Sold'       then 'Debit'
                      when 'Payroll'                  then 'Debit'
                      when 'Operating Expenses'       then 'Debit'
                      when 'Other Income / (Expense)' then 'Mixed'
                  end as normal_balance
                , case h2
                      when 'Revenue'                  then 1
                      when 'Cost of Goods Sold'       then -1
                      when 'Payroll'                  then -1
                      when 'Operating Expenses'       then -1
                  end::number(2,0) as value_sign
                , case when k_acct = 'Total Capex' then 'CURRENCY' when h1 = 'Statistic' and src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY' and k_acct in ('% on freeze', '% of end Feb 2020') then 'ratio' end::varchar as metric_unit
                , case when h1 = 'Statistic' then case when src_tbl = 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY' then 'STOCK' when src_tbl in ('CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_SALES_WEEKLY', 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_LEAVERS_WEEKLY', 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY') then 'FLOW' when k_acct in ('Beginning Membership Count', 'Closing Members') then 'STOCK' when k_acct = 'Total Capex' or k_rtype = 'STATISTIC' then 'FLOW' else 'UNRATIFIED' end end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'HICV') then
        -- ====================================================================
        -- LANE HICV (build 23, new)
        -- Facts: STG_HICV_PL, STG_HICV_GL. Key: site = LOCATION_CODE, department
        --   = COST_CENTER_CODE, ACCOUNT_KEY = ACCOUNT_CODE (owner Q-09). Every
        --   line AMOUNT. Pacing and the two dictionaries never feed the seeder.
        -- H1: the account's leading digit (owner Q-04; D-46): 3 Revenue; 4, 5, 7
        --   Expense; 8 Below the Line; 9 Allocations & Reserves; other or no
        --   digit Unclassified.
        -- H2 (owner Q-04, Q-15): digit 3 Revenue; 4 Cost of Goods Sold; 5
        --   Payroll; 9 UNCLASSIFIED (section 5). Digits 7 and 8 from the stated
        --   category, taken in this order: the GL PL_SUB_CATEGORY_1 of the key
        --   where single-valued; else of the account across the GL where single-
        --   valued; else the P&L DESC_PL_CATEGORY of the key where single-valued;
        --   else of the account where single-valued; the first that maps wins.
        --   Explicit mapping of the two stated vocabularies (docs/sources.md):
        --   expense sections -> Operating Expenses; financing expense, interest,
        --   non-recurring, gains / losses, translation -> Other Income /
        --   (Expense); depreciation and amortization -> Depreciation &
        --   Amortization; income taxes -> Income Taxes; provision -> Revenue
        --   (owner Q-04). A category naming revenue, HOA or Other states no cost
        --   section and falls through; none maps -> UNCLASSIFIED.
        -- Q-21 (stop 4): a provision category (H2 Revenue) on a digit 7 / 8 account
        --   is contra-revenue: H1 Revenue, overriding the digit. VALUE_SIGN stays
        --   +1 (Credit): the source is PROFIT-signed (D-50), so the booked negative
        --   already reduces revenue and VALUE = SOURCE_AMOUNT.
        -- H3-H5 UNCLASSIFIED.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , null::varchar as gl_sub_category, desc_pl_category as pl_category
                from DEV_G2M_AI.STAGING.STG_HICV_PL
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , pl_sub_category_1 as gl_sub_category, null::varchar as pl_category
                from DEV_G2M_AI.STAGING.STG_HICV_GL
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , iff(count(distinct gl_sub_category) = 1, min(gl_sub_category), null) as key_gl
                    , iff(count(distinct pl_category) = 1, min(pl_category), null)         as key_pl
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            -- ----------------------------------------------------------------
            -- account-level stated categories (owner Q-15 fallbacks)
            -- ----------------------------------------------------------------
            , acct_gl as (
                select coalesce(nullif(trim(account_key), ''), '~BLANK~') as k_acct
                     , iff(count(distinct gl_sub_category) = 1, min(gl_sub_category), null) as acct_gl
                from fact
                where 1=1
                group by 1
            )
            , acct_pl as (
                select coalesce(nullif(trim(account_key), ''), '~BLANK~') as k_acct
                     , iff(count(distinct pl_category) = 1, min(pl_category), null) as acct_pl
                from fact
                where 1=1
                group by 1
            )
            -- ----------------------------------------------------------------
            -- propose H1 / H2
            -- ----------------------------------------------------------------
            , prop as (
                select
                      ext.*
                    , try_to_number(substr(ext.k_acct, 1, 1)) as digit
                    , ag.acct_gl
                    , ap.acct_pl
                from ext
                left join acct_gl ag on ag.k_acct = ext.k_acct
                left join acct_pl ap on ap.k_acct = ext.k_acct
            )
            -- ----------------------------------------------------------------
            -- each stated category mapped to H2 (owner Q-04); a category that
            -- names revenue, HOA or Other states no cost section and maps to null
            -- ----------------------------------------------------------------
            , cat as (
                select
                      prop.*
                    , case key_gl
                          when 'Club Expense'                              then 'Operating Expenses'
                          when 'Cost Reimbursement'                        then 'Operating Expenses'
                          when 'General & Administrative'                  then 'Operating Expenses'
                          when 'License Fee Expense'                       then 'Operating Expenses'
                          when 'Property Mgmt. Expense'                    then 'Operating Expenses'
                          when 'Rental Expense'                            then 'Operating Expenses'
                          when 'Retail & Resort Ops. Expense'              then 'Operating Expenses'
                          when 'Non-Recurring Items'                       then 'Other Income / (Expense)'
                          when 'Financing Expense'                         then 'Other Income / (Expense)'
                          when 'Provision for Loan Loss'                   then 'Revenue'
                          when 'Sales and marketing'                       then 'Operating Expenses'
                          when 'Retail and resort expense'                 then 'Operating Expenses'
                          when 'Property management expense'               then 'Operating Expenses'
                          when 'General and administrative'                then 'Operating Expenses'
                          when 'Rental expense'                            then 'Operating Expenses'
                          when 'Cost reimbursement'                        then 'Operating Expenses'
                          when 'Club expense'                              then 'Operating Expenses'
                          when 'License fees'                              then 'Operating Expenses'
                          when 'Depreciation and amortization'             then 'Depreciation & Amortization'
                          when 'Income taxes'                              then 'Income Taxes'
                          when 'Provision'                                 then 'Revenue'
                          when 'Financing expense - provision'             then 'Revenue'
                          when 'Financing expense - mortgage servicing'    then 'Other Income / (Expense)'
                          when 'Interest expense'                          then 'Other Income / (Expense)'
                          when '(Losses) gains'                            then 'Other Income / (Expense)'
                          when 'Foreign currency translation adjustment'   then 'Other Income / (Expense)'
                      end as h2_key_gl
                    , case acct_gl
                          when 'Club Expense'                              then 'Operating Expenses'
                          when 'Cost Reimbursement'                        then 'Operating Expenses'
                          when 'General & Administrative'                  then 'Operating Expenses'
                          when 'License Fee Expense'                       then 'Operating Expenses'
                          when 'Property Mgmt. Expense'                    then 'Operating Expenses'
                          when 'Rental Expense'                            then 'Operating Expenses'
                          when 'Retail & Resort Ops. Expense'              then 'Operating Expenses'
                          when 'Non-Recurring Items'                       then 'Other Income / (Expense)'
                          when 'Financing Expense'                         then 'Other Income / (Expense)'
                          when 'Provision for Loan Loss'                   then 'Revenue'
                          when 'Sales and marketing'                       then 'Operating Expenses'
                          when 'Retail and resort expense'                 then 'Operating Expenses'
                          when 'Property management expense'               then 'Operating Expenses'
                          when 'General and administrative'                then 'Operating Expenses'
                          when 'Rental expense'                            then 'Operating Expenses'
                          when 'Cost reimbursement'                        then 'Operating Expenses'
                          when 'Club expense'                              then 'Operating Expenses'
                          when 'License fees'                              then 'Operating Expenses'
                          when 'Depreciation and amortization'             then 'Depreciation & Amortization'
                          when 'Income taxes'                              then 'Income Taxes'
                          when 'Provision'                                 then 'Revenue'
                          when 'Financing expense - provision'             then 'Revenue'
                          when 'Financing expense - mortgage servicing'    then 'Other Income / (Expense)'
                          when 'Interest expense'                          then 'Other Income / (Expense)'
                          when '(Losses) gains'                            then 'Other Income / (Expense)'
                          when 'Foreign currency translation adjustment'   then 'Other Income / (Expense)'
                      end as h2_acct_gl
                    , case key_pl
                          when 'Club Expense'                              then 'Operating Expenses'
                          when 'Cost Reimbursement'                        then 'Operating Expenses'
                          when 'General & Administrative'                  then 'Operating Expenses'
                          when 'License Fee Expense'                       then 'Operating Expenses'
                          when 'Property Mgmt. Expense'                    then 'Operating Expenses'
                          when 'Rental Expense'                            then 'Operating Expenses'
                          when 'Retail & Resort Ops. Expense'              then 'Operating Expenses'
                          when 'Non-Recurring Items'                       then 'Other Income / (Expense)'
                          when 'Financing Expense'                         then 'Other Income / (Expense)'
                          when 'Provision for Loan Loss'                   then 'Revenue'
                          when 'Sales and marketing'                       then 'Operating Expenses'
                          when 'Retail and resort expense'                 then 'Operating Expenses'
                          when 'Property management expense'               then 'Operating Expenses'
                          when 'General and administrative'                then 'Operating Expenses'
                          when 'Rental expense'                            then 'Operating Expenses'
                          when 'Cost reimbursement'                        then 'Operating Expenses'
                          when 'Club expense'                              then 'Operating Expenses'
                          when 'License fees'                              then 'Operating Expenses'
                          when 'Depreciation and amortization'             then 'Depreciation & Amortization'
                          when 'Income taxes'                              then 'Income Taxes'
                          when 'Provision'                                 then 'Revenue'
                          when 'Financing expense - provision'             then 'Revenue'
                          when 'Financing expense - mortgage servicing'    then 'Other Income / (Expense)'
                          when 'Interest expense'                          then 'Other Income / (Expense)'
                          when '(Losses) gains'                            then 'Other Income / (Expense)'
                          when 'Foreign currency translation adjustment'   then 'Other Income / (Expense)'
                      end as h2_key_pl
                    , case acct_pl
                          when 'Club Expense'                              then 'Operating Expenses'
                          when 'Cost Reimbursement'                        then 'Operating Expenses'
                          when 'General & Administrative'                  then 'Operating Expenses'
                          when 'License Fee Expense'                       then 'Operating Expenses'
                          when 'Property Mgmt. Expense'                    then 'Operating Expenses'
                          when 'Rental Expense'                            then 'Operating Expenses'
                          when 'Retail & Resort Ops. Expense'              then 'Operating Expenses'
                          when 'Non-Recurring Items'                       then 'Other Income / (Expense)'
                          when 'Financing Expense'                         then 'Other Income / (Expense)'
                          when 'Provision for Loan Loss'                   then 'Revenue'
                          when 'Sales and marketing'                       then 'Operating Expenses'
                          when 'Retail and resort expense'                 then 'Operating Expenses'
                          when 'Property management expense'               then 'Operating Expenses'
                          when 'General and administrative'                then 'Operating Expenses'
                          when 'Rental expense'                            then 'Operating Expenses'
                          when 'Cost reimbursement'                        then 'Operating Expenses'
                          when 'Club expense'                              then 'Operating Expenses'
                          when 'License fees'                              then 'Operating Expenses'
                          when 'Depreciation and amortization'             then 'Depreciation & Amortization'
                          when 'Income taxes'                              then 'Income Taxes'
                          when 'Provision'                                 then 'Revenue'
                          when 'Financing expense - provision'             then 'Revenue'
                          when 'Financing expense - mortgage servicing'    then 'Other Income / (Expense)'
                          when 'Interest expense'                          then 'Other Income / (Expense)'
                          when '(Losses) gains'                            then 'Other Income / (Expense)'
                          when 'Foreign currency translation adjustment'   then 'Other Income / (Expense)'
                      end as h2_acct_pl
                from prop
            )
            , pick as (
                select
                      cat.*
                    , coalesce(h2_key_gl, h2_acct_gl, h2_key_pl, h2_acct_pl) as c_h2
                    , case
                          when h2_key_gl  is not null then 'GL PL_SUB_CATEGORY_1 of the key ' || key_gl
                          when h2_acct_gl is not null then 'GL PL_SUB_CATEGORY_1 of the account ' || acct_gl
                          when h2_key_pl  is not null then 'P&L DESC_PL_CATEGORY of the key ' || key_pl
                          when h2_acct_pl is not null then 'P&L DESC_PL_CATEGORY of the account ' || acct_pl
                      end as c_source
                from cat
            )
            , cls as (
                select
                      pick.*
                    , case
                          when k_rtype = 'STATISTIC'   then 'Statistic'
                          when digit = 3               then 'Revenue'
                          when digit in (7, 8) and c_h2 = 'Revenue' then 'Revenue'
                          when digit in (4, 5, 7)      then 'Expense'
                          when digit = 8               then 'Below the Line'
                          when digit = 9               then 'Allocations & Reserves'
                          else 'Unclassified'
                      end as h1
                    , case
                          when k_rtype = 'STATISTIC'   then k_acct
                          when digit = 3               then 'Revenue'
                          when digit = 4               then 'Cost of Goods Sold'
                          when digit = 5               then 'Payroll'
                          when digit in (7, 8) and c_h2 is not null then c_h2
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype = 'STATISTIC'   then 'RECORD_TYPE STATISTIC'
                          when digit = 3               then 'digit 3 (owner Q-04)'
                          when digit = 4               then 'digit 4 (owner Q-04)'
                          when digit = 5               then 'digit 5 (owner Q-04)'
                          when digit = 9               then 'digit 9: Allocations & Reserves, H2 unclassified (section 5)'
                          when digit in (7, 8) and c_h2 = 'Revenue'
                              then 'digit ' || digit || '; ' || c_source || ': loan-loss provision is contra-revenue, H1 Revenue (owner Q-04, Q-21)'
                          when digit in (7, 8) and c_h2 is not null
                              then 'digit ' || digit || '; ' || c_source || ' (owner Q-04, Q-15)'
                          when digit in (7, 8)
                              then 'digit ' || digit || '; no single stated cost category: H2 unclassified (owner Q-15)'
                          else 'no section digit: nothing to derive'
                      end as seed_source
                from pick
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                     then 'Gross Profit'
                      when 'Cost of Goods Sold'          then 'Gross Profit'
                      when 'Payroll'                     then 'Operating'
                      when 'Operating Expenses'          then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)'    then 'Non-Operating'
                      when 'Income Taxes'                then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                     then 'Credit'
                      when 'Cost of Goods Sold'          then 'Debit'
                      when 'Payroll'                     then 'Debit'
                      when 'Operating Expenses'          then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)'    then 'Mixed'
                      when 'Income Taxes'                then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                     then 1
                      when 'Cost of Goods Sold'          then -1
                      when 'Payroll'                     then -1
                      when 'Operating Expenses'          then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'                then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , case when h1 = 'Statistic' then 'UNRATIFIED' end as aggregation_type
                , seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'BECKONS') then
        -- ====================================================================
        -- LANE BECKONS (build 26, new lane; owner Q-08, Q-09)
        -- Facts: ACTUALS, BUDGET. Key: site (LODGE_CODE, or LOCATION_NAME where
        -- none), DEPARTMENT_TITLE, ACCOUNT_NO, RECORD_TYPE.
        --   STATISTIC (AROOM, NIGHT, OROOM) -> Statistic, H2 = the code (D-38),
        --     no stated unit, UNRATIFIED.
        --   1. The key's stated iLevel mapping (ILEVELMAPPING1; constant per key,
        --      M2): Revenue - * -> Revenue; Expenses - Cost of Sales - * -> COGS;
        --      Expenses - Payroll - * -> Payroll; Expenses - Departmental Direct -
        --      *, Undist. Op-Ex - * -> Operating Expenses; Expenses - Management
        --      Fees - *, Expenses - Non-Operating - *, Interest Income - * ->
        --      Below the Line / Other Income / (Expense) (as DAVIDSON 7000 / 7100).
        --   2. Fallback (unmapped, or "Tierra Hotels Corporate EBITDA", a bucket),
        --      by account block, each proven from the account names (build 26 M2):
        --      5-digit chart: 41-49 Revenue; 54-59 COGS; 61 Payroll; 70, 74
        --        Operating Expenses; 75 (management fees, rent incentive), 76005 /
        --        76009 (interest), 85 (M&A), 91 (KSL / brand / restructuring), 94
        --        (gains / losses) Below the Line / Other Income / (Expense) (Q-08);
        --        76 depreciation / amortisation -> Depreciation & Amortization; 95
        --        income tax -> Income Taxes; 99999 suspense -> Unclassified (Q-08).
        --      Build rule (owner, pre-promotion), ahead of the mapping: a 5-digit
        --        account whose title states depreciation / amortisation -> Below
        --        the Line / Other Income / (Expense), overriding the iLevel mapping
        --        and block 76, consistent with the Chilean chart and peer lanes.
        --      7-digit Chilean chart (SAN, ATA, PAT, UNKNOWN): 41 ventas /
        --        descuentos / servicios -> Revenue; 51 costo -> COGS; 61 sueldos /
        --        remuneraciones -> Payroll; 62 gastos -> Operating Expenses, except
        --        depreciacion / amortizacion / intereses titles (not proven by the
        --        block; by title, as peers: Below the Line / Other Income /
        --        (Expense), owner stop 4); 71, 77 (non-operating results,
        --        FX, conversion) and 81 diferencia de cambio -> Below the Line /
        --        Other Income / (Expense); 81 impuestos -> Income Taxes.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , ilevelmapping1 as m1, null::varchar as m2
                from DEV_G2M_AI.STAGING.STG_BECKONS_ACTUALS
                union all
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , ilevelmapping1 as m1, null::varchar as m2
                from DEV_G2M_AI.STAGING.STG_BECKONS_BUDGET
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(m1)                                                 as m1
                    , min(m2)                                                 as m2
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , blk as (
                select
                      ext.*
                    , iff(m1 is null or m1 = 'Tierra Hotels Corporate EBITDA', null, m1) as m_stated
                    , length(k_acct) as a_len
                    , left(k_acct, 2) as a_blk
                    , upper(coalesce(account_desc, '')) as a_name
                from ext
            )
            , cls as (
                select
                      blk.*
                    , case
                          when k_rtype = 'STATISTIC'                                       then 'Statistic|' || k_acct
                          when a_len = 5 and (a_name like '%DEPRECIAT%' or a_name like '%AMORTIS%' or a_name like '%AMORTIZ%') then 'Below the Line|Other Income / (Expense)'
                          when m_stated like 'Revenue - %'                                 then 'Revenue|Revenue'
                          when m_stated like 'Expenses - Cost of Sales%'                   then 'Expense|Cost of Goods Sold'
                          when m_stated like 'Expenses - Payroll%'                         then 'Expense|Payroll'
                          when m_stated like 'Expenses - Departmental Direct%'
                            or m_stated like 'Undist. Op-Ex%'                              then 'Expense|Operating Expenses'
                          when m_stated like 'Expenses - Management Fees%'
                            or m_stated like 'Expenses - Non-Operating%'
                            or m_stated like 'Interest Income%'                            then 'Below the Line|Other Income / (Expense)'
                          when m_stated is not null                                        then 'Unclassified|UNCLASSIFIED'
                          when a_len = 5 and a_blk between '41' and '49'                   then 'Revenue|Revenue'
                          when a_len = 5 and a_blk between '54' and '59'                   then 'Expense|Cost of Goods Sold'
                          when a_len = 5 and a_blk = '61'                                  then 'Expense|Payroll'
                          when a_len = 5 and a_blk in ('70', '74')                         then 'Expense|Operating Expenses'
                          when a_len = 5 and k_acct in ('76005', '76009')                  then 'Below the Line|Other Income / (Expense)'
                          when a_len = 5 and a_blk = '76'                                  then 'Expense|Depreciation & Amortization'
                          when a_len = 5 and a_blk in ('75', '85', '91', '94')             then 'Below the Line|Other Income / (Expense)'
                          when a_len = 5 and a_blk = '95'                                  then 'Below the Line|Income Taxes'
                          when a_len = 7 and a_blk = '41'                                  then 'Revenue|Revenue'
                          when a_len = 7 and a_blk = '51'                                  then 'Expense|Cost of Goods Sold'
                          when a_len = 7 and a_blk = '61'                                  then 'Expense|Payroll'
                          when a_len = 7 and a_blk = '62' and (a_name like '%DEPRECIAC%' or a_name like '%AMORTIZAC%' or a_name like '%INTERES%') then 'Below the Line|Other Income / (Expense)'
                          when a_len = 7 and a_blk = '62'                                  then 'Expense|Operating Expenses'
                          when a_len = 7 and a_blk = '81' and a_name like 'IMPUESTO%'      then 'Below the Line|Income Taxes'
                          when a_len = 7 and a_blk in ('71', '77', '81')                   then 'Below the Line|Other Income / (Expense)'
                          else 'Unclassified|UNCLASSIFIED'
                      end as h12
                    , case
                          when k_rtype = 'STATISTIC'  then 'non-numeric ACCOUNT_NO (rooms / bed-night count): Statistic, H2 = the code (D-38)'
                          when a_len = 5 and (a_name like '%DEPRECIAT%' or a_name like '%AMORTIS%' or a_name like '%AMORTIZ%') then 'title states depreciation / amortisation: Below the Line / Other Income / (Expense), overriding the iLevel mapping and block 76 (build rule, owner pre-promotion; as the Chilean chart and peers)'
                          when m_stated is not null   then 'iLevel mapping ' || m_stated || ' (ILEVELMAPPING1; owner Q-09)'
                          when k_acct = '99999'       then 'suspense account: not classified (owner Q-08)'
                          when a_len = 7 and a_blk = '62' and (a_name like '%DEPRECIAC%' or a_name like '%AMORTIZAC%' or a_name like '%INTERES%') then 'Chilean block 62 (gastos), title states depreciation / amortisation / interest: Below the Line / Other Income / (Expense), as peers (owner stop 4)'
                          when a_len in (5, 7)        then iff(m1 is null, 'no iLevel mapping', 'iLevel bucket Tierra Hotels Corporate EBITDA') || '; account block ' || a_blk || ' of the ' || a_len || '-digit chart, proven from account names (owner Q-08, Q-09)'
                          else 'no mapping, no block: not classified'
                      end as seed_source
                from blk
            )
            , cls2 as (
                select cls.*, split_part(h12, '|', 1) as h1, split_part(h12, '|', 2) as h2 from cls
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                     then 'Gross Profit'
                      when 'Cost of Goods Sold'          then 'Gross Profit'
                      when 'Payroll'                     then 'Operating'
                      when 'Operating Expenses'          then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)'    then 'Non-Operating'
                      when 'Income Taxes'                then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                     then 'Credit'
                      when 'Cost of Goods Sold'          then 'Debit'
                      when 'Payroll'                     then 'Debit'
                      when 'Operating Expenses'          then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)'    then 'Mixed'
                      when 'Income Taxes'                then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                     then 1
                      when 'Cost of Goods Sold'          then -1
                      when 'Payroll'                     then -1
                      when 'Operating Expenses'          then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'                then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , iff(h1 = 'Statistic', 'UNRATIFIED', null)::varchar as aggregation_type
                , seed_source
            from cls2
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'HAI_HOSPITALITY') then
        -- ====================================================================
        -- LANE HAI_HOSPITALITY (build 26, new lane)
        -- Facts: INCOME_STATEMENT (both branches). Key: site (HH_MST_LOC_KEY),
        -- DEPARTMENT ~BLANK~, ACCOUNT_NUMBER, RECORD_TYPE AMOUNT.
        -- H1 / H2 from the source's stated HIERARCHY_LEVEL_1 (build 26 M1):
        --   GROSS SALES, SALES DISCOUNTS -> Revenue / Revenue (discounts are booked
        --     negative, so VALUE reduces revenue; no contra sign needed);
        --   COST OF GOODS SOLD -> Expense / Cost of Goods Sold;
        --   SALARIES AND WAGES -> Expense / Payroll (4804-000 Employee Purchases
        --     included, as the source states);
        --   OPERATING EXPENSE, PRE-OPENING EXPENSE, GENERAL ADMINISTRATION,
        --     OVERHEAD (an allocation netting to zero in the lane) -> Expense /
        --     Operating Expenses;
        --   DEPRECIATION AND AMORTIZATION EXPENSES -> Expense / Depreciation &
        --     Amortization;
        --   OTHER EXPENSES (interest), OTHER INCOME -> Below the Line / Other
        --     Income / (Expense); INCOME TAXES -> Below the Line / Income Taxes.
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , hierarchy_level_1 as m1, hierarchy_level_2 as m2
                from DEV_G2M_AI.STAGING.STG_HAI_HOSPITALITY_INCOME_STATEMENT
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(m1)                                                 as m1
                    , min(m2)                                                 as m2
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , cls as (
                select
                      ext.*
                    , case
                          when m1 in ('GROSS SALES', 'SALES DISCOUNTS')                             then 'Revenue|Revenue'
                          when m1 = 'COST OF GOODS SOLD'                                            then 'Expense|Cost of Goods Sold'
                          when m1 = 'SALARIES AND WAGES'                                            then 'Expense|Payroll'
                          when m1 in ('OPERATING EXPENSE', 'PRE-OPENING EXPENSE', 'GENERAL ADMINISTRATION', 'OVERHEAD') then 'Expense|Operating Expenses'
                          when m1 = 'DEPRECIATION AND AMORTIZATION EXPENSES'                        then 'Expense|Depreciation & Amortization'
                          when m1 in ('OTHER EXPENSES', 'OTHER INCOME')                             then 'Below the Line|Other Income / (Expense)'
                          when m1 = 'INCOME TAXES'                                                  then 'Below the Line|Income Taxes'
                          else 'Unclassified|UNCLASSIFIED'
                      end as h12
                    , iff(m1 is null, 'no HIERARCHY_LEVEL_1: not classified', 'source HIERARCHY_LEVEL_1 ' || m1 || ' / ' || coalesce(m2, '~BLANK~') || ' (build 26 M1)') as seed_source
                from ext
            )
            , cls2 as (
                select cls.*, split_part(h12, '|', 1) as h1, split_part(h12, '|', 2) as h2 from cls
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2
                , 'UNCLASSIFIED' as h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                     then 'Gross Profit'
                      when 'Cost of Goods Sold'          then 'Gross Profit'
                      when 'Payroll'                     then 'Operating'
                      when 'Operating Expenses'          then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)'    then 'Non-Operating'
                      when 'Income Taxes'                then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                     then 'Credit'
                      when 'Cost of Goods Sold'          then 'Debit'
                      when 'Payroll'                     then 'Debit'
                      when 'Operating Expenses'          then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)'    then 'Mixed'
                      when 'Income Taxes'                then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                     then 1
                      when 'Cost of Goods Sold'          then -1
                      when 'Payroll'                     then -1
                      when 'Operating Expenses'          then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'                then -1
                  end::number(2,0) as value_sign
                , null::varchar as metric_unit
                , iff(h1 = 'Statistic', 'UNRATIFIED', null)::varchar as aggregation_type
                , seed_source
            from cls2
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    elseif (:P_LANE = 'TORTUGA') then
        -- ====================================================================
        -- LANE TORTUGA (build 32, new lane)
        -- Facts: STG_TORTUGA_INCOME_STATEMENT (pacing never feeds the seeder,
        -- D-37). H1 / H2 from the source dictionary columns HIERARCHY_LEVEL_1 /
        -- _2 / _3 (D-46, owner Q-07):
        --   KPI (RECORD_TYPE STATISTIC) -> Statistic, H2 = HIERARCHY_LEVEL_2 (D-38);
        --   REVENUE -> Revenue / Revenue;
        --   EXPENSE '... - PAYROLL' -> Payroll; 'F&B - COGS' -> Cost of Goods Sold;
        --   other EXPENSE (operating, undistributed, MANAGEMENT FEES,
        --     NON-OPERATING EXPENSE) -> Operating Expenses, inside EBITDA; H3 =
        --     HIERARCHY_LEVEL_2 verbatim for MANAGEMENT FEES / NON-OPERATING
        --     EXPENSE (owner Q-07), else UNCLASSIFIED (D-11);
        --   BELOW EBITDA -> Below the Line: D&A, Income Taxes, else
        --     Other Income / (Expense); BELOW NET INCOME -> Below the Line,
        --     UNCLASSIFIED; no hierarchy -> Unclassified.
        -- KPI METRIC_UNIT null (none stated); 'ratio' on GUESTS PER ROOM;
        -- AGGREGATION_TYPE STOCK on ROOMS, KEY ROOMS, FTE (counts at a point) and
        -- GUESTS PER ROOM (a ratio; owner stop 4 Q-14),
        -- FLOW on every other KPI (monthly counts, incl. AVAILABLE ROOMS, room
        -- nights; build 32 M4).
        -- ====================================================================
        merge into DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION tgt
        using (
            with
            -- ----------------------------------------------------------------
            -- fact staging rows
            -- ----------------------------------------------------------------
            fact as (
                select source_lane, source_site_code, department, account_key, record_type
                     , asset_name, department_name, account_number, stat_account, account_desc
                     , hierarchy_level_1, hierarchy_level_2, hierarchy_level_3
                from DEV_G2M_AI.STAGING.STG_TORTUGA_INCOME_STATEMENT
            )
            -- ----------------------------------------------------------------
            -- extract: one row per five-part key, attributes by MIN()
            -- ----------------------------------------------------------------
            , ext as (
                select
                      coalesce(nullif(trim(source_lane), ''), '~BLANK~')      as k_lane
                    , coalesce(nullif(trim(source_site_code), ''), '~BLANK~') as k_site
                    , coalesce(nullif(trim(department), ''), '~BLANK~')       as k_dept
                    , coalesce(nullif(trim(account_key), ''), '~BLANK~')      as k_acct
                    , coalesce(nullif(trim(record_type), ''), '~BLANK~')      as k_rtype
                    , min(asset_name)                                         as asset_name
                    , min(department_name)                                    as department_name
                    , min(account_number)                                     as account_number
                    , min(stat_account)                                       as stat_account
                    , min(account_desc)                                       as account_desc
                    , min(hierarchy_level_1)                                  as l1
                    , min(hierarchy_level_2)                                  as l2
                    , min(hierarchy_level_3)                                  as l3
                from fact
                where 1=1
                group by 1, 2, 3, 4, 5
            )
            , cls as (
                select
                      ext.*
                    , case
                          when l1 is null                                                          then 'Unclassified'
                          when k_rtype = 'STATISTIC'                                               then 'Statistic'
                          when l1 = 'REVENUE'                                                      then 'Revenue'
                          when l1 = 'EXPENSE' and l2 in ('BELOW EBITDA', 'BELOW NET INCOME')       then 'Below the Line'
                          when l1 = 'EXPENSE'                                                      then 'Expense'
                          else 'Unclassified'
                      end as h1
                    , case
                          when l1 is null                                                          then 'UNCLASSIFIED'
                          when k_rtype = 'STATISTIC'                                               then coalesce(l2, 'UNCLASSIFIED')
                          when l1 = 'REVENUE'                                                      then 'Revenue'
                          when l2 = 'BELOW EBITDA' and l3 in ('DEPRECIATION', 'AMORTIZATION', 'DEPRECIATION & AMORTIZATION') then 'Depreciation & Amortization'
                          when l2 = 'BELOW EBITDA' and l3 in ('INCOME TAX', 'INCOME TAXES', 'NOT USED (INCOME TAX)') then 'Income Taxes'
                          when l2 = 'BELOW EBITDA'                                                 then 'Other Income / (Expense)'
                          when l2 = 'BELOW NET INCOME'                                             then 'UNCLASSIFIED'
                          when l1 = 'EXPENSE' and l3 like '% - PAYROLL'                            then 'Payroll'
                          when l1 = 'EXPENSE' and l3 = 'F&B - COGS'                                then 'Cost of Goods Sold'
                          when l1 = 'EXPENSE'                                                      then 'Operating Expenses'
                          else 'UNCLASSIFIED'
                      end as h2
                    , case
                          when k_rtype <> 'STATISTIC' and l2 in ('MANAGEMENT FEES', 'NON-OPERATING EXPENSE') then l2
                          else 'UNCLASSIFIED'
                      end as h3
                from ext
            )
            select
                  k_lane, k_site, k_dept, k_acct, k_rtype
                , asset_name, department_name, account_number, stat_account, account_desc
                , h1, h2, h3
                , 'UNCLASSIFIED' as h4
                , 'UNCLASSIFIED' as h5
                , case h2
                      when 'Revenue'                     then 'Gross Profit'
                      when 'Cost of Goods Sold'          then 'Gross Profit'
                      when 'Payroll'                     then 'Operating'
                      when 'Operating Expenses'          then 'Operating'
                      when 'Depreciation & Amortization' then 'Operating'
                      when 'Other Income / (Expense)'    then 'Non-Operating'
                      when 'Income Taxes'                then 'Non-Operating'
                  end as p_l_section
                , case h2
                      when 'Revenue'                     then 'Credit'
                      when 'Cost of Goods Sold'          then 'Debit'
                      when 'Payroll'                     then 'Debit'
                      when 'Operating Expenses'          then 'Debit'
                      when 'Depreciation & Amortization' then 'Debit'
                      when 'Other Income / (Expense)'    then 'Mixed'
                      when 'Income Taxes'                then 'Debit'
                  end as normal_balance
                , case h2
                      when 'Revenue'                     then 1
                      when 'Cost of Goods Sold'          then -1
                      when 'Payroll'                     then -1
                      when 'Operating Expenses'          then -1
                      when 'Depreciation & Amortization' then -1
                      when 'Income Taxes'                then -1
                  end::number(2,0) as value_sign
                , iff(h1 = 'Statistic' and h2 = 'GUESTS PER ROOM', 'ratio', null)::varchar as metric_unit
                , case when h1 = 'Statistic' then iff(h2 in ('ROOMS', 'KEY ROOMS', 'FTE', 'GUESTS PER ROOM'), 'STOCK', 'FLOW') end as aggregation_type
                , case
                      when h1 = 'Statistic'    then 'KPI line: Statistic, H2 = HIERARCHY_LEVEL_2 (D-38, owner build 32 Q-07)'
                      when h1 = 'Unclassified' then 'no source hierarchy: Unclassified (build 32 M1)'
                      else 'source hierarchy ' || coalesce(l1, '') || ' / ' || coalesce(l2, '') || ' / ' || coalesce(l3, '') || ' (D-46, owner build 32 Q-07)'
                  end as seed_source
            from cls
        ) src
            on  tgt.source_lane      = src.k_lane
            and tgt.source_site_code = src.k_site
            and tgt.department       = src.k_dept
            and tgt.account_key      = src.k_acct
            and tgt.record_type      = src.k_rtype
        when matched then update set
              tgt.last_seen_run_id = :P_RUN_ID
            , tgt.asset_name = iff(nullif(trim(tgt.asset_name), '') is null and nullif(trim(src.asset_name), '') is not null, src.asset_name, tgt.asset_name)  -- D-53 fill-only
            , tgt.department_name = iff(nullif(trim(tgt.department_name), '') is null and nullif(trim(src.department_name), '') is not null, src.department_name, tgt.department_name)  -- D-53 fill-only
            , tgt.account_desc = iff(nullif(trim(tgt.account_desc), '') is null and nullif(trim(src.account_desc), '') is not null, src.account_desc, tgt.account_desc)  -- D-53 fill-only
        when not matched then insert (
              source_lane, source_site_code, department, account_key, record_type
            , asset_name, department_name, account_number, stat_account, account_desc
            , h1, h2, h3, h4, h5, p_l_section, normal_balance, value_sign
            , metric_unit, aggregation_type, review_status, seed_source
            , first_seen_run_id, last_seen_run_id
        ) values (
              src.k_lane, src.k_site, src.k_dept, src.k_acct, src.k_rtype
            , src.asset_name, src.department_name, src.account_number, src.stat_account, src.account_desc
            , src.h1, src.h2, src.h3, src.h4, src.h5, src.p_l_section, src.normal_balance, src.value_sign
            , src.metric_unit, src.aggregation_type, 'UNREVIEWED', src.seed_source
            , :P_RUN_ID, :P_RUN_ID
        );

    else
        raise e_lane;
    end if;

    v_after := (select count(*) from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane = :P_LANE);
    return 'XREF_ACCOUNT_CLASSIFICATION lane=' || :P_LANE || ' keys=' || v_after || ' inserted=' || (v_after - v_before);
end;
$$;
