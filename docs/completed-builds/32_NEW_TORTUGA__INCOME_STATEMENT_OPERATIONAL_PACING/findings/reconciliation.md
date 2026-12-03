# Build 32 reconciliation (TORTUGA): does every record arrive?

| Boundary | Identity | Figures | Result |
|---|---|---|---|
| CLN -> STG, income statement | long | 605,013 = 605,013; AMOUNT_ACTUAL 105,372,564.8741, AMOUNT_FORECAST 656,015,837.4372 both sides | PASS |
| CLN -> STG, pacing | long | 532,761 = 532,761; 89 numeric columns equal | PASS |
| STG -> XFRM partition | IS + BS + OM + UNKNOWN (+ PACING) | 196,087 + 0 + 8,515 + 400,411 = 605,013; pacing 532,761 | PASS |
| STG -> XFRM amounts | SOURCE_AMOUNT, STAT_VALUE | 606,489,130.9011 / 154,899,271.4102 both sides | PASS |
| XFRM -> SEM | six tables | 87,466 + 0 + 108,621 + 0 + 8,515 + 400,411 = 605,013 | PASS |
| XFRM pacing -> SEM_AI_PACING | rows x k | 532,761 x 81 = 43,153,641 | PASS |
| per scenario, CLN = STG = XFRM = SEM | reconcile_TORTUGA.sql | 115 / 115, findings/reconcile_TORTUGA_output.txt | PASS |
| pacing per metric x snapshot | reconcile_PACING.sql | TORTUGA 8,262 cells, all lanes 9,990, 0 failures | PASS |

- Detail vs subtotal: no subtotal lines (IS_SUBTOTAL false on all 605,013).
- The D-48 losers (400,279) are counted in UNKNOWN, so actual + forecast amounts reconcile in total and per version; the income statement actual table holds each property-month once (check 2(m) 0).
