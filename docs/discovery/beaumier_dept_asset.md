# BEAUMIER department and asset name (read-only investigation)

Nothing deployed or changed. Measured on today's CLN (2026-11-30), DEV_G2M_AI and the master (read only, D-03).

## 1. Does any Beaumier source carry a department? Yes, one does, by line item
| Source | Department-like column | What it holds |
|---|---|---|
| CLN_BEAUMIER_REF_HIERARCHY_PL_LINE | **DEPARTMENT** (also INDEX_DEPARTMENT, LEVEL_0-4) | One USALI department per P&L line item, 147 lines: F&B 40, Other 21, POM 18, Rooms 14, S&M 13, Other Dept 10, A&G 9, IT 7, Shop 7, SPA 4 / Spa 3 (two spellings), "0" 1. LEVEL_1 is the profit parent (Total Departmental Profit 77, Gross Operating Profit 48, Net Income 11, ...) |
| CLN_BEAUMIER_REF_ACCOUNT_MAPPING (not read by any lane) | DEPARTMENT | A GL-account department (e.g. ROOMSHOUSEKEEPING, FOOD_BEVERAGEKITCHEN, STRUCTURE) on 1,018 GL accounts mapped to a line item. The facts carry line items, not GL accounts, so this cannot be joined to a fact line |
| CLN_BEAUMIER_REF_ACCOUNTS | DEPARTMENT_CODE (null on all 3,302), DEPARTMENT_DESCRIPTION (the same GL departments on 1,018; blank on 2,284) | as above |
| FIN_BUDGET_MONTHLY, FIN_FORECAST_VERSIONS | PL_SECTION, PL_LINE, PL_LINE_2 | P&L sections (Total Operating Revenue, * Payroll Expenses, COGS, Other Expenses), not departments |
| FIN_BUDGET_MONTHLY_USALI, OPS_STATS_MONTHLY | none | |

**Coverage of HIERARCHY_PL_LINE.DEPARTMENT, joined on LINE_ITEM:**

| Fact table | Lines | Lines covered | Line items | Items covered | Uncovered absolute amount |
|---|---|---|---|---|---|
| FIN_FORECAST_VERSIONS (BP) | 36,202 | 36,154 | 126 | 125 | 89,021 |
| FIN_BUDGET_MONTHLY | 25,309 | 25,286 | 127 | 125 | 50,771 |
| FIN_BUDGET_MONTHLY_USALI | 7,622 | 7,622 | 113 | 113 | 0 |
| OPS_STATS_MONTHLY | 132 | statistics only, no line item | | | |

- **Uncovered:** "Room Service Food" (FORECAST 28 lines, BUDGET 21) has no hierarchy line; BUDGET "Legal Fees" 1 line; 21 lines with a null LINE_ITEM.
- **Unique:** each line item has exactly one department in the hierarchy, so the join cannot fan out.
- **Source quirks, reported not fixed:** "SPA" vs "Spa"; one hierarchy line "0" with department "0".

## 2. ASSET_NAME: the gap is in the classification table and the master only
| Layer | Lines / keys | ASSET_NAME null |
|---|---|---|
| STG_BEAUMIER_BP / BUDGET / BUDGET_USALI / OPS_STATS | 35,893 / 17,577 / 7,622 / 528 | 0 / 0 / 0 / 0 |
| SEM (IS actual, budget, forecast; OM; UNKNOWN) | 9,251 / 24,436 / 27,059 / 528 / 346 | 0 everywhere |
| XREF_ACCOUNT_CLASSIFICATION (BEAUMIER) | 1,228 keys | **1,178** (all 13 sites) |
| KSL_MASTER_ACCOUNT_HIERARCHY (BEAUMIER) | 1,228 keys | **1,178** |

**Why:**
- Staging has joined STG_BEAUMIER_LOCATION_MAP (REF_PROPERTIES, 13 sites, BMR / CPH corporate included) on HOTEL_CODE since build 07, so every staged and semantic line carries the hotel name; semantic takes ASSET_NAME from staging (CLAUDE.md section 4).
- The 1,178 null keys were all first seen in RUN_20261021_122452_428 (build 03), before the location map existed. The 50 keys inserted later (3 on 11-06, 47 on 11-16) carry the name.
- The merge is insert-only (D-14): an existing key has only LAST_SEEN_RUN_ID updated, so its MIN() attributes are frozen at first insert. Build 07 changed staging but not the seeder, and D-44's re-seed covers classification columns only (H1-H5, section, balance, sign, unit, aggregation, seed source), not attributes.
- The master copied the snapshot at promotion. The D-47 merge compares ASSET_NAME but updates only when the snapshot differs, and here both are null.
- **So:** nothing downstream lacks the name, but a reviewer reading the master sees no hotel on 1,178 of 1,228 Beaumier keys.

