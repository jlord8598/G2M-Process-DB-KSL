# Build 32 promotion (owner, 2026-12-03)

Build 32 adds a new lane, TORTUGA (tranche 3), from CLN.DATA_SHARE:
- **CLN_TORTUGA_INCOME_STATEMENT:** 17 properties, USD, forecast versions '1+11' ... '11+1'. Actuals: the latest version wins per property + month (D-48, added to CLAUDE.md); older restatements in UNKNOWN as DUPLICATE_DETAIL (400,279); every forecast version kept. H1/H2 from the source hierarchy; H3 'MANAGEMENT FEES' / 'NON-OPERATING EXPENSE' verbatim (Q-07). PROFIT sign convention, proved by structure (Q-06).
- **CLN_TORTUGA_OPERATIONAL_PACING:** all to SEM_AI_PACING, k = 81. **D-51 exception (added to CLAUDE.md):** ATTRIBUTES null for TORTUGA (Q-13; option B timed at 67-81 s added, over the 30 s line; C adds ~15 s). VP (staff names) in staging only (Q-10).
- **Q-14 correction:** GUESTS PER ROOM (ratio) seeded STOCK; the seeder rule corrected and the 15 snapshot keys re-seeded before the merge, so the master carries STOCK. AVAILABLE ROOMS FLOW accepted.

Runbook: `findings/deploy/RUNBOOK_BUILD32.sql` (standard steps). Reconcile scripts: `scripts/`, outputs in `findings/`.

## Results reported by the owner (DEV1)
- **Step 0:** backup CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B32 taken; older backup clones dropped.
- **Step 1, D-47 merge (TORTUGA):** 2a INSERT 10,891; 2c no rows; step 3 history 0; step 4 inserted 10,891, updated 0. Equal to the stop-4 expectation.
- **Step 2, SPROC_PROMOTE:** dry run and real run 223 procedures, 19 swaps, 2 lanes with no classification; 223 verified.
- **Step 4, first run:**
  - 21 lanes, 64 MAINs, 978 s; 0 new keys to master; 416,357 LAST_SEEN refreshed; duplicate check 0 exact / 72 case-only.
  - DEV1 TORTUGA snapshot 10,891 keys (inserted 10,891: the DEV1 snapshot catching up to the master).
  - XFRM_TORTUGA: income statement 196,087, operating metrics 8,515, pacing 532,761, unknown 400,411. Equal to DEV_G2M_AI.
  - SEM_AI_INCOME_STATEMENT_ACTUAL +87,466 (5,216,910); SEM_AI_INCOME_STATEMENT_FORECAST +108,621 (5,524,158).
- **Step 5, reconciles on DEV1:** reconcile_TORTUGA 0 failures (all 11 versions; pacing rows and 81 metrics); reconcile_PACING 0 failures (STR_WEEKLY, STR_MONTHLY, WEEKLY, CSTR_MONTHLY listed as not process lanes, as usual); check 2(n) 0 in all 19 lanes (TORTUGA 87,466 lines).
- **Step 6:** SEM_AI_PACING grants intact after the rebuild (OWNERSHIP + 4 SELECT roles).

## Close-out
- **CLAUDE.md:** D-48 gains the TORTUGA rule; D-51 gains the TORTUGA ATTRIBUTES exception; section 12 gains the stop-4 runbook note (a build that only adds or changes lanes gives the standard steps inline with expected counts, no separate runbook file).
- **Open items:** N-90 (version 11+1 partial, Ingestion), N-91 (management fees inside EBITDA here, Below the Line for DAVIDSON), N-92 (iLevel tie-out: grant requested separately), N-93 (TORTUGA descriptive attributes not in SEMANTIC; a property dimension would need an invariant 7 change), N-94 (sign-anomaly candidates for master review, Q-15).
