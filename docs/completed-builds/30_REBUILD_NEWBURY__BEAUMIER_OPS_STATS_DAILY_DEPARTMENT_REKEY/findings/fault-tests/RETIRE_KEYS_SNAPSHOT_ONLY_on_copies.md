# SPROC_RETIRE_KEYS SNAPSHOT_ONLY scope on copies (build 30, owner point 2)

**Copies** in DEV_G2M_AI.UTIL, refreshed 2026-12-02 10:18 PT:
- TEST_MASTER: CLN master, 405,689 rows, NEWBURY 782.
- TEST_BUILD_SNAPSHOT: stands in for the DEV_G2M_AI snapshot, 412,976 rows, NEWBURY 6914, ALLHZZ 6118.
- TEST_DEV1_SNAPSHOT: stands in for DEV1, 412,976 rows.
- TEST_MASTER_HISTORY: 1,146 rows (build 29's test rows).

The procedure under test is DEV_G2M_AI.UTIL.SPROC_RETIRE_KEYS. The old four-argument signature was dropped first, then the five-argument one created (lesson L1, applied in the test schema too).

**Every guard refuses and changes nothing.** After each call, all four copies hash identically to before (hash_agg over the whole table; reverted seeds checked the same way):

| Case | Trigger (on a copy, reverted after) | Result |
|---|---|---|
| expected count | 6117 | RETIRE_KEYS_GUARD: candidates 6118 (expected 6117) |
| successor required | allow-no-successor false | RETIRE_KEYS_GUARD: without successor 6118 |
| reviewed | REVIEW_STATUS 'REVIEWED' on 1 ALLHZZ row | RETIRE_KEYS_GUARD: reviewed 1 |
| key in the master | 1 ALLHZZ key inserted into TEST_MASTER | RETIRE_KEYS_GUARD: candidates 6117 (expected 6118), not-seen keys in the master 2. The key in the master is excluded, never retired by this scope. |
| wrong env for the scope | 'DEV1' with SNAPSHOT_ONLY | E_ARGS |
| wrong env for MASTER | 'DEV_G2M_AI' with the default scope | E_ARGS |
| unknown scope | 'ALL' | E_ARGS |
| count 0 | 0 | E_ARGS |
| **transaction rollback** | a second ALLHZZ row for one candidate, marked seen | **RETIRE_KEYS_ROLLBACK:** history 6118, DEV_G2M_AI snapshot 6119, in the master 0, expected 6118. Every copy unchanged, history included. |
| zero candidates (re-run) | called again after the retirement | RETIRE_KEYS_GUARD: candidates 0 (expected 6118) |

"Seen in the latest run" is 0 by definition for this scope (candidates are the not-seen keys). It is kept as a check and was not separately triggered.

**Retirement:** `SPROC_RETIRE_KEYS('DEV_G2M_AI','NEWBURY',6118,true,'SNAPSHOT_ONLY')` returned:
"SPROC_RETIRE_KEYS SNAPSHOT_ONLY DEV_G2M_AI NEWBURY: candidates 6118 (expected 6118), reviewed 0, seen in latest run RUN_20261202_100507_699: 0, without successor 6118 (allowed), not-seen keys in the master (not retired here) 1 | RETIRED (snapshot only) 6118: history 6118, DEV_G2M_AI snapshot 6118, master 0"

| Copy | Before | After |
|---|---|---|
| TEST_BUILD_SNAPSHOT (the DEV_G2M_AI snapshot) | 412,976 (NEWBURY 6914, ALLHZZ 6118) | 406,858 (NEWBURY 796, ALLHZZ 0) |
| TEST_MASTER | 405,689, hash -2393226018279340167 | 405,689, hash -2393226018279340167 (**unchanged**) |
| TEST_DEV1_SNAPSHOT | 412,976, hash -41890169679269279 | 412,976, hash -41890169679269279 (**unchanged**) |
| TEST_MASTER_HISTORY | 1,146 | 7,264 (+6,118) |

- **History rows:** 6,118, 6,118 distinct keys, all site ALLHZZ.
  - REVIEWED_BY and PROMOTED_AT null (master-only columns).
  - Reason: "SPROC_RETIRE_KEYS SNAPSHOT_ONLY DEV_G2M_AI NEWBURY: snapshot only, never in the master; not seen in RUN_20261202_100507_699 (no-successor keys allowed)".
- The temp key table was dropped.
- **The 1 not-seen key in the master** (the old ops key 3338 / ~BLANK~ / ~BLANK~ / AMOUNT) was reported and left; it is retired with scope MASTER in DEV1 (runbook 9b).

**Master scope, unchanged by this build (regression, rehearsing runbook 9a):**
- The 1,183 BEAUMIER department keys were inserted into TEST_MASTER, as the D-47 merge does.
- Pre-check 1,183 / 0 reviewed / 1,183 ~BLANK~.
- `SPROC_RETIRE_KEYS('DEV1','BEAUMIER',1183)` returned: "SPROC_RETIRE_KEYS DEV1 BEAUMIER: candidates 1183 (expected 1183), reviewed 0, seen in latest run RUN_20261202_100459_566: 0, without successor 0, master keys absent from the DEV1 snapshot (not retired) 0 | RETIRED 1183: history 1183, master 1183, DEV1 snapshot 1183, DEV_G2M_AI snapshot 1183".
- After: BEAUMIER 1,231 in the master, DEV1 and DEV_G2M_AI copies; 48 ~BLANK~ left.

**The real master and snapshots were untouched:** master NEWBURY + BEAUMIER 2,013; DEV_G2M_AI snapshot NEWBURY 6,914, BEAUMIER 2,414.
