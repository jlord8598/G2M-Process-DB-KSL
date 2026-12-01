# Fault test 3: a failed run releases its lock

**Set-up:** SPROC_XFRM_THIRD_SPACE_MAIN redefined to read a missing table, so the run fails after it has taken the lock and done the master step.

**Call:** `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'THIRD_SPACE')`.

**Result: PASS.**
- **The original error propagated unchanged:** "Object 'DEV_G2M_AI.TRANSFORMATION.B29_FT3_NO_SUCH_TABLE' does not exist ...".
- **RUN_PIPELINE_STEP = "TRANSFORMATION.SPROC_XFRM_THIRD_SPACE_MAIN"** (where it stopped).
- **The lock was released by the handler, within the same second:**
  - HOLDER: G2M_MCP_AGENT_SVC / G2M_MCP_AGENT / session 932325774459154
  - HOLDER_QUERY_ID: 932325774459154
  - ENV: DEV_G2M_AI
  - LANE: THIRD_SPACE
  - STARTED_AT: 2026-12-01 10:37:15.903 -0800
  - RELEASED_AT: 2026-12-01 10:37:34.486 -0800
  - LAST_RESULT: FAILED: Uncaught exception of type 'EXPRESSION_ERROR' on line 4 at position 9 : SQL compilation error:Object 'DEV_G2M_AI.TRANSFORMATION.B29_FT3_NO_SUCH_TABLE' 
- **The next run took the lock at once and completed** (OK; released 2026-12-01 10:39:42.911 -0800).
- The faulted MAIN was restored from file; parity 216 / 216.
