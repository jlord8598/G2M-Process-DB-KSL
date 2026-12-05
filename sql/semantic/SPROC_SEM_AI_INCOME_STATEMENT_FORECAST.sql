CREATE OR REPLACE PROCEDURE DEV_G2M_AI.SEMANTIC.SPROC_SEM_AI_INCOME_STATEMENT_FORECAST(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_SEM_AI_INCOME_STATEMENT_FORECAST
-- Builds SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST: the CATEGORY = 'FORECAST' rows of
-- every lane's XFRM_{LANE}_INCOME_STATEMENT. Unions lanes only (D-36): one
-- self-contained block per lane between BEGIN LANE / END LANE markers.
-- CURRENCY_CODE (build 12, owner Q-06 / Q-10): a per-lane literal after
-- SOURCE_AMOUNT; BEAUMIER per hotel from XFRM_BEAUMIER_* (build 15 Q-06, N-19
-- closed), ALTERRA UNCONFIRMED (N-18).
-- Build 14: UNDER_CANVAS block added (USD, owner Q-03). OUTRIGGER
-- is a pacing-only lane (build 21: THE_PIG gains a block, GBP, owner Q-06); THE_PIG was: no semantic block (D-24, owner Q-06).
-- Columns: the section 4 common block, then VALUE_SIGN, VALUE.
-- The category predicate splits the stream three ways; it excludes nothing
-- (every income statement row carries exactly one of ACTUAL, BUDGET,
-- FORECAST, checked at M5).
-- Build 22: W_SHERATON_MALDIVES (USD) and THIRD_SPACE (GBP) blocks added;
-- currencies are owner assumptions (Q-06), not in landed data.
-- Build 29 (N-83): COPY GRANTS keeps the table's grants across the rebuild. A role
-- added later to the schema's future grants must also be granted on this existing
-- table directly: future grants apply only to new objects, and COPY GRANTS keeps
-- this table's own list.
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST copy grants as
    -- BEGIN LANE KSL_SELECT_SERVICE
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE KSL_SELECT_SERVICE
    union all
    -- BEGIN LANE PEREGRINE_RESORTS
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE PEREGRINE_RESORTS
    union all
    -- BEGIN LANE HERITAGE_GOLF
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_HERITAGE_GOLF_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE HERITAGE_GOLF
    union all
    -- BEGIN LANE NEWBURY_BOSTON
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE NEWBURY_BOSTON
    union all
    -- BEGIN LANE HERSHA
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_HERSHA_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE HERSHA
    union all
    -- BEGIN LANE INVITED_CLUBS
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_INVITED_CLUBS_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE INVITED_CLUBS
    union all
    -- BEGIN LANE BEAUMIER
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , currency_code::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE BEAUMIER
    union all
    -- BEGIN LANE DAVIDSON
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_DAVIDSON_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE DAVIDSON
    union all
    -- BEGIN LANE ALTERRA
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'UNCONFIRMED'::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_ALTERRA_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE ALTERRA
    union all
    -- BEGIN LANE ATLANTIC_AVIATION
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_ATLANTIC_AVIATION_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE ATLANTIC_AVIATION
    union all
    -- BEGIN LANE JW_MARRIOTT_VENICE
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'EUR'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_JW_MARRIOTT_VENICE_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE JW_MARRIOTT_VENICE
    union all
    -- BEGIN LANE UNDER_CANVAS
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_UNDER_CANVAS_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE UNDER_CANVAS
    union all
    -- BEGIN LANE PIG_HOTELS
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'GBP'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_PIG_HOTELS_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE PIG_HOTELS
    union all
    -- BEGIN LANE W_SHERATON_MALDIVES
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'USD'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE W_SHERATON_MALDIVES
    union all
    -- BEGIN LANE THIRD_SPACE
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , 'GBP'::varchar              as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_THIRD_SPACE_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE THIRD_SPACE
    union all
    -- BEGIN LANE HICV
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , currency_code::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_HICV_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE HICV
    union all
    -- BEGIN LANE BECKONS
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , currency_code::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_BECKONS_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE BECKONS
    union all
    -- BEGIN LANE HAI_HOSPITALITY
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , currency_code::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_HAI_HOSPITALITY_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE HAI_HOSPITALITY
    union all
    -- BEGIN LANE TORTUGA
    select
          :P_RUN_ID::varchar          as run_id
        , source_lane::varchar        as source_lane
        , source_site_code::varchar   as source_site_code
        , asset_name::varchar         as asset_name
        , department::varchar         as department
        , department_name::varchar    as department_name
        , account_number::varchar     as account_number
        , stat_account::varchar       as stat_account
        , account_key::varchar        as account_key
        , record_type::varchar        as record_type
        , record_type_source::varchar as record_type_source
        , stat_unit_family::varchar   as stat_unit_family
        , account_desc::varchar       as account_desc
        , period_end::date            as period_end
        , category::varchar           as category
        , scenario::varchar           as scenario
        , h1::varchar                 as h1
        , h2::varchar                 as h2
        , h3::varchar                 as h3
        , h4::varchar                 as h4
        , h5::varchar                 as h5
        , p_l_section::varchar        as p_l_section
        , normal_balance::varchar     as normal_balance
        , is_subtotal::boolean        as is_subtotal
        , subtotal_source::varchar    as subtotal_source
        , source_amount::float        as source_amount
        , currency_code::varchar      as currency_code
        , stat_value::float           as stat_value
        , source_line_key::varchar    as source_line_key
        , source_table::varchar       as source_table
        , value_sign::number(2,0)     as value_sign
        , value::float                as value
    from DEV_G2M_AI.TRANSFORMATION.XFRM_TORTUGA_INCOME_STATEMENT
    where 1=1
      and category = 'FORECAST'
    -- END LANE TORTUGA
    ;

    v_rows := (select count(*) from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST);
    return 'SEM_AI_INCOME_STATEMENT_FORECAST rows=' || v_rows;
end;
$$;
