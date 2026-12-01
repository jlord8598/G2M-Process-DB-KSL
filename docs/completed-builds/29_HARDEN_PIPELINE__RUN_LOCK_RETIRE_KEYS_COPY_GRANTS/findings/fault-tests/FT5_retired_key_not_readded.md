# Fault test 5: a retired key is not re-added by the next run

**Set-up:**
- the 1,146 UNDER_CANVAS keys retired from the test master by SPROC_RETIRE_KEYS (copies; retirement memo);
- the real DEV_G2M_AI snapshot still holds all 1,146. That is the DEV1 state after build 28, where the old pipeline re-inserted them.
- Before the run: test master UNDER_CANVAS 3350; snapshot keys not in the test master 1146.

**Call:** `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'UNDER_CANVAS')`.

**Result: PASS.**
- The run returned "RUN_PIPELINE DEV_G2M_AI lane UNDER_CANVAS COMPLETE: 1 lanes, 4 MAINs, 0 new keys to master, 3350 LAST_SEEN refreshed, 161s".
- After: test master UNDER_CANVAS 3350, "All Departments" keys 0.
- None of the 1,146 was seen in this execution, so none was inserted.

**At scale (P1, every lane):**
- 6,174 snapshot keys were missing from the test master: NEWBURY 6,118 (the withdrawn ALLHZZ entity), PEREGRINE 34, KSL 16, INVITED_CLUBS 6.
- The old pipeline inserts all 6,174; the hardened one inserted the 56 seen in that execution.
