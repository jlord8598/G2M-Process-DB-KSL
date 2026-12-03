CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_TORTUGA_OPERATIONAL_PACING(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_TORTUGA_OPERATIONAL_PACING  (build 32, new lane)
-- Builds STAGING.STG_TORTUGA_OPERATIONAL_PACING from
-- CLN.DATA_SHARE.CLN_TORTUGA_OPERATIONAL_PACING. Pacing table (D-24, D-51):
-- weekly snapshots of forward bookings by hotel x stay month x segment x
-- channel. Never feeds the seeder (D-37).
-- Identity form: long, count(staged) = count(source). Every column verbatim.
-- SOURCE_LINE_KEY: SNAPSHOT_DATE | HOTEL_CODE | STAY_MONTH_START_DATE |
--   SEGMENT_CODE | CHANNEL | MARKET_SEGMENT_CATEGORY | MACRO_SEGMENT |
--   MACRO_SEGMENT_1 | GLOBAL_INDICATOR | IS_BUDGET_ONLY (unique, M1 d).
-- VP holds staff first names: kept here only, never carried to transformation
--   or SEM_AI_PACING (owner Q-10, as build 18's labor data).
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_TORTUGA_OPERATIONAL_PACING as
    with
    -- ------------------------------------------------------------------------
    -- source
    -- ------------------------------------------------------------------------
    src as (
        select *
        from CLN.DATA_SHARE.CLN_TORTUGA_OPERATIONAL_PACING
    )
    select
          :P_RUN_ID::varchar                                                    as run_id
        , 'TORTUGA'::varchar                                                    as source_lane
        , 'CLN.DATA_SHARE.CLN_TORTUGA_OPERATIONAL_PACING'::varchar              as source_table
        , (coalesce(to_char(src.snapshot_date, 'YYYY-MM-DD'), '~BLANK~')
            || '|' || coalesce(src.hotel_code, '~BLANK~')
            || '|' || coalesce(to_char(src.stay_month_start_date, 'YYYY-MM-DD'), '~BLANK~')
            || '|' || coalesce(src.segment_code, '~BLANK~')
            || '|' || coalesce(src.channel, '~BLANK~')
            || '|' || coalesce(src.market_segment_category, '~BLANK~')
            || '|' || coalesce(src.macro_segment, '~BLANK~')
            || '|' || coalesce(src.macro_segment_1, '~BLANK~')
            || '|' || coalesce(src.global_indicator, '~BLANK~')
            || '|' || coalesce(src.is_budget_only::varchar, '~BLANK~'))::varchar as source_line_key
        -- --------------------------------------------------------------------
        -- raw source columns, verbatim
        -- --------------------------------------------------------------------
        , src.snapshot_date, src.snapshot_key, src.snapshot_year, src.snapshot_month_num, src.snapshot_week_number
        , src.stay_month_start_date, src.stay_month_end_date, src.stay_year, src.stay_month_num, src.forecast_date
        , src.file_date, src.hotel_code, src.hotel_name, src.hotel_operator, src.hotel_brand
        , src.hotel_rooms, src.category as src_category, src.country, src.destination, src.portfolio
        , src.region, src.loaded_name, src.reporting_name, src.comp_status, src.hotel_status
        , src.rebranded, src.hotel_detail, src.vp, src.segment_code, src.segment_name
        , src.channel, src.global_indicator, src.week_view_label, src.week_description, src.market_segment_category
        , src.macro_segment, src.macro_segment_1, src.base_currency_code, src.revenue_cy_net, src.revenue_cy_grs
        , src.revenue_stly_net, src.revenue_stly_grs, src.revenue_stly2_net, src.revenue_stly2_grs, src.revenue_stly3_net
        , src.revenue_stly3_grs, src.revenue_final_1ya_net, src.revenue_final_1ya_grs, src.revenue_final_2ya_net, src.revenue_final_2ya_grs
        , src.revenue_final_3ya_net, src.revenue_final_3ya_grs, src.otb_rns_cy, src.otb_rns_stly, src.otb_rns_2ya
        , src.otb_rns_3ya, src.otb_rns_final_1ya, src.otb_rns_final_2ya, src.otb_rns_final_3ya, src.los_cy
        , src.los_stly, src.los_2ya, src.los_3ya, src.los_final_1ya, src.los_final_2ya
        , src.los_final_3ya, src.guests_cy, src.guests_stly, src.guests_2ya, src.guests_3ya
        , src.guests_final_1ya, src.guests_final_2ya, src.guests_final_3ya, src.otb_rns_fct, src.revenue_fct_net
        , src.revenue_fct_grs, src.otb_rns_pickup_1w, src.otb_rns_pickup_4w, src.revenue_pickup_1w_net, src.revenue_pickup_1w_grs
        , src.revenue_pickup_4w_net, src.revenue_pickup_4w_grs, src.guests_pickup_1w, src.guests_pickup_4w, src.otb_rns_stly_pickup_1w
        , src.otb_rns_stly_pickup_4w, src.revenue_stly_pickup_1w_net, src.revenue_stly_pickup_1w_grs, src.revenue_stly_pickup_4w_net, src.revenue_stly_pickup_4w_grs
        , src.otb_rns_2ya_pickup_1w, src.otb_rns_2ya_pickup_4w, src.otb_rns_3ya_pickup_1w, src.otb_rns_3ya_pickup_4w, src.revenue_2ya_pickup_1w_net
        , src.revenue_2ya_pickup_1w_grs, src.revenue_2ya_pickup_4w_net, src.revenue_2ya_pickup_4w_grs, src.revenue_3ya_pickup_1w_net, src.revenue_3ya_pickup_1w_grs
        , src.revenue_3ya_pickup_4w_net, src.revenue_3ya_pickup_4w_grs, src.otb_rns_bgt, src.revenue_bgt_net, src.revenue_bgt_grs
        , src.avl_rns_bgt, src.pax_fct_bgt, src.packages_budget, src.available_room_nights, src.otb_rns_bgt_ly1
        , src.revenue_bgt_ly1_net, src.revenue_bgt_ly1_grs, src.avl_rns_bgt_ly1, src.pax_fct_bgt_ly1, src.otb_rns_bgt_ly2
        , src.revenue_bgt_ly2_net, src.revenue_bgt_ly2_grs, src.avl_rns_bgt_ly2, src.pax_fct_bgt_ly2, src.lead_time_days
        , src.is_budget_only, src.max_snapshot_date, src.created_date
    from src
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_TORTUGA_OPERATIONAL_PACING);
    return 'STG_TORTUGA_OPERATIONAL_PACING rows=' || v_rows;
end;
$$;
