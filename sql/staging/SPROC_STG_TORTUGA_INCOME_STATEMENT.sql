CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_TORTUGA_INCOME_STATEMENT(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_TORTUGA_INCOME_STATEMENT  (build 32, new lane)
-- Builds STAGING.STG_TORTUGA_INCOME_STATEMENT from
-- CLN.DATA_SHARE.CLN_TORTUGA_INCOME_STATEMENT. Fact table.
-- Identity form: long. Every source row fills exactly one of AMOUNT_ACTUAL /
--   AMOUNT_FORECAST (M1 c), so count(staged) = count(source).
-- Lossless: no filter, no aggregation, no repair. Raw columns carried verbatim.
-- Grain: property x department x account x line (ACCOUNT_DESCRIPTION,
--   HIERARCHY_LEVEL_3) x month x SCENARIO (unique, M1).
-- Site = PROPERTY_ID; ASSET_NAME = PROPERTY_NAME. DEPARTMENT verbatim (two
--   spellings across operators, e.g. F&B / FNB; owner Q-03).
-- ACCOUNT_KEY = coalesce(ACCOUNT_NUM, SOURCE_ITEM_ID, '~BLANK~'); SOURCE_ITEM_ID
--   = ACCOUNT_DESCRIPTION, else HIERARCHY_LEVEL_3 (the line name; owner Q-03).
-- RECORD_TYPE STATISTIC where HIERARCHY_LEVEL_1 = 'KPI', else AMOUNT (derived).
--   A statistic's figure is STAT_VALUE, a money line's SOURCE_AMOUNT.
-- MEASURE_COLUMN ACTUAL / FORECAST by the populated column. SCENARIO verbatim
--   (the forecast version, '1+11' ... '11+1'). PERIOD_END = last day of
--   FORECAST_MONTH. CURRENCY_CODE = CURRENCY as stated (USD on every row).
-- SOURCE_SIGN_CONVENTION PROFIT (revenue positive, costs negative; proved by
--   structure, owner Q-06; D-50). IS_SUBTOTAL false: no total lines (M1 c).
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_TORTUGA_INCOME_STATEMENT as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from CLN.DATA_SHARE.CLN_TORTUGA_INCOME_STATEMENT
    )
    -- ------------------------------------------------------------------------
    -- cleaned key inputs
    -- ------------------------------------------------------------------------
    , cln as (
        select
              src.*
            , nullif(trim(src.property_id), '')                                     as c_site
            , nullif(trim(src.account_num), '')                                     as c_acct
            , coalesce(nullif(trim(src.account_description), ''), nullif(trim(src.hierarchy_level_3), '')) as c_item
            , iff(src.hierarchy_level_1 = 'KPI', 'STATISTIC', 'AMOUNT')             as c_rtype
            , iff(src.amount_actual is not null, 'ACTUAL', iff(src.amount_forecast is not null, 'FORECAST', null)) as c_measure
            , coalesce(src.amount_actual, src.amount_forecast)                      as c_value
        from src
    )
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'TORTUGA'::varchar                                                    as source_lane
        , 'CLN.DATA_SHARE.CLN_TORTUGA_INCOME_STATEMENT'::varchar                as source_table
        , cln.c_site::varchar                                                   as source_site_code
        , cln.property_name::varchar                                            as asset_name
        , cln.department::varchar                                               as department
        , null::varchar                                                         as department_name
        , cln.account_num::varchar                                              as account_number
        , null::varchar                                                         as stat_account
        , cln.c_item::varchar                                                   as source_item_id
        , coalesce(cln.c_acct, cln.c_item, '~BLANK~')::varchar                  as account_key
        , cln.c_rtype::varchar                                                  as record_type
        , 'STATISTIC where HIERARCHY_LEVEL_1 = KPI, else AMOUNT (derived, build 32 M1)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , cln.account_description::varchar                                      as account_desc
        , last_day(cln.forecast_month)::date                                    as period_end
        , cln.scenario::varchar                                                 as scenario
        , iff(cln.c_rtype = 'AMOUNT', cln.c_value, null)::float                 as source_amount
        , iff(cln.c_rtype = 'STATISTIC', cln.c_value, null)::float              as stat_value
        , cln.currency::varchar                                                 as currency_code
        , 'PROFIT'::varchar                                                     as source_sign_convention
        , 'revenue positive, costs negative: 924 of 1,013 expense accounts net negative, revenue 225 of 277 positive; no source total (build 32 M1, owner Q-06; D-50)'::varchar as source_sign_convention_source
        , false::boolean                                                        as is_subtotal
        , 'no total lines; hierarchy columns are attributes of detail lines (build 32 M1)'::varchar as subtotal_source
        , (coalesce(cln.property_id, '~BLANK~')
            || '|' || coalesce(cln.department, '~BLANK~')
            || '|' || coalesce(cln.account_num, '~BLANK~')
            || '|' || coalesce(cln.account_description, '~BLANK~')
            || '|' || coalesce(cln.hierarchy_level_3, '~BLANK~')
            || '|' || coalesce(to_char(cln.forecast_month, 'YYYY-MM-DD'), '~BLANK~')
            || '|' || coalesce(cln.scenario, '~BLANK~'))::varchar             as source_line_key
        , cln.c_measure::varchar                                                as measure_column
        -- --------------------------------------------------------------------
        -- raw source columns, verbatim
        -- --------------------------------------------------------------------
        , cln.property_name, cln.property_id, cln.as_of_month, cln.forecast_month, cln.scenario as src_scenario
        , cln.amount_forecast, cln.amount_actual, cln.currency as src_currency, cln.hierarchy_level_1, cln.hierarchy_level_2
        , cln.hierarchy_level_3, cln.account_num, cln.account_description, cln.department as src_department, cln.summation_level
        , cln.country, cln.region, cln.city, cln.portfolio, cln.hotel_brand
        , cln.hotel_operator, cln.comp_status, cln.hotel_status, cln.hotel_rooms
    from cln
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_TORTUGA_INCOME_STATEMENT);
    return 'STG_TORTUGA_INCOME_STATEMENT rows=' || v_rows;
end;
$$;
