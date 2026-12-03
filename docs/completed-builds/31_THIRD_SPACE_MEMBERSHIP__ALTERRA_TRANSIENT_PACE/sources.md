# Sources — this build

**This document is written during M1 and is empty before it.** It records what
this build's lanes actually contain, measured rather than assumed.

Records of previous builds are in `docs/completed-builds/`. They show how
similar sources behaved and are useful for knowing what to look for. **They are
not evidence about this build's sources.**

---

## Source schema

`CLN.<SOURCE>`: *(fill at M1)*. Load freeze window: *(fill at M1)*.
Record every in-scope table's `last_altered` at M1 (`CLAUDE.md` D-43).

## Lane declaration

**Ask the owner. Do not infer lane names from source system names.**

| Lane | Source tables | Notes |
|---|---|---|
| *(fill at M1)* | | |

A lane is one coherent source set that gets its own staging models and one
transformation procedure. Two tenants of one system are usually two lanes, not
one, if their account vocabularies differ.

**Granted tables.** List everything the role can see, then assign each table to
a declared lane or mark it out of scope. **Being able to see a table does not
put it in scope** — a previous build's grants may still be in place. The owner
confirms before any model is written.

```sql
select table_schema, table_name, row_count, bytes, last_altered
from CLN.INFORMATION_SCHEMA.TABLES
where table_schema = 'CLEAN'
order by table_name;
```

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

## Per-lane findings

**One section per lane, written as M1 measures it.** Mark every statement
*measured*, meaning confirmed against this extract, or *unverified*, meaning
noted but not tested.

For each lane, establish and record:

**Shape.** Long or wide. If wide, how many columns are unpivoted — count them;
do not assume twelve.

**The account number.** Its structure, how reliably it parses, and what
fraction of rows conform.

**The section source.** A digit in the account code — and *which position*,
since this differs by lane — or a dictionary that states the section outright,
or neither.

**`RECORD_TYPE`.** A column that states it, or the rule used to derive it.
**Check specifically whether the same account number appears as both an amount
row and a statistic row.** If it does, `RECORD_TYPE` in the key is what keeps
those two populations apart, and without it one is permanently misrouted.

**Statistic unit vocabulary.** What identifies a statistic's unit, and the full
list of values. Enumerate every run if the list can grow. Record the source's
own codes and any names the source itself states; do not invent labels (D-38).

**Category.** Which column or table says actual, budget or forecast, and the
full catalogue of values it can take. State the category for **every** fact
table, including those with no scenario column. Values you cannot map are
questions for the owner, not blockers; they route to `UNKNOWN` until answered.

**Status and state columns.** Any posted/pending flag, batch status or export
state. Record its values and what they appear to mean; it is carried as an
attribute and does not decide category unless the owner says so.

**Coverage period of each fact table.** The first and last date each one
covers. Two tables can only be compared over periods both cover completely; a
partial month against a full one proves nothing.

**Scenario.** The named scenarios within each category.

**Period.** How a date is derived.

**Blank and malformed populations.** How many rows carry no account number, no
department, or a code that does not parse. Report; never repair. **For a large
blank-account population, profile it by every column it does carry** (an item
tag, a description, which measures are populated) and look for a link the
source states to a row that has an account number. A link the source states is
usable; a match on description wording alone is not.

**Dictionaries.** What each one supplies, whether it is unique on its own key,
and which fact combinations it fails to cover.

**How accounts map onto the standard hierarchy.** Which `H2` Level 1 value each
part of the chart belongs to, and whether anything identifies a Level 2
sub-category outright. Record the mapping; do not guess Level 2 from loose
description matches.

**Pacing and pickup sources.** Any table whose name or content suggests a
forward booking position, a pace against prior, or a pickup between snapshots.
For each, establish **whether an as-of date exists distinct from the period it
describes** — on the row, or implied by one extract per snapshot. **If neither,
say so: the source holds only current values and pacing cannot be built from
it.** Never synthesise a snapshot date. Record the table's own shape; the
pacing stream keeps it rather than conforming to the semantic common block.
**Test every code column in a pacing table against the GL account format**
before anything treats it as an account; it is usually a client, CRM or rate
code. Pacing tables never feed the seeder (D-37).

**Subtotal and rollup rows.** How the source marks its own total lines — a
level or depth column, a total flag, a description that names a section rather
than an account, a site or department value that is a rollup rather than a real
one. **If the source gives no way to tell, say so.** An unmarked subtotal is a
known gap; a wrongly marked detail row is a silently missing figure.

**Duplicates.** Overlapping extracts or repeated lines within one file. All are
kept (D-25) and tagged with `SOURCE_TABLE`; record what they are so a consumer
knows.

**Anything surprising.** A constant column, a flag nobody mentioned, a label
that contradicts its contents.

---

## Corrections

**When a measurement contradicts something written here, correct it and say
so.** A finding that a documented rule is wrong is worth more than a clean run.

---

# Build 31: THIRD_SPACE membership, ALTERRA transient pace

- **Source:** CLN.BOX_INVESTMENT_DATA, 5 new tables in 2 existing lanes (findings/build31_freeze_baseline.csv). Freeze until 22:00 MT 2026-12-03.

