CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_FREEZES(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_THIRD_SPACE_MEMBERSHIP_FREEZES  (build 31)
-- Builds STAGING.STG_THIRD_SPACE_MEMBERSHIP_FREEZES from
-- CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY. Fact table (operating metrics).
-- Identity form: wide, 3 columns unpivoted (UNFREEZES, FREEZES, NET), nulls kept:
-- count(staged) = count(source) x 3. Group level: no club (site ~BLANK~).
-- MONTH_BLOCK carried verbatim (owner Q-06): a day can sit under 2-3 blocks with
-- different values; it is in SOURCE_LINE_KEY and never aggregated across.
-- Its meaning is a question for Ingestion. History only (2022-01 to 2024-06).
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
    create or replace table DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_FREEZES as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY
    )
    , unp as (
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'THIRD_SPACE'::varchar                                                as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as source_table
        , null::varchar                                                       as source_site_code
        , null::varchar                                                       as asset_name
        , null::varchar                                                       as department
        , null::varchar                                                         as department_name
        , null::varchar                                                         as account_number
        , null::varchar                                                         as stat_account
        , 'UNFREEZES'::varchar                                                       as source_item_id
        , coalesce(null::varchar, null::varchar, nullif(trim('UNFREEZES'), ''), '~BLANK~')::varchar as account_key
        , 'STATISTIC'::varchar                                                  as record_type
        , 'membership count or ratio, no money: STATISTIC (derived, build 31)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , 'UNFREEZES'::varchar                                                       as account_desc
        , src.day_date::date                                                        as period_end
        , 'CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as scenario
        , null::float                                                           as source_amount
        , src.unfreezes::float                                                          as stat_value
        , 'PRESENTED'::varchar                                                  as source_sign_convention
        , 'statistic values as stated; no money sign (build 31 M1)'::varchar     as source_sign_convention_source
        , (false)::boolean                                                      as is_subtotal
        , 'source gives no total line'::varchar                                                     as subtotal_source
        , (src.source_file_path || '|' || to_char(src.month_block, 'YYYY-MM-DD') || '|' || to_char(src.day_date, 'YYYY-MM-DD') || '|UNFREEZES')::varchar                                                     as source_line_key
        , 'UNFREEZES'::varchar                                                       as measure_column
        , null::varchar                                                         as report_sheet
        , null::varchar                                                    as pl_site
        , 'NONE'::varchar                            as pl_site_match
        -- raw source columns, verbatim
        , src.source_folder, src.portfolio_name, src.month_block, src.day_date, src.unfreezes, src.freezes, src.net
        , src.file_date, src.source_file_path
    from src
    where 1=1
    union all
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'THIRD_SPACE'::varchar                                                as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as source_table
        , null::varchar                                                       as source_site_code
        , null::varchar                                                       as asset_name
        , null::varchar                                                       as department
        , null::varchar                                                         as department_name
        , null::varchar                                                         as account_number
        , null::varchar                                                         as stat_account
        , 'FREEZES'::varchar                                                       as source_item_id
        , coalesce(null::varchar, null::varchar, nullif(trim('FREEZES'), ''), '~BLANK~')::varchar as account_key
        , 'STATISTIC'::varchar                                                  as record_type
        , 'membership count or ratio, no money: STATISTIC (derived, build 31)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , 'FREEZES'::varchar                                                       as account_desc
        , src.day_date::date                                                        as period_end
        , 'CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as scenario
        , null::float                                                           as source_amount
        , src.freezes::float                                                          as stat_value
        , 'PRESENTED'::varchar                                                  as source_sign_convention
        , 'statistic values as stated; no money sign (build 31 M1)'::varchar     as source_sign_convention_source
        , (false)::boolean                                                      as is_subtotal
        , 'source gives no total line'::varchar                                                     as subtotal_source
        , (src.source_file_path || '|' || to_char(src.month_block, 'YYYY-MM-DD') || '|' || to_char(src.day_date, 'YYYY-MM-DD') || '|FREEZES')::varchar                                                     as source_line_key
        , 'FREEZES'::varchar                                                       as measure_column
        , null::varchar                                                         as report_sheet
        , null::varchar                                                    as pl_site
        , 'NONE'::varchar                            as pl_site_match
        -- raw source columns, verbatim
        , src.source_folder, src.portfolio_name, src.month_block, src.day_date, src.unfreezes, src.freezes, src.net
        , src.file_date, src.source_file_path
    from src
    where 1=1
    union all
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'THIRD_SPACE'::varchar                                                as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as source_table
        , null::varchar                                                       as source_site_code
        , null::varchar                                                       as asset_name
        , null::varchar                                                       as department
        , null::varchar                                                         as department_name
        , null::varchar                                                         as account_number
        , null::varchar                                                         as stat_account
        , 'NET'::varchar                                                       as source_item_id
        , coalesce(null::varchar, null::varchar, nullif(trim('NET'), ''), '~BLANK~')::varchar as account_key
        , 'STATISTIC'::varchar                                                  as record_type
        , 'membership count or ratio, no money: STATISTIC (derived, build 31)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , 'NET'::varchar                                                       as account_desc
        , src.day_date::date                                                        as period_end
        , 'CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY'::varchar as scenario
        , null::float                                                           as source_amount
        , src.net::float                                                          as stat_value
        , 'PRESENTED'::varchar                                                  as source_sign_convention
        , 'statistic values as stated; no money sign (build 31 M1)'::varchar     as source_sign_convention_source
        , (false)::boolean                                                      as is_subtotal
        , 'source gives no total line'::varchar                                                     as subtotal_source
        , (src.source_file_path || '|' || to_char(src.month_block, 'YYYY-MM-DD') || '|' || to_char(src.day_date, 'YYYY-MM-DD') || '|NET')::varchar                                                     as source_line_key
        , 'NET'::varchar                                                       as measure_column
        , null::varchar                                                         as report_sheet
        , null::varchar                                                    as pl_site
        , 'NONE'::varchar                            as pl_site_match
        -- raw source columns, verbatim
        , src.source_folder, src.portfolio_name, src.month_block, src.day_date, src.unfreezes, src.freezes, src.net
        , src.file_date, src.source_file_path
    from src
    where 1=1
    )
    select * from unp
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_THIRD_SPACE_MEMBERSHIP_FREEZES);
    return 'STG_THIRD_SPACE_MEMBERSHIP_FREEZES rows=' || v_rows;
end;
$$;
