# Fault test 6: an injected duplicate key fails the run

**Set-up:** an exact copy of the THIRD_SPACE master row Battersea / KPIs / "Beginning Membership Count" / STATISTIC inserted into the test master.

**Call:** `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'THIRD_SPACE')`.

**Result: PASS.**
- **Failed with the tag:** `RUN_PIPELINE_DUPLICATE_KEYS: SPROC_RUN_PIPELINE failed the duplicate-key check before the master step: 0 duplicate five-part key(s) among this executions snapshot keys, 1 in the master`. (The apostrophe in "execution's" is stripped so it cannot break the cast.)
- RUN_PIPELINE_STEP = the same text.
- **It stopped before the master step:** test master THIRD_SPACE 814 rows, max LAST_SEEN RUN_20261201_104023_946, both unchanged. THIRD_SPACE transformation did not run (XFRM_THIRD_SPACE_UNKNOWN last altered 2026-12-01 10:41:48.359 -0800, from FT4).
- **Lock released** by the handler, with LAST_RESULT "FAILED: ...RUN_PIPELINE_DUPLICATE_KEYS...".
- The duplicate was removed; the row restored from the master (1 row).

**Not injected:** a duplicate among this execution's snapshot keys. That half uses the same query over the snapshot, but injecting it means writing a bad row into the real DEV_G2M_AI classification table. P1 / P2 ran it on every lane: 0 exact, 73 case-only groups (logged, N-85).
