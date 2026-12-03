# Build 31 promotion (owner, 2026-12-03)

Build 31 adds to two existing lanes (no rebuild, no re-key, no retirement):
- **THIRD_SPACE:** the four membership tables (STATUS, SALES, LEAVERS, FREEZES) into operating metrics; source totals (club Total, the Live/Deferred/Frozen block, leavers plan TOTAL) to UNKNOWN as SOURCE_ROLLUP (stop 4 Q-11, option A).
- **ALTERRA:** CLN_ALTERRA_PACE_TRANSIENT_MONTHLY into SEM_AI_PACING (k = 1, VANTAGE tab-qualified; Rev Summary primary).

Runbook: `findings/deploy/RUNBOOK_BUILD31.sql`, with note L7 added after the run. Reconcile scripts: `scripts/`, outputs in `findings/`.

## Results reported by the owner (DEV1)
- **Step 0:** lock free (last holder JLORD / ACCOUNTADMIN, 12-02 11:38; DEV1 table ownership checked: all G2M_SYSADMIN). Backup CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B31: 405,811 = 405,811 (THIRD_SPACE 813, ALTERRA 1,370).
- **Step 1, D-47 merge (THIRD_SPACE, ALTERRA):** 2a INSERT 132; 2c no rows; step 3 history 0; step 4 inserted 132, updated 0. Equal to the stop-4 expectation.
- **Step 2, SPROC_PROMOTE:** dry run and real run 217 procedures, 18 swaps, 2 lanes with no classification; 217 verified.
- **Step 4, first run:**
  - 20 lanes, 61 MAINs, 922 s; 405,173 LAST_SEEN refreshed; duplicate check 0 exact / 72 case-only.
  - 293 new keys: INVITED_CLUBS 240, BECKONS 25, PEREGRINE_RESORTS 15, KSL_SELECT_SERVICE 13. All from the 12-03 reload; none for THIRD_SPACE or ALTERRA, as expected (lesson L3). Inserted-by-this-run matched the reload lanes exactly.
  - DEV1 THIRD_SPACE snapshot 945 keys (132 inserted: the DEV1 snapshot catching up to the master).
  - XFRM THIRD_SPACE operating metrics 35,352 (+26,544), unknown 20,270 (+9,304); XFRM ALTERRA pacing 169,450 (group 72,240 + transient 97,210). Equal to DEV_G2M_AI.
- **Step 5, reconciles against DEV1:** reconcile_THIRD_SPACE 0 failures; reconcile_ALTERRA 0 failures (transient 97,210 across the 3 tabs); reconcile_PACING 0 failures. **Check 2(n), DEV1 (run by the owner after promotion): 0 in all 18 lanes.** It replaces an entry recorded from a template before the run (commit 99b6e8d).
  | Lane | DEV1 lines | DEV_G2M_AI lines (stop 4) | Not on list | Reads as plan |
  |---|---|---|---|---|
  | ALTERRA | 23,652 | 23,652 | 0 | 0 |
  | ATLANTIC_AVIATION | 51,840 | 51,840 | 0 | 0 |
  | BEAUMIER | 9,251 | 9,251 | 0 | 0 |
  | BECKONS | 59,760 | 59,357 | 0 | 0 |
  | DAVIDSON | 121,152 | 121,152 | 0 | 0 |
  | HAI_HOSPITALITY | 177,464 | 177,453 | 0 | 0 |
  | HERSHA | 58,456 | 58,456 | 0 | 0 |
  | HHG | 191,956 | 191,956 | 0 | 0 |
  | HICV | 341,688 | 341,688 | 0 | 0 |
  | INVITED_CLUBS | 3,444,856 | 3,441,765 | 0 | 0 |
  | JW_VENICE | 1,160 | 1,160 | 0 | 0 |
  | KSL_SELECT_SERVICE | 273,781 | 270,362 | 0 | 0 |
  | NEWBURY | 13,092 | 13,092 | 0 | 0 |
  | PEREGRINE_RESORTS | 193,185 | 191,822 | 0 | 0 |
  | THE_PIG | 12,144 | 12,144 | 0 | 0 |
  | THIRD_SPACE | 19,410 | 19,410 | 0 | 0 |
  | UNDER_CANVAS | 135,485 | 135,485 | 0 | 0 |
  | W_SHERATON_MALDIVES | 1,112 | 1,088 | 0 | 0 |
  - Lines differ from DEV_G2M_AI in 6 lanes (BECKONS, HAI_HOSPITALITY, INVITED_CLUBS, KSL_SELECT_SERVICE, PEREGRINE_RESORTS, W_SHERATON_MALDIVES); THIRD_SPACE and ALTERRA are equal.
- **Step 6:** SEM_AI_OPERATING_METRICS grants intact after the rebuild (OWNERSHIP + 4 SELECT roles).
- **Note (L7):** run the pipeline as G2M_SYSADMIN; the 12-02 NEWBURY single-lane run was made as ACCOUNTADMIN (no ownership harm found).
- **Open items:** N-11 and N-18 updated; N-87 (The Wharf), N-88 (MONTH_BLOCK), N-89 (non-tying totals) for Ingestion.
