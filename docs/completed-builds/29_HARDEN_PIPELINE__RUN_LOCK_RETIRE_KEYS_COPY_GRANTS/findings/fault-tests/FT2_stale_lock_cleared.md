# Fault test 2: a stale lock is cleared

**Set-up:** the same held lock, with STARTED_AT 5 hours ago (the stale limit is 4 hours), not released.

**Call:** `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'THIRD_SPACE')`.

**Result: PASS.**
- **The run took the lock and completed:** "1 lanes, 4 MAINs, 0 new keys to master, 813 LAST_SEEN refreshed".
- **The takeover was logged:** "STALE LOCK CLEARED: held by OTHER_USER / G2M_SYSADMIN / session 111 since 2026-12-01 05:34:44 -08:00 on DEV_G2M_AI".
- **Lock after:**
  - HOLDER: G2M_MCP_AGENT_SVC / G2M_MCP_AGENT / session 932325774459154
  - HOLDER_QUERY_ID: 932325774459154
  - ENV: DEV_G2M_AI
  - LANE: THIRD_SPACE
  - STARTED_AT: 2026-12-01 10:34:46.306 -0800
  - RELEASED_AT: 2026-12-01 10:37:01.483 -0800
  - LAST_RESULT: RUN_PIPELINE DEV_G2M_AI lane THIRD_SPACE COMPLETE: 1 lanes, 4 MAINs, 0 new keys to master, 813 LAST_SEEN refreshed, 135s
