execute immediate $$
-- ============================================================================
-- scripts/run_build.sql  (build 28: UNDER_CANVAS rebuilt, D-44)
-- Test harness, not part of the pipeline. Never deployed; parity never sees it.
-- The lane's STG MAIN, then XREF, then XFRM, then SPROC_SEM_AI_MAIN.
-- Catches nothing: the first failure stops the block.
--     select $RUN_BUILD_STARTED, $RUN_BUILD_COMPLETED;
-- ============================================================================
declare
    v_r      varchar;
    v_log    varchar default '';
begin
    execute immediate 'set RUN_BUILD_COMPLETED = ''''';
    execute immediate 'set RUN_BUILD_STARTED = ''''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_STG_UNDER_CANVAS_MAIN''';
    call DEV_G2M_AI.STAGING.SPROC_STG_UNDER_CANVAS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XREF_UNDER_CANVAS_MAIN''';
    call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_UNDER_CANVAS_MAIN() into :v_r;
    v_log := v_log || v_r || '\n';
    execute immediate 'set RUN_BUILD_COMPLETED = ''' || replace(replace(left(v_log, 200000), '\n', ' | '), '''', '') || '''';

    execute immediate 'set RUN_BUILD_STARTED = ''SPROC_XFRM_UNDER_CANVAS_MAIN''';
    call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_UNDER_CANVAS_MAIN() into :v_r;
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
