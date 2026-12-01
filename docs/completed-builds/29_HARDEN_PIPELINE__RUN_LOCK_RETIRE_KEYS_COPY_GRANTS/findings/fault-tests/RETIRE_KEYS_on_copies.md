# SPROC_RETIRE_KEYS on copies of the master and both snapshots

**Copies:** TEST_MASTER, TEST_MASTER_HISTORY, TEST_DEV1_SNAPSHOT (stands in for DEV1), TEST_BUILD_SNAPSHOT (stands in for DEV_G2M_AI). Lane UNDER_CANVAS; latest run in the DEV1 copy RUN_20261130_145024_292. Before: master / DEV1 snapshot / DEV_G2M_AI snapshot UNDER_CANVAS 4,496 each; history 0.

**Every guard refuses with RETIRE_KEYS_GUARD: and changes nothing** (counts unchanged after each; RETIRE_KEYS_STEP = the message):

| Guard | Trigger (on a copy, reverted after) | Message counts |
|---|---|---|
| expected count | called with 1145 | candidates 1146 (expected 1145) |
| reviewed | REVIEWED_BY set on 1 candidate | reviewed 1 |
| seen in the current extract | 1 candidate's master LAST_SEEN set to the latest run | seen in latest run: 1 |
| successor required | the 1 successor of a candidate hidden | without successor 1 |
| opt-in | same, with allow-no-successor true and count 1145 | "without successor 1 (allowed)"; refused only by the count |
| zero candidates (re-run after retiring) | called again with 1146 | candidates 0 (expected 1146) |
| bad env / count 0 | 'PROD' (test allows DEV1 only); count 0 | E_ARGS |
| **transaction rollback** | lane HHG, 30 candidates: a second DEV1-snapshot row for one, marked seen | **RETIRE_KEYS_ROLLBACK:** history 30, master 30, DEV1 snapshot 31, expected 30. Every table unchanged, history included. |

- **Fixed during the test:** the zero-candidate re-run first failed with "Executing NULL or empty statement" (count_if over no rows is null) instead of the guard message. Counts are now coalesced to 0 and it refuses cleanly. It changed nothing in either form.

**Retirement:** `SPROC_RETIRE_KEYS('DEV1', 'UNDER_CANVAS', 1146)` returned "he DEV1 snapshot (not retired) 0 | RETIRED 1146: history 1146, master 1146, DEV1 snapshot 1146, DEV_G2M_AI snapshot 1146".
- History rows 1,146 (1,146 distinct keys, all "All Departments (Excl. SC, A&G, Eng)", 0 reviewed; reason "SPROC_RETIRE_KEYS DEV1 UNDER_CANVAS: not seen in RUN_20261130_145024_292").
- After: master / DEV1 snapshot / DEV_G2M_AI snapshot UNDER_CANVAS 3,350 each; "All Departments" left 0 / 0 / 0.
- The temp key table was dropped.
- **The real master and DEV_G2M_AI snapshot were untouched:** 4,496 UNDER_CANVAS each.
