# CLN catalogue discovery (2026-11-30)

Read-only. Scope CLN.BOX_INVESTMENT_DATA, CLN.CLEAN, CLN.DATA_SHARE: **146 tables, 2,639 columns** (BOX_INVESTMENT_DATA 116, CLEAN 27, DATA_SHARE 3). Nothing deployed.

## Files
- `docs/catalog/cln_catalog_2026-11-30.csv`: every table (type, created, last_altered, row_count) x every column (name, type, position). The baseline for future comparisons.
- `docs/catalog/coverage_map.csv`: 2,497 entries (lane, staging procedure, CLN table, column), 20 lanes, 122 CLN tables. A column counts as read when its name appears as an identifier in the procedure's body (1,094) or is carried into the DEV_G2M_AI staging table the procedure builds, under its own or a SRC_ name (the rest). This is a heuristic, not a parse: a column named only inside a CTE that is later dropped would also count.

## Context that changes how to read the dates
- **BOX_INVESTMENT_DATA and CLEAN were recreated this morning**, 2026-11-30 03:05-03:11: 112 of 116 and 27 of 27 tables have created = last_altered today. DATA_SHARE is unchanged since 11-04.
- So a created date after build 26 (11-17) cannot tell a new table from an old one. "New" below is judged against the archived build records in `docs/completed-builds/`, and freshness against each table's newest source-file date (*FILE_DATE / CUR_LOAD_DATE), not last_altered.
- **CLN_UTIL_TABLE_MAP** (the source owner's table register, 117 entries): every table it lists is visible to this role except one view (CLN_UTIL_RAW_TO_CLN), so nothing is hidden by grants.
- **CLN_UTIL_RAW_NOT_BUILT** lists 10 RAW objects the owner has deliberately not built: Credit Assets x4, Marram Montauk, Mission Hill and JW Bonvoy held; Under Canvas pace pivot and Beaumier BP / comparatives not built.

## c. Breaking changes (first): none
- **Missing columns:** every staging SELECT (125, across 145 staging procedures including MAINs) compiled against today's CLN with `EXPLAIN` (read-only): 0 errors. No column that staging reads has gone.
- **Type changes:** every raw CLN column that staging carries under its own name has the same type in CLN today as in the DEV_G2M_AI staging table built from it: 0 differences. This is the first catalogue, so there is no earlier CLN snapshot to diff; the staging copies stand in for one.
- **Still to verify:** columns that staging casts (for example a numeric staged as varchar) are checked only by the compile, not for silent precision changes. The next run of this comparison against `cln_catalog_2026-11-30.csv` will catch any type change directly.

## a. Tables no lane reads (24)
"Archive" = whether any archived build record names the table (old name included).

| Table | Lines | Range | Archive | Assessment |
|---|---|---|---|---|
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY | 19857 | weeks 2020-08-25 to 2026-11-29; snapshot 2026-11-29 | **not in archive (new)** | **needs a build**: weekly member counts / ratios by club, current, operating metrics for THIRD_SPACE |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_SALES_WEEKLY | 947 | weeks 2020-08-02 to 2023-07-16 | **new** | worth a look: new-member sales by club, history only (ends 2023) |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_LEAVERS_WEEKLY | 8147 | weeks 2021-11-07 to 2023-07-16 | **new** | worth a look: cancellations by club / cohort / plan, history only |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY | 2299 | days 2022-01-05 to 2024-06-25 | **new** | worth a look: daily freezes / unfreezes, group level, history only |
| CLN_ATLANTIC_AVIATION_FIN_FLASH_WEEKLY | 432 | snapshots 2026-11-04 to 11-25 | **new** | worth a look: weekly flash forecast (fuel margin etc.) by snapshot; pacing-like (snapshot date), may restate the monthly forecast |
| CLN_JW_VENICE_FIN_UTILITIES_MONTHLY | 376 | 2025-08 to 2026-08, MONTH / YTD | **new** | worth a look: utilities consumption and cost per occupied room / m2; operating metrics, small |
| CLN_ALTERRA_PACE_TRANSIENT_MONTHLY | 77766 | snapshots 2026-10-25 to 11-22; stay months 2026-09 to 2027-04 | build 16 rename only (never assessed) | **needs a build**: transient pace and weekly pick-up by resort, current; ALTERRA pacing has only the group table today (D-51) |
| CLN_ATLANTIC_AVIATION_FIN_DEBT_SCHEDULE | 202 | 2023-12 to 2031-09 | build 16 rename only | worth a look: debt balances and scheduled amortisation by tranche; balance sheet / forward schedule, not P&L |
| CLN_NEWBURY_BOSTON_OPS_LABOR_PRODUCTIVITY | 168 | 2025-01 to 2026-10 | build 16 rename only | worth a look: labour hours by department, operating metrics, small |
| CLN_BEAUMIER_PACE_PRODUCTION_MONTHLY | 21638 | business dates 2025-11 to 2027-10; stay months to 2028-10 | build 23: "not read, as in earlier builds" (no owner decision recorded) | worth a look: production pace with N-1..N-5 comparatives, the complement of the cancellations pace BEAUMIER already stages |
| CLN_BEAUMIER_REF_ACCOUNT_MAPPING | 1018 | file 2026-11-18 | build 23: not read | worth a look: source account -> USALI line mapping (e.g. 768000 -> Financial charges); could seed BEAUMIER H2 |
| CLN_DAVIDSON_FIN_BUDGET_SUMMARY | 239616 | 2027-01 to 2027-12 | build 21: new, unstaged (Q-02) | worth a look: 2027 budget at summary-sheet level; under D-48 a summary loses to detail, so only if FIN_BUDGET_MONTHLY lacks 2027 |
| CLN_WESTIN_HILTON_HEAD_FIN_PL_MONTHLY | 37212 | 2025-01 to 2026-12; file 2026-10-30 | build 22: waits for a chart of accounts (N-55) | needs a build when unblocked: REF_ACCOUNTS still has no descriptions (0 of 1,842; 514 accounts), so N-55 stands |
| CLN_WESTIN_HILTON_HEAD_REF_ACCOUNTS | 1842 | seen 2026-10-30 | build 22 (N-55) | as above |
| CLN_DAVIDSON_PACE_GROUP_ANNUAL | 3927 | snapshots 2026-11-01 to 11-15 | build 19: not staged by owner decision (Q-11, N-51) | ignore (decided) |
| CLN_HERSHA_FIN_BUDGET_MONTHLY | 51776 | 2026 | build 19: exact copy of FIN_PL_MONTHLY's budget (Q-08) | ignore (decided) |
| CLN_JW_VENICE_FIN_PL_OWNER | 268 | 2025-08, 2026-08 | build 19: not staged (Q-09, N-50) | ignore (decided) |
| CLN_JW_VENICE_OPS_STATS_MONTHLY | 72 | 2025-08, 2026-08 | build 19: not staged (N-50) | ignore (decided) |
| CLN_HICV_OPS_PRIORITIES_WEEKLY | 192 | snapshots 2026-10-30 to 11-20 | build 23: reference text only (Q-10) | ignore (decided) |
| CLN_UTIL_TABLE_MAP | 117 | | builds 16, 23 | ignore (control); useful input to the next catalogue comparison |
| CLN_UTIL_FILE_MAP | 1227 | | builds 16, 23 | ignore (control: file -> RAW -> CLN, ingest status) |
| CLN_UTIL_RAW_NOT_BUILT | 10 | decided 2026-10-12 to 11-19 | build 23 | ignore (control); lists the owner's held sources (above) |
| CLN_UTIL_PERIOD_COVERAGE | 116 | built today | **new** | ignore (control: months present / missing per CLN table); worth reusing for freshness checks |
| CLN_UTIL_RECON_LOG | 26087 | runs 2026-11-19 to today | **new** | ignore (control: the source owner's reconciliation log) |

**Grouped by lane / source:**
- THIRD_SPACE: 4 membership tables (new).
- ATLANTIC_AVIATION: weekly flash (new) and debt schedule.
- ALTERRA: transient pace.
- BEAUMIER: production pace and account mapping.
- JW_VENICE: utilities (new), plus 2 decided.
- NEWBURY: labour productivity.
- DAVIDSON: 2027 budget summary, plus pace decided.
- WESTIN_HILTON_HEAD: P&L and accounts (blocked, N-55).
- HERSHA and HICV: decided.
- Source-owner control tables: 5.

## b. Columns on read tables that staging does not use
1,256 columns are not named in staging text; counting what staging carries through, 22 remain unused. 6 of the 22 are technical (source object / file columns): ignore.

The 16 business columns:

| Lane | Table | Column | Archive | Profile | Assessment |
|---|---|---|---|---|---|
| HERSHA | CLN_HERSHA_FIN_TRIAL_BALANCE | BUDGET_AMOUNT, BUDGET_STAT | seen (budget comes from FIN_PL_MONTHLY) | BUDGET_AMOUNT null on all 56,373 lines | ignore: empty, budget sourced elsewhere |
| HERSHA | CLN_HERSHA_OPS_STATS_MONTHLY | BUDGET_AMOUNT, BUDGET_STAT | seen | BUDGET_AMOUNT null on all 12,298 lines | ignore: empty |
| HERSHA | FIN_PL_MONTHLY / OPS_STATS_MONTHLY | FLAG_COL_1, FLAG_COL_2 | seen | | ignore: seen and not used |
| HERSHA | FIN_PL_MONTHLY, FIN_TRIAL_BALANCE, OPS_STATS_MONTHLY | ACTUAL_SOURCE_OBJECT | **not in archive** | constant per table: RAW_HERSHA_FORECAST_GL (8,857 of 53,959 set); RAW_HERSHA_TB_GL (48,547 of 56,373); RAW_HERSHA_TB_STAT / _FORECAST_STAT | ignore (lineage column naming the RAW object) |
| BEAUMIER | FIN_BUDGET_MONTHLY | FISCAL_YEAR | **not in archive** | 2026, 2027 on all 25,309 lines | worth a look: could label the budget year (SCENARIO) where the period alone is ambiguous |
| BEAUMIER | FIN_BUDGET_MONTHLY | REPORT_DATE | **not in archive** | null on all 25,309 lines | ignore: empty |
| BEAUMIER | FIN_FORECAST_VERSIONS | FISCAL_YEAR | **not in archive** | 2026 on all 36,202 lines | ignore: constant |
| BEAUMIER | FIN_FORECAST_VERSIONS | REPORT_DATE | **not in archive** | 412 of 36,202 set: 2026-06-30, 08-31, 09-30 | worth a look: a version as-of date on a few lines; the lane's D-48 rule uses FILE_DATE |
| HHG | CLN_HERITAGE_GOLF_OPS_ROUNDS_DAILY | DATA_THROUGH_DATE | **not in archive** | 2026-11-25 on all 91,290 lines | ignore (load watermark), or keep as a freshness signal |

Columns "not in archive" appear in no archived record for their lane. Most likely they were added since that lane's last build; they could also have been present and not mentioned.

## d. Tables we read that look unusual
- **Empty:** none. Every one of the 122 read tables has lines.
- **Not refreshed in over 7 days** (newest source-file date before 2026-11-23; last_altered is today for all but DATA_SHARE, so it cannot be used): 52 of 122. Most are monthly or reference sources where that is normal. The ones that look stale for what they are:

  | Table | Newest file | Why it stands out |
  |---|---|---|
  | CLN_UNDER_CANVAS_PACE_OTB_MONTHLY, _PACE_CANCELLATIONS_MONTHLY | 2026-09-29 | pace sources two months old |
  | CLN_WESTIN_HILTON_HEAD_PACE_GROUP_MONTHLY | 2026-10-30 | pace source a month old |
  | CLN_ALTERRA_FIN_PL_MONTHLY | 2026-09-29 | P&L two months old (Alterra's transient pace, unread, is current to 11-22) |
  | CLN_JW_VENICE_FIN_PL_DEPARTMENT, _FIN_PL_SUMMARY, _FIN_CAPEX, _OPS_LABOR_FTE, _OPS_LABOR_HEADCOUNT | 2026-09-29 | whole lane two months old (JW Bonvoy held, CLN_UTIL_RAW_NOT_BUILT) |
  | CLN_THIRD_SPACE_FIN_PL_MONTHLY | 2026-10-30 | P&L a month old while the membership status table is current to 11-29 |
  | CLN_HICV_FIN_PL_MONTHLY, _FIN_GL_MONTHLY | 2026-11-04 | |
  | DATA_SHARE.CLN_HAI_HOSPITALITY_INCOME_STATEMENT (and the BECKONS tables, last_altered 2026-11-04) | landed 2026-11-04 | data-share copies, no refresh since landing (build 26 Q-01) |

  The other 39 are reference / dictionary tables (HHG, DAVIDSON, INVITED_CLUBS hierarchies) or monthly sources within a month, for example HERSHA FIN_PL_MONTHLY 11-05, DAVIDSON 11-11 to 11-14, BEAUMIER 11-13 to 11-18.
- 18 read tables have no file-date column (REF_ACCOUNTS dictionaries, CUR_PROFITSWORD_DEPARTMENTS, the BECKONS share tables), so their content age is not in landed data.

## Suggested next steps (owner)
1. **A build:** THIRD_SPACE membership status (and possibly its history tables) as operating metrics; ALTERRA transient pace into SEM_AI_PACING.
2. **A look:** ATLANTIC_AVIATION weekly flash and debt schedule, BEAUMIER production pace and account mapping, NEWBURY labour, JW utilities, DAVIDSON 2027 budget summary (does FIN_BUDGET_MONTHLY carry 2027?).
3. **Ask the source owner** about the stale pace and P&L feeds listed in (d).
4. **Re-run this comparison** against `cln_catalog_2026-11-30.csv` after the next reload.
