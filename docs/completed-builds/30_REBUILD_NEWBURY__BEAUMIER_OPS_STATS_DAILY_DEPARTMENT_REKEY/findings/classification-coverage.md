# Build 30 classification coverage: which accounts are classified, and correctly?

**Coverage (DEV_G2M_AI snapshot, after P2):**

| Lane | Keys | Unclassified | Statistic | Awaiting sign (floor) |
|---|---|---|---|---|
| BEAUMIER | 2,414 (1,231 live + 1,183 dead predecessors until retired) | 0 | 44 live | 186 |
| NEWBURY | 6,914 (796 live + 6,118 ALLHZZ until removed) | 1 (the dead old ops key) | REVENUE, ROOMS + the STAT accounts | 424 (360 ALLHZZ, 64 KANRZZ) |

- **BEAUMIER re-key:** 1,183 department keys, each identical to its predecessor on every classification column. Re-derivation agrees on all of them; 2 differ in SEED_SOURCE wording only (M4).
- **NEWBURY:** REVENUE is Statistic / currency (B09-D4), so it never reaches the income statement; it is the one RECORD_TYPE / H1 disagreement (3,592 rows), approved.

**Sign anomaly (the stronger test).** Accounts whose amount runs opposite to their class's prevailing direction, income statement, per lane. Candidates, not reclassified:

| Lane | H1 | Prevailing | Accounts | Opposite | Opposite amount | Rows |
|---|---|---|---|---|---|---|
| BEAUMIER | Below the Line | negative | 93 | 11 | 392,191.85 | 463 |
| BEAUMIER | Expense | negative | 759 | 8 | 98,612.65 | 148 |
| BEAUMIER | Revenue | positive | 334 | 25 | -688,006.38 | 412 |
| NEWBURY | Allocations & Reserves | negative | 38 | 1 | 12,353,643.95 | 38 |
| NEWBURY | Below the Line | positive | 34 | 6 | -6,274,872.85 | 132 |
| NEWBURY | Expense | positive | 476 | 8 | -75,365.73 | 168 |
| NEWBURY | Revenue | positive | 78 | 3 | -1,958,525.81 | 90 |

- **BEAUMIER:** accounts are counted per site x department x line item. The department re-key does not change the grouping (each line item has one department), so these are the same accounts as before the build.
- **Keyword contradiction (candidates):**
  - NEWBURY: 1 Revenue account whose description names a cost; 9 Expense accounts naming revenue / income / sales.
  - BEAUMIER: 1 and 1.
  - Contra and allocation lines legitimately look like this; listed for the master review.
