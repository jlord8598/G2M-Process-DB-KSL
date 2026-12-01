# Fault test 1: a concurrent run is refused

**Set-up:** PIPELINE_RUN_LOCK set as held by another session (holder "OTHER_USER / G2M_SYSADMIN / session 111"), started 1 minute earlier, not released. That is the state a run in progress leaves. A truly parallel call cannot be made from this single session, so this simulates the second caller.

**Call:** `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'THIRD_SPACE')`.

**Result: PASS.**
- **Refused with the tag:** `RUN_PIPELINE_LOCKED: SPROC_RUN_PIPELINE refused, run lock held by OTHER_USER / G2M_SYSADMIN / session 111 (session 111) since 2026-12-01 10:33:26 -08:00 on DEV_G2M_AI; it is stale after 4 hours`.
- **RUN_PIPELINE_STEP = the same text.**
- **The lock was left exactly as it was:**
  - HOLDER: OTHER_USER / G2M_SYSADMIN / session 111
  - HOLDER_QUERY_ID: 111
  - ENV: DEV_G2M_AI
  - LANE: None
  - STARTED_AT: 2026-12-01 10:33:26.962 -0800
  - RELEASED_AT: None
  - LAST_RESULT: None
- **Nothing ran:** test master THIRD_SPACE count and max LAST_SEEN unchanged; STG_THIRD_SPACE_PL_MONTHLY last altered 2026-12-01 10:26:35.343 -0800 (before the test).
