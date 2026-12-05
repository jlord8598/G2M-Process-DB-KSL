execute immediate $$
-- Build 34: generated from the archived script by the lane-rename rules (NEWBURY -> NEWBURY_BOSTON); CLN-side expressions unchanged.
-- ============================================================================
-- scripts/reconcile_NEWBURY_BOSTON.sql  (build 30, D-44 rebuild)
-- NEWBURY: FIN_PL_MONTHLY per measure column / forecast version (wide, 3 columns,
-- nulls kept); OPS_STATS_DAILY (replaces _ACTUAL / _BUDGET / _FORECAST) per
-- column: ACTUAL / BUDGET non-null cells are facts (AMT = REVENUE, STAT = ROOMS),
-- FORECAST non-null cells are pacing, reconciled per LINE_ITEM to SEM_AI_PACING.
-- Read-only. Never deployed. Every in-scope source table of lane NEWBURY_BOSTON: rows and
-- every numeric measure, per source table and scenario, across CLN, STG, XFRM
-- (the four H1-routed streams, or PACING) and SEM (the six detail tables, or
-- SEM_AI_PACING where stated). AMT = SOURCE_AMOUNT and STAT = STAT_VALUE, never
-- added together. SOURCE_AMOUNT is reconciled, never VALUE (D-50).
-- PASS when every carried layer is within 0.005 of CLN; FAIL otherwise.
-- The last row is the total failure count. Zero is required.
-- ============================================================================
declare
    res resultset;
