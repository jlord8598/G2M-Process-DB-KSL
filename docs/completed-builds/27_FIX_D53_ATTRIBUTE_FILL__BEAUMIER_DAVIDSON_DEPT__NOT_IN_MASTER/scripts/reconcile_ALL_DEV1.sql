execute immediate $$
-- ============================================================================
-- scripts/reconcile_ALL_DEV1.sql  (build 27)
-- One run, the 16 build-27 proof lanes: ALTERRA, ATLANTIC_AVIATION, HERSHA, HHG, INVITED_CLUBS, JW_VENICE, THE_PIG, THIRD_SPACE, W_SHERATON_MALDIVES, HICV, BEAUMIER, DAVIDSON, KSL_SELECT_SERVICE, PEREGRINE_RESORTS, BECKONS, HAI_HOSPITALITY.
-- UNDER_CANVAS and NEWBURY are excluded (owner Q-08 / Q-09). Read-only. Never deployed.
-- Each lane's query is its latest reconcile_<LANE>.sql (build noted per block),
-- unchanged except that the database is v_db (CLN sources are read as is).
-- Each lane runs as its own statement; the results are then unioned.
-- Output: every metric row of every lane (lane TOTAL rows dropped), then one
-- row ALL / TOTAL / FAILURES = the count of FAIL rows across all lanes. Zero is required.
-- Set v_db to the target database (DEV1 by default; DEV_G2M_AI to rerun the build check).
-- ============================================================================
declare
    v_db   varchar default 'DEV1';
    v_sql  varchar;
    v_ids  array default array_construct();
    v_fin  varchar default '';
    res    resultset;
