execute immediate $$
-- ============================================================================
-- scripts/reconcile_UNDER_CANVAS.sql  (build 28)
-- M6 deliverable. Read-only. Never deployed; parity never sees it.
-- For every fact source table of UNDER_CANVAS and every SCENARIO (Actuals / 2026 Budget /
-- 2026 Forecast), compares across CLN, STG, XFRM (four H1 streams) and SEM (six tables):
--   ROWS     count of lines
--   MEASURE  the scenario's own amount column (CLN, chosen by SCENARIO keyword as staging
--            does) against SOURCE_AMOUNT + STAT_VALUE downstream (one of the two is null
--            on every line; they are not added for any line that carries both)
--   RAW_*    each raw amount column, CLN = STG (carried raw in staging only)
-- PASS when every carried layer is within 0.005 of CLN. The last row is the total failure
-- count; zero is required. Pacing is reconciled by reconcile_PACING.sql.
-- CLN column names are taken from the deployed staging code. Set v_db for DEV1.
-- ============================================================================
declare
    v_db  varchar default 'DEV_G2M_AI';
    v_sql varchar;
    res   resultset;
begin
    v_sql := replace('    with
    -- ------------------------------------------------------------------------
    -- measures per source table, scenario and layer, as objects keyed by metric
    -- ------------------------------------------------------------------------
    m as (
        select ''FIN_GL_DETAIL_REVENUE'' t, scenario s, ''CLN'' l, object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(case when lower(trim(scenario)) like ''actual%'' then actual_amount when lower(trim(scenario)) like ''%budget%'' then budget_amount when lower(trim(scenario)) like ''%forecast%'' then forecast_amount end), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_REVENUE group by 1, 2
        union all
        select ''FIN_GL_DETAIL_REVENUE'', src_scenario, ''STG'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0))
        from __DB__.STAGING.STG_UNDER_CANVAS_TOTAL_REVENUE group by 1, 2
        union all
        select ''FIN_GL_DETAIL_OPEX'' t, scenario s, ''CLN'' l, object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(case when lower(trim(scenario)) like ''actual%'' then actual_amount when lower(trim(scenario)) like ''%budget%'' then budget_amount when lower(trim(scenario)) like ''%forecast%'' then forecast_amount end), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_OPEX group by 1, 2
        union all
        select ''FIN_GL_DETAIL_OPEX'', src_scenario, ''STG'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0))
        from __DB__.STAGING.STG_UNDER_CANVAS_CAMP_OPERATING_EXPENSES group by 1, 2
        union all
        select ''FIN_GL_DETAIL_NON_OPEX'' t, scenario s, ''CLN'' l, object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(case when lower(trim(scenario)) like ''actual%'' then actual_amount when lower(trim(scenario)) like ''%budget%'' then budget_amount when lower(trim(scenario)) like ''%forecast%'' then forecast_amount end), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX group by 1, 2
        union all
        select ''FIN_GL_DETAIL_NON_OPEX'', src_scenario, ''STG'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0))
        from __DB__.STAGING.STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES group by 1, 2
        union all
        select ''OPS_STATS_MONTHLY'' t, scenario s, ''CLN'' l, object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(case when lower(trim(scenario)) like ''actual%'' then actual_amount when lower(trim(scenario)) like ''%budget%'' then budget_amount when lower(trim(scenario)) like ''%forecast%'' then forecast_amount end), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_OPS_STATS_MONTHLY group by 1, 2
        union all
        select ''OPS_STATS_MONTHLY'', src_scenario, ''STG'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0))
        from __DB__.STAGING.STG_UNDER_CANVAS_STATISTICAL_ACCOUNTS group by 1, 2
        union all
        select ''FIN_PL_SUMMARY'' t, scenario s, ''CLN'' l, object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(case when lower(trim(scenario)) like ''actual%'' then actual_amount when lower(trim(scenario)) like ''%budget%'' then budget_amount when lower(trim(scenario)) like ''%forecast%'' then forecast_amount end), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_UNDER_CANVAS_FIN_PL_SUMMARY group by 1, 2
        union all
        select ''FIN_PL_SUMMARY'', src_scenario, ''STG'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0), ''RAW_ACTUAL'', coalesce(sum(actual_amount), 0), ''RAW_BUDGET'', coalesce(sum(budget_amount), 0), ''RAW_FORECAST'', coalesce(sum(forecast_amount), 0))
        from __DB__.STAGING.STG_UNDER_CANVAS_CONSOLIDATED_PL group by 1, 2

        union all
        -- four H1-routed streams, by source table and scenario
        select split_part(source_table, ''CLN_UNDER_CANVAS_'', 2), scenario, ''XFRM'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0))
        from (select source_table, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_UNDER_CANVAS_INCOME_STATEMENT union all select source_table, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_UNDER_CANVAS_BALANCE_SHEET union all select source_table, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_UNDER_CANVAS_OPERATING_METRICS union all select source_table, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_UNDER_CANVAS_UNKNOWN) group by 1, 2
        union all
        -- six semantic tables, by source table and scenario
        select split_part(source_table, ''CLN_UNDER_CANVAS_'', 2), scenario, ''SEM'', object_construct(''ROWS'', count(*), ''MEASURE'', coalesce(sum(coalesce(source_amount, 0) + coalesce(stat_value, 0)), 0))
        from (select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''UNDER_CANVAS'' union all select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''UNDER_CANVAS'' union all select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''UNDER_CANVAS'' union all select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''UNDER_CANVAS'' union all select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''UNDER_CANVAS'' union all select source_table, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''UNDER_CANVAS'') group by 1, 2
    )
    , r as (
        select m.t as source_table, m.s as scenario, f.key as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2, 3
    )
    , chk as (
        select r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when metric in (''ROWS'', ''MEASURE'') and (xfrm is null or abs(xfrm - cln) > 0.005) then ''FAIL''
                  when metric in (''ROWS'', ''MEASURE'') and (sem  is null or abs(sem  - cln) > 0.005) then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''UNDER_CANVAS'' as lane, source_table || '' / '' || scenario as source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''UNDER_CANVAS'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    return table(res);
end;
$$
