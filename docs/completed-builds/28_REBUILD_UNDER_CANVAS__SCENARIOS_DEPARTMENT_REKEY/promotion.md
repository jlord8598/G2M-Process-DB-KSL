# Build 28 promotion (owner, 2026-11-30)

Build 28 rebuilds UNDER_CANVAS (D-44) for two source changes in the 2026-11-30 load:
- **Department re-key:** the pooled department "All Departments (Excl. SC, A&G, Eng)" is now booked per department ("NN - Name"). The key rule is unchanged, so the re-key is source-driven: 1,146 old keys are dead; 1,482 new keys each have one predecessor with the same classification; 289 new keys have none.
- **Scenarios:** every fact table stacks Actuals / 2026 Budget / 2026 Forecast, each in its own amount column, and staging read ACTUAL_AMOUNT only.

## Rules
- **Staging:** the measure is taken from the scenario's own column (MEASURE_COLUMN from SCENARIO); all three raw columns kept; SOURCE_LINE_KEY = file | row; ACCOUNT_DESC display-normalised (en dash). Transformation, seeder and semantic code unchanged.
- **D-48 (Q-06):** FIN_PL_SUMMARY loses to the detail in every scenario; 407 lines in UNKNOWN. CLAUDE.md wording updated.
- **Calculated 4100 Sales Discounts included (Q-05):** PL_SUMMARY Total Sales = GL published + 4100 to the cent.
- **New check 2(n)** for every lane: SEM_AI_INCOME_STATEMENT_ACTUAL holds only approved actual scenarios; the per-lane list is in sources.md.
- **Consumer note:** the 2026 Forecast is 4+8; Jan-Apr equals actuals, never add the two.

## Results reported by the owner (DEV1)
- **Master backup:** CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B28, cloned before the retirement.
- **D-47 master merge:** 0 inserted, 0 updated; steps 2a and 2c returned no rows. Equal to the stop-4 expectation.
- **Retirement (`scripts/RETIRE_UC_ALL_DEPARTMENTS_B28.sql`):**
  - pre-check: 1,146 rows, 0 reviewed, 0 seen since 11-30, 21 sites, all from RUN_20261106_115256_695, 0 without a successor;
  - retired 1,146 and wrote 1,146 history rows; UNDER_CANVAS master rows 3,350.
- **CLN.UTIL.SPROC_PROMOTE:** dry run, then the real run: 214 procedures, 18 classification-source swaps, 2 lanes with no classification.
- **CLN.UTIL.SPROC_RUN_PIPELINE('DEV1'):** 20 lanes, 61 MAINs, 866 s, 1,146 new keys.
  - **These are the retired keys, re-inserted.** The pipeline inserts every DEV1 XREF_SNAPSHOT key missing from the master, and the snapshot still holds them (UNDER_CANVAS snapshot keys 4,496).
  - The master is back to 4,496 UNDER_CANVAS rows; 1,146 carry PROMOTED_AT 2026-11-30.
  - No data impact: no staged line uses those keys (N-78, N-84).
- **reconcile_UNDER_CANVAS against DEV1:** 75 / 75, 0 failures.
- **Check 2(n) against DEV1:** 0 in all 18 lanes; UNDER_CANVAS actuals 135,485 lines.

## Build figures (DEV_G2M_AI)
- **UNDER_CANVAS semantic after:**
  - ACTUAL: Actuals 135,485 lines / 87,120,195.50;
  - BUDGET: 15,482 / 93,599,888.04;
  - FORECAST: 35,329 / 93,855,247.18;
  - operating metrics, plan statistics: 339 / 278,905.77 budget, 464 / 276,960.24 forecast;
  - UNKNOWN: 407 PL_SUMMARY lines.
  - Before / after by table and scenario: findings/M6.md.
- **Checks:**
  - parity 214 / 214 (self-test 6 / 6);
  - check 2 (a)-(m) all 0 for UNDER_CANVAS, (n) 0 in every lane;
  - reconcile 75 / 75 and PACING 1,226 / 1,226;
  - P1 = P2 on 14 objects;
  - other 19 lanes 152 / 152 objects unchanged;
  - check 6 passed twice.
- **Classification:** 0 inserts, snapshot unchanged; 1,482 carry-overs equal; 289 without a predecessor: 246 classified by the seeder rules, 43 Unclassified (CONSOLIDATED_PL rollups, in UNKNOWN under D-48).

## Open items
- **N-78** stays open: the data is fixed; the final retirement of the 1,146 keys is pending N-84.
- **N-84** (new): the pipeline's new-keys insert, and key retirement from both snapshots.