begin
    res := (
    with
    m as (
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | ACTUAL_AMOUNT' t, 'CLN' l, object_construct('ROWS', count(*), 'AMT', coalesce(sum(iff(upper(value_type)='STAT',0,actual_amount)),0), 'STAT', coalesce(sum(iff(upper(value_type)='STAT',actual_amount,0)),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY
        union all
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | BUDGET_AMOUNT', 'CLN', object_construct('ROWS', count(*), 'AMT', coalesce(sum(iff(upper(value_type)='STAT',0,budget_amount)),0), 'STAT', coalesce(sum(iff(upper(value_type)='STAT',budget_amount,0)),0)) from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY
        union all
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | ' || coalesce(nullif(forecast_version,''),'FORECAST_AMOUNT'), 'CLN', object_construct('ROWS', count(*), 'AMT', coalesce(sum(iff(upper(value_type)='STAT',0,forecast_amount)),0), 'STAT', coalesce(sum(iff(upper(value_type)='STAT',forecast_amount,0)),0)) from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | ' || scenario t, 'STG' l, object_construct('ROWS', count(*), 'AMT', coalesce(sum(source_amount),0), 'STAT', coalesce(sum(stat_value),0)) o from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_TRIAL_BALANCE where 1=1 group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | ' || scenario, 'XFRM', object_construct('ROWS', count(*), 'AMT', coalesce(sum(source_amount),0), 'STAT', coalesce(sum(stat_value),0)) from (select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_INCOME_STATEMENT union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_BALANCE_SHEET union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_OPERATING_METRICS union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_UNKNOWN) where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY' group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | ' || scenario, 'SEM', object_construct('ROWS', count(*), 'AMT', coalesce(sum(source_amount),0), 'STAT', coalesce(sum(stat_value),0)) from (select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = 'NEWBURY_BOSTON' and source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY' group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | ACTUAL_AMOUNT' t, 'CLN' l, object_construct('ROWS', count(ACTUAL_AMOUNT), 'AMT', coalesce(sum(iff(upper(line_item)='REVENUE',ACTUAL_AMOUNT,0)),0), 'STAT', coalesce(sum(iff(upper(line_item)='ROOMS',ACTUAL_AMOUNT,0)),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | ACTUAL_AMOUNT', 'STG', object_construct('ROWS', count(ACTUAL_AMOUNT), 'AMT', coalesce(sum(iff(record_type='AMOUNT',ACTUAL_AMOUNT,0)),0), 'STAT', coalesce(sum(iff(record_type='STATISTIC',ACTUAL_AMOUNT,0)),0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | BUDGET_AMOUNT' t, 'CLN' l, object_construct('ROWS', count(BUDGET_AMOUNT), 'AMT', coalesce(sum(iff(upper(line_item)='REVENUE',BUDGET_AMOUNT,0)),0), 'STAT', coalesce(sum(iff(upper(line_item)='ROOMS',BUDGET_AMOUNT,0)),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | BUDGET_AMOUNT', 'STG', object_construct('ROWS', count(BUDGET_AMOUNT), 'AMT', coalesce(sum(iff(record_type='AMOUNT',BUDGET_AMOUNT,0)),0), 'STAT', coalesce(sum(iff(record_type='STATISTIC',BUDGET_AMOUNT,0)),0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | ' || scenario, 'XFRM', object_construct('ROWS', count(*), 'AMT', coalesce(sum(source_amount),0), 'STAT', coalesce(sum(stat_value),0)) from (select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_INCOME_STATEMENT union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_BALANCE_SHEET union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_OPERATING_METRICS union all select source_table, scenario, source_amount, stat_value from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_UNKNOWN) where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | ' || scenario, 'SEM', object_construct('ROWS', count(*), 'AMT', coalesce(sum(source_amount),0), 'STAT', coalesce(sum(stat_value),0)) from (select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, scenario, source_amount, stat_value from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = 'NEWBURY_BOSTON' and source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' group by 1
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT REVENUE (pacing)' t, 'CLN' l, object_construct('ROWS', count(forecast_amount), 'VALUE', coalesce(sum(forecast_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY where upper(line_item)='REVENUE'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT REVENUE (pacing)', 'STG', object_construct('ROWS', count(forecast_amount), 'VALUE', coalesce(sum(forecast_amount),0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY where upper(line_item)='REVENUE'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT REVENUE (pacing)', 'XFRM', object_construct('ROWS', count(*), 'VALUE', coalesce(sum(revenue),0)) from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_PACING where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' and upper(line_item)='REVENUE'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT REVENUE (pacing)', 'SEM', object_construct('ROWS', count(*), 'VALUE', coalesce(sum(value),0)) from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane = 'NEWBURY_BOSTON' and source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' and metric_name = 'REVENUE'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT ROOMS (pacing)' t, 'CLN' l, object_construct('ROWS', count(forecast_amount), 'VALUE', coalesce(sum(forecast_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY where upper(line_item)='ROOMS'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT ROOMS (pacing)', 'STG', object_construct('ROWS', count(forecast_amount), 'VALUE', coalesce(sum(forecast_amount),0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPS_STATS_DAILY where upper(line_item)='ROOMS'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT ROOMS (pacing)', 'XFRM', object_construct('ROWS', count(*), 'VALUE', coalesce(sum(rooms),0)) from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_PACING where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' and upper(line_item)='ROOMS'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | FORECAST_AMOUNT ROOMS (pacing)', 'SEM', object_construct('ROWS', count(*), 'VALUE', coalesce(sum(value),0)) from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane = 'NEWBURY_BOSTON' and source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_STATS_DAILY' and metric_name = 'ROOMS'
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS' t, 'CLN' l, object_construct('ROWS', count(*), 'RATE_VALUE', coalesce(sum(rate_value), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS', 'STG', object_construct('ROWS', count(*), 'RATE_VALUE', coalesce(sum(rate_value), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPERATING_STATS_SHOPS
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS', 'XFRM', object_construct('ROWS', count(*), 'RATE_VALUE', coalesce(sum(rate_value), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_PACING where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS'
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY' t, 'CLN' l, object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY', 'STG', object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OTB_1DAY_PICKUP
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY', 'XFRM', object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_PACING where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY'
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_3DAY' t, 'CLN' l, object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_3DAY
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_3DAY', 'STG', object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OTB_3DAY_PICKUP
        union all
        select 'CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_3DAY', 'XFRM', object_construct('ROWS', count(*), 'ROOMS', coalesce(sum(rooms), 0), 'REVENUE', coalesce(sum(revenue), 0), 'AVAILABLE_ROOMS', coalesce(sum(available_rooms), 0), 'SOURCE_ROW_NUMBER', coalesce(sum(source_row_number), 0)) from DEV_G2M_AI.TRANSFORMATION.XFRM_NEWBURY_BOSTON_PACING where source_table = 'CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_3DAY'
        union all
        select 'CLN_NEWBURY_BOSTON_REF_ACCOUNTS' t, 'CLN' l, object_construct('ROWS', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_REF_ACCOUNTS
        union all
        select 'CLN_NEWBURY_BOSTON_REF_ACCOUNTS', 'STG', object_construct('ROWS', count(*)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_ACCOUNTS
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_EVENTS_OOO' t, 'CLN' l, object_construct('ROWS', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_NEWBURY_BOSTON_OPS_EVENTS_OOO
        union all
        select 'CLN_NEWBURY_BOSTON_OPS_EVENTS_OOO', 'STG', object_construct('ROWS', count(*)) from DEV_G2M_AI.STAGING.STG_NEWBURY_BOSTON_OPERATING_STATS_EVENTSANDOOO
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = 'CLN',  f.value::float, null)) as cln
            , max(iff(m.l = 'STG',  f.value::float, null)) as stg
            , max(iff(m.l = 'XFRM', f.value::float, null)) as xfrm
            , max(iff(m.l = 'SEM',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then 'FAIL'
                  when stg  is null or abs(stg  - cln) > 0.005        then 'FAIL'
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then 'FAIL'
                  when sem  is not null and abs(sem  - cln) > 0.005   then 'FAIL'
                  else 'PASS'
              end as status
        from r
    )
    select 'NEWBURY_BOSTON' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select 'NEWBURY_BOSTON', 'TOTAL', 'FAILURES', count_if(status = 'FAIL'), null, null, null
         , iff(count_if(status = 'FAIL') = 0, 'PASS', 'FAIL')
    from chk
    order by source_table = 'TOTAL', source_table, metric
    );
    return table(res);
end;
$$
