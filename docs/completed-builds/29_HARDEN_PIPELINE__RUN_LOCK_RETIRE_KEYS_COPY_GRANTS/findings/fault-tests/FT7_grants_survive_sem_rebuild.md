# Fault test 7: grants survive a SEM rebuild (N-83; Q-11 declined: a role this one can grant to)

**Control** (scratch table DEV_G2M_AI.UTIL.TMP_B29_GRANTS_CTL, SELECT granted to G2M_SYSADMIN), to show the test can see the difference:
- after a plain `create or replace table ... as`: [['OWNERSHIP', 'G2M_MCP_AGENT']] (the SELECT is lost);
- after `create or replace table ... copy grants as`: [['OWNERSHIP', 'G2M_MCP_AGENT'], ['SELECT', 'G2M_SYSADMIN']] (kept).

**Test:**
- SELECT granted to G2M_SYSADMIN on all 7 DEV_G2M_AI.SEMANTIC.SEM_AI_* tables;
- then P2, a full pipeline run, whose SPROC_SEM_AI_MAIN recreated every table (all 7 CREATED timestamps changed).

**Result: PASS.** All 7 carry, after the rebuild, exactly the grants they had before: OWNERSHIP G2M_MCP_AGENT and SELECT G2M_SYSADMIN. The test grants were then revoked (each table back to OWNERSHIP only).

**The four DEV1 roles** (G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY, KSL_USER, SVC_SIGMA) are checked by the owner after promotion: runbook step 7, all 7 tables, 5 rows each.
