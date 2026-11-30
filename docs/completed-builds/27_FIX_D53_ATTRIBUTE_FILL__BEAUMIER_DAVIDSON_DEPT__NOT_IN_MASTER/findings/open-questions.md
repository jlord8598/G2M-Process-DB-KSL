# Build 27 open questions

| Q | Lane | Question | Proposal |
|---|---|---|---|
| Q-01 | all | **D-53 rule.** As worded, a non-null source value overwrites the stored one, and the seeder's MIN() pick is often worse (DAVIDSON 6,425 asset names to "... 2027" budget labels; KSL / PEREGRINE ~29,900 department names from generic to outlet). Fill blanks only (`coalesce(stored, source)`), or overwrite? | **Fill only** for this build: 40,353 updates against 70,308, with no regressions. A deterministic "best value" pick can follow later. |
| Q-02 | DAVIDSON | Staging hard-codes DEPARTMENT_NAME null. Add the STG_DAVIDSON_DEPARTMENTS join (MONTHLY 95%, BUDGET 96% of lines; 13,064 keys)? It is outside the stated scope. | Yes; it is a staging attribute, no key change, and the same proof covers it. |
| Q-03 | BEAUMIER | Normalised label for "SPA" / "Spa". | "Spa" (title case, as Rooms / Shop); the raw value is kept in DEPARTMENT_NAME_SOURCE. |
| Q-04 | all | Declare the 18 classified lanes rebuilt (D-44): the seeder merge and each XFRM change. Restaging them from today's loads adds new keys from new data (DATA_SHARE reloaded 08:30; BOX / CLEAN 01:19-03:11). | Yes; the P0 baseline isolates the reload from the code change. |
| Q-05 | all | CLAUDE.md edits: D-53 entry; section 4 and check 2(j) seventh reason; D-04 / D-14 / section 5 "except D-53" for attributes. Approve, so they are made at M2? | Yes. |
| Q-06 | all | Time: P0 / P1 / P2 across 18 lanes is several hours. Proceed only if M2 starts by about 12:00 MT. | Owner call. |
| Q-07 | - | docs/findings/ holds today's two discovery memos (catalog_discovery.md, beaumier_dept_asset.md). Keep them in this build's findings (they are its evidence), or move them out? | Keep: they archive with build 27. |

## Answers (owner, stop 2)
Q-01 fill blanks only (D-53 worded so). Q-02 Davidson join, yes. Q-03 "Spa". Q-04 18 lanes rebuilt. Q-05 CLAUDE.md edits approved. Q-06 stop and report if M6 is not done by 20:00 MT; drop N-77 before shortcutting a proof. Q-07 discovery memos to docs/discovery/.

## Raised at M2 (blocking)
| Q | Lane | Question | Options |
|---|---|---|---|
| Q-08 | UNDER_CANVAS | Today's load changed DEPARTMENT from section names to numeric codes: 1,482 existing accounts now come out under new keys (D-44 stop). | (a) Take UNDER_CANVAS out of build 27 (not rebuilt; its DEV_G2M_AI staging then holds today's data with the old XFRM, and is restored only by a rerun of its old code) and raise it with the source owner; (b) a later rebuild maps the new codes back to the old department names, if the source supplies the link (not in landed data today); (c) accept the re-key: 1,482 dead keys and their master rows orphaned (no reviews yet). |
| Q-09 | NEWBURY | BUSINESS_UNIT ALLHZZ (73,416 source lines, 5,668 accounts, gaming lines) arrived in CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY today. Is it Newbury Boston, or another property for a new lane? | Take NEWBURY out of build 27 until the owner names it; its 6,118 P0 keys stay in the snapshot as inserted (insert-only), unpromoted. |
| Q-10 | all | The timing: P0 is incomplete and the remaining plan (P0 XFRM / SEM, deploy, P1, P2, hashes for 16-18 lanes, checks) does not fit before 20:00 MT with Q-08 / Q-09 open. | Stop here (per Q-06) and restart build 27 tomorrow under a new freeze, with Q-08 / Q-09 decided and the reloaded data as the new baseline. |

## Answers (owner, M2)
Q-08 / Q-09: UNDER_CANVAS and NEWBURY excluded from the proof (P0 / P1 / P2), the checks and the expected merge (MERGE_LANES omits them); the D-53 and N-77 code changes still go to all branches; both logged as open items with the M2 evidence (N-78, N-79). Q-10: re-estimate for 16 lanes reusing today's P0 staging and classification runs; ask for a freeze extension rather than stop. Re-estimate given at 10:42 MT: stop 4 by about 15:00 MT; no extension needed.

## Raised at stop 4
| Q | Lane | Question | Proposal |
|---|---|---|---|
| Q-11 | KSL_SELECT_SERVICE, PEREGRINE_RESORTS | Three unreviewed master rows pre-date this snapshot and differ from today's seed (N-82). Two are DAILY_LABOR keys the master holds as Unclassified; D-47 would reclassify them to Statistic / DAILY_LABOR (the build 18 rule). One (KSL MARBWOP 100-4000-000) would have its master DEPARTMENT_NAME "Rooms" overwritten with "FRONT OFFICE", which is not a blank fill. | Accept the two reclassifications (they apply an approved rule). For the third, either accept, or skip it and leave it for a later attribute rule; D-47 as written cannot skip one key without editing the script. |
| Q-12 | NEWBURY | Ingestion reloaded 9 NEWBURY tables at 10:53 PT, inside the freeze (N-79). No proof lane reads them, and P0 / P1 / P2 ran before it. | Note it; no action for build 27. NEWBURY's rebuild waits for a new freeze baseline. |

## Answers (owner, stop 4)
Q-11: accept all three. The two DAILY_LABOR reclassifications follow the build 18 rule; MARBWOP 100-4000-000 "Rooms" -> "FRONT OFFICE" is a display-name refresh on an unreviewed row (as build 25's department-115 refresh), so the merge script is unchanged. Q-12: noted; ALLHZZ was withdrawn by Ingestion; NEWBURY is rebuilt later under a new freeze once the corrected KANRZZ file arrives. Check 2(e): CLAUDE.md wording updated to allow UNRESOLVED_CATEGORY lines. N-80: left for a later build. Combined DEV1 reconcile: scripts/reconcile_ALL_DEV1.sql (16 lanes), proved against DEV_G2M_AI with v_db = 'DEV_G2M_AI': 302 metric lines, 0 failures. Ready for promotion; MERGE_LANES = the 16 lanes (expected 6,333 inserts, 40,472 updates; M6.md).