begin
    -- ------------------------------------------------------------------------
    -- ALTERRA  (from build 16 reconcile_ALTERRA.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    -- ------------------------------------------------------------------------
    -- measures per table per layer, as objects keyed by metric
    -- ------------------------------------------------------------------------
    m as (
        -- MONTHLY_FINANCIALS
        select ''FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''AMT'', sum(iff(section in (''Skier Visits'', ''KPIs''), 0, coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0))), ''STAT'', sum(iff(section in (''Skier Visits'', ''KPIs''), coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0), 0))) o
        from CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_FIN_PL_MONTHLY
        union all
        select ''FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0))
        from __DB__.STAGING.STG_ALTERRA_MONTHLY_FINANCIALS
        union all
        -- facts in XFRM, four H1-routed streams, by source table
        select split_part(source_table, ''CLN_ALTERRA_'', 2), ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', sum(source_amount), ''STAT'', sum(stat_value))
        from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ALTERRA_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ALTERRA_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ALTERRA_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ALTERRA_UNKNOWN)
        group by source_table
        union all
        -- facts in SEM, six tables, this lane, by source table
        select split_part(source_table, ''CLN_ALTERRA_'', 2), ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', sum(source_amount), ''STAT'', sum(stat_value))
        from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN)
        where source_lane = ''ALTERRA''
        group by source_table
        union all
        -- pacing PACE_BY_STAY_MONTH: CLN, STG and XFRM PACING, every numeric column
        select ''PACE_GROUP_MONTHLY'', ''CLN'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', sum(today_rooms_commit), ''TODAY_ROOM_REVENUE_OTB'', sum(today_room_revenue_otb), ''STLY_DOW_ROOMS_COMMIT'', sum(stly_dow_rooms_commit), ''STLY_DOW_ROOM_REVENUE_OTB'', sum(stly_dow_room_revenue_otb), ''ST2Y_DOW_ROOMS_COMMIT'', sum(st2y_dow_rooms_commit), ''ST2Y_DOW_ROOM_REVENUE_OTB'', sum(st2y_dow_room_revenue_otb)) from CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_PACE_GROUP_MONTHLY
        union all
        select ''PACE_GROUP_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', sum(today_rooms_commit), ''TODAY_ROOM_REVENUE_OTB'', sum(today_room_revenue_otb), ''STLY_DOW_ROOMS_COMMIT'', sum(stly_dow_rooms_commit), ''STLY_DOW_ROOM_REVENUE_OTB'', sum(stly_dow_room_revenue_otb), ''ST2Y_DOW_ROOMS_COMMIT'', sum(st2y_dow_rooms_commit), ''ST2Y_DOW_ROOM_REVENUE_OTB'', sum(st2y_dow_room_revenue_otb)) from __DB__.STAGING.STG_ALTERRA_PACE_BY_STAY_MONTH
        union all
        select ''PACE_GROUP_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', sum(today_rooms_commit), ''TODAY_ROOM_REVENUE_OTB'', sum(today_room_revenue_otb), ''STLY_DOW_ROOMS_COMMIT'', sum(stly_dow_rooms_commit), ''STLY_DOW_ROOM_REVENUE_OTB'', sum(stly_dow_room_revenue_otb), ''ST2Y_DOW_ROOMS_COMMIT'', sum(st2y_dow_rooms_commit), ''ST2Y_DOW_ROOM_REVENUE_OTB'', sum(st2y_dow_room_revenue_otb)) from __DB__.TRANSFORMATION.XFRM_ALTERRA_PACING
        union all
        -- dictionary ACCOUNTS
        select ''REF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_REF_ACCOUNTS
        union all
        select ''REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_ALTERRA_ACCOUNTS
    )
    -- ------------------------------------------------------------------------
    -- one row per table per metric, layers side by side
    -- ------------------------------------------------------------------------
    , r as (
        select
              m.t                                        as source_table
            , f.key::varchar                             as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''ALTERRA'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''ALTERRA'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- ATLANTIC_AVIATION  (from build 16 reconcile_ATLANTIC_AVIATION.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    -- ------------------------------------------------------------------------
    -- measures per table per layer, as objects keyed by metric
    -- ------------------------------------------------------------------------
    m as (
        -- OC_DATA
        select ''FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''AMT'', sum(iff(line_item in (''Landings'', ''Trips'', ''Gallons'', ''MPG''), 0, (coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0)))), ''STAT'', sum(iff(line_item in (''Landings'', ''Trips'', ''Gallons'', ''MPG''), (coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0)), 0)), ''AMT_SCALED'', sum(iff(line_item in (''Landings'', ''Trips'', ''Gallons'', ''MPG''), 0, (coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0)) * iff(line_item in (''Landings'', ''Trips'', ''MPG''), 1, 1000))), ''STAT_SCALED'', sum(iff(line_item in (''Landings'', ''Trips'', ''Gallons'', ''MPG''), (coalesce(actual_amount, 0) + coalesce(forecast_amount, 0) + coalesce(budget_amount, 0)) * iff(line_item in (''Landings'', ''Trips'', ''MPG''), 1, 1000), 0))) o
        from CLN.BOX_INVESTMENT_DATA.CLN_ATLANTIC_AVIATION_FIN_PL_MONTHLY
        union all
        select ''FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0), ''AMT_SCALED'', coalesce(sum(source_amount * source_unit_scale), 0), ''STAT_SCALED'', coalesce(sum(stat_value * source_unit_scale), 0))
        from __DB__.STAGING.STG_ATLANTIC_AVIATION_OC_DATA
        union all
        -- facts in XFRM, four H1-routed streams, by source table
        select split_part(source_table, ''CLN_ATLANTIC_AVIATION_'', 2), ''XFRM'', object_construct(''ROWS'', count(*), ''AMT_SCALED'', sum(source_amount), ''STAT_SCALED'', sum(stat_value))
        from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ATLANTIC_AVIATION_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ATLANTIC_AVIATION_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ATLANTIC_AVIATION_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_ATLANTIC_AVIATION_UNKNOWN)
        group by source_table
        union all
        -- facts in SEM, six tables, this lane, by source table
        select split_part(source_table, ''CLN_ATLANTIC_AVIATION_'', 2), ''SEM'', object_construct(''ROWS'', count(*), ''AMT_SCALED'', sum(source_amount), ''STAT_SCALED'', sum(stat_value))
        from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN)
        where source_lane = ''ATLANTIC_AVIATION''
        group by source_table
        union all
        -- dictionary ACCOUNTS
        select ''REF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from CLN.BOX_INVESTMENT_DATA.CLN_ATLANTIC_AVIATION_REF_ACCOUNTS
        union all
        select ''REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_ATLANTIC_AVIATION_ACCOUNTS
    )
    -- ------------------------------------------------------------------------
    -- one row per table per metric, layers side by side
    -- ------------------------------------------------------------------------
    , r as (
        select
              m.t                                        as source_table
            , f.key::varchar                             as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''ATLANTIC_AVIATION'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''ATLANTIC_AVIATION'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- HERSHA  (from build 19 reconcile_HERSHA.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''CLN_HERSHA_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''AMT'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)+coalesce(sum(budget_amount),0), ''STAT'', coalesce(sum(actual_stat),0)+coalesce(sum(forecast_stat),0)+coalesce(sum(budget_stat),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_PL_MONTHLY
        union all
        select ''CLN_HERSHA_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HERSHA_GL_ACTUAL
        union all
        select ''CLN_HERSHA_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_PL_MONTHLY''
        union all
        select ''CLN_HERSHA_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HERSHA'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_PL_MONTHLY''
        union all
        select ''CLN_HERSHA_OPS_STATS_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''AMT'', 0, ''STAT'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_OPS_STATS_MONTHLY
        union all
        select ''CLN_HERSHA_OPS_STATS_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HERSHA_GL_STAT
        union all
        select ''CLN_HERSHA_OPS_STATS_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_OPS_STATS_MONTHLY''
        union all
        select ''CLN_HERSHA_OPS_STATS_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HERSHA'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_OPS_STATS_MONTHLY''
        union all
        select ''CLN_HERSHA_FIN_TRIAL_BALANCE'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''AMT'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0), ''STAT'', coalesce(sum(actual_stat),0)+coalesce(sum(forecast_stat),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_TRIAL_BALANCE
        union all
        select ''CLN_HERSHA_FIN_TRIAL_BALANCE'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HERSHA_TB_ACTUAL
        union all
        select ''CLN_HERSHA_FIN_TRIAL_BALANCE'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HERSHA_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_TRIAL_BALANCE''
        union all
        select ''CLN_HERSHA_FIN_TRIAL_BALANCE'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HERSHA'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_FIN_TRIAL_BALANCE''
        union all
        select ''CLN_HERSHA_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERSHA_REF_ACCOUNTS
        union all
        select ''CLN_HERSHA_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HERSHA_ACCOUNTS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''HERSHA'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''HERSHA'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- HHG  (from build 19 reconcile_HHG.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''CLN_HERITAGE_GOLF_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''TOTAL'', coalesce(sum(amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY
        union all
        select ''CLN_HERITAGE_GOLF_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HHG_TR12_DATA
        union all
        select ''CLN_HERITAGE_GOLF_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HHG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_PL_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''TOTAL'', coalesce(sum(amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS
        union all
        select ''CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HHG_FORECAST_ANAPLAN
        union all
        select ''CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS''
        union all
        select ''CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HHG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_FORECAST_VERSIONS''
        union all
        select ''CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''AMT'', 0, ''STAT'', coalesce(sum(rounds_count),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY
        union all
        select ''CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HHG_ROUNDS_DETAIL
        union all
        select ''CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY''
        union all
        select ''CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HHG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY''
        union all
        select ''CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''TOTAL'', coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY
        union all
        select ''CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HHG_BUDGET_BY_CLUB
        union all
        select ''CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HHG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_FIN_BUDGET_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''AMT'', 0, ''STAT'', coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY
        union all
        select ''CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_HHG_MEMBERSHIP_MONTHLY
        union all
        select ''CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HHG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HHG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_OPS_MEMBERSHIP_MONTHLY''
        union all
        select ''CLN_HERITAGE_GOLF_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_ACCOUNTS
        union all
        select ''CLN_HERITAGE_GOLF_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_ACCOUNTS
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTIES'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_PROPERTIES
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTIES'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_ASSET_CODES
        union all
        select ''CLN_HERITAGE_GOLF_REF_CHART_OF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_CHART_OF_ACCOUNTS
        union all
        select ''CLN_HERITAGE_GOLF_REF_CHART_OF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_CHART_OF_ACCOUNTS
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTY_STATUS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_PROPERTY_STATUS
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTY_STATUS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_CLUB_LIST
        union all
        select ''CLN_HERITAGE_GOLF_REF_DEPARTMENTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_DEPARTMENTS
        union all
        select ''CLN_HERITAGE_GOLF_REF_DEPARTMENTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_DEPARTMENT_KEY
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTY_WORKSHEETS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_PROPERTY_WORKSHEETS
        union all
        select ''CLN_HERITAGE_GOLF_REF_PROPERTY_WORKSHEETS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_REFERENCES
        union all
        select ''CLN_HERITAGE_GOLF_REF_ACCOUNT_MAPPING'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_HERITAGE_GOLF_REF_ACCOUNT_MAPPING
        union all
        select ''CLN_HERITAGE_GOLF_REF_ACCOUNT_MAPPING'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_HHG_TR12_ACCOUNTS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''HHG'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''HHG'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- INVITED_CLUBS  (from build 16 reconcile_INVITED_CLUBS.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    -- ------------------------------------------------------------------------
    -- measures per table per layer, as objects keyed by metric
    -- ------------------------------------------------------------------------
    m as (
        -- ESSBASE_EXTRACT
        select ''FIN_GL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''AMT'', sum(iff(lower(trim(m.dt)) = ''non-currency'', 0, coalesce(e.actual_amount, 0) + coalesce(e.forecast_amount, 0) + coalesce(e.budget_amount, 0))), ''STAT'', sum(iff(lower(trim(m.dt)) = ''non-currency'', coalesce(e.actual_amount, 0) + coalesce(e.forecast_amount, 0) + coalesce(e.budget_amount, 0), 0))) o
        from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_FIN_GL_MONTHLY e
        left join (select account, min(data_type) dt from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_ACCOUNT group by account) m on m.account = e.account
        union all
        select ''FIN_GL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0))
        from __DB__.STAGING.STG_INVITED_CLUBS_ESSBASE_EXTRACT
        union all
        -- facts in XFRM, four H1-routed streams, by source table
        select split_part(source_table, ''CLN_INVITED_CLUBS_'', 2), ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', sum(source_amount), ''STAT'', sum(stat_value))
        from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_INVITED_CLUBS_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_INVITED_CLUBS_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_INVITED_CLUBS_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_INVITED_CLUBS_UNKNOWN)
        group by source_table
        union all
        -- facts in SEM, six tables, this lane, by source table
        select split_part(source_table, ''CLN_INVITED_CLUBS_'', 2), ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', sum(source_amount), ''STAT'', sum(stat_value))
        from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN)
        where source_lane = ''INVITED_CLUBS''
        group by source_table
        union all
        -- dictionary ACCOUNTS
        select ''REF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_ACCOUNTS
        union all
        select ''REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_INVITED_CLUBS_ACCOUNTS
        union all
        -- dictionary META_ACCOUNT
        select ''REF_HIERARCHY_ACCOUNT'', ''CLN'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_ACCOUNT
        union all
        select ''REF_HIERARCHY_ACCOUNT'', ''STG'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from __DB__.STAGING.STG_INVITED_CLUBS_META_ACCOUNT
        union all
        -- dictionary META_DEPARTMENT
        select ''REF_HIERARCHY_DEPARTMENT'', ''CLN'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_DEPARTMENT
        union all
        select ''REF_HIERARCHY_DEPARTMENT'', ''STG'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from __DB__.STAGING.STG_INVITED_CLUBS_META_DEPARTMENT
        union all
        -- dictionary META_ENTITY
        select ''REF_HIERARCHY_ENTITY'', ''CLN'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_ENTITY
        union all
        select ''REF_HIERARCHY_ENTITY'', ''STG'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from __DB__.STAGING.STG_INVITED_CLUBS_META_ENTITY
        union all
        -- dictionary META_LOCATION
        select ''REF_HIERARCHY_LOCATION'', ''CLN'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_LOCATION
        union all
        select ''REF_HIERARCHY_LOCATION'', ''STG'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from __DB__.STAGING.STG_INVITED_CLUBS_META_LOCATION
        union all
        -- dictionary META_SUBACCOUNT
        select ''REF_HIERARCHY_SUBACCOUNT'', ''CLN'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from CLN.BOX_INVESTMENT_DATA.CLN_INVITED_CLUBS_REF_HIERARCHY_SUBACCOUNT
        union all
        select ''REF_HIERARCHY_SUBACCOUNT'', ''STG'', object_construct(''ROWS'', count(*), ''SOURCE_ROW_NUMBER'', sum(source_row_number)) from __DB__.STAGING.STG_INVITED_CLUBS_META_SUBACCOUNT
    )
    -- ------------------------------------------------------------------------
    -- one row per table per metric, layers side by side
    -- ------------------------------------------------------------------------
    , r as (
        select
              m.t                                        as source_table
            , f.key::varchar                             as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''INVITED_CLUBS'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''INVITED_CLUBS'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- JW_VENICE  (from build 19 reconcile_JW_VENICE.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''CLN_JW_VENICE_FCAST_ACT_FORECAST'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''TOTAL'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY where source_object = ''REPORT_CELLS: JW_VENICE_FCAST_ACT_FORECAST''
        union all
        select ''CLN_JW_VENICE_FCAST_ACT_FORECAST'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_FCAST_ACT_FORECAST
        union all
        select ''CLN_JW_VENICE_FCAST_ACT_FORECAST'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY'' and (source_line_key) in (select source_line_key from __DB__.STAGING.STG_JW_VENICE_FCAST_ACT_FORECAST)
        union all
        select ''CLN_JW_VENICE_FCAST_ACT_FORECAST'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY'' and (source_line_key) in (select source_line_key from __DB__.STAGING.STG_JW_VENICE_FCAST_ACT_FORECAST)
        union all
        select ''CLN_JW_VENICE_FCAST_BY_PERIOD'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''TOTAL'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY where source_object = ''REPORT_CELLS: JW_VENICE_FCAST_BY_PERIOD''
        union all
        select ''CLN_JW_VENICE_FCAST_BY_PERIOD'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_FCAST_BY_PERIOD
        union all
        select ''CLN_JW_VENICE_FCAST_BY_PERIOD'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_line_key, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY'' and (source_line_key) in (select source_line_key from __DB__.STAGING.STG_JW_VENICE_FCAST_BY_PERIOD)
        union all
        select ''CLN_JW_VENICE_FCAST_BY_PERIOD'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_line_key, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_SUMMARY'' and (source_line_key) in (select source_line_key from __DB__.STAGING.STG_JW_VENICE_FCAST_BY_PERIOD)
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_FTE'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 4, ''TOTAL'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)+coalesce(sum(previous_forecast_amount),0)+coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_FTE
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_FTE'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_FTE
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_FTE'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_FTE''
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_FTE'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_FTE''
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_HEADCOUNT'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 4, ''TOTAL'', coalesce(sum(actual_amount),0)+coalesce(sum(forecast_amount),0)+coalesce(sum(previous_forecast_amount),0)+coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_HEADCOUNT
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_HEADCOUNT'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_HEADCOUNT
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_HEADCOUNT'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_HEADCOUNT''
        union all
        select ''CLN_JW_VENICE_OPS_LABOR_HEADCOUNT'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_OPS_LABOR_HEADCOUNT''
        union all
        select ''CLN_JW_VENICE_FIN_PL_DEPARTMENT'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''TOTAL'', coalesce(sum(actual_amount),0)+coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_DEPARTMENT
        union all
        select ''CLN_JW_VENICE_FIN_PL_DEPARTMENT'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_MONTHLY_PL_DEPT
        union all
        select ''CLN_JW_VENICE_FIN_PL_DEPARTMENT'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_DEPARTMENT''
        union all
        select ''CLN_JW_VENICE_FIN_PL_DEPARTMENT'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_PL_DEPARTMENT''
        union all
        select ''CLN_JW_VENICE_FIN_CAPEX'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''TOTAL'', coalesce(sum(actual_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_CAPEX
        union all
        select ''CLN_JW_VENICE_FIN_CAPEX'', ''STG'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_JW_VENICE_CAPEX
        union all
        select ''CLN_JW_VENICE_FIN_CAPEX'', ''XFRM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_JW_VENICE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_CAPEX''
        union all
        select ''CLN_JW_VENICE_FIN_CAPEX'', ''SEM'', object_construct(''ROWS'', count(*), ''TOTAL'', coalesce(sum(source_amount),0)+coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_FIN_CAPEX''
        union all
        select ''CLN_JW_VENICE_PACE_OTB_DAILY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(OCCUPANCY),0), ''ROOMS_TRANSIENT'', coalesce(sum(ROOMS_TRANSIENT),0), ''ROOMS_GROUP_DEDUCT'', coalesce(sum(ROOMS_GROUP_DEDUCT),0), ''ROOMS_COMP_HOUSE'', coalesce(sum(ROOMS_COMP_HOUSE),0), ''ROOMS_TOTAL'', coalesce(sum(ROOMS_TOTAL),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_OTB_DAILY
        union all
        select ''CLN_JW_VENICE_PACE_OTB_DAILY'', ''STG'', object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(OCCUPANCY),0), ''ROOMS_TRANSIENT'', coalesce(sum(ROOMS_TRANSIENT),0), ''ROOMS_GROUP_DEDUCT'', coalesce(sum(ROOMS_GROUP_DEDUCT),0), ''ROOMS_COMP_HOUSE'', coalesce(sum(ROOMS_COMP_HOUSE),0), ''ROOMS_TOTAL'', coalesce(sum(ROOMS_TOTAL),0)) from __DB__.STAGING.STG_JW_VENICE_PACE_OTB_DAILY
        union all
        select ''CLN_JW_VENICE_PACE_OTB_DAILY'', ''XFRM'', object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(OCCUPANCY),0), ''ROOMS_TRANSIENT'', coalesce(sum(ROOMS_TRANSIENT),0), ''ROOMS_GROUP_DEDUCT'', coalesce(sum(ROOMS_GROUP_DEDUCT),0), ''ROOMS_COMP_HOUSE'', coalesce(sum(ROOMS_COMP_HOUSE),0), ''ROOMS_TOTAL'', coalesce(sum(ROOMS_TOTAL),0)) from __DB__.TRANSFORMATION.XFRM_JW_VENICE_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_OTB_DAILY''
        union all
        -- SEM_AI_PACING (D-51): rows = XFRM rows x 5 metric columns; VALUE summed per METRIC_NAME
        select ''CLN_JW_VENICE_PACE_OTB_DAILY'', ''SEM'', object_construct(''ROWS'', count(*) / 5, ''OCCUPANCY'', coalesce(sum(iff(metric_name = ''OCCUPANCY'', value, null)),0), ''ROOMS_TRANSIENT'', coalesce(sum(iff(metric_name = ''ROOMS_TRANSIENT'', value, null)),0), ''ROOMS_GROUP_DEDUCT'', coalesce(sum(iff(metric_name = ''ROOMS_GROUP_DEDUCT'', value, null)),0), ''ROOMS_COMP_HOUSE'', coalesce(sum(iff(metric_name = ''ROOMS_COMP_HOUSE'', value, null)),0), ''ROOMS_TOTAL'', coalesce(sum(iff(metric_name = ''ROOMS_TOTAL'', value, null)),0)) from __DB__.SEMANTIC.SEM_AI_PACING where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_OTB_DAILY''
        union all
        select ''CLN_JW_VENICE_PACE_SEGMENT_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ROOM_NIGHTS'', coalesce(sum(ROOM_NIGHTS),0), ''ROOM_REVENUE'', coalesce(sum(ROOM_REVENUE),0), ''ADR'', coalesce(sum(ADR),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_SEGMENT_MONTHLY
        union all
        select ''CLN_JW_VENICE_PACE_SEGMENT_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''ROOM_NIGHTS'', coalesce(sum(ROOM_NIGHTS),0), ''ROOM_REVENUE'', coalesce(sum(ROOM_REVENUE),0), ''ADR'', coalesce(sum(ADR),0)) from __DB__.STAGING.STG_JW_VENICE_PACE_SEGMENT_MONTHLY
        union all
        select ''CLN_JW_VENICE_PACE_SEGMENT_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ROOM_NIGHTS'', coalesce(sum(ROOM_NIGHTS),0), ''ROOM_REVENUE'', coalesce(sum(ROOM_REVENUE),0), ''ADR'', coalesce(sum(ADR),0)) from __DB__.TRANSFORMATION.XFRM_JW_VENICE_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_SEGMENT_MONTHLY''
        union all
        -- SEM_AI_PACING (D-51): rows = XFRM rows x 3 metric columns; VALUE summed per METRIC_NAME
        select ''CLN_JW_VENICE_PACE_SEGMENT_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*) / 3, ''ROOM_NIGHTS'', coalesce(sum(iff(metric_name = ''ROOM_NIGHTS'', value, null)),0), ''ROOM_REVENUE'', coalesce(sum(iff(metric_name = ''ROOM_REVENUE'', value, null)),0), ''ADR'', coalesce(sum(iff(metric_name = ''ADR'', value, null)),0)) from __DB__.SEMANTIC.SEM_AI_PACING where source_lane = ''JW_VENICE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_PACE_SEGMENT_MONTHLY''
        union all
        select ''CLN_JW_VENICE_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_JW_VENICE_REF_ACCOUNTS
        union all
        select ''CLN_JW_VENICE_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_JW_VENICE_ACCOUNTS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''JW_VENICE'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''JW_VENICE'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- THE_PIG  (from build 21 reconcile_THE_PIG.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        -- P&L fact (build 21): x2, AMT / STAT split by the staged statistic lines
        select ''PIG_HOTELS_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''AMT'', coalesce(sum(iff(account_line_number in (''C00001-050'',''C00008-050'',''C00010-050''), 0, coalesce(actual_amount,0)+coalesce(forecast_amount,0))),0), ''STAT'', coalesce(sum(iff(account_line_number in (''C00001-050'',''C00008-050'',''C00010-050''), coalesce(actual_amount,0)+coalesce(forecast_amount,0), 0)),0), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_FIN_PL_MONTHLY
        union all
        select ''PIG_HOTELS_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount),0) / 2) from __DB__.STAGING.STG_THE_PIG_PL_MONTHLY
        union all
        select ''PIG_HOTELS_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THE_PIG_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THE_PIG_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THE_PIG_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THE_PIG_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_FIN_PL_MONTHLY''
        union all
        select ''PIG_HOTELS_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''THE_PIG'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_FIN_PL_MONTHLY''
        union all
        select ''PIG_HOTELS_REF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_REF_ACCOUNTS
        union all
        select ''PIG_HOTELS_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_THE_PIG_ACCOUNTS
        union all
        select ''PIG_HOTELS_PACE_THIS_YEAR'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''TODAY_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_rooms_commit_pickup_7_day), 0), ''TODAY_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_room_revenue_commit_pickup_7_day), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_rooms_commit_pickup_7_day), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_room_revenue_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_rooms_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_room_revenue_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_rooms_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_room_revenue_commit_pickup_7_day), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_PACE_OTB_MONTHLY where pace_year = ''THIS_YEAR''
        union all
        select ''PIG_HOTELS_PACE_THIS_YEAR'', ''STG'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''TODAY_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_rooms_commit_pickup_7_day), 0), ''TODAY_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_room_revenue_commit_pickup_7_day), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_rooms_commit_pickup_7_day), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_room_revenue_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_rooms_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_room_revenue_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_rooms_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_room_revenue_commit_pickup_7_day), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.STAGING.STG_THE_PIG_PACE_THIS_YEAR
        union all
        select ''PIG_HOTELS_PACE_THIS_YEAR'', ''XFRM'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''TODAY_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_rooms_commit_pickup_7_day), 0), ''TODAY_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(today_room_revenue_commit_pickup_7_day), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_rooms_commit_pickup_7_day), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(stly_date_room_revenue_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_rooms_commit_pickup_7_day), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(final_ly_date_room_revenue_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_rooms_commit_pickup_7_day), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY'', coalesce(sum(st2y_date_room_revenue_commit_pickup_7_day), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_pickup_7_day_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_PICKUP_7_DAY_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_pickup_7_day_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.TRANSFORMATION.XFRM_THE_PIG_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_PACE_OTB_MONTHLY'' and (source_file_path, source_row_number) in (select source_file_path, source_row_number from __DB__.STAGING.STG_THE_PIG_PACE_THIS_YEAR)
        union all
        select ''PIG_HOTELS_PACE_NEXT_YEAR'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_PACE_OTB_MONTHLY where pace_year = ''NEXT_YEAR''
        union all
        select ''PIG_HOTELS_PACE_NEXT_YEAR'', ''STG'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.STAGING.STG_THE_PIG_PACE_NEXT_YEAR
        union all
        select ''PIG_HOTELS_PACE_NEXT_YEAR'', ''XFRM'', object_construct(''ROWS'', count(*), ''TODAY_ROOMS_COMMIT'', coalesce(sum(today_rooms_commit), 0), ''TODAY_ROOM_REVENUE_COMMIT'', coalesce(sum(today_room_revenue_commit), 0), ''STLY_DATE_ROOMS_COMMIT'', coalesce(sum(stly_date_rooms_commit), 0), ''STLY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(stly_date_room_revenue_commit), 0), ''FINAL_LY_DATE_ROOMS_COMMIT'', coalesce(sum(final_ly_date_rooms_commit), 0), ''FINAL_LY_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(final_ly_date_room_revenue_commit), 0), ''ST2Y_DATE_ROOMS_COMMIT'', coalesce(sum(st2y_date_rooms_commit), 0), ''ST2Y_DATE_ROOM_REVENUE_COMMIT'', coalesce(sum(st2y_date_room_revenue_commit), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_rooms_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_rooms_commit_change), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_stly_date_room_revenue_commit_diff), 0), ''TODAY_VS_STLY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_stly_date_room_revenue_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_rooms_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_rooms_commit_change), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_diff), 0), ''TODAY_VS_FINAL_LY_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_final_ly_date_room_revenue_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_rooms_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOMS_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_rooms_commit_change), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_DIFF'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_diff), 0), ''TODAY_VS_ST2Y_DATE_ROOM_REVENUE_COMMIT_CHANGE'', coalesce(sum(today_vs_st2y_date_room_revenue_commit_change), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.TRANSFORMATION.XFRM_THE_PIG_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_PIG_HOTELS_PACE_OTB_MONTHLY'' and (source_file_path, source_row_number) in (select source_file_path, source_row_number from __DB__.STAGING.STG_THE_PIG_PACE_NEXT_YEAR)
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''THE_PIG'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''THE_PIG'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- THIRD_SPACE  (from build 22 reconcile_THIRD_SPACE.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''THIRD_SPACE_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''FORECAST'', coalesce(sum(forecast_amount), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_FIN_PL_MONTHLY
        union all
        select ''THIRD_SPACE_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(measure_column = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_THIRD_SPACE_PL_MONTHLY
        union all
        select ''THIRD_SPACE_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THIRD_SPACE_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THIRD_SPACE_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THIRD_SPACE_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_THIRD_SPACE_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_FIN_PL_MONTHLY''
        union all
        select ''THIRD_SPACE_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''THIRD_SPACE'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_FIN_PL_MONTHLY''
        union all
        select ''THIRD_SPACE_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) o from CLN.BOX_INVESTMENT_DATA.CLN_THIRD_SPACE_REF_ACCOUNTS
        union all
        select ''THIRD_SPACE_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_THIRD_SPACE_ACCOUNTS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''THIRD_SPACE'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''THIRD_SPACE'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- W_SHERATON_MALDIVES  (from build 22 reconcile_W_SHERATON_MALDIVES.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''W_SHERATON_MALDIVES_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''FORECAST'', coalesce(sum(forecast_amount), 0), ''BUDGET'', coalesce(sum(budget_amount), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_MONTHLY
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(measure_column = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(measure_column = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_W_SHERATON_MALDIVES_PL_MONTHLY
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_MONTHLY''
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''W_SHERATON_MALDIVES'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_MONTHLY''
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_OWNER'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''FORECAST'', coalesce(sum(forecast_amount), 0), ''BUDGET'', coalesce(sum(budget_amount), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_OWNER
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_OWNER'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(measure_column = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(measure_column = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_W_SHERATON_MALDIVES_PL_OWNER
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_OWNER'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_OWNER''
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_OWNER'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''W_SHERATON_MALDIVES'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_OWNER''
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_SUMMARY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 3, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''FORECAST'', coalesce(sum(forecast_amount), 0), ''BUDGET'', coalesce(sum(budget_amount), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_SUMMARY
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_SUMMARY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(measure_column = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(measure_column = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_W_SHERATON_MALDIVES_PL_SUMMARY
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_SUMMARY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_SUMMARY''
        union all
        select ''W_SHERATON_MALDIVES_FIN_PL_SUMMARY'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(category = ''FORECAST'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''W_SHERATON_MALDIVES'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_PL_SUMMARY''
        union all
        select ''W_SHERATON_MALDIVES_FIN_BALANCE_SHEET'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''ACTUAL'', coalesce(sum(actual_balance), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_BALANCE_SHEET
        union all
        select ''W_SHERATON_MALDIVES_FIN_BALANCE_SHEET'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_W_SHERATON_MALDIVES_BALANCE_SHEET
        union all
        select ''W_SHERATON_MALDIVES_FIN_BALANCE_SHEET'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_W_SHERATON_MALDIVES_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_BALANCE_SHEET''
        union all
        select ''W_SHERATON_MALDIVES_FIN_BALANCE_SHEET'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''W_SHERATON_MALDIVES'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_FIN_BALANCE_SHEET''
        union all
        select ''W_SHERATON_MALDIVES_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) o from CLN.BOX_INVESTMENT_DATA.CLN_W_SHERATON_MALDIVES_REF_ACCOUNTS
        union all
        select ''W_SHERATON_MALDIVES_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_W_SHERATON_MALDIVES_ACCOUNTS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''W_SHERATON_MALDIVES'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''W_SHERATON_MALDIVES'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- HICV  (from build 23 reconcile_HICV.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''HICV_FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 4, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''FORECAST'', coalesce(sum(forecast_amount), 0), ''PREVIOUS_FORECAST'', coalesce(sum(previous_forecast_amount), 0), ''BUDGET'', coalesce(sum(budget_amount), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_PL_MONTHLY
        union all
        select ''HICV_FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(source_measure = ''ACTUAL_AMOUNT'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(source_measure = ''FORECAST_AMOUNT'', coalesce(source_amount, stat_value, 0), 0)), 0), ''PREVIOUS_FORECAST'', coalesce(sum(iff(source_measure = ''PREVIOUS_FORECAST_AMOUNT'', coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(source_measure = ''BUDGET_AMOUNT'', coalesce(source_amount, stat_value, 0), 0)), 0)) from __DB__.STAGING.STG_HICV_PL
        union all
        select ''HICV_FIN_PL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(scenario in (''FORENOV'', ''FORECAST_AMOUNT''), coalesce(source_amount, stat_value, 0), 0)), 0), ''PREVIOUS_FORECAST'', coalesce(sum(iff(scenario in (''FOREOCT'', ''PREVIOUS_FORECAST_AMOUNT''), coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_INCOME_STATEMENT union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_BALANCE_SHEET union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_OPERATING_METRICS union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_PL_MONTHLY''
        union all
        select ''HICV_FIN_PL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0), ''FORECAST'', coalesce(sum(iff(scenario in (''FORENOV'', ''FORECAST_AMOUNT''), coalesce(source_amount, stat_value, 0), 0)), 0), ''PREVIOUS_FORECAST'', coalesce(sum(iff(scenario in (''FOREOCT'', ''PREVIOUS_FORECAST_AMOUNT''), coalesce(source_amount, stat_value, 0), 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HICV'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_PL_MONTHLY''
        union all
        select ''HICV_FIN_GL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''ACTUAL'', coalesce(sum(actual_amount), 0), ''SOURCE_LINES_COMBINED'', coalesce(sum(source_lines_combined), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_GL_MONTHLY
        union all
        select ''HICV_FIN_GL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(source_amount), 0), ''SOURCE_LINES_COMBINED'', coalesce(sum(source_lines_combined), 0)) from __DB__.STAGING.STG_HICV_GL
        union all
        select ''HICV_FIN_GL_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_INCOME_STATEMENT union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_BALANCE_SHEET union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_OPERATING_METRICS union all select source_table, category, scenario, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HICV_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_GL_MONTHLY''
        union all
        select ''HICV_FIN_GL_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', coalesce(source_amount, stat_value, 0), 0)), 0)) from (select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, scenario, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HICV'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_FIN_GL_MONTHLY''
        union all
        select ''HICV_OPS_KPI_WEEKLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_KPI_WEEKLY
        union all
        select ''HICV_OPS_KPI_WEEKLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) from __DB__.STAGING.STG_HICV_KPI_WEEKLY
        union all
        select ''HICV_OPS_KPI_WEEKLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) from __DB__.TRANSFORMATION.XFRM_HICV_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_KPI_WEEKLY''
        union all
        select ''HICV_OPS_KPI_WEEKLY'', ''SEM'', object_construct(''ROWS'', count(*) / 2, ''ACTUAL_AMOUNT'', coalesce(sum(iff(metric_name = ''ACTUAL_AMOUNT'', value, 0)), 0), ''ACTUAL_AMOUNT_NONNULL'', count(iff(metric_name = ''ACTUAL_AMOUNT'', value, null)), ''BUDGET_AMOUNT'', coalesce(sum(iff(metric_name = ''BUDGET_AMOUNT'', value, 0)), 0), ''BUDGET_AMOUNT_NONNULL'', count(iff(metric_name = ''BUDGET_AMOUNT'', value, null))) from __DB__.SEMANTIC.SEM_AI_PACING where source_lane = ''HICV'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_KPI_WEEKLY''
        union all
        select ''HICV_OPS_TREND_WEEKLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_TREND_WEEKLY
        union all
        select ''HICV_OPS_TREND_WEEKLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) from __DB__.STAGING.STG_HICV_TREND_WEEKLY
        union all
        select ''HICV_OPS_TREND_WEEKLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount), ''BUDGET_AMOUNT'', coalesce(sum(budget_amount), 0), ''BUDGET_AMOUNT_NONNULL'', count(budget_amount)) from __DB__.TRANSFORMATION.XFRM_HICV_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_TREND_WEEKLY''
        union all
        select ''HICV_OPS_TREND_WEEKLY'', ''SEM'', object_construct(''ROWS'', count(*) / 2, ''ACTUAL_AMOUNT'', coalesce(sum(iff(metric_name = ''ACTUAL_AMOUNT'', value, 0)), 0), ''ACTUAL_AMOUNT_NONNULL'', count(iff(metric_name = ''ACTUAL_AMOUNT'', value, null)), ''BUDGET_AMOUNT'', coalesce(sum(iff(metric_name = ''BUDGET_AMOUNT'', value, 0)), 0), ''BUDGET_AMOUNT_NONNULL'', count(iff(metric_name = ''BUDGET_AMOUNT'', value, null))) from __DB__.SEMANTIC.SEM_AI_PACING where source_lane = ''HICV'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_OPS_TREND_WEEKLY''
        union all
        select ''HICV_PACE_RESERVATIONS_WEEKLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_PACE_RESERVATIONS_WEEKLY
        union all
        select ''HICV_PACE_RESERVATIONS_WEEKLY'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount)) from __DB__.STAGING.STG_HICV_RESERVATIONS_WEEKLY
        union all
        select ''HICV_PACE_RESERVATIONS_WEEKLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL_AMOUNT'', coalesce(sum(actual_amount), 0), ''ACTUAL_AMOUNT_NONNULL'', count(actual_amount)) from __DB__.TRANSFORMATION.XFRM_HICV_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_PACE_RESERVATIONS_WEEKLY''
        union all
        select ''HICV_PACE_RESERVATIONS_WEEKLY'', ''SEM'', object_construct(''ROWS'', count(*) / 1, ''ACTUAL_AMOUNT'', coalesce(sum(iff(metric_name = ''ACTUAL_AMOUNT'', value, 0)), 0), ''ACTUAL_AMOUNT_NONNULL'', count(iff(metric_name = ''ACTUAL_AMOUNT'', value, null))) from __DB__.SEMANTIC.SEM_AI_PACING where source_lane = ''HICV'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_HICV_PACE_RESERVATIONS_WEEKLY''
        union all
        select ''HICV_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ROW_COUNT'', coalesce(sum(row_count), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_REF_ACCOUNTS
        union all
        select ''HICV_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', coalesce(sum(ref_row_count), 0)) from __DB__.STAGING.STG_HICV_ACCOUNTS
        union all
        select ''HICV_REF_PROPERTY_ROOM_KEYS'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''ROOM_KEYS'', coalesce(sum(room_keys), 0), ''UNITS'', coalesce(sum(units), 0), ''CURRENT_KEYS'', coalesce(sum(current_keys), 0), ''BEDROOMS'', coalesce(sum(bedrooms), 0), ''IHG_COUNT'', coalesce(sum(ihg_count), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_HICV_REF_PROPERTY_ROOM_KEYS
        union all
        select ''HICV_REF_PROPERTY_ROOM_KEYS'', ''STG'', object_construct(''ROWS'', count(*), ''ROOM_KEYS'', coalesce(sum(room_keys), 0), ''UNITS'', coalesce(sum(units), 0), ''CURRENT_KEYS'', coalesce(sum(current_keys), 0), ''BEDROOMS'', coalesce(sum(bedrooms), 0), ''IHG_COUNT'', coalesce(sum(ihg_count), 0)) from __DB__.STAGING.STG_HICV_ROOM_KEYS
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''HICV'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''HICV'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- BEAUMIER  (from build 23 reconcile_BEAUMIER.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''CLN_BEAUMIER_FIN_FORECAST_VERSIONS'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''AMT'', coalesce(sum(amount),0), ''STAT'', 0) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS
        union all
        select ''CLN_BEAUMIER_FIN_FORECAST_VERSIONS'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_BEAUMIER_BP
        union all
        select ''CLN_BEAUMIER_FIN_FORECAST_VERSIONS'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS''
        union all
        select ''CLN_BEAUMIER_FIN_FORECAST_VERSIONS'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BEAUMIER'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_FORECAST_VERSIONS''
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''AMT'', coalesce(sum(amount),0), ''STAT'', 0) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_BEAUMIER_BUDGET
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY''
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BEAUMIER'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY''
        union all
        select ''CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(occupancy), 0), ''ROOMS_REVENUE'', coalesce(sum(rooms_revenue), 0), ''OCCUPANCY_N_1'', coalesce(sum(occupancy_n_1), 0), ''ROOMS_REVENUE_N_1'', coalesce(sum(rooms_revenue_n_1), 0), ''OCCUPANCY_N_2'', coalesce(sum(occupancy_n_2), 0), ''ROOMS_REVENUE_N_2'', coalesce(sum(rooms_revenue_n_2), 0), ''OCCUPANCY_N_3'', coalesce(sum(occupancy_n_3), 0), ''ROOMS_REVENUE_N_3'', coalesce(sum(rooms_revenue_n_3), 0), ''OCCUPANCY_N_4'', coalesce(sum(occupancy_n_4), 0), ''ROOMS_REVENUE_N_4'', coalesce(sum(rooms_revenue_n_4), 0), ''OCCUPANCY_N_5'', coalesce(sum(occupancy_n_5), 0), ''ROOMS_REVENUE_N_5'', coalesce(sum(rooms_revenue_n_5), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY
        union all
        select ''CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(occupancy), 0), ''ROOMS_REVENUE'', coalesce(sum(rooms_revenue), 0), ''OCCUPANCY_N_1'', coalesce(sum(occupancy_n_1), 0), ''ROOMS_REVENUE_N_1'', coalesce(sum(rooms_revenue_n_1), 0), ''OCCUPANCY_N_2'', coalesce(sum(occupancy_n_2), 0), ''ROOMS_REVENUE_N_2'', coalesce(sum(rooms_revenue_n_2), 0), ''OCCUPANCY_N_3'', coalesce(sum(occupancy_n_3), 0), ''ROOMS_REVENUE_N_3'', coalesce(sum(rooms_revenue_n_3), 0), ''OCCUPANCY_N_4'', coalesce(sum(occupancy_n_4), 0), ''ROOMS_REVENUE_N_4'', coalesce(sum(rooms_revenue_n_4), 0), ''OCCUPANCY_N_5'', coalesce(sum(occupancy_n_5), 0), ''ROOMS_REVENUE_N_5'', coalesce(sum(rooms_revenue_n_5), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.STAGING.STG_BEAUMIER_CANCELLATIONS
        union all
        select ''CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''OCCUPANCY'', coalesce(sum(occupancy), 0), ''ROOMS_REVENUE'', coalesce(sum(rooms_revenue), 0), ''OCCUPANCY_N_1'', coalesce(sum(occupancy_n_1), 0), ''ROOMS_REVENUE_N_1'', coalesce(sum(rooms_revenue_n_1), 0), ''OCCUPANCY_N_2'', coalesce(sum(occupancy_n_2), 0), ''ROOMS_REVENUE_N_2'', coalesce(sum(rooms_revenue_n_2), 0), ''OCCUPANCY_N_3'', coalesce(sum(occupancy_n_3), 0), ''ROOMS_REVENUE_N_3'', coalesce(sum(rooms_revenue_n_3), 0), ''OCCUPANCY_N_4'', coalesce(sum(occupancy_n_4), 0), ''ROOMS_REVENUE_N_4'', coalesce(sum(rooms_revenue_n_4), 0), ''OCCUPANCY_N_5'', coalesce(sum(occupancy_n_5), 0), ''ROOMS_REVENUE_N_5'', coalesce(sum(rooms_revenue_n_5), 0), ''SOURCE_ROW_NUMBER'', coalesce(sum(source_row_number), 0)) from __DB__.TRANSFORMATION.XFRM_BEAUMIER_PACING where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY''
        union all
        select ''CLN_BEAUMIER_REF_ACCOUNTS'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_REF_ACCOUNTS
        union all
        select ''CLN_BEAUMIER_REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_BEAUMIER_ACCOUNTS
        union all
        select ''CLN_BEAUMIER_REF_HIERARCHY_PL_LINE'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_REF_HIERARCHY_PL_LINE
        union all
        select ''CLN_BEAUMIER_REF_HIERARCHY_PL_LINE'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_BEAUMIER_HIERARCHY
        union all
        select ''CLN_BEAUMIER_REF_PROPERTIES'' t, ''CLN'' l, object_construct(''ROWS'', count(*)) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_REF_PROPERTIES
        union all
        select ''CLN_BEAUMIER_REF_PROPERTIES'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_BEAUMIER_LOCATION_MAP
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 1, ''AMT'', coalesce(sum(budget_amount),0), ''STAT'', 0) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_BEAUMIER_BUDGET_USALI
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI''
        union all
        select ''CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BEAUMIER'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI''
        union all
        select ''CLN_BEAUMIER_OPS_STATS_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 4, ''AMT'', 0, ''STAT'', coalesce(sum(budget_opening_days),0) + coalesce(sum(budget_keys),0) + coalesce(sum(budget_rooms_sold),0) + coalesce(sum(budget_rooms_available),0)) o from CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_OPS_STATS_MONTHLY
        union all
        select ''CLN_BEAUMIER_OPS_STATS_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from __DB__.STAGING.STG_BEAUMIER_OPS_STATS
        union all
        select ''CLN_BEAUMIER_OPS_STATS_MONTHLY'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BEAUMIER_UNKNOWN) where source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_OPS_STATS_MONTHLY''
        union all
        select ''CLN_BEAUMIER_OPS_STATS_MONTHLY'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount),0), ''STAT'', coalesce(sum(stat_value),0)) from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BEAUMIER'' and source_table = ''CLN.BOX_INVESTMENT_DATA.CLN_BEAUMIER_OPS_STATS_MONTHLY''
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''BEAUMIER'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''BEAUMIER'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- DAVIDSON  (from build 24 reconcile_DAVIDSON.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    -- ------------------------------------------------------------------------
    -- measures per table per layer, as objects keyed by metric
    -- ------------------------------------------------------------------------
    m as (
        -- HOTEL_MONTHLY_REPORT
        select ''FIN_PL_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2
             , ''AMT'', sum(iff((upper(trim(line_class)) in (''ADR'', ''ROOMS'') or coalesce(regexp_count(account, ''-'') = 5 and left(split_part(account, ''-'', 2), 1) = ''9'', false)), 0, coalesce(actual_amount, 0) + coalesce(forecast_amount, 0)))
             , ''STAT'', sum(iff((upper(trim(line_class)) in (''ADR'', ''ROOMS'') or coalesce(regexp_count(account, ''-'') = 5 and left(split_part(account, ''-'', 2), 1) = ''9'', false)), coalesce(actual_amount, 0) + coalesce(forecast_amount, 0), 0))
             , ''ACTUAL_SOURCE_ROW_NUMBER'', sum(actual_source_row_number), ''FORECAST_SOURCE_ROW_NUMBER'', sum(forecast_source_row_number)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_MONTHLY
        union all
        select ''FIN_PL_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)
             , ''ACTUAL_SOURCE_ROW_NUMBER'', sum(actual_source_row_number) / 2, ''FORECAST_SOURCE_ROW_NUMBER'', sum(forecast_source_row_number) / 2)
        from __DB__.STAGING.STG_DAVIDSON_HOTEL_MONTHLY_REPORT
        union all
        -- FULL_YEAR_PL
        select ''FIN_PL_SUMMARY'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2
             , ''AMT'', sum(iff((report_sheet = ''SUMMARY'' and regexp_like(section, ''^\\\\[.*\\\\]$|^[A-Z]{6} ?-.*'')), 0, coalesce(actual_amount, 0) + coalesce(forecast_amount, 0)))
             , ''STAT'', sum(iff((report_sheet = ''SUMMARY'' and regexp_like(section, ''^\\\\[.*\\\\]$|^[A-Z]{6} ?-.*'')), coalesce(actual_amount, 0) + coalesce(forecast_amount, 0), 0))
             , ''ACTUAL_SOURCE_ROW_NUMBER'', sum(actual_source_row_number), ''FORECAST_SOURCE_ROW_NUMBER'', sum(forecast_source_row_number)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_PL_SUMMARY
        union all
        select ''FIN_PL_SUMMARY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)
             , ''ACTUAL_SOURCE_ROW_NUMBER'', sum(actual_source_row_number) / 2, ''FORECAST_SOURCE_ROW_NUMBER'', sum(forecast_source_row_number) / 2)
        from __DB__.STAGING.STG_DAVIDSON_FULL_YEAR_PL
        union all
        -- HOTEL_BUDGET (build 19)
        select ''FIN_BUDGET_MONTHLY'' t, ''CLN'' l, object_construct(''ROWS'', count(*)
             , ''AMT'', sum(iff((upper(trim(line_class)) in (''ADR'', ''ROOMS'') or coalesce(regexp_count(account, ''-'') = 5 and left(split_part(account, ''-'', 2), 1) = ''9'', false)), 0, coalesce(budget_amount, 0)))
             , ''STAT'', sum(iff((upper(trim(line_class)) in (''ADR'', ''ROOMS'') or coalesce(regexp_count(account, ''-'') = 5 and left(split_part(account, ''-'', 2), 1) = ''9'', false)), coalesce(budget_amount, 0), 0))
             , ''SOURCE_ROW_NUMBER'', sum(source_row_number)) o
        from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_FIN_BUDGET_MONTHLY
        union all
        select ''FIN_BUDGET_MONTHLY'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)
             , ''SOURCE_ROW_NUMBER'', sum(source_row_number))
        from __DB__.STAGING.STG_DAVIDSON_HOTEL_BUDGET
        union all
        -- facts in XFRM, four H1-routed streams, by source table
        select split_part(source_table, ''CLN_DAVIDSON_'', 2), ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0))
        from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_DAVIDSON_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_DAVIDSON_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_DAVIDSON_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_DAVIDSON_UNKNOWN)
        group by source_table
        union all
        -- facts in SEM, six tables, this lane, by source table
        select split_part(source_table, ''CLN_DAVIDSON_'', 2), ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0))
        from (select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN)
        where source_lane = ''DAVIDSON''
        group by source_table
        union all
        -- dictionaries (build 21): ACCOUNT_MAPPING (replaces ACCOUNT_LOOKUP) and the six segment tables
        select ''REF_ACCOUNT_MAPPING'', ''CLN'', object_construct(''ROWS'', count(*), ''HISTORIC_GL_CODE'', sum(historic_gl_code), ''ACCOUNT_CODE'', sum(account_code)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_ACCOUNT_MAPPING
        union all
        select ''REF_ACCOUNT_MAPPING'', ''STG'', object_construct(''ROWS'', count(*), ''HISTORIC_GL_CODE'', sum(historic_gl_code), ''ACCOUNT_CODE'', sum(account_code)) from __DB__.STAGING.STG_DAVIDSON_ACCOUNT_MAPPING
        union all
        select ''REF_DEPARTMENTS'', ''CLN'', object_construct(''ROWS'', count(*)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_DEPARTMENTS
        union all
        select ''REF_DEPARTMENTS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_DAVIDSON_DEPARTMENTS
        union all
        select ''REF_CHART_OF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ACCOUNT_CODE'', sum(try_to_number(account_code::varchar))) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_CHART_OF_ACCOUNTS
        union all
        select ''REF_CHART_OF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ACCOUNT_CODE'', sum(try_to_number(account_code::varchar))) from __DB__.STAGING.STG_DAVIDSON_CHART_OF_ACCOUNTS
        union all
        select ''REF_REVENUE_CATEGORIES'', ''CLN'', object_construct(''ROWS'', count(*)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_REVENUE_CATEGORIES
        union all
        select ''REF_REVENUE_CATEGORIES'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_DAVIDSON_REVENUE_CATEGORIES
        union all
        select ''REF_SALES_ITEMS'', ''CLN'', object_construct(''ROWS'', count(*)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_SALES_ITEMS
        union all
        select ''REF_SALES_ITEMS'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_DAVIDSON_SALES_ITEMS
        union all
        select ''REF_SPEND_CATEGORIES'', ''CLN'', object_construct(''ROWS'', count(*)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_SPEND_CATEGORIES
        union all
        select ''REF_SPEND_CATEGORIES'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_DAVIDSON_SPEND_CATEGORIES
        union all
        select ''REF_LABOR_TYPES'', ''CLN'', object_construct(''ROWS'', count(*)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_LABOR_TYPES
        union all
        select ''REF_LABOR_TYPES'', ''STG'', object_construct(''ROWS'', count(*)) from __DB__.STAGING.STG_DAVIDSON_LABOR_TYPES
        union all
        -- dictionary ACCOUNTS
        select ''REF_ACCOUNTS'', ''CLN'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from CLN.BOX_INVESTMENT_DATA.CLN_DAVIDSON_REF_ACCOUNTS
        union all
        select ''REF_ACCOUNTS'', ''STG'', object_construct(''ROWS'', count(*), ''ROW_COUNT'', sum(row_count)) from __DB__.STAGING.STG_DAVIDSON_ACCOUNTS
    )
    -- ------------------------------------------------------------------------
    -- one row per table per metric, layers side by side
    -- ------------------------------------------------------------------------
    , r as (
        select
              m.t                                        as source_table
            , f.key::varchar                             as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''DAVIDSON'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''DAVIDSON'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- KSL_SELECT_SERVICE  (from build 25 reconcile_KSL_SELECT_SERVICE.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('with a as (with
    m as (
        select ''DAILY_LABOR'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(amounts), 0), ''STAT'', coalesce(sum(hours), 0)) o from CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR
        union all
        select ''DAILY_LABOR'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_KSL_SELECT_SERVICE_DAILY_LABOR
        union all
        select ''DAILY_LABOR'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR''
        union all
        select ''DAILY_LABOR'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''KSL_SELECT_SERVICE'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR''
        union all
        select ''DAILY_EXTENDED'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_KSL_SELECT_SERVICE_DAILY_EXTENDED
        union all
        select ''DAILY_EXTENDED'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_EXTENDED''
        union all
        select ''DAILY_EXTENDED'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''KSL_SELECT_SERVICE'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_EXTENDED''
        union all
        select ''MONTHLY_EXTENDED'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_KSL_SELECT_SERVICE_MONTHLY_EXTENDED
        union all
        select ''MONTHLY_EXTENDED'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_MONTHLY_EXTENDED''
        union all
        select ''MONTHLY_EXTENDED'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''KSL_SELECT_SERVICE'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_MONTHLY_EXTENDED''
        union all
        select ''LEDGER_BATCHES'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_KSL_SELECT_SERVICE_LEDGER_BATCHES
        union all
        select ''LEDGER_BATCHES'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_LEDGER_BATCHES''
        union all
        select ''LEDGER_BATCHES'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''KSL_SELECT_SERVICE'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''KSL_SELECT_SERVICE'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_LEDGER_BATCHES''
    )
    , r as (
        select m.t source_table, f.key::varchar metric
             , max(iff(m.l = ''CLN'',  f.value::float, null)) cln
             , max(iff(m.l = ''STG'',  f.value::float, null)) stg
             , max(iff(m.l = ''XFRM'', f.value::float, null)) xfrm
             , max(iff(m.l = ''SEM'',  f.value::float, null)) sem
        from m, lateral flatten(input => m.o) f group by 1, 2
    )
    , chk as (
        select r.*
             , case
                   when stg is null or xfrm is null or sem is null           then ''FAIL''
                   when cln is not null and abs(stg - cln) > 0.005           then ''FAIL''
                   when abs(xfrm - stg) > 0.005 or abs(sem - stg) > 0.005    then ''FAIL''
                   else ''PASS''
               end status
        from r
        union all
        -- labor reaches only operating metrics: 0 labor rows in any other stream / table
        select ''DAILY_LABOR'', ''ROWS_OUTSIDE_OPERATING_METRICS'', null, null
             , (select count(*) from (select source_table from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_INCOME_STATEMENT union all select source_table from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_BALANCE_SHEET union all select source_table from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_UNKNOWN union all select source_table from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_PACING) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR'')
             , (select count(*) from (select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''KSL_SELECT_SERVICE'' and source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR'')
             , null
        union all
        -- personal data (owner Q-03): no person column in TRANSFORMATION or SEMANTIC,
        -- and SOURCE_LINE_KEY null on every labor row
        select ''PERSONAL_DATA'', ''PERSON_COLUMNS_IN_XFRM_OR_SEM'', null, null
             , (select count(*) from __DB__.INFORMATION_SCHEMA.COLUMNS where table_schema in (''TRANSFORMATION'', ''SEMANTIC'') and column_name in (''PERSON_ID'', ''EMPLOYEE_ID'', ''EMPLOYEE_NAME''))
             , null, null
        union all
        select ''PERSONAL_DATA'', ''LABOR_ROWS_WITH_LINE_KEY'', null, null
             , (select count_if(source_line_key is not null) from __DB__.TRANSFORMATION.XFRM_KSL_SELECT_SERVICE_OPERATING_METRICS where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR'')
             , (select count_if(source_line_key is not null) from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''KSL_SELECT_SERVICE'' and source_table = ''CLN.CLEAN.CUR_PROFITSWORD_KSL_DAILY_LABOR'')
             , null
    )
    select ''KSL_SELECT_SERVICE'' lane, source_table, metric, cln, stg, xfrm, sem
         , case when metric in (''ROWS_OUTSIDE_OPERATING_METRICS'', ''PERSON_COLUMNS_IN_XFRM_OR_SEM'', ''LABOR_ROWS_WITH_LINE_KEY'')
                then iff(coalesce(xfrm, 0) = 0 and coalesce(sem, 0) = 0, ''PASS'', ''FAIL'') else status end status
    from chk) select lane, source_table, metric, cln, stg, xfrm, sem, status from a union all select ''KSL_SELECT_SERVICE'', ''TOTAL'', ''FAILURES'', null, count_if(status = ''FAIL''), null, null, iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'') from a order by source_table = ''TOTAL'', source_table, metric', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- PEREGRINE_RESORTS  (from build 25 reconcile_PEREGRINE_RESORTS.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('with a as (with
    m as (
        select ''DAILY_LABOR'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(amounts), 0), ''STAT'', coalesce(sum(hours), 0)) o from CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR
        union all
        select ''DAILY_LABOR'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_PEREGRINE_RESORTS_DAILY_LABOR
        union all
        select ''DAILY_LABOR'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR''
        union all
        select ''DAILY_LABOR'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''PEREGRINE_RESORTS'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR''
        union all
        select ''DAILY_EXTENDED'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_PEREGRINE_RESORTS_DAILY_EXTENDED
        union all
        select ''DAILY_EXTENDED'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_EXTENDED''
        union all
        select ''DAILY_EXTENDED'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''PEREGRINE_RESORTS'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_EXTENDED''
        union all
        select ''MONTHLY_EXTENDED'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_PEREGRINE_RESORTS_MONTHLY_EXTENDED
        union all
        select ''MONTHLY_EXTENDED'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_MONTHLY_EXTENDED''
        union all
        select ''MONTHLY_EXTENDED'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''PEREGRINE_RESORTS'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_MONTHLY_EXTENDED''
        union all
        select ''LEDGER_BATCHES'', ''STG'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from __DB__.STAGING.STG_PEREGRINE_RESORTS_LEDGER_BATCHES
        union all
        select ''LEDGER_BATCHES'', ''XFRM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_BALANCE_SHEET union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_OPERATING_METRICS union all select source_table, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_UNKNOWN) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_LEDGER_BATCHES''
        union all
        select ''LEDGER_BATCHES'', ''SEM'', object_construct(''ROWS'', count(*), ''AMT'', coalesce(sum(source_amount), 0), ''STAT'', coalesce(sum(stat_value), 0)) from (select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''PEREGRINE_RESORTS'' union all select source_table, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN where source_lane = ''PEREGRINE_RESORTS'') where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_LEDGER_BATCHES''
    )
    , r as (
        select m.t source_table, f.key::varchar metric
             , max(iff(m.l = ''CLN'',  f.value::float, null)) cln
             , max(iff(m.l = ''STG'',  f.value::float, null)) stg
             , max(iff(m.l = ''XFRM'', f.value::float, null)) xfrm
             , max(iff(m.l = ''SEM'',  f.value::float, null)) sem
        from m, lateral flatten(input => m.o) f group by 1, 2
    )
    , chk as (
        select r.*
             , case
                   when stg is null or xfrm is null or sem is null           then ''FAIL''
                   when cln is not null and abs(stg - cln) > 0.005           then ''FAIL''
                   when abs(xfrm - stg) > 0.005 or abs(sem - stg) > 0.005    then ''FAIL''
                   else ''PASS''
               end status
        from r
        union all
        -- labor reaches only operating metrics: 0 labor rows in any other stream / table
        select ''DAILY_LABOR'', ''ROWS_OUTSIDE_OPERATING_METRICS'', null, null
             , (select count(*) from (select source_table from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_INCOME_STATEMENT union all select source_table from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_BALANCE_SHEET union all select source_table from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_UNKNOWN union all select source_table from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_PACING) where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR'')
             , (select count(*) from (select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''PEREGRINE_RESORTS'' and source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR'')
             , null
        union all
        -- personal data (owner Q-03): no person column in TRANSFORMATION or SEMANTIC,
        -- and SOURCE_LINE_KEY null on every labor row
        select ''PERSONAL_DATA'', ''PERSON_COLUMNS_IN_XFRM_OR_SEM'', null, null
             , (select count(*) from __DB__.INFORMATION_SCHEMA.COLUMNS where table_schema in (''TRANSFORMATION'', ''SEMANTIC'') and column_name in (''PERSON_ID'', ''EMPLOYEE_ID'', ''EMPLOYEE_NAME''))
             , null, null
        union all
        select ''PERSONAL_DATA'', ''LABOR_ROWS_WITH_LINE_KEY'', null, null
             , (select count_if(source_line_key is not null) from __DB__.TRANSFORMATION.XFRM_PEREGRINE_RESORTS_OPERATING_METRICS where source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR'')
             , (select count_if(source_line_key is not null) from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane = ''PEREGRINE_RESORTS'' and source_table = ''CLN.CLEAN.CUR_PROFITSWORD_PEREGRINE_DAILY_LABOR'')
             , null
    )
    select ''PEREGRINE_RESORTS'' lane, source_table, metric, cln, stg, xfrm, sem
         , case when metric in (''ROWS_OUTSIDE_OPERATING_METRICS'', ''PERSON_COLUMNS_IN_XFRM_OR_SEM'', ''LABOR_ROWS_WITH_LINE_KEY'')
                then iff(coalesce(xfrm, 0) = 0 and coalesce(sem, 0) = 0, ''PASS'', ''FAIL'') else status end status
    from chk) select lane, source_table, metric, cln, stg, xfrm, sem, status from a union all select ''PEREGRINE_RESORTS'', ''TOTAL'', ''FAILURES'', null, count_if(status = ''FAIL''), null, null, iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'') from a order by source_table = ''TOTAL'', source_table, metric', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- BECKONS  (from build 26 reconcile_BECKONS.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''BECKONS_INCOME_STATEMENT_ACTUALS'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(transaction_amount_base), 0), ''AUD'', coalesce(sum(transaction_amount_aud), 0)) o from CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_ACTUALS
        union all
        select ''BECKONS_INCOME_STATEMENT_ACTUALS'', ''STG'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0), ''AUD'', coalesce(sum(transaction_amount_aud), 0)) from __DB__.STAGING.STG_BECKONS_ACTUALS
        union all
        select ''BECKONS_INCOME_STATEMENT_ACTUALS'', ''XFRM'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_UNKNOWN) where source_table = ''CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_ACTUALS''
        union all
        select ''BECKONS_INCOME_STATEMENT_ACTUALS'', ''SEM'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BECKONS'' and source_table = ''CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_ACTUALS''
        union all
        select ''BECKONS_INCOME_STATEMENT_BUDGET'' t, ''CLN'' l, object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(budget_amount_base), 0), ''AUD'', coalesce(sum(budget_amount_aud), 0)) o from CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_BUDGET
        union all
        select ''BECKONS_INCOME_STATEMENT_BUDGET'', ''STG'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0), ''AUD'', coalesce(sum(budget_amount_aud), 0)) from __DB__.STAGING.STG_BECKONS_BUDGET
        union all
        select ''BECKONS_INCOME_STATEMENT_BUDGET'', ''XFRM'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_BECKONS_UNKNOWN) where source_table = ''CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_BUDGET''
        union all
        select ''BECKONS_INCOME_STATEMENT_BUDGET'', ''SEM'', object_construct(''ROWS'', count(*), ''BASE'', coalesce(sum(coalesce(source_amount, stat_value, 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''BECKONS'' and source_table = ''CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_BUDGET''
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''BECKONS'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''BECKONS'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);

    -- ------------------------------------------------------------------------
    -- HAI_HOSPITALITY  (from build 26 reconcile_HAI_HOSPITALITY.sql)
    -- ------------------------------------------------------------------------
    v_sql := replace('
    with
    m as (
        select ''HAI_HOSPITALITY_INCOME_STATEMENT'' t, ''CLN'' l, object_construct(''ROWS'', count(*) * 2, ''ACTUAL'', coalesce(sum(amount_actual), 0), ''BUDGET'', coalesce(sum(amount_budget), 0)) o from CLN.DATA_SHARE.CLN_HAI_HOSPITALITY_INCOME_STATEMENT
        union all
        select ''HAI_HOSPITALITY_INCOME_STATEMENT'', ''STG'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(measure_column = ''ACTUAL'', source_amount, 0)), 0), ''BUDGET'', coalesce(sum(iff(measure_column = ''BUDGET'', source_amount, 0)), 0)) from __DB__.STAGING.STG_HAI_HOSPITALITY_INCOME_STATEMENT
        union all
        select ''HAI_HOSPITALITY_INCOME_STATEMENT'', ''XFRM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', source_amount, 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', source_amount, 0)), 0)) from (select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HAI_HOSPITALITY_INCOME_STATEMENT union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HAI_HOSPITALITY_BALANCE_SHEET union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HAI_HOSPITALITY_OPERATING_METRICS union all select source_table, category, source_amount, stat_value from __DB__.TRANSFORMATION.XFRM_HAI_HOSPITALITY_UNKNOWN) where source_table = ''CLN.DATA_SHARE.CLN_HAI_HOSPITALITY_INCOME_STATEMENT''
        union all
        select ''HAI_HOSPITALITY_INCOME_STATEMENT'', ''SEM'', object_construct(''ROWS'', count(*), ''ACTUAL'', coalesce(sum(iff(category = ''ACTUAL'', source_amount, 0)), 0), ''BUDGET'', coalesce(sum(iff(category = ''BUDGET'', source_amount, 0)), 0)) from (select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_BALANCE_SHEET union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_OPERATING_METRICS union all select source_lane, source_table, category, source_amount, stat_value from __DB__.SEMANTIC.SEM_AI_UNKNOWN) where source_lane = ''HAI_HOSPITALITY'' and source_table = ''CLN.DATA_SHARE.CLN_HAI_HOSPITALITY_INCOME_STATEMENT''
    )
    , r as (
        select
              m.t                                          as source_table
            , f.key::varchar                               as metric
            , max(iff(m.l = ''CLN'',  f.value::float, null)) as cln
            , max(iff(m.l = ''STG'',  f.value::float, null)) as stg
            , max(iff(m.l = ''XFRM'', f.value::float, null)) as xfrm
            , max(iff(m.l = ''SEM'',  f.value::float, null)) as sem
        from m, lateral flatten(input => m.o) f
        group by 1, 2
    )
    , chk as (
        select
              r.*
            , case
                  when cln is null                                    then ''FAIL''
                  when stg  is null or abs(stg  - cln) > 0.005        then ''FAIL''
                  when xfrm is not null and abs(xfrm - cln) > 0.005   then ''FAIL''
                  when sem  is not null and abs(sem  - cln) > 0.005   then ''FAIL''
                  else ''PASS''
              end as status
        from r
    )
    select ''HAI_HOSPITALITY'' as lane, source_table, metric, cln, stg, xfrm, sem, status
    from chk
    union all
    select ''HAI_HOSPITALITY'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null
         , iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'')
    from chk
    order by source_table = ''TOTAL'', source_table, metric
    ', '__DB__', :v_db);
    res := (execute immediate :v_sql);
    v_ids := array_append(v_ids, sqlid);
    -- ------------------------------------------------------------------------
    -- union of the lane results, then the single total
    -- ------------------------------------------------------------------------
    for i in 0 to array_size(:v_ids) - 1 do
        v_fin := v_fin || iff(i = 0, '', ' union all ') || 'select lane, source_table, metric, cln, stg, xfrm, sem, status from table(result_scan(''' || v_ids[i]::varchar || '''))';
    end for;
    v_sql := 'with a as (' || v_fin || ') '
          || 'select lane, source_table, metric, cln, stg, xfrm, sem, status from a where source_table <> ''TOTAL'' '
          || 'union all '
          || 'select ''ALL'', ''TOTAL'', ''FAILURES'', count_if(status = ''FAIL''), null, null, null, iff(count_if(status = ''FAIL'') = 0, ''PASS'', ''FAIL'') from a where source_table <> ''TOTAL'' '
          || 'order by source_table = ''TOTAL'', lane, source_table, metric';
    res := (execute immediate :v_sql);
    return table(res);
end;
$$
