# Build 28 open questions

| Q | Question | Proposal |
|---|---|---|
| Q-01 | Scope (stop 1): UNDER_CANVAS rebuilt (D-44); the 5 fact tables, 3 pacing tables and REF_ACCOUNTS in scope. Do pacing and the dictionary stay as built in build 14 (no change), or are they rebuilt too? | Facts rebuilt; pacing and REF_ACCOUNTS staging unchanged (they have no scenario or department issue), but rerun in the proof. |
| Q-02 | Key rule: keep the current rule (department = leading code), which already gives actual / budget / forecast one key space (b). The 1,146 "All Departments" keys stay dead (D-14) and are retired from the master by the owner script at stop 4. Accept the re-key as source-driven (no derivation change)? | Yes. |
| Q-03 | Forecast is 4+8: Jan-Apr forecast lines are the actuals restated (with Sage detail). Keep them all in FORECAST as booked (no filter), and note it for consumers in sources.md and N-78? | Yes, keep; note it. |
| Q-04 | ACCOUNT_DESC display normalisation (d): en / em dash -> hyphen, whitespace collapsed; raw ACCOUNT kept. | Yes. |
| Q-05 | Calculated 4100 Sales Discounts (c): include (no D-48 rule); PL_SUMMARY Total Sales ties only with them. | Include. |
| Q-06 | CONSOLIDATED_PL (e): keep the build 14 D-48 rule, stated for all three scenarios and both Actuals files (all 407 lines to UNKNOWN as DUPLICATE_DETAIL). | Yes. |
| Q-07 | SOURCE_LINE_KEY: SOURCE_ROW_NUMBER restarts per file; change to file name \| row number? It is not a classification key part, but it is a staging column change. | Yes. |
| Q-08 | Carry-over: every new key has exactly one predecessor, but 295 predecessors split into 2-4 successors. Does "1:1" mean the new key's side (all 1,482 qualify) or both sides (851 qualify)? Classification is identical on all 1,482 either way. | New-key side: carry all 1,482; the 289 with no predecessor keep their own seed and go on the stop-4 sign list. |
| Q-09 | Standing check "SEM_AI_INCOME_STATEMENT_ACTUAL holds only actual scenarios": define it as no row whose CATEGORY <> 'ACTUAL' (already 2(g)) **and** no row whose SCENARIO is a lane's budget or forecast scenario. That needs a per-lane list of actual scenario names. Add it as check 2(n) in CLAUDE.md, with the list in sources.md? | Yes: 2(n), SCENARIO per lane mapped to its category in sources.md. |

## Answers (owner, stop 1)
Q-01 facts rebuilt only; pacing and REF_ACCOUNTS staging stay as built. Q-02 key rule kept; the re-key is source-driven (the pooled "All Departments" lines are now booked per department). Q-03 Jan-Apr stays in FORECAST (4+8 is full-year by design); recorded in sources.md and the consumer notes: forecast Jan-Apr equals actuals, never add the two. Q-04 normalise the displayed description only, raw kept. Q-05 include the calculated lines; the PL_SUMMARY tie-out is the proof (M1.md c). Q-06 the CONSOLIDATED_PL / PL_SUMMARY D-48 rule applies to all three scenarios. Q-07 line key = file + row. Q-08 count from the new-key side; carry classification to all 1,482; the 289 without a predecessor are classified by the seeder rules and go on the stop-4 sign list with amounts. Q-09 check 2(n) for every lane, per-lane scenario list in sources.md.
Stop 4 must also carry: the owner-run retirement script for the 1,146 dead master rows (counts first, a history row each, none reviewed confirmed); expected merge counts with the 1,771 DEV1 keys as updates; before / after per semantic table by scenario, rows and amounts.

## Answers (owner, stop 3)
Stop 3 approved. 2(n) kept as built: a scenario name not on the lane's approved list fails until a build adds it to sources.md. The 289 confirmed classified by the seeder rules, with the Unclassified on the stop-4 sign list. The ops-stats plan amounts are shown in the before / after.

## Raised at stop 4
None blocking. For information:
- the expected merge is 0 / 0 (all 4,496 keys already in the DEV1 master with equal values);
- the 43 Unclassified new keys are CONSOLIDATED_PL rollups in UNKNOWN under D-48.

