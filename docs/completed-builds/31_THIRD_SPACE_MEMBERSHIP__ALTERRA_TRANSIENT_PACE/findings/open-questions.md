# Build 31 open questions

## Stop 1
| Q | Question | Proposal |
|---|---|---|
| Q-01 | **Scope:** the five tables (M1 a). The other THIRD_SPACE and ALTERRA tables reloaded today too, and are re-staged by unchanged code. | Confirm. |
| Q-02 | **THIRD_SPACE site = CLUB as written** ('City', 'Clapham Junction', 'The Wharf', 'Whiteley' / 'The Whiteley', 'Total'), so membership keys do not match the P&L sites ('CITY', 'Clapham', 'WOOD WHARF', 'Whitleys'). | As written (no repair). A mapping would be a classification the source does not state. |
| Q-03 | **Units and aggregation** (M1 b): counts METRIC_UNIT null (no unit stated, D-38); ratios 'ratio' (IS_RATIO states it); member counts STOCK; sales, cancellations, freezes, unfreezes, net FLOW. | Approve. |
| Q-04 | **Subtotals:** IS_SUBTOTAL on STATUS club 'Total', STATUS 'Live/Deferred/Frozen members' (= Live + Deferred + Frozen, 3,112 / 3,112) and LEAVERS PLAN_TYPE 'TOTAL' (= MONTHLY + ANNUAL, 4,078 / 4,079). | Approve. |
| Q-05 | **LEAVERS dimensions:** COHORT and PLAN_TYPE have no semantic column. A: DEPARTMENT = PLAN_TYPE (24 keys), cohort in SOURCE_LINE_KEY. B: DEPARTMENT ~BLANK~ (8 keys), both in SOURCE_LINE_KEY only. | **A:** a consumer can then separate monthly, annual and total. |
| Q-06 | **FREEZES MONTH_BLOCK:** 871 days sit under 2-3 blocks with different values. What does the block mean (the month the freeze applies to)? It must stay distinguishable. | Carry it in SOURCE_LINE_KEY (file \| MONTH_BLOCK \| day), DEPARTMENT ~BLANK~, and record the owner's meaning in sources.md. Or DEPARTMENT = MONTH_BLOCK (YYYY-MM). |
| Q-07 | **ALTERRA tabs:** Rev Summary, Rev Summary YO2Y and Winter Season repeat 94-96% of each other's cells. Carry all three, with REPORT_TAB in VANTAGE, so no sum crosses tabs? | Yes: lossless, and the D-51 sum rule then keeps them apart. |
| Q-08 | **ALTERRA segment and totals:** SEGMENT 'Transient' on resort-total lines and 'Transient - Branded / - Managed / - Owned' on segment lines. SITE carries West / Central / East Subtotal and Alterra Total verbatim; SEM_AI_PACING has no subtotal flag. | Approve. A consumer summing resorts takes SEGMENT 'Transient' and excludes the four total sites. |
| Q-09 | **ALTERRA metric mapping** (M1 h): units, additivity, vantage. Weekly Pick Up is revenue (CURRENCY). | Approve. |
| Q-10 | **N-items:** the brief names N-11 for Alterra pace, but N-11 is the Alterra P&L forecast / budget gap and N-18 is the currency. | Update both. N-18: transient pace currency 'UNCONFIRMED'. N-11: the transient file carries a 'Monthly Budget' metric (transient room revenue, stay months 2026-10 to 2027-04, 16 resort lines), information only; it does not fill the P&L budget. |

## Answers (owner, stop 1)
- **Q-01:** confirmed, the five tables.
- **Q-02 (changed):**
  - Club names verbatim in the key.
  - PL_SITE / PL_SITE_MATCH attributes (staging and transformation) where the match is unambiguous (owner list plus Paternoster Square and Queen's Park, accepted after restart).
  - "The Wharf" -> CANARY WHARF as UNCONFIRMED, logged for Ingestion. Mapping table in M2.
- **Q-03:** counts no unit, STOCK; the two ratios "ratio", non-additive; sales, leavers, freezes FLOW.
- **Q-04:** the three source total sets flagged IS_SUBTOTAL. Log the 61 club-Total block-weeks and the 1 leavers group that do not tie.
- **Q-05:** PLAN_TYPE as the department for LEAVERS.
- **Q-06:** MONTH_BLOCK kept verbatim as an attribute; never aggregate across blocks. Its meaning is a question for Ingestion; not blocking.
- **Q-07:** all three Alterra tabs, kept apart by VANTAGE. sources.md names one as primary and states the others repeat it 94-96%.
- **Q-08:** segment labels and total sites verbatim. Subtotal and total sites flagged, in ATTRIBUTES (SEM_AI_PACING has no flag column; accepted after restart).
- **Q-09:** Weekly Pick Up revenue (currency, additive within a snapshot and vantage); rates and ratios non-additive; currency UNCONFIRMED.
- **Q-10:** update N-11 (the transient "Monthly Budget" is pace-only and does not fill the P&L budget) and N-18 (currency for Tremblant and Blue Mountain pace).

## Answers (owner, stop 3)
Approved. M5 rules: source totals that tie go to UNKNOWN as SOURCE_ROLLUP (Q-16; builds 13, 24): the Live/Deferred/Frozen block and the leavers plan TOTAL. Club Total: SOURCE_ROLLUP where it ties; for the 39 early weeks and the 22 weeks of 2023, options at stop 4 with row counts. Group-level freezes stay in operating metrics. Stock measures STOCK. Stop 4 shows operating metrics by table x measure x subtotal flag and confirms no flagged subtotal reaches it.

## Stop 4
| # | Question | Evidence | Proposed |
|---|---|---|---|
| Q-11 | **Club Total, the 61 non-tying block-weeks.** Built: all 1,279 Total rows in UNKNOWN (A). B1: the 39 early Live-member Totals (2020-08-25 to 2021-11-14, 0-7 clubs listed, 10 weeks none) in operating metrics as site Total, +39 rows. B2: B1 + the 22 2023 Live/Deferred/Frozen Totals, +61. | M5.md, Total options | **A.** Classification is per key and Total is one key per block, so B is a row-level routing exception (a new rule, and a change to check 2(e)). Under B a site sum double-counts the listed clubs for those weeks (B2: all 13 clubs). |
| Q-12 | **SEGMENT 'Transient' in SEM_AI_PACING ALTERRA** now comes from two tables: the group pace table's transient line (since build 16) and the new transient table. They never share a VANTAGE (TODAY / STLY_DOW / ST2Y_DOW vs 'tab / ...'). Keep both labels verbatim? | M5.md note | Keep; consumers filter on SOURCE_TABLE (Izzy note). |

## Answers (owner, stop 4)
Approved.
- **Q-11:** option A, as built: the club Total stays in UNKNOWN as SOURCE_ROLLUP; sources.md records that the 2020-08 to 2021-11 group Live-member figure is only there.
- **Q-12:** agreed; sources.md notes that resort-level transient pace comes from CLN_ALTERRA_PACE_TRANSIENT_MONTHLY, VANTAGE Rev Summary.
