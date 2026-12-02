# Build 30 reconciliation: does every record arrive?

**DEV_G2M_AI, 2026-12-02, on the frozen extract (0 of 21 tables changed).**

| Script | Rows checked | PASS | FAIL | Output |
|---|---|---|---|---|
| scripts/reconcile_BEAUMIER.sql | 41 | 41 | 0 | findings/reconcile_BEAUMIER_output.txt |
| scripts/reconcile_NEWBURY.sql | 43 | 43 | 0 | findings/reconcile_NEWBURY_output.txt |
| scripts/reconcile_PACING.sql (every lane) | 1,465 + TOTAL | 1,466 | 0 | findings/reconcile_PACING_output.txt |

**Per lane, source table, scenario and amount column:**
- Rows, SOURCE_AMOUNT (AMT) and STAT_VALUE (STAT) are kept apart, across CLN, STG, XFRM and SEM.
- NEWBURY OPS_STATS_DAILY: ACTUAL_AMOUNT and BUDGET_AMOUNT per column (non-null cells; REVENUE as AMT, ROOMS as STAT). FORECAST_AMOUNT per LINE_ITEM to SEM_AI_PACING.
- BEAUMIER: per stated SCENARIO.

**Count identities (check 1), per lane:**

| Lane | Boundary | Left | Right |
|---|---|---|---|
| NEWBURY | fact STG (TRIAL_BALANCE 49,500 + actual cells 5,724 + budget cells 1,460) = XFRM four streams | 56,684 | 56,684 |
| NEWBURY | XFRM four streams = SEM six tables | 56,684 | 56,684 |
| NEWBURY | pacing STG (66,288 + 307,228 + 130,032 + 18,250 forecast cells) = XFRM_NEWBURY_PACING | 521,798 | 521,798 |
| NEWBURY | OPS_STATS_DAILY pacing x k = SEM_AI_PACING (k = 1 per row) | 18,250 | 18,250 |
| BEAUMIER | fact STG = XFRM = SEM | 69,661 | 69,661 |
| BEAUMIER | pacing STG = XFRM | 16,995 | 16,995 |

**Totals before and after (P0 / P2), six detail tables:**
- **BEAUMIER:** 69,661 rows, SOURCE_AMOUNT 93,909,741.488557, STAT_VALUE 196,602, both times.
- **NEWBURY:** rows 53,092 -> 56,684 (+3,592: the 3,592 old ops rows arrive as 7,184 line-item rows). SOURCE_AMOUNT 740,204,361.998823 and STAT_VALUE 24,646,474.933122 unchanged.
- **Detail:** findings/M6.md.
