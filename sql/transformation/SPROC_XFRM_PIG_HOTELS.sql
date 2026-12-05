CREATE OR REPLACE PROCEDURE DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_PIG_HOTELS(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_XFRM_PIG_HOTELS
-- Builds the five transformation streams for lane PIG_HOTELS from one join (D-23):
--   XFRM_PIG_HOTELS_INCOME_STATEMENT   H1 Revenue, Expense, Below the Line,
--                                 Allocations & Reserves
--   XFRM_PIG_HOTELS_BALANCE_SHEET      H1 Balance Sheet
--   XFRM_PIG_HOTELS_OPERATING_METRICS  H1 Statistic
--   XFRM_PIG_HOTELS_PACING             routed on source, own columns (D-24)
--   XFRM_PIG_HOTELS_UNKNOWN            H1 Unclassified, or category unresolved
-- Fact rows joined once to the classification on the five-part key,
-- sentinel-coalesced identically to the seeder.
-- Build 21 (D-44): the P&L fact (STG_PIG_HOTELS_PL_MONTHLY) is added; the lane was
--   pacing-only (build 14 Q-06). Category, row by row, from the branch
--   (MEASURE_COLUMN): ACTUAL -> ACTUAL, FORECAST -> FORECAST; anything else
--   unresolved. No D-48 rule. VALUE = SOURCE_AMOUNT x VALUE_SIGN (PRESENTED,
--   D-50). The pacing statement is build 14's, unchanged.
-- Built from the lane-independent text of SPROC_XFRM_DAVIDSON.
-- SCENARIO is carried verbatim; category never replaces it (D-17).
-- No filter, no aggregation. The scratch table is dropped before return.
-- ============================================================================
declare
    v_is  integer;
    v_bs  integer;
    v_om  integer;
    v_pc  integer;
    v_un  integer;
begin
    create or replace temporary table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS as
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
             , is_subtotal, subtotal_source, source_line_key, source_table, measure_column
        from DEV_G2M_AI.STAGING.STG_PIG_HOTELS_PL_MONTHLY
    )
    -- ------------------------------------------------------------------------
    -- category, row by row
    -- ------------------------------------------------------------------------
    , cat as (
        select
              fact.*
            , case
                  when fact.measure_column = 'ACTUAL'   then 'ACTUAL'
                  when fact.measure_column = 'FORECAST' then 'FORECAST'
                  when fact.measure_column = 'BUDGET'   then 'BUDGET'
              end as category
            , coalesce(fact.measure_column, '~BLANK~') as category_input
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
        , (cat.source_amount * cls.value_sign)::float          as value
        , cls.metric_unit::varchar                             as metric_unit
        , cls.aggregation_type::varchar                        as aggregation_type
        , case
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
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_INCOME_STATEMENT as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS
    where 1=1
      and unknown_reason is null
      and h1 in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves');

    -- ------------------------------------------------------------------------
    -- balance sheet
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_BALANCE_SHEET as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Balance Sheet';

    -- ------------------------------------------------------------------------
    -- operating metrics
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_OPERATING_METRICS as
    select *
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS
    where 1=1
      and unknown_reason is null
      and h1 = 'Statistic';

    -- ------------------------------------------------------------------------
    -- unknown: H1-H5 kept where the account resolved, nulled where it did not
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_UNKNOWN as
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
        , unknown_reason, unresolved_category_value
    from DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS
    where 1=1
      and (unknown_reason is not null
           or h1 is null
           or h1 not in ('Revenue', 'Expense', 'Below the Line', 'Allocations & Reserves', 'Balance Sheet', 'Statistic'));

    -- ------------------------------------------------------------------------
    -- pacing: routed on source, own columns (D-24), never classified; the
    -- union of the lane's pace tables, a typed null where a table lacks a column
    -- ------------------------------------------------------------------------
    create or replace table DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_PACING as
    select
          :P_RUN_ID::varchar as run_id
        , source_lane::varchar as source_lane
        , source_table::varchar as source_table
        , source_folder::varchar as source_folder
        , property_name::varchar as property_name
        , snapshot_date::date as snapshot_date
        , hotel_name::varchar as hotel_name
        , stay_month::date as stay_month
        , stay_month_label::varchar as stay_month_label
        , market_segment::varchar as market_segment
        , today_rooms_commit::number(38,12) as today_rooms_commit
        , today_room_revenue_commit::number(38,12) as today_room_revenue_commit
        , today_rooms_commit_pickup_7_day::number(38,12) as today_rooms_commit_pickup_7_day
        , today_room_revenue_commit_pickup_7_day::number(38,12) as today_room_revenue_commit_pickup_7_day
        , stly_date_rooms_commit::number(38,12) as stly_date_rooms_commit
        , stly_date_room_revenue_commit::number(38,12) as stly_date_room_revenue_commit
        , stly_date_rooms_commit_pickup_7_day::number(38,12) as stly_date_rooms_commit_pickup_7_day
        , stly_date_room_revenue_commit_pickup_7_day::number(38,12) as stly_date_room_revenue_commit_pickup_7_day
        , final_ly_date_rooms_commit::number(38,12) as final_ly_date_rooms_commit
        , final_ly_date_room_revenue_commit::number(38,12) as final_ly_date_room_revenue_commit
        , final_ly_date_rooms_commit_pickup_7_day::number(38,12) as final_ly_date_rooms_commit_pickup_7_day
        , final_ly_date_room_revenue_commit_pickup_7_day::number(38,12) as final_ly_date_room_revenue_commit_pickup_7_day
        , st2y_date_rooms_commit::number(38,12) as st2y_date_rooms_commit
        , st2y_date_room_revenue_commit::number(38,12) as st2y_date_room_revenue_commit
        , st2y_date_rooms_commit_pickup_7_day::number(38,12) as st2y_date_rooms_commit_pickup_7_day
        , st2y_date_room_revenue_commit_pickup_7_day::number(38,12) as st2y_date_room_revenue_commit_pickup_7_day
        , today_vs_stly_date_rooms_commit_diff::number(38,12) as today_vs_stly_date_rooms_commit_diff
        , today_vs_stly_date_rooms_commit_change::number(38,12) as today_vs_stly_date_rooms_commit_change
        , today_vs_stly_date_room_revenue_commit_diff::number(38,12) as today_vs_stly_date_room_revenue_commit_diff
        , today_vs_stly_date_room_revenue_commit_change::number(38,12) as today_vs_stly_date_room_revenue_commit_change
        , today_vs_stly_date_rooms_commit_pickup_7_day_diff::number(38,12) as today_vs_stly_date_rooms_commit_pickup_7_day_diff
        , today_vs_stly_date_rooms_commit_pickup_7_day_change::number(38,12) as today_vs_stly_date_rooms_commit_pickup_7_day_change
        , today_vs_stly_date_room_revenue_commit_pickup_7_day_diff::number(38,12) as today_vs_stly_date_room_revenue_commit_pickup_7_day_diff
        , today_vs_stly_date_room_revenue_commit_pickup_7_day_change::number(38,12) as today_vs_stly_date_room_revenue_commit_pickup_7_day_change
        , today_vs_final_ly_date_rooms_commit_diff::number(38,12) as today_vs_final_ly_date_rooms_commit_diff
        , today_vs_final_ly_date_rooms_commit_change::number(38,12) as today_vs_final_ly_date_rooms_commit_change
        , today_vs_final_ly_date_room_revenue_commit_diff::number(38,12) as today_vs_final_ly_date_room_revenue_commit_diff
        , today_vs_final_ly_date_room_revenue_commit_change::number(38,12) as today_vs_final_ly_date_room_revenue_commit_change
        , today_vs_final_ly_date_rooms_commit_pickup_7_day_diff::number(38,12) as today_vs_final_ly_date_rooms_commit_pickup_7_day_diff
        , today_vs_final_ly_date_rooms_commit_pickup_7_day_change::number(38,12) as today_vs_final_ly_date_rooms_commit_pickup_7_day_change
        , today_vs_final_ly_date_room_revenue_commit_pickup_7_day_diff::number(38,12) as today_vs_final_ly_date_room_revenue_commit_pickup_7_day_diff
        , today_vs_final_ly_date_room_revenue_commit_pickup_7_day_change::number(38,12) as today_vs_final_ly_date_room_revenue_commit_pickup_7_day_change
        , today_vs_st2y_date_rooms_commit_diff::number(38,12) as today_vs_st2y_date_rooms_commit_diff
        , today_vs_st2y_date_rooms_commit_change::number(38,12) as today_vs_st2y_date_rooms_commit_change
        , today_vs_st2y_date_room_revenue_commit_diff::number(38,12) as today_vs_st2y_date_room_revenue_commit_diff
        , today_vs_st2y_date_room_revenue_commit_change::number(38,12) as today_vs_st2y_date_room_revenue_commit_change
        , today_vs_st2y_date_rooms_commit_pickup_7_day_diff::number(38,12) as today_vs_st2y_date_rooms_commit_pickup_7_day_diff
        , today_vs_st2y_date_rooms_commit_pickup_7_day_change::number(38,12) as today_vs_st2y_date_rooms_commit_pickup_7_day_change
        , today_vs_st2y_date_room_revenue_commit_pickup_7_day_diff::number(38,12) as today_vs_st2y_date_room_revenue_commit_pickup_7_day_diff
        , today_vs_st2y_date_room_revenue_commit_pickup_7_day_change::number(38,12) as today_vs_st2y_date_room_revenue_commit_pickup_7_day_change
        , file_date::timestamp_tz as file_date
        , source_file_path::varchar as source_file_path
        , source_row_number::number(38,0) as source_row_number
    from DEV_G2M_AI.STAGING.STG_PIG_HOTELS_PACE_THIS_YEAR
    where 1=1
    union all
    select
          :P_RUN_ID::varchar as run_id
        , source_lane::varchar
        , source_table::varchar
        , source_folder::varchar
        , property_name::varchar
        , snapshot_date::date
        , hotel_name::varchar
        , stay_month::date
        , stay_month_label::varchar
        , market_segment::varchar
        , today_rooms_commit::number(38,12)
        , today_room_revenue_commit::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , stly_date_rooms_commit::number(38,12)
        , stly_date_room_revenue_commit::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , final_ly_date_rooms_commit::number(38,12)
        , final_ly_date_room_revenue_commit::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , st2y_date_rooms_commit::number(38,12)
        , st2y_date_room_revenue_commit::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , today_vs_stly_date_rooms_commit_diff::number(38,12)
        , today_vs_stly_date_rooms_commit_change::number(38,12)
        , today_vs_stly_date_room_revenue_commit_diff::number(38,12)
        , today_vs_stly_date_room_revenue_commit_change::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , today_vs_final_ly_date_rooms_commit_diff::number(38,12)
        , today_vs_final_ly_date_rooms_commit_change::number(38,12)
        , today_vs_final_ly_date_room_revenue_commit_diff::number(38,12)
        , today_vs_final_ly_date_room_revenue_commit_change::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , today_vs_st2y_date_rooms_commit_diff::number(38,12)
        , today_vs_st2y_date_rooms_commit_change::number(38,12)
        , today_vs_st2y_date_room_revenue_commit_diff::number(38,12)
        , today_vs_st2y_date_room_revenue_commit_change::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , null::number(38,12)
        , file_date::timestamp_tz
        , source_file_path::varchar
        , source_row_number::number(38,0)
    from DEV_G2M_AI.STAGING.STG_PIG_HOTELS_PACE_NEXT_YEAR
    where 1=1;

    drop table DEV_G2M_AI.TRANSFORMATION.TMP_XFRM_PIG_HOTELS_ROWS;

    v_is := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_INCOME_STATEMENT);
    v_bs := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_BALANCE_SHEET);
    v_om := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_OPERATING_METRICS);
    v_pc := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_PACING);
    v_un := (select count(*) from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_UNKNOWN);
    return 'XFRM_PIG_HOTELS is=' || v_is || ' bs=' || v_bs || ' om=' || v_om || ' pacing=' || v_pc || ' unknown=' || v_un;
end;
$$;
