# Build 30 open questions

## Stop 1
| Q | Question | Proposal |
|---|---|---|
| Q-01 | **Scope:** the 21 tables in M1 "Scope". The three old OPS_STATS_DAILY_* are read for the M1 proof only, and their staging models (PYACT, BGT, FCST) are retired (D-44: dropped in DEV_G2M_AI, files removed from sql/; dropped by hand in DEV1). | Confirm. |
| Q-02 | **BEAUMIER department key value:** the hierarchy label (SPA / Spa normalised to "Spa"; "Other Dept" and "0" verbatim), or INDEX_DEPARTMENT (1-10)? | **Label.** DEPARTMENT_NAME carries the same label. |
| Q-03 | **NEWBURY ops-stats key:** in the new table LINE_ITEM is the source's line identifier, so under D-06 it becomes SOURCE_ITEM_ID and the key: 3338 / ~BLANK~ / REVENUE / AMOUNT and 3338 / ~BLANK~ / ROOMS / STATISTIC, replacing 3338 / ~BLANK~ / ~BLANK~ / AMOUNT. This is source-driven (the source changed shape), not a derivation change. Classification of the two new keys: ROOMS as H1 Statistic, H2 ROOMS (the source's name, D-38), METRIC_UNIT null, AGGREGATION_TYPE FLOW (daily room nights); REVENUE stays Unclassified, as today, because daily rooms revenue would double the P&L's rooms revenue if classified as Revenue. | Approve both. ROOMS then moves from UNKNOWN to operating metrics; REVENUE stays in UNKNOWN as UNCLASSIFIED_ACCOUNT. |
| Q-04 | **NEWBURY ops-stats rows per scenario.** A: unpivot x 3 with nulls kept, as FIN_PL_MONTHLY (72,108 staged rows, 42,348 of them null cells reaching semantic). B: staging keeps the source shape (24,036 rows, every raw column), and transformation emits one fact row per non-null ACTUAL / BUDGET cell (5,724 actual, 1,460 budget) and one pacing row per non-null FORECAST cell (18,250). No row is dropped: every source row has at least one cell (M1 b), and the identity is stated per column. SCENARIO: the column name (D-45: ACTUAL_AMOUNT / BUDGET_AMOUNT), or keep "Actual" / "Budget" as today? | **B, with SCENARIO = the column name.** A floods semantic with empty rows. |
| Q-05 | **ALLHZZ keys (6,118, DEV_G2M_AI snapshot; DEV1 unknown).** A: a 'SNAPSHOT_ONLY' scope on SPROC_RETIRE_KEYS, with history rows and a D-54 amendment. B: a one-off Owner script with a documented D-54 exception. C: leave them. Also: does DEV1's snapshot hold them? (`select count(*) from DEV1.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='NEWBURY' and source_site_code='ALLHZZ'`.) | **A.** Needs the drop-then-create deploy (build 29 lesson L1). |
| Q-06 | **NEWBURY pacing:** SEM_AI_PACING's block for the new table emits METRIC_NAME = LINE_ITEM and k = 1, so values, vantage and snapshot are row for row as today. SOURCE_TABLE changes to the new table; +730 rows are genuinely new forecast cells. | Confirm. |
| Q-07 | **The brief's figures:** 16,790 NEWBURY forecast pacing rows (DEV_G2M_AI holds 17,520; CLN now 18,250) and about 1,228 BEAUMIER keys (1,231 in both the master and the snapshot). Are 16,790 and 1,228 DEV1 figures? | Owner to confirm from DEV1; not blocking. |

## Answers (owner, stop 1)
- **Q-01:** confirmed, the 21 tables. The three old NEWBURY ops-stats staging models are retired; nothing reads the old CLN tables after this build.
- **Q-02:** the department label, verbatim after SPA / Spa normalisation. sources.md notes that a source rename of a label re-keys that department.
- **Q-03 (changed):** ROOMS and REVENUE both go to operating metrics as H1 Statistic. REVENUE follows B09-D4: RECORD_TYPE AMOUNT kept, METRIC_UNIT currency, so it never reaches the income statement.
- **Q-04:** one fact row per non-null actual or budget cell, one pacing row per non-null forecast cell. SCENARIO is the source column (ACTUAL_AMOUNT / BUDGET_AMOUNT) or the forecast version.
- **Q-05:**
  - A snapshot-only scope on SPROC_RETIRE_KEYS, with history rows and a D-54 amendment.
  - Deploy per lesson L1: drop the old signature, create, then re-check and revoke inherited grants.
  - DEV1's snapshot holds 0 ALLHZZ keys (Owner): they exist only in DEV_G2M_AI. Remove them there before the D-47 merge, so the NEWBURY merge never offers them.
  - The answer also carried an unfilled "<n from your query>"; taken as 0.
- **Q-06:** pacing as in M1 d: row for row unchanged except SOURCE_TABLE / SOURCE_LINE_KEY, plus the new forecast cells. Measured: the 730 are +304 "Actual" and +61 "AFF 11.5" per metric (ops FORECAST_VERSION values); Forecast11 is a FIN_PL_MONTHLY version and does not appear in ops stats.
- **Q-07:** 16,790 is DEV1 before the 12-01 reload; 1,228 is from build 27. Today's figures are used and re-measured at M6.
- **Izzy:** BEAUMIER DEPARTMENT moves from null to a department label in semantic.

## Answers (owner, stop 3)
- Approved. M4: report keys where re-deriving differs from the predecessor; copy the predecessor (result: 0 H1 / H2 differences, 2 SEED_SOURCE wording differences, M4).
- M6: SNAPSHOT_ONLY tested on copies; deploy diff and the L1 / L2 steps included.
- CLAUDE.md: every write sets UTF-8 explicitly (added to the file-write rule).
- Stop 4: grep evidence that nothing reads the old ops tables, and the Ingestion note.

## Raised at stop 4
| Q | Question | Proposal |
|---|---|---|
| Q-08 | **Runbook order:** the brief listed the ALLHZZ removal after the reconciles; Q-05 requires it before the D-47 merge. | Step 2, before the merge, as Q-05. |
| Q-09 | **NEWBURY's old ops key** (3338 / ~BLANK~ / ~BLANK~ / AMOUNT, in the master, dead after the first run) was not in the brief's retirement list. It has no successor (Q-03 changed its account key). | Retire it in DEV1: `SPROC_RETIRE_KEYS('DEV1','NEWBURY',1,true)` (runbook 9b). |
| Q-10 | **Order of the first DEV1 run and the merge.** The D-47 merge inserts the 1,197 new keys, so the first DEV1 run adds 0 for both lanes (its job is to re-seed DEV1's snapshot, so the old keys show as not seen). | As written. The 0 per lane is the step-6 gate. |
| Q-11 | **Sign-anomaly and keyword candidates** (classification-coverage.md): BEAUMIER 44 accounts opposite their class, NEWBURY 18. | Information for the master review; nothing reclassified. |

## Answers (owner, stop 4)
- Stop 4 approved; Q-08, Q-09, Q-10 and Q-11 accepted.
- Izzy's note adds: NEWBURY pacing SNAPSHOT_SOURCE now reads 'SNAPSHOT_DATE' (M6).
- No commit until the Owner sends the DEV1 runbook results.
