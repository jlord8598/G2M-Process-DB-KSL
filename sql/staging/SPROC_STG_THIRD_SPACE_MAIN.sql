CREATE OR REPLACE PROCEDURE DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MAIN()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
-- ============================================================================
-- SPROC_STG_THIRD_SPACE_MAIN
-- Staging orchestrator for lane THIRD_SPACE. Builds nothing itself.
-- Stamps its own RUN_ID and passes it to every model it calls.
-- Calls no other MAIN. Catches no exception.
-- Build 22 (new lane). Build 31: the four membership tables.
-- ============================================================================
declare
    v_run_id varchar default 'RUN_' || to_char(current_timestamp(), 'YYYYMMDD_HH24MISS_FF3');
    v_models integer default 0;
    v_r      varchar default '';
    v_log    varchar default '';
begin
    -- ------------------------------------------------------------------------
    -- model calls: dictionaries, facts, pacing
    -- ------------------------------------------------------------------------
    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_ACCOUNTS(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_PL_MONTHLY(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    -- build 31: membership statistics (operating metrics)
    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_STATUS(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_SALES(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_LEAVERS(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MEMBERSHIP_FREEZES(:v_run_id) into :v_r;
    v_log := v_log || '; ' || v_r;
    v_models := v_models + 1;

    return 'SPROC_STG_THIRD_SPACE_MAIN ' || v_run_id || ' models=' || v_models || v_log;
end;
$$;