## 3. Constraint and proposal
DEPARTMENT is a key part (D-05), and a rebuild may not move keys (D-44: "any existing account appearing under a different key is a stop").

**Cost of putting the hierarchy department into DEPARTMENT:**
- 1,180 of the 1,228 Beaumier keys would come out under a different key; the other 48 have no hierarchy match (Room Service Food, the null line item, statistics).
- That means 1,180 new keys inserted, with fresh proposals.
- The 1,180 old keys become dead in the snapshot (D-14) and orphaned in the master: a second copy of each account under a stale key, which the pipeline keeps but never matches again.
- Today 0 Beaumier master rows are reviewed, so no human correction would be lost. That is luck of timing, and the rule exists for when there are reviews.

**Proposal (no key change):**
- **DEPARTMENT_NAME = REF_HIERARCHY_PL_LINE.DEPARTMENT**, joined in staging on an exact LINE_ITEM.
  - Applies to FORECAST_VERSIONS (BP), BUDGET and BUDGET_USALI. OPS_STATS stays null.
  - Unique per line item, so no fan-out; null where unmatched.
  - Recorded in a DEPARTMENT_NAME_SOURCE column, as ASSET_NAME_SOURCE is today.
  - DEPARTMENT stays '~BLANK~', so keys are unchanged and the D-44 key report stays clean.
  - Semantic then carries a USALI department on 69,062 of 69,133 P&L lines (36,154 + 25,286 + 7,622), queryable without touching the key.
- **Optionally, also staged** as a dictionary (STG_BEAUMIER_HIERARCHY already stages the table for the 3 USALI keys, build 23 Q-24): LEVEL_1 as a profit parent attribute.
- **Classification table:** DEPARTMENT_NAME and ASSET_NAME are attributes, frozen at first insert. To show them on existing keys, the owner would need to approve an attribute refresh for this lane: set ASSET_NAME / DEPARTMENT_NAME on existing keys from the current MIN() per key. That is outside D-44's re-seed list, so it needs a register change or a one-off decision.
  - Once the snapshot is refreshed, the D-47 merge would carry ASSET_NAME / DEPARTMENT_NAME to the 1,178 unreviewed master rows: it compares and updates both columns.

## 4. Other lanes
**ASSET_NAME null on classification keys:**

| Lane | Null keys | Cause |
|---|---|---|
| BEAUMIER | 1,178 of 1,228 | frozen at first insert (above) |
| HHG | 13,729 of 15,784 (54 sites) | 13,678 frozen: their 50 sites are named in semantic today. 51 keys at 4 sites have no name in the source either |
| PEREGRINE_RESORTS | 25 of 26,318 (6 sites) | frozen: named in semantic today |
| HICV | 577 of 13,215 | source-driven: null in semantic too (the ambiguous P&L lines whose name comes from the description, build 23 M3) |
| INVITED_CLUBS | 225 of 226,536 | source-driven: 8 entities with no alias (build 03 M3) |
| all other lanes | 0 | |

The master mirrors the snapshot exactly for every lane: the same null counts.

**DEPARTMENT ~BLANK~ with a department available in the source:** only BEAUMIER. Elsewhere the blank is structural, not an unused source column:
- **KSL_SELECT_SERVICE 30,937 / PEREGRINE_RESORTS 11,214:** calculated lines and statistic accounts with no account number, so there is no department segment.
- **HAI_HOSPITALITY 4,750:** the source has no department column.
- **BECKONS 896:** DEPARTMENT_TITLE is null in the source.
- **DAVIDSON 642:** one-segment account strings and statistics, no department segment.
- **HHG 1,779:** line-name keys from tables without a department.
- **JW_VENICE 88:** the capex supplier lines.
- **ALTERRA 11, UNDER_CANVAS 12, HERSHA 15, NEWBURY 1:** summary / statistic lines.

**DEPARTMENT_NAME null where DEPARTMENT is set:** ATLANTIC_AVIATION, DAVIDSON, HICV (577), THE_PIG, THIRD_SPACE, W_SHERATON_MALDIVES and most KSL / PEREGRINE keys carry a department code with no name. Not assessed here. DAVIDSON stages CLN_DAVIDSON_REF_DEPARTMENTS, yet all 32,839 of its keys have a null DEPARTMENT_NAME. That points to staging not setting the name, rather than a frozen attribute, but it is unverified. Worth a follow-up.

## Decisions for the owner
1. Approve DEPARTMENT_NAME from REF_HIERARCHY_PL_LINE for BEAUMIER (staging, no key change) in a later rebuild.
2. Decide whether frozen classification attributes may be refreshed on existing keys: BEAUMIER 1,178, HHG 13,678, PEREGRINE 25, and, if the follow-up shows the same cause, DAVIDSON department names. This is a change to D-14 / D-44 semantics, so it belongs in the register.
3. Optional: the follow-up on DEPARTMENT_NAME nulls in the lanes listed above.
