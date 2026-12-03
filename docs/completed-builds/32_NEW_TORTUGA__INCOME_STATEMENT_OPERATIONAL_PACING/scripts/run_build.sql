-- scripts/run_build.sql (build 32): test harness, never deployed.
-- Lane TORTUGA's three MAINs, then the shared semantic MAIN. Stops at the first failure.
call DEV_G2M_AI.STAGING.SPROC_STG_TORTUGA_MAIN();
call DEV_G2M_AI.XREF_SNAPSHOT.SPROC_XREF_TORTUGA_MAIN();
call DEV_G2M_AI.TRANSFORMATION.SPROC_XFRM_TORTUGA_MAIN();
call DEV_G2M_AI.SEMANTIC.SPROC_SEM_AI_MAIN();
