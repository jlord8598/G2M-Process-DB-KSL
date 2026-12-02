# Build 30 promotion (owner, 2026-12-02)

Build 30 rebuilds NEWBURY and BEAUMIER (D-44).
- **NEWBURY:**
  - FIN_PL_MONTHLY carries the corrected KANRZZ file (ALLHZZ withdrawn, N-79).
  - CLN_NEWBURY_BOSTON_OPS_STATS_DAILY replaces OPS_STATS_DAILY_ACTUAL / _BUDGET / _FORECAST, proved line for line. Actual and budget cells are facts in operating metrics (REVENUE Statistic / currency per B09-D4, ROOMS Statistic). Forecast cells are pacing, unchanged row for row except the source table name and SNAPSHOT_SOURCE 'SNAPSHOT_DATE'.
- **BEAUMIER:** the hierarchy department moves into the key (D-05). Each of the 1,183 new keys carries its ~BLANK~ predecessor's classification; amounts are unchanged.
- **Process:** SPROC_RETIRE_KEYS gains the SNAPSHOT_ONLY scope (D-54 amended). CLAUDE.md gains the UTF-8 write rule and the drop-then-confirm lesson.

Runbook: `findings/deploy/RUNBOOK_BUILD30.sql`, with lessons L5-L6 added after the run. Deploy file: `findings/deploy/CLN_UTIL_SPROC_RETIRE_KEYS.sql`. Tests on copies: `findings/fault-tests/`. Reconcile scripts: `scripts/`, outputs in `findings/`.

## Results reported by the owner (DEV1)
- **Step 0:** lock free. Backup CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B30: 405,689 = 405,689 (NEWBURY 782, BEAUMIER 1,231).
- **Step 1, SPROC_RETIRE_KEYS deploy:**
  - The first CREATE failed with "Cannot overload ... ambiguous" because the drop had not run. Drop, then create, succeeded (lesson L5).
  - CLN.UTIL future grants added USAGE (G2M_CLN_READER, G2M_DATAADMIN, SVC_KSL_API), revoked.
  - Final: OWNERSHIP + G2M_DATAADMIN MONITOR. Signature SPROC_RETIRE_KEYS(VARCHAR, VARCHAR, NUMBER, BOOLEAN, VARCHAR), owner G2M_SYSADMIN.
- **Step 2, ALLHZZ removal:**
  - Pre-check 6,118 / 6,118 ALLHZZ / 0 reviewed.
  - SNAPSHOT_ONLY retired 6,118: history 6,118, DEV_G2M_AI snapshot 6,118, master 0.
  - After: DEV_G2M_AI NEWBURY snapshot 796, ALLHZZ 0, master 782, history 6,118.
- **Step 3, D-47 merge (NEWBURY, BEAUMIER):** 2a INSERT 1,197; 2c no rows; history 0; inserted 1,197, updated 0. Equal to the stop-4 expectation.
- **Step 4:**
  - SPROC_PROMOTE dry run and real run: 212 procedures, 18 swaps, 2 lanes with no classification; 212 verified.
  - The three old NEWBURY ops-stats procedures and tables were dropped in DEV1, which now holds 8 SPROC_STG_NEWBURY_* procedures.
- **Step 6, first run:**
  - 20 lanes, 61 MAINs, 998 s; 405,123 LAST_SEEN refreshed; duplicate check 0 exact / 72 case-only.
  - 109 new keys: KSL_SELECT_SERVICE 55, PEREGRINE_RESORTS 26, W_SHERATON_MALDIVES 19, INVITED_CLUBS 9. All from the 12-02 reload; none for NEWBURY or BEAUMIER, as expected (lesson L3).
  - DEV1 snapshot: BEAUMIER 2,414 keys / 1,183 with a department.
  - NEWBURY 796 / 793. The runbook's 794 was a miscount: site 3338 has three keys with no department, the old ~BLANK~ key plus ROOMS and REVENUE (lesson L6).
  - BEAUMIER new keys against the master: 1,183, 0 different. NEWBURY UNKNOWN 0.
- **Step 7:** reconcile_BEAUMIER and reconcile_NEWBURY against DEV1, 0 failures; reconcile_PACING 0 failures; check 2(n) 0.
- **Step 8:** SEM_AI_OPERATING_METRICS grants intact (OWNERSHIP + 4 SELECT roles).
- **Step 9a, BEAUMIER:** pre-check 1,183 / 0 / 1,183. RETIRED 1,183: history, master, DEV1 snapshot and DEV_G2M_AI snapshot 1,183 each.
- **Step 9b, NEWBURY:** 3338 / ~BLANK~ / ~BLANK~ / AMOUNT, RETIRED 1 with no successor allowed (Q-09).
- **Step 10:**
  - Single-lane BEAUMIER: 0 new keys, 1,231 keys, 0 case-only groups, 212 s.
  - Single-lane NEWBURY: 0 new keys, 795 keys, 190 s.
- **Step 11:** Gary (Ingestion) told he can drop CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_ACTUAL, _BUDGET and _FORECAST. Freeze lifted.

## Build figures (DEV_G2M_AI)
- **Totals before / after (P0 / P2):**
  - BEAUMIER 69,661 rows, SOURCE_AMOUNT 93,909,741.488557, STAT_VALUE 196,602, both times; only DEPARTMENT changed.
  - NEWBURY SOURCE_AMOUNT 740,204,361.998823 and STAT_VALUE 24,646,474.933122 unchanged. Rows 53,092 -> 56,684 (the 3,592 old ops rows as 7,184 line-item rows in operating metrics).
  - SEM_AI_PACING 10,462,402 both times.
- **Re-derivation against the predecessor (BEAUMIER):** 0 H1 / H2 differences in 1,183 keys; 2 SEED_SOURCE wording differences (HVT Affiliation/Representation, HLG Branding).
- **Checks:**
  - Parity 214 / 214, self-test 6 / 6.
  - Check 2 all 0 for both lanes, (m) included (BEAUMIER's D-48 rule: 0 of 624 cells from two files); (n) 0 in every lane.
  - Reconcile NEWBURY 43 / 43, BEAUMIER 41 / 41, PACING 1,466 / 1,466.
  - P1 = P2 on 86 groups.
  - **Other 18 lanes: 340 / 340 objects identical to the pre-build baseline.**
  - Check 6 at M2 and M6.
- **SNAPSHOT_ONLY on copies:** every guard refused and changed nothing; rollback; 6,118 retired with history; master and DEV1 copies unchanged.

## Open items
- **N-79:** closed.
- **N-81:** updated ("0" and "Other Dept" carried verbatim).
- **N-85:** BEAUMIER pair resolved by the re-key; 72 groups remain.
- **N-86:** new. SPROC_RETIRE_KEYS preview mode, and a standing dead-keys report.
