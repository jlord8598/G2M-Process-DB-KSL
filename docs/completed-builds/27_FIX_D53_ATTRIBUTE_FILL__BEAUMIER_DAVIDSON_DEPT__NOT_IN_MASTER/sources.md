# Sources — this build

**This document is written during M1 and is empty before it.** It records what
this build's lanes actually contain, measured rather than assumed.

Records of previous builds are in `docs/completed-builds/`. They show how
similar sources behaved and are useful for knowing what to look for. **They are
not evidence about this build's sources.**

---

## Source schema

CLN.BOX_INVESTMENT_DATA, CLN.CLEAN and CLN.DATA_SHARE, the 122 tables the lanes read (docs/catalog/coverage_map.csv). Freeze confirmed with Ingestion until 22:00 MT (21:00 PT) tonight; promotion must finish before then. Baseline recorded at 2026-11-30 08:46:30.551 -0800: `findings/build27_freeze_baseline.csv`.
- BOX_INVESTMENT_DATA reloaded 03:05-03:11, CLEAN 01:19, today.
- **DATA_SHARE reloaded 08:30 today:** BECKONS ACTUALS 59,358 (58,556 at build 26), BUDGET 68,579 (68,477), HAI 177,453 (169,616). This answers build 26 Q-01: the share copies are refreshed.

## Lane declaration

Build 27 changes the same three things in every classified lane, so the 18 lanes with a seeder branch and a classification join are declared rebuilt (D-44):
- the seeder's merge (D-53, all 18 branches);
- each SPROC_XFRM_{LANE} (NOT_IN_MASTER);
- staging for BEAUMIER (DEPARTMENT_NAME) and, if approved, DAVIDSON (Q-02).

ALTERRA, ATLANTIC_AVIATION, BEAUMIER, BECKONS, DAVIDSON, HAI_HOSPITALITY, HERSHA, HHG, HICV, INVITED_CLUBS, JW_VENICE, KSL_SELECT_SERVICE, NEWBURY, PEREGRINE_RESORTS, THE_PIG, THIRD_SPACE, UNDER_CANVAS, W_SHERATON_MALDIVES.

Not rebuilt: WESTIN_HILTON_HEAD and OUTRIGGER (pacing only: no seeder branch, no classification join). Check 5 covers them.

No key changes anywhere (D-05, D-44).

---

## What every lane must supply to staging

**Every fact staging table** supplies all of these; the classification join
needs them. A lane missing one is a finding to raise, not a gap to work around
— except `SOURCE_LINE_KEY`, which may be null if the source has no natural line
identifier. **Pacing and dictionary staging tables keep their own shape**, plus
`RUN_ID`, `SOURCE_LANE` and `SOURCE_TABLE`; they never feed the seeder.

| | Used for |
|---|---|
| `SOURCE_LANE` | Key part. The declared lane name. |
| `SOURCE_SITE_CODE` | Key part. The lane's own site, property or entity identifier. |
| `DEPARTMENT` | Key part, as the source holds it. |
| `ACCOUNT_NUMBER` | Raw, malformed and blank included. |
| `STAT_ACCOUNT` | Raw, where the lane has one. |
| `ACCOUNT_KEY` | `coalesce(nullif(trim(ACCOUNT_NUMBER),''), nullif(trim(STAT_ACCOUNT),''), '~BLANK~')`, built here. |
| `RECORD_TYPE` | Key part. `AMOUNT` or `STATISTIC`, normalised here. |
| `RECORD_TYPE_SOURCE` | The stating column, or the derivation rule. Never null. |
| `STAT_UNIT_FAMILY` | Where a row carries both a money amount and a statistic value (D-29). |
| `ACCOUNT_DESC` | Carried, and shown in the review report. |
| `ASSET_NAME` | The site or property name, where a dimension supplies one. |
| `DEPARTMENT_NAME` | Where the lane supplies one; null otherwise. |
| `PERIOD_END` | A date, derived per lane. |
| `SCENARIO` | The named scenario, verbatim; where the source names none, the stating table or measure column name (D-45). Never null. |
| `SOURCE_AMOUNT` | As booked, **sign included**. Never strip a negative - that is a silent repair (invariant 3). |
| `STAT_VALUE` | Where the lane holds a statistic measure. |
| `IS_SUBTOTAL` | The source's own total or rollup row. Default `FALSE`. |
| `SUBTOTAL_SOURCE` | How a subtotal was identified, or that the source gives no way to tell. |
| `SOURCE_TABLE` | Which source table the row came from. Never null. |
| `SOURCE_LINE_KEY` | The natural key making a source row addressable, or null. |

---

## Per-lane findings (build 27 M1, measured)
- **BEAUMIER:** REF_HIERARCHY_PL_LINE.DEPARTMENT, one per line item. Coverage: FORECAST_VERSIONS 36,154 / 36,202 lines, BUDGET 25,286 / 25,309, BUDGET_USALI 7,622 / 7,622 (findings/beaumier_dept_asset.md). "SPA" (4 line items) and "Spa" (3) are to be normalised to one label (owner).
- **DAVIDSON:** staging sets DEPARTMENT_NAME null in all three fact models, so D-53 alone changes nothing. STG_DAVIDSON_DEPARTMENTS (66 codes, unique, one name each) is used only inside ACCOUNT_DESC. Joined on DEPARTMENT it covers MONTHLY 302,520 / 317,520 lines, BUDGET 237,036 / 245,676, and 13,064 of 32,839 keys. FULL_YEAR_PL's DEPARTMENT is a section name: 0 matches.
- **Attribute values D-53 would change**, by lane (seeder proposal vs stored key, on the current DEV_G2M_AI staging): M1.md section 2.

---

## Corrections

**When a measurement contradicts something written here, correct it and say
so.** A finding that a documented rule is wrong is worth more than a clean run.