## THIRD_SPACE membership (build 31)
| Table | Grain | Measure (ACCOUNT_KEY) | Kind | METRIC_UNIT / AGGREGATION_TYPE |
|---|---|---|---|---|
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_STATUS_WEEKLY | BLOCK x CLUB x WEEK_DATE (current, to 2026-11) | BLOCK: Live members, Frozen members, Deferred start, Live/Deferred/Frozen members, 2019 members - weekly tracker | member counts | null / STOCK |
| | | % on freeze, % of end Feb 2020 (IS_RATIO) | ratios, not additive | ratio / STOCK |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_SALES_WEEKLY | CLUB x WEEK_ENDING (history, 2020-08 to 2023-07) | NEW_MEMBER_SALES | flow | null / FLOW |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_LEAVERS_WEEKLY | CLUB x COHORT x PLAN_TYPE x WEEK_ENDING (history, 2021-11 to 2023-07) | CANCELLATIONS, DEPARTMENT = PLAN_TYPE | flow | null / FLOW |
| CLN_THIRD_SPACE_OPS_MEMBERSHIP_FREEZES_DAILY | MONTH_BLOCK x DAY_DATE, group level (history, 2022-01 to 2024-06) | UNFREEZES, FREEZES, NET | flows | null / FLOW |

- **Key:** site = CLUB as written; ACCOUNT_KEY = the measure; RECORD_TYPE STATISTIC; H1 Statistic, H2 the measure (D-38). Category ACTUAL; SCENARIO the table name (D-45).
- **PL_SITE / PL_SITE_MATCH:** an attribute in staging and XFRM, never a key part: the THIRD_SPACE P&L site for the club (findings/M2.md table). The Wharf -> CANARY WHARF is UNCONFIRMED (Ingestion to confirm).
- **IS_SUBTOTAL:** club 'Total' (IS_TOTAL); block 'Live/Deferred/Frozen members' (= Live + Deferred + Frozen); LEAVERS PLAN_TYPE 'TOTAL' (= MONTHLY + ANNUAL). 61 club-Total block-weeks and 1 leavers group do not tie (findings/M3.md).
- **FREEZES MONTH_BLOCK:** kept verbatim (in SOURCE_LINE_KEY); a day can sit under 2-3 blocks with different values. Never sum across blocks. Its meaning is open with Ingestion.
- **Overlap with the P&L member statistics:** none; they are different measures (M1 c: 2 of 377 club-months equal). Both stay in operating metrics, told apart by ACCOUNT_KEY and SOURCE_TABLE; never add them together.
- **History tables** (SALES, LEAVERS, FREEZES) end in 2023 / 2024. Nothing is implied about current periods.
- **Subtotal routing (owner, stop 3):** the three total sets are whole keys, seeded Unclassified, so every flagged row is in UNKNOWN as SOURCE_ROLLUP (9,304 rows); 0 flagged rows in operating metrics (26,544). The club Total goes to UNKNOWN in every week, including the 61 that do not tie (owner, stop 4 Q-11: option A). **The group Live-member figure for 2020-08-25 to 2021-11-14 (39 weeks, 0-7 clubs listed) is only in SEM_AI_UNKNOWN** (SITE Total, SOURCE_ROLLUP). Group-level freezes are detail and stay in operating metrics.
- **Check 2(n):** unchanged; membership is not in the income statement.
- **Reconcile:** scripts/reconcile_THIRD_SPACE.sql (build 22 rows + per membership table and measure).

## ALTERRA transient pace (build 31)
- **CLN_ALTERRA_PACE_TRANSIENT_MONTHLY:** long by METRIC, 5 weekly snapshots from 2026-10-25, stay months 2026-09 to 2027-04.
  - Resort totals with Branded / Managed / Owned lines; West / Central / East Subtotal and Alterra Total.
  - Three report tabs.
- **Primary tab for consumers: Rev Summary.** Rev Summary YO2Y repeats 94% of its cells (and adds the ST2Y comparisons); Winter Season repeats 96%. All three are carried, kept apart by VANTAGE (owner Q-07).
- **SEM_AI_PACING mapping:** findings/M1.md h, as approved (Q-08, Q-09).
  - Weekly Pick Up is revenue (CURRENCY, additive within one snapshot and vantage).
  - Rates and ratios are not additive.
  - CURRENCY_CODE UNCONFIRMED (N-18).
- **Not a duplicate of CLN_ALTERRA_PACE_GROUP_MONTHLY,** whose Transient rows cover a subset of hotels (M1 i).
- **SEGMENT 'Transient'** also appears on the group table's transient line (since build 16); the two never share a VANTAGE. Filter on SOURCE_TABLE (owner, stop 4 Q-12). **Resort-level transient pace comes from CLN_ALTERRA_PACE_TRANSIENT_MONTHLY, VANTAGE 'Rev Summary / ...'.**
- **Reconcile:** scripts/reconcile_ALTERRA.sql (build 16 rows, group XFRM row now scoped to its table, + per transient tab) and scripts/reconcile_PACING.sql (transient cells per METRIC and snapshot).
