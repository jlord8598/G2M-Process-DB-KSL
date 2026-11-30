execute immediate $$
-- ============================================================================
-- scripts/run_build.sql  (build 27: attribute refresh D-53, BEAUMIER and
-- DAVIDSON department names, NOT_IN_MASTER; 16 classified lanes rebuilt; UNDER_CANVAS
-- and NEWBURY excluded from the proof, owner Q-08/Q-09)
-- Test harness, not part of the pipeline. Never deployed; parity never sees it.
-- Every rebuilt lane's STG MAIN, then XREF, then XFRM, then SPROC_SEM_AI_MAIN.
-- WESTIN_HILTON_HEAD and OUTRIGGER (pacing only) are not called (D-42).
-- Catches nothing: the first failure stops the block.
--     select $RUN_BUILD_STARTED, $RUN_BUILD_COMPLETED;
-- ============================================================================
declare
    v_r      varchar;
    v_log    varchar default '';
begin
    execute immediate 'set RUN_BUILD_COMPLETED = ''''';
    execute immediate 'set RUN_BUILD_STARTED = ''''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_ALTERRA_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_ALTERRA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_ATLANTIC_AVIATION_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_ATLANTIC_AVIATION_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_HERSHA_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_HERSHA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_HHG_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_HHG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_INVITED_CLUBS_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_INVITED_CLUBS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_JW_VENICE_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_JW_VENICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_THE_PIG_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_THE_PIG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_THIRD_SPACE_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_THIRD_SPACE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_W_SHERATON_MALDIVES_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_W_SHERATON_MALDIVES_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_HICV_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_HICV_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_BEAUMIER_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_BEAUMIER_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_DAVIDSON_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_DAVIDSON_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_KSL_SELECT_SERVICE_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_KSL_SELECT_SERVICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_PEREGRINE_RESORTS_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_PEREGRINE_RESORTS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_BECKONS_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_BECKONS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_HAI_HOSPITALITY_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_HAI_HOSPITALITY_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_ALTERRA_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_ALTERRA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_ATLANTIC_AVIATION_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_ATLANTIC_AVIATION_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_HERSHA_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_HERSHA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_HHG_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_HHG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_INVITED_CLUBS_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_INVITED_CLUBS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_JW_VENICE_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_JW_VENICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_THE_PIG_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_THE_PIG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_THIRD_SPACE_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_THIRD_SPACE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_W_SHERATON_MALDIVES_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_W_SHERATON_MALDIVES_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_HICV_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_HICV_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_BEAUMIER_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_BEAUMIER_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_DAVIDSON_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_DAVIDSON_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_KSL_SELECT_SERVICE_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_KSL_SELECT_SERVICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_PEREGRINE_RESORTS_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_PEREGRINE_RESORTS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_BECKONS_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_BECKONS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_HAI_HOSPITALITY_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_HAI_HOSPITALITY_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_ALTERRA_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_ALTERRA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_ATLANTIC_AVIATION_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_ATLANTIC_AVIATION_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_HERSHA_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_HERSHA_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_HHG_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_HHG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_INVITED_CLUBS_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_INVITED_CLUBS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_JW_VENICE_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_JW_VENICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_THE_PIG_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_THE_PIG_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_THIRD_SPACE_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_THIRD_SPACE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_W_SHERATON_MALDIVES_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_W_SHERATON_MALDIVES_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_HICV_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_HICV_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_BEAUMIER_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_BEAUMIER_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_DAVIDSON_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_DAVIDSON_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_KSL_SELECT_SERVICE_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_KSL_SELECT_SERVICE_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_PEREGRINE_RESORTS_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_PEREGRINE_RESORTS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_BECKONS_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_BECKONS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_HAI_HOSPITALITY_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_HAI_HOSPITALITY_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_SEM_AI_MAIN''';
    call DEV_G2M_AI.SEMANTIC.SPROC_SEM_AI_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''DONE''';
    return v_log;
end;
$$
