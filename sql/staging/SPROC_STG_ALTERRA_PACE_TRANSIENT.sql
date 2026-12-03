CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_ALTERRA_PACE_TRANSIENT(P_RUN_ID VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_ALTERRA_PACE_TRANSIENT  (build 31)
-- Builds STAGING.STG_ALTERRA_PACE_TRANSIENT from
-- CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_PACE_TRANSIENT_MONTHLY.
-- Pacing source: transient pace and weekly pick-up by resort, long by METRIC, as-of
-- SNAPSHOT_DATE (5 weekly snapshots, M1 g). Three report tabs that largely repeat
-- each other, resort totals with Branded / Managed / Owned lines, regional
-- subtotals and Alterra Total: all kept (D-25; owner Q-07, Q-08).
-- Kept in its own shape (D-24): every source column verbatim, plus RUN_ID,
-- SOURCE_LANE and SOURCE_TABLE. Never feeds the seeder (D-37).
-- Identity form: long. count(source) = count(staged).
-- Unique line: SOURCE_FILE_PATH | REPORT_TAB | SOURCE_CELL (M1 g).
-- ============================================================================
declare
    v_rows integer;
begin
    create or replace table DEV_G2M_AI.STAGING.STG_ALTERRA_PACE_TRANSIENT as
    select
          :P_RUN_ID::varchar  as run_id
        , 'ALTERRA'::varchar  as source_lane
        , 'CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_PACE_TRANSIENT_MONTHLY'::varchar  as source_table
        , src.*
    from CLN.BOX_INVESTMENT_DATA.CLN_ALTERRA_PACE_TRANSIENT_MONTHLY src
    where 1=1;

    v_rows := (select count(*) from DEV_G2M_AI.STAGING.STG_ALTERRA_PACE_TRANSIENT);
    return 'STG_ALTERRA_PACE_TRANSIENT rows=' || v_rows;
end;
$$;
