CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_STATUS(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_THIRD_SPACE_MEMBERSHIP_STATUS  (build 31)
-- Builds STAGING.STG_THIRD_SPACE_MEMBERSHIP_STATUS from
-- CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY. Fact table (operating metrics).
-- Identity form: long. count(source) = count(staged). One row per BLOCK (the
-- measure) x CLUB x WEEK_DATE x SNAPSHOT_DATE.
-- IS_SUBTOTAL (owner Q-04): CLUB 'Total' (IS_TOTAL true; = sum of clubs in 1,061
-- of 1,122 block-weeks, M1) and BLOCK 'Live/Deferred/Frozen members' (= Live +
-- Deferred + Frozen on 3,112 / 3,112). Ratios (IS_RATIO) are carried as stated.
-- Lossless: no filter, no aggregation, no repair. Every raw column verbatim.
-- Key (D-06): site = CLUB as written (owner Q-02); no account or stat account;
-- SOURCE_ITEM_ID = the measure, so ACCOUNT_KEY = the measure. RECORD_TYPE
-- STATISTIC (derived, D-07): membership counts and ratios carry no money.
-- PL_SITE / PL_SITE_MATCH: the THIRD_SPACE P&L site for the club where the
-- match is unambiguous (EXACT, CASE, NAME), CANARY WHARF for The Wharf as
-- UNCONFIRMED (owner Q-02), else NONE. Attributes only.
-- CATEGORY ACTUAL, set in transformation by SOURCE_TABLE. SCENARIO is the table
-- name: the source names none (D-45). No money: SOURCE_AMOUNT null, PRESENTED.
-- Contains no member-level identifier (M1 d).
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_STATUS as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY
    )
    -- club -> THIRD_SPACE P&L site (owner Q-02, build 31 M2): an attribute, never a key part
    , plmap as (
        select column1 as club, column2 as pl_site, column3 as pl_site_match
        from values
              ('Battersea', 'Battersea', 'EXACT'),
              ('Chelsea', 'Chelsea', 'EXACT'),
              ('Islington', 'Islington', 'EXACT'),
              ('Mayfair', 'Mayfair', 'EXACT'),
              ('Richmond', 'Richmond', 'EXACT'),
              ('Wimbledon', 'Wimbledon', 'EXACT'),
              ('Canary Wharf', 'CANARY WHARF', 'CASE'),
              ('City', 'CITY', 'CASE'),
              ('Marylebone', 'MARYLEBONE', 'CASE'),
              ('Moorgate', 'MOORGATE', 'CASE'),
              ('Soho', 'SOHO', 'CASE'),
              ('Tower Bridge', 'TOWER BRIDGE', 'CASE'),
              ('Clapham Junction', 'Clapham', 'NAME'),
              ('Whiteley', 'Whitleys', 'NAME'),
              ('The Whiteley', 'Whitleys', 'NAME'),
              ('Paternoster Square', 'Paternoster Sq', 'NAME'),
              ('Queen''s Park', 'Queens Park', 'NAME'),
              ('The Wharf', 'CANARY WHARF', 'UNCONFIRMED')
    )
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'THIRD_SPACE'::varchar                                                as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY'::varchar as source_table
        , nullif(trim(src.club), '')::varchar                                                       as source_site_code
        , nullif(trim(src.club), '')::varchar                                                       as asset_name
        , null::varchar                                                       as department
        , null::varchar                                                         as department_name
        , null::varchar                                                         as account_number
        , null::varchar                                                         as stat_account
        , src.block::varchar                                                       as source_item_id
        , coalesce(null::varchar, null::varchar, nullif(trim(src.block), ''), '~BLANK~')::varchar as account_key
        , 'STATISTIC'::varchar                                                  as record_type
        , 'membership count or ratio, no money: STATISTIC (derived, build 31)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , src.block::varchar                                                       as account_desc
        , src.week_date::date                                                        as period_end
        , 'CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY'::varchar as scenario
        , null::float                                                           as source_amount
        , src.value::float                                                          as stat_value
        , 'PRESENTED'::varchar                                                  as source_sign_convention
        , 'statistic values as stated; no money sign (build 31 M1)'::varchar     as source_sign_convention_source
        , (coalesce(src.is_total, false) or src.block = 'Live/Deferred/Frozen members')::boolean                                                      as is_subtotal
        , case when coalesce(src.is_total, false) then 'IS_TOTAL true (club Total: the source total of the clubs)' when src.block = 'Live/Deferred/Frozen members' then 'BLOCK Live/Deferred/Frozen members = Live + Deferred + Frozen (build 31 M1)' else 'not a total: IS_TOTAL false and not the combined block' end::varchar                                                     as subtotal_source
        , (src.source_file_path || '|' || src.source_row_number || '|' || to_char(src.week_date, 'YYYY-MM-DD'))::varchar                                                     as source_line_key
        , 'VALUE'::varchar                                                       as measure_column
        , null::varchar                                                         as report_sheet
        , m.pl_site::varchar                                                    as pl_site
        , coalesce(m.pl_site_match, 'NONE')::varchar                            as pl_site_match
        -- --------------------------------------------------------------------
        -- raw source columns, verbatim
        -- --------------------------------------------------------------------
        , src.source_folder, src.portfolio_name, src.snapshot_date, src.block, src.club, src.is_total
        , src.week_date, src.value, src.is_ratio, src.is_2019_comparison, src.file_date
        , src.source_file_path, src.source_row_number
    from src
    left join plmap m
        on  m.club = src.club
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_STATUS);
    return 'STG_THIRD_SPACE_MEMBERSHIP_STATUS rows=' || v_rows;
end;
$$;
