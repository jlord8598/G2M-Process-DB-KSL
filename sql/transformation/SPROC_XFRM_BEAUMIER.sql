CREATE OR REPLACE PROCEDURE DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_BEAUMIER(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_XFRM_BEAUMIER
-- Builds the five transformation streams for lane BEAUMIER from one join (D-23):
--   XFRM_BEAUMIER_INCOME_STATEMENT   H1 Revenue, Expense, Below the Line,
--                                 Allocations & Reserves
--   XFRM_BEAUMIER_BALANCE_SHEET      H1 Balance Sheet
--   XFRM_BEAUMIER_OPERATING_METRICS  H1 Statistic
--   XFRM_BEAUMIER_PACING             routed on source, own columns (D-24)
--   XFRM_BEAUMIER_UNKNOWN            H1 Unclassified, or category unresolved
-- Fact rows joined once to the classification on the five-part key,
-- sentinel-coalesced identically to the seeder.
-- Category (section 6), row by row, from table and scenario (owner Q-07):
--   BP:     BP -> BUDGET; Forecast, Last Fcst, Downgraded Fcst -> FORECAST
--   BUDGET: Budget -> BUDGET; Prior Year -> ACTUAL
--   anything else unresolved.
-- Pacing: CANCELLATIONS, own columns, AS_OF_DATE = BUSINESS_DATE.
-- SCENARIO is carried verbatim; category never replaces it (D-17).
-- SOURCE_AMOUNT and STAT_VALUE unchanged.
-- No filter, no aggregation. The scratch table is dropped before return.
-- Built from the lane-independent text of SPROC_XFRM_PEREGRINE_RESORTS.
-- Build 15 (D-50, owner Q-03): VALUE follows the staged SOURCE_SIGN_CONVENTION:
--   DEBIT -SOURCE_AMOUNT, PROFIT SOURCE_AMOUNT, PRESENTED SOURCE_AMOUNT x
--   VALUE_SIGN; null wherever VALUE_SIGN is null. This lane: PROFIT (BP, BUDGET; VALUE = SOURCE_AMOUNT).
--   SOURCE_SIGN_CONVENTION and its source are carried on every stream.
-- Build 15: CURRENCY_CODE per hotel carried from staging (Q-06, N-19). D-48
--   (owner Q-08): within BP the latest FILE_DATE wins per entity + month +
--   scenario; older-file rows count only for entity-months the latest file
--   lacks; losers to UNKNOWN as DUPLICATE_DETAIL, keeping H1-H5.
-- Build 16: source-table literals use the new CLN.BOX_INVESTMENT_DATA names
-- (CLN_UTIL_TABLE_MAP); same tables, same rows, logic unchanged.
-- Build 23 (D-44 rebuild, 2027 budget add-on): STG_BEAUMIER_BUDGET_USALI and
--   STG_BEAUMIER_OPS_STATS added to the fact rows, category BUDGET from the
--   source table (owner Q-14, Q-17); USALI PROFIT (Q-16); OPS_STATS rows are
--   STATISTIC and route to operating metrics. No overlap with the 2025-26
--   budget, so no D-48 rule (M1). Existing rows and the BP rule unchanged.
-- ============================================================================
declare
    v_is  integer;
    v_bs  integer;
    v_om  integer;
    v_pc  integer;
    v_un  integer;
begin
    create or replace temporary table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS as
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
             , is_subtotal, subtotal_source, source_line_key, source_table, null::varchar as measure_column
             , source_sign_convention, source_sign_convention_source, currency_code, file_date
        from DEV_G2M_AI.STAGING.STG_BEAUMIER_BP
        union all
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table, null::varchar as measure_column
             , source_sign_convention, source_sign_convention_source, currency_code, file_date
        from DEV_G2M_AI.STAGING.STG_BEAUMIER_BUDGET
        union all
        -- build 23 (D-44): the 2027 USALI budget
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table, source_measure as measure_column
             , source_sign_convention, source_sign_convention_source, currency_code, file_date
        from DEV_G2M_AI.STAGING.STG_BEAUMIER_BUDGET_USALI
        union all
        -- build 23 (D-44): the 2027 operating statistics (owner Q-14)
        select source_lane, source_site_code, asset_name, department, department_name
             , account_number, stat_account, account_key, record_type, record_type_source
             , stat_unit_family, account_desc, period_end, scenario, source_amount, stat_value
             , is_subtotal, subtotal_source, source_line_key, source_table, source_measure as measure_column
             , source_sign_convention, source_sign_convention_source, currency_code, file_date
        from DEV_G2M_AI.STAGING.STG_BEAUMIER_OPS_STATS
    )
    -- ------------------------------------------------------------------------
    -- category, row by row
    -- ------------------------------------------------------------------------
    , cat as (
        select
              fact.*
            , case
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS' and fact.scenario = 'BP'
                      then 'BUDGET'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS' and fact.scenario in ('Forecast', 'Last Fcst', 'Downgraded Fcst')
                      then 'FORECAST'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY' and fact.scenario = 'Budget'
                      then 'BUDGET'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY' and fact.scenario = 'Prior Year'
                      then 'ACTUAL'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI'
                      then 'BUDGET'
                  when fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_OPS_STATS_MONTHLY'
                      then 'BUDGET'
              end as category
            , coalesce(fact.scenario, '~BLANK~') as category_input
            , (fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS'
               and fact.file_date < max(iff(fact.source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS', fact.file_date, null))
                                      over (partition by fact.source_table, fact.source_site_code, fact.period_end, fact.scenario))::boolean as d48_loses
        from fact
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
        , cat.currency_code::varchar                           as currency_code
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
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS
    where 1=1
      and unknown_reason is null
      and h1 in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves');

    -- ------------------------------------------------------------------------
    -- balance sheet
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Balance Sheet';

    -- ------------------------------------------------------------------------
    -- operating metrics
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Statistic';

    -- ------------------------------------------------------------------------
    -- unknown: H1-H5 kept where the account resolved, nulled where it did not
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN as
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
        , source_sign_convention, source_sign_convention_source, currency_code
        , unknown_reason, unresolved_category_value
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS
    where 1=1
      and (unknown_reason is not null
           or h1 is null
           or h1 not in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves', 'Balance Sheet', 'Statistic'));

    -- ------------------------------------------------------------------------
    -- pacing: routed on source, own columns (D-24), never classified
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_PACING as
    select
          :P_RUN_ID::varchar as run_id
        , source_lane
        , source_table
        , business_date::date as as_of_date
        , 'BUSINESS_DATE'::varchar as as_of_source
        , source_folder
        , property_name
        , report_type
        , hotel_name
        , currency
        , business_date
        , stay_month
        , occupancy
        , rooms_revenue
        , occupancy_n_1
        , rooms_revenue_n_1
        , occupancy_n_2
        , rooms_revenue_n_2
        , occupancy_n_3
        , rooms_revenue_n_3
        , occupancy_n_4
        , rooms_revenue_n_4
        , occupancy_n_5
        , rooms_revenue_n_5
        , file_date
        , source_file_path
        , source_row_number
    from DEV_G2M_AI.STAGING.STG_BEAUMIER_CANCELLATIONS
    where 1=1;

    drop table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_BEAUMIER_ROWS;

    v_is := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT);
    v_bs := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET);
    v_om := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS);
    v_pc := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_PACING);
    v_un := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN);
    return 'XFRM_BEAUMIER is=' || v_is || ' bs=' || v_bs || ' om=' || v_om || ' pacing=' || v_pc || ' unknown=' || v_un;
end;
$$;
