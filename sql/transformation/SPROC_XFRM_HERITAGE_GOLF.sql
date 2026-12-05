CREATE OR REPLACE PROCEDURE DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_HERITAGE_GOLF(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_XFRM_HERITAGE_GOLF
-- Builds the five transformation streams for lane HERITAGE_GOLF from one join (D-23):
--   XFRM_HERITAGE_GOLF_INCOME_STATEMENT   H1 Revenue, Expense, Below the Line,
--                                 Allocations & Reserves
--   XFRM_HERITAGE_GOLF_BALANCE_SHEET      H1 Balance Sheet
--   XFRM_HERITAGE_GOLF_OPERATING_METRICS  H1 Statistic
--   XFRM_HERITAGE_GOLF_PACING             routed on source, own columns (D-24)
--   XFRM_HERITAGE_GOLF_UNKNOWN            H1 Unclassified, or category unresolved
-- Fact rows: the three fact staging tables, joined once to the classification
-- on the five-part key, sentinel-coalesced identically to the seeder.
-- Category (section 6), row by row:
--   TR12_DATA         SCENARIO ACT, PY ACT -> ACTUAL (Q-06)
--   FORECAST_ANAPLAN  SCENARIO KFCST FINAL -> FORECAST (M1)
--   ROUNDS_DETAIL     by SOURCE_TABLE -> ACTUAL, every row (owner Q-07)
--   anything else unresolved
-- Pacing: the lane has no pacing or pickup source (M1). XFRM_HERITAGE_GOLF_PACING is
-- built empty with RUN_ID, SOURCE_LANE, SOURCE_TABLE so the stream exists.
-- SCENARIO is carried verbatim; category never replaces it (D-17).
-- SOURCE_AMOUNT and STAT_VALUE unchanged.
-- No filter, no aggregation. The scratch table is dropped before return.
-- Built from the lane-independent text of SPROC_XFRM_PEREGRINE_RESORTS.
-- Build 15 (D-50, owner Q-03): VALUE follows the staged SOURCE_SIGN_CONVENTION:
--   DEBIT -SOURCE_AMOUNT, PROFIT SOURCE_AMOUNT, PRESENTED SOURCE_AMOUNT x
--   VALUE_SIGN; null wherever VALUE_SIGN is null. This lane: PROFIT (FORECAST_ANAPLAN; VALUE = SOURCE_AMOUNT), PRESENTED (TR12_DATA, ROUNDS_DETAIL, BUDGET_BY_CLUB).
--   SOURCE_SIGN_CONVENTION and its source are carried on every stream.
-- Build 15: BUDGET_BY_CLUB fact (owner, stop 1), SCENARIO FINAL: Budget Amount
--   -> BUDGET. D-48 (owner Q-08): within FORECAST_ANAPLAN the latest FILE_DATE
--   wins per entity + month + scenario; an older file's rows count only for
--   entity-months the latest file lacks; losers to UNKNOWN as DUPLICATE_DETAIL,
--   keeping H1-H5.
-- Build 16: source-table literals use the new CLN.BOX_INVESTMENT_DATA names
-- (CLN_UTIL_TABLE_MAP); same tables, same rows, logic unchanged.
-- Build 19 (owner Q-03): STG_HERITAGE_GOLF_MEMBERSHIP_MONTHLY added; category BUDGET.
--   D-48: where FIN_BUDGET_MONTHLY carries the same club, month and account
--   (the 999-94xxx / 95xxx member accounts), the budget row wins and the
--   membership row goes to UNKNOWN as DUPLICATE_DETAIL. 'Ending Member Count'
--   (no account) has no twin and stays in operating metrics.
-- ============================================================================
declare
    v_is  integer;
    v_bs  integer;
    v_om  integer;
    v_pc  integer;
    v_un  integer;
begin
    create or replace temporary table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS as
    with
    -- ------------------------------------------------------------------------
    -- CLASSIFICATION SOURCE: swap to the master at promotion
    -- ------------------------------------------------------------------------
    cls as (
        select
              source_lane
            , source_site_code
            , department
            , account_key
            , record_type
            , h1
            , h2
            , h3
            , h4
            , h5
            , p_l_section
            , normal_balance
            , value_sign
            , metric_unit
            , aggregation_type
        from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION
    )
    -- ------------------------------------------------------------------------
    -- fact staging rows
    -- ------------------------------------------------------------------------
    , fact as (
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table
             , source_sign_convention, source_sign_convention_source, file_date
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_TR12_DATA
        union all
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table
             , source_sign_convention, source_sign_convention_source, file_date
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_FORECAST_ANAPLAN
        union all
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table
             , source_sign_convention, source_sign_convention_source, file_date
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_ROUNDS_DETAIL
        union all
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table
             , source_sign_convention, source_sign_convention_source, file_date
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_BUDGET_BY_CLUB
        union all
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table
             , source_sign_convention, source_sign_convention_source, file_date
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_MEMBERSHIP_MONTHLY
    )
    -- ------------------------------------------------------------------------
    -- club + month + account the budget carries (D-48, build 19)
    -- ------------------------------------------------------------------------
    , bud_key as (
        select distinct source_site_code as b_site, period_end as b_period, account_key as b_acct
        from DEV_G2M_AI.STAGING.STG_HERITAGE_GOLF_BUDGET_BY_CLUB
    )
    -- ------------------------------------------------------------------------
    -- category, row by row
    -- ------------------------------------------------------------------------
    , cat as (
        select
              fact.*
            , case
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY'
                       and fact.scenario in ('ACT', 'PY ACT')
                      then 'ACTUAL'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
                       and fact.scenario = 'KFCST FINAL'
                      then 'FORECAST'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'
                      then 'ACTUAL'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY'
                       and fact.scenario = 'FINAL: Budget Amount'
                      then 'BUDGET'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'
                      then 'BUDGET'
              end as category
            , case
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY' then fact.source_table
                  else coalesce(fact.scenario, '~BLANK~')
              end as category_input
            , (fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'
               and fact.file_date < max(iff(fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS', fact.file_date, null))
                                      over (partition by fact.source_table, fact.source_site_code, fact.period_end, fact.scenario)
               or (fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'
                   and bud_key.b_acct is not null))::boolean as d48_loses
        from fact
        left join bud_key
            on  bud_key.b_site   = fact.source_site_code
            and bud_key.b_period = fact.period_end
            and bud_key.b_acct   = fact.account_key
        where 1=1
    )
    -- ------------------------------------------------------------------------
    -- the one join to the classification
    -- ------------------------------------------------------------------------
    select
          :P_RUN_ID::varchar                                   as run_id
        , cat.source_lane::varchar                             as source_lane
        , cat.source_site_code::varchar                        as source_site_code
        , cat.asset_name::varchar                              as asset_name
        , cat.department::varchar                              as department
        , cat.department_name::varchar                         as department_name
        , cat.account_number::varchar                          as account_number
        , cat.stat_account::varchar                            as stat_account
        , cat.account_key::varchar                             as account_key
        , cat.record_type::varchar                             as record_type
        , cat.record_type_source::varchar                      as record_type_source
        , cat.stat_unit_family::varchar                        as stat_unit_family
        , cat.account_desc::varchar                            as account_desc
        , cat.period_end::date                                 as period_end
        , cat.category::varchar                                as category
        , cat.scenario::varchar                                as scenario
        , cls.h1::varchar                                      as h1
        , cls.h2::varchar                                      as h2
        , cls.h3::varchar                                      as h3
        , cls.h4::varchar                                      as h4
        , cls.h5::varchar                                      as h5
        , cls.p_l_section::varchar                             as p_l_section
        , cls.normal_balance::varchar                          as normal_balance
        , cat.is_subtotal::boolean                             as is_subtotal
        , cat.subtotal_source::varchar                         as subtotal_source
        , cat.source_amount::float                             as source_amount
        , cat.stat_value::float                                as stat_value
        , cat.source_line_key::varchar                         as source_line_key
        , cat.source_table::varchar                            as source_table
        , cls.value_sign::number(2,0)                          as value_sign
        , (case
              when cls.value_sign is null                          then null
              when cat.source_sign_convention = 'DEBIT'            then -cat.source_amount
              when cat.source_sign_convention = 'PROFIT'           then cat.source_amount
              else cat.source_amount * cls.value_sign
          end)::float                                   as value
        , cls.metric_unit::varchar                             as metric_unit
        , cat.source_sign_convention::varchar                  as source_sign_convention
        , cat.source_sign_convention_source::varchar           as source_sign_convention_source
        , cls.aggregation_type::varchar                        as aggregation_type
        , case
              when cat.d48_loses                                    then 'DUPLICATE_DETAIL'
              when cls.h1 is null and cat.category is not null then 'NOT_IN_MASTER'  -- N-77
              when cls.h1 = 'Unclassified' and cat.category is null then 'BOTH'
              when cls.h1 = 'Unclassified'                          then 'UNCLASSIFIED_ACCOUNT'
              when cat.category is null                             then 'UNRESOLVED_CATEGORY'
          end::varchar                                         as unknown_reason
        , case
              when cat.category is null then cat.category_input
          end::varchar                                         as unresolved_category_value
    from cat
    left join cls
        on  cls.source_lane      = coalesce(nullif(trim(cat.source_lane), ''), '~BLANK~')
        and cls.source_site_code = coalesce(nullif(trim(cat.source_site_code), ''), '~BLANK~')
        and cls.department       = coalesce(nullif(trim(cat.department), ''), '~BLANK~')
        and cls.account_key      = coalesce(nullif(trim(cat.account_key), ''), '~BLANK~')
        and cls.record_type      = coalesce(nullif(trim(cat.record_type), ''), '~BLANK~')
    where 1=1;

    -- ------------------------------------------------------------------------
    -- income statement
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_INCOME_STATEMENT as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS
    where 1=1
      and unknown_reason is null
      and h1 in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves');

    -- ------------------------------------------------------------------------
    -- balance sheet
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_BALANCE_SHEET as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Balance Sheet';

    -- ------------------------------------------------------------------------
    -- operating metrics
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_OPERATING_METRICS as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Statistic';

    -- ------------------------------------------------------------------------
    -- unknown: H1-H5 kept where the account resolved, nulled where it did not
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_UNKNOWN as
    select
          run_id, source_lane, source_site_code, asset_name, department, department_name
        , account_number, stat_account, account_key, record_type, record_type_source
        , stat_unit_family, account_desc, period_end, category, scenario
        , iff(h1 = 'Unclassified', null, h1)::varchar as h1
        , iff(h1 = 'Unclassified', null, h2)::varchar as h2
        , iff(h1 = 'Unclassified', null, h3)::varchar as h3
        , iff(h1 = 'Unclassified', null, h4)::varchar as h4
        , iff(h1 = 'Unclassified', null, h5)::varchar as h5
        , p_l_section, normal_balance, is_subtotal, subtotal_source
        , source_amount, stat_value, source_line_key, source_table
        , value_sign, value, metric_unit, aggregation_type
        , source_sign_convention, source_sign_convention_source
        , unknown_reason, unresolved_category_value
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS
    where 1=1
      and (unknown_reason is not null
           or h1 is null
           or h1 not in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves', 'Balance Sheet', 'Statistic'));

    -- ------------------------------------------------------------------------
    -- pacing: the lane has no pacing source (M1); the stream is built empty
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_PACING (
          run_id        varchar
        , source_lane   varchar
        , source_table  varchar
    );

    drop table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_HERITAGE_GOLF_ROWS;

    v_is := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_INCOME_STATEMENT);
    v_bs := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_BALANCE_SHEET);
    v_om := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_OPERATING_METRICS);
    v_pc := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_PACING);
    v_un := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_UNKNOWN);
    return 'XFRM_HERITAGE_GOLF is=' || v_is || ' bs=' || v_bs || ' om=' || v_om || ' pacing=' || v_pc || ' unknown=' || v_un;
end;
$$;
