# Build 27 promotion (owner, 2026-11-30)

Build 27 changes no lane's keys, amounts or classification. It adds three things:
- **D-53 attribute fill:** the seeder's merge fills a blank ASSET_NAME, DEPARTMENT_NAME or ACCOUNT_DESC on an existing key, and never overwrites a stored value.
- **Department names:**
  - BEAUMIER from REF_HIERARCHY_PL_LINE on line item, "SPA" normalised to "Spa";
  - DAVIDSON from REF_DEPARTMENTS on department code;
  - each with DEPARTMENT_NAME_SOURCE.
- **NOT_IN_MASTER (N-77):** a seventh UNKNOWN_REASON for a line whose key has no classification row, in all 18 classified lanes' transformation.

Scope and freeze:
- The proof covered 16 lanes; UNDER_CANVAS and NEWBURY were excluded (Q-08 / Q-09; N-78, N-79). The code changes went to all 18 branches.
- The freeze held on 113 of 122 tables. Ingestion reloaded 9 NEWBURY tables at 10:53 PT, after the proof runs; no proof lane reads them (Q-12).

## Rules
- **D-53 fill-blanks-only (Q-01).** CLAUDE.md D-53, D-04, D-14, section 2 and section 5 wording.
- **NOT_IN_MASTER.** Section 4 definition; check 2(j) now has seven values. Check 2(e) now also allows UNRESOLVED_CATEGORY lines with a routed H1 (owner, stop 4).
- **Q-11 (stop 4):** three unreviewed master rows that pre-date the snapshot were accepted for update:
  - two DAILY_LABOR keys, Unclassified -> Statistic (build 18 rule);
  - KSL MARBWOP 100-4000-000 DEPARTMENT_NAME "Rooms" -> "FRONT OFFICE", a display-name refresh like build 25's department 115.

## Results reported by the owner (DEV1)
- **D-47 master merge:** 6,333 inserted and 40,472 updated (D-53 fill-blanks). Equal to the stop-4 expectation.
  - 2b classification changes: only the 2 expected labor keys.
  - No reviewed account changed.
- **CLN.UTIL.SPROC_PROMOTE:** dry run 214 procedures, 18 classification-source swaps, 2 lanes with no classification; then the real run.
- **CLN.UTIL.SPROC_RUN_PIPELINE('DEV1'):** 20 lanes, 61 MAINs, 1,771 new keys added to the master.
  - All 1,771 are UNDER_CANVAS, from the department-code re-key (N-78); 1,482 of them are existing accounts under new keys.
  - Cleanup of the old and new UC keys is deferred to the UNDER_CANVAS rebuild.
- **Grants:** KSL_USER was re-granted automatically on SEM_AI_INCOME_STATEMENT_ACTUAL, _BUDGET and _FORECAST after the rebuild, through schema-level future grants on DEV1.SEMANTIC (N-83).
- **Reconcile:** one combined script, scripts/reconcile_ALL_DEV1.sql, for the 16 lanes: 0 failures. UNDER_CANVAS and NEWBURY were excluded, pending their rebuilds.

## Build figures (DEV_G2M_AI)
- **Proof:**
  - P1 against P0, attributes masked: identical on 313 / 313 objects.
  - P1 against P2, full hash: identical on 313 / 313; repeat seed 0 inserts.
  - Evidence: findings/build27_hashes_P0_P1_P2.csv.
- **Fills:** 40,472 keys, every one blank -> value, 0 overwrites. HHG 13,730; DAVIDSON 13,792; KSL_SELECT_SERVICE 10,351; PEREGRINE_RESORTS 1,412; BEAUMIER 1,187.
- **Checks:**
  - parity 214 / 214;
  - check 2 (a)-(m) all 0 in 16 lanes (ALTERRA (l) 15 = the D-13 contra line);
  - reconciles 0 failures per lane and combined; PACING 1,194 / 1,194;
  - check 5: WESTIN_HILTON_HEAD and OUTRIGGER 28 / 28 unchanged;
  - check 6 passed twice;
  - NOT_IN_MASTER fault test 72 / 72 lines;
  - NOT_IN_MASTER in live data: 0.
- Details: findings/M4.md to M6.md.

## Open items
- **N-78:** UNDER_CANVAS rebuild, including the cleanup of the 1,771 keys now in the DEV1 master.
- **N-79:** NEWBURY rebuild under a new freeze, after the corrected KANRZZ file.
- **N-80:** DAVIDSON FULL_YEAR_PL department names, left for a later build.
- **N-81:** BEAUMIER hierarchy values "0" / "Other Dept".
- **N-82:** resolved at stop 4 (Q-11).
- **N-83 (new):** COPY GRANTS in build 28.
