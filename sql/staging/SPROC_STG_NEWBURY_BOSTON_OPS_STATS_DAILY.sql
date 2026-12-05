CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_NEWBURY_BOSTON_OPS_STATS_DAILY(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_NEWBURY_BOSTON_OPS_STATS_DAILY  (build 30)
-- Builds STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY from
-- CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY, which replaces
-- CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_ACTUAL / _BUDGET / _FORECAST (proved line
-- for line, build 30 M1 b).
-- Identity form: long. count(source) = count(staged). The source shape is kept:
-- one row per hotel, stay date, LINE_ITEM and snapshot, with ACTUAL_AMOUNT,
-- BUDGET_AMOUNT and FORECAST_AMOUNT side by side. Transformation emits one fact
-- row per non-null ACTUAL / BUDGET cell and one pacing row per non-null
-- FORECAST cell (owner Q-04); every source row has at least one (M1 b).
-- Lossless: no filter, no aggregation, no repair. Every raw column verbatim.
-- Key (D-06): no account or stat account; LINE_ITEM is the source's own line
-- identifier, so SOURCE_ITEM_ID = LINE_ITEM and ACCOUNT_KEY = LINE_ITEM
-- (REVENUE, ROOMS; owner Q-03). Site = HOTEL_ID as written (owner Q-11).
-- RECORD_TYPE derived (D-07), recorded in RECORD_TYPE_SOURCE: LINE_ITEM ROOMS
-- is a count -> STATISTIC; REVENUE is money -> AMOUNT; any other value is
-- carried upper-cased as stated, unnormalised.
-- SOURCE_SIGN_CONVENTION PRESENTED (D-50), as the tables it replaces.
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY
    )
    -- ------------------------------------------------------------------------
    -- cleaned key inputs
    -- ------------------------------------------------------------------------
    , cln as (
        select
              src.*
            , nullif(trim(src.hotel_id), '')        as c_site
            , null::varchar                         as c_acct
            , null::varchar                         as c_stat
            , nullif(trim(src.line_item), '')       as c_item
            , upper(trim(src.line_item))            as c_line
        from src
    )
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'NEWBURY_BOSTON'::varchar                                                    as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY'::varchar  as source_table
        , cln.c_site::varchar                                                   as source_site_code
        , cln.portfolio_name::varchar                                           as asset_name
        , null::varchar                                                         as department
        , null::varchar                                                         as department_name
        , null::varchar                                                         as account_number
        , null::varchar                                                         as stat_account
        , cln.c_item::varchar                                                   as source_item_id
        , coalesce(cln.c_acct, cln.c_stat, cln.c_item, '~BLANK~')::varchar      as account_key
        , case cln.c_line
              when 'ROOMS'   then 'STATISTIC'
              when 'REVENUE' then 'AMOUNT'
              else cln.c_line
          end::varchar                                                          as record_type
        , ('LINE_ITEM ' || coalesce(cln.line_item, '~BLANK~') || ': ROOMS -> STATISTIC, REVENUE -> AMOUNT (derived, build 30 Q-03)')::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , null::varchar                                                         as account_desc
        , cln.stay_date::date                                                   as period_end
        , 'PRESENTED'::varchar                                                  as source_sign_convention
        , 'statistic values as stated; no money sign (build 15 M1, D-50; build 30)'::varchar as source_sign_convention_source
        , false::boolean                                                        as is_subtotal
        , 'source gives no way to tell'::varchar                                as subtotal_source
        -- --------------------------------------------------------------------
        -- raw source columns, verbatim
        -- --------------------------------------------------------------------
        , cln.source_folder
        , cln.portfolio_name
        , cln.hotel_id
        , cln.stay_date
        , cln.line_item
        , cln.snapshot_date
        , cln.is_latest_snapshot
        , cln.actual_amount
        , cln.budget_amount
        , cln.forecast_amount
        , cln.forecast_version
        , cln.actual_report_date
        , cln.budget_report_date
        , cln.actual_file_date
        , cln.budget_file_date
        , cln.forecast_file_date
        , cln.actual_source_file_path
        , cln.actual_source_row_number
        , cln.budget_source_file_path
        , cln.budget_source_row_number
        , cln.forecast_source_file_path
        , cln.forecast_source_row_number
    from cln
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY);
    return 'STG_NEWBURY_BOSTON_OPS_STATS_DAILY rows=' || v_rows;
end;
$$;
