CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES
-- Builds STAGING.STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES from
-- CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX.
-- Fact table: non-operating department expenses (A&G, Engineering) (Sage Intacct export, Under Canvas actuals file).
-- Identity form: long, one line per source line. Build 28 (D-44, owner Q-01): the source stacks
-- three scenarios (Actuals / 2026 Budget / 2026 Forecast), each filling only its own amount column
-- (M1 a). MEASURE_COLUMN names that column, from SCENARIO by keyword (actual% / %budget% / %forecast%;
-- null if none, so transformation sends the line to UNKNOWN); the measure is that column. ACTUAL_AMOUNT,
-- BUDGET_AMOUNT and FORECAST_AMOUNT are all carried raw. SOURCE_LINE_KEY = file name | SOURCE_ROW_NUMBER
-- (the row number restarts per file, Q-07). ACCOUNT_DESC: en / em dash -> hyphen, whitespace collapsed,
-- display only; the raw text stays in the raw column (Q-04).
-- Key (owner, stop 1/2): SITE = leading code of LOCATION; DEPARTMENT = leading
-- code of DEPARTMENT, or the text where it has none; ACCOUNT_NUMBER = leading
-- code of ACCOUNT ('NNNN' or 'NNNN-NNN'; a structural split, the text is kept
-- in ACCOUNT_DESC); SOURCE_ITEM_ID = ACCOUNT; RECORD_TYPE AMOUNT (stated by
-- the table). IS_SUBTOTAL false: GL detail (M1).
-- SCENARIO: the source's SCENARIO, verbatim. Signs as booked.
-- SOURCE_LINE_KEY: SOURCE_ROW_NUMBER (unique in the table, M1).
-- Source columns DEPARTMENT and SCENARIO are carried as SRC_DEPARTMENT and
-- SRC_SCENARIO: the names are taken by standard columns.
-- Build 16: reads the new table name directly; the old-name view's select
-- (added PROPERTY_NAME) is inlined, every new-table column carried (rule 3).
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from (select *, portfolio_name as property_name from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX)
    )
    -- ------------------------------------------------------------------------
    -- cleaned key inputs (structural code splits)
    -- ------------------------------------------------------------------------
    , cln as (
        select
              src.*
            , coalesce(regexp_substr(trim(src.location), '^[0-9]+'), nullif(trim(src.location), ''))     as c_site
            , nullif(trim(regexp_replace(trim(src.location), '^[0-9]+ - ', '')), '')                       as c_site_name
            , coalesce(regexp_substr(trim(src.department), '^[0-9]+'), nullif(trim(src.department), '')) as c_dept
            , nullif(trim(regexp_replace(trim(src.department), '^[0-9]+ - ', '')), '')                     as c_dept_name
            , regexp_substr(trim(src.account), '^[0-9]+(-[0-9]+)?')                                       as c_acct
            , nullif(trim(src.account), '')                                                                as c_item
        from src
    )
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'UNDER_CANVAS'::varchar                                               as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX'::varchar as source_table
        , cln.c_site::varchar                                                   as source_site_code
        , cln.c_site_name::varchar                                              as asset_name
        , cln.c_dept::varchar                                                   as department
        , cln.c_dept_name::varchar                                              as department_name
        , cln.c_acct::varchar                                                   as account_number
        , null::varchar                                                         as stat_account
        , cln.c_item::varchar                                                   as source_item_id
        , coalesce(cln.c_acct, cln.c_item, '~BLANK~')::varchar                  as account_key
        , 'AMOUNT'::varchar                                                  as record_type
        , 'table CLN_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES: AMOUNT (stated by the source table)'::varchar as record_type_source
        , null::varchar                                                         as stat_unit_family
        , nullif(regexp_replace(replace(replace(trim(cln.account), chr(8211), '-'), chr(8212), '-'), '[[:space:]]+', ' '), '')::varchar as account_desc
        , last_day(cln.period_date)::date                                       as period_end
        , cln.scenario::varchar                                                 as scenario
        , (case case when lower(trim(cln.scenario)) like 'actual%' then 'ACTUAL' when lower(trim(cln.scenario)) like '%budget%' then 'BUDGET' when lower(trim(cln.scenario)) like '%forecast%' then 'FORECAST' end when 'ACTUAL' then cln.actual_amount when 'BUDGET' then cln.budget_amount when 'FORECAST' then cln.forecast_amount end)::float as source_amount
        , null::float                                          as stat_value
        , false::boolean                                                        as is_subtotal
        , 'GL detail: no subtotal rows (M1)'::varchar                           as subtotal_source
        , (coalesce(regexp_substr(cln.source_file_path, '[^/]+$'), '~BLANK~') || '|' || coalesce(to_char(cln.source_row_number), '~BLANK~'))::varchar          as source_line_key
        , (case when lower(trim(cln.scenario)) like 'actual%' then 'ACTUAL' when lower(trim(cln.scenario)) like '%budget%' then 'BUDGET' when lower(trim(cln.scenario)) like '%forecast%' then 'FORECAST' end)::varchar as measure_column
        -- --------------------------------------------------------------------
        -- raw source columns, verbatim
        -- --------------------------------------------------------------------
        , cln.* exclude (c_site, c_site_name, c_dept, c_dept_name, c_acct, c_item) rename (department as src_department, scenario as src_scenario)
    from cln
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES);
    return 'STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES rows=' || v_rows;
end;
$$;
