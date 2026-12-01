# Sources: build 28

**Source schema:** CLN.BOX_INVESTMENT_DATA. **Freeze:** owner-confirmed until 22:00 MT 2026-11-30. Baseline `findings/build28_freeze_baseline.csv`: 9 tables, last altered 2026-11-30 03:09 PT.

**Lane:** UNDER_CANVAS (existing, rebuilt under D-44). Prior record: docs/completed-builds/14_UNDER_CANVAS__THE_PIG__OUTRIGGER.

## Tables
| CLN table | Staging | Shape |
|---|---|---|
| CLN_UNDER_CANVAS_FIN_GL_DETAIL_REVENUE | STG_UNDER_CANVAS_TOTAL_REVENUE | long; SCENARIO Actuals / 2026 Budget / 2026 Forecast, one amount column each |
| CLN_UNDER_CANVAS_FIN_GL_DETAIL_OPEX | STG_UNDER_CANVAS_CAMP_OPERATING_EXPENSES | same; no Sage columns |
| CLN_UNDER_CANVAS_FIN_GL_DETAIL_NON_OPEX | STG_UNDER_CANVAS_CAMP_NON_OPERATING_EXPENSES | same |
| CLN_UNDER_CANVAS_OPS_STATS_MONTHLY | STG_UNDER_CANVAS_STATISTICAL_ACCOUNTS | same; statistics |
| CLN_UNDER_CANVAS_FIN_PL_SUMMARY | STG_UNDER_CANVAS_CONSOLIDATED_PL | entity YTD rollup; D-48 loser |
| CLN_UNDER_CANVAS_PACE_* (3) | pacing | unchanged from build 14 |
| CLN_UNDER_CANVAS_REF_ACCOUNTS | STG_UNDER_CANVAS_ACCOUNTS | dictionary |

## Measured (M1)
- **Scenario -> category:** Actuals -> ACTUAL; 2026 Budget -> BUDGET; 2026 Forecast -> FORECAST. Each scenario fills only its own amount column (findings/M1.md, a).
- **Key:** unchanged rule. DEPARTMENT now arrives as "NN - Name" in every GL line (17 codes), so the key's department is the code. Build 14's extract had the pooled "All Departments (Excl. SC, A&G, Eng)" (M1 f).
- **SOURCE_LINE_KEY:** SOURCE_ROW_NUMBER restarts per file; file + row is unique (Q-07).
- **Forecast 4+8:** Jan-Apr forecast = actuals restated with Sage detail; May-Dec plan (Q-03).
- **Calculated 4100 Sales Discounts:** included; ties PL_SUMMARY Total Sales (Q-05).
- **Account text:** one spelling per code; 4100 carries an en dash (Q-04).
- **Before (DEV_G2M_AI semantic, build 14 transformation, Actuals only):** IS_ACTUAL 90,890 lines, 78,409,626.44; OPERATING_METRICS 1,363 lines, STAT_VALUE 243,591; UNKNOWN 102 (DUPLICATE_DETAIL), 535,441,765.27; IS_BUDGET and IS_FORECAST 0.

## Consumer notes (UNDER_CANVAS)
- **2026 Forecast is 4+8 (Q-03):** Jan-Apr forecast lines equal the actuals line for line; May-Dec are plan. Never add FORECAST and ACTUAL together for Jan-Apr.
- **4100 Sales Discounts** are calculated lines (SOURCE_TYPE Calculated, "Original / Mapped" x -1) and part of the published total (Q-05); PL_SUMMARY Total Sales = GL published + 4100.
- **CONSOLIDATED_PL (FIN_PL_SUMMARY)** lines of every scenario are in UNKNOWN as DUPLICATE_DETAIL (D-48, Q-06): entity YTD rollups.

## Check 2(n): scenario per lane and category (Q-09)
Measured 2026-11-30 from the three income statement tables (UNDER_CANVAS as rebuilt). 2(n) fails a line in SEM_AI_INCOME_STATEMENT_ACTUAL whose (lane, SCENARIO) is not in the ACTUAL column below, and any lane whose actual-table SCENARIO reads as a plan (budget, forecast, fcst, plan, bgt). A new scenario name fails 2(n) until it is listed here by the build that adds it. The same name may sit in several tables where the scenario is a load type, not a category (INVITED_CLUBS).

| Lane | ACTUAL scenarios (the only ones allowed in SEM_AI_INCOME_STATEMENT_ACTUAL) | BUDGET | FORECAST |
|---|---|---|---|
| ALTERRA | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT |
| ATLANTIC_AVIATION | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT |
| BEAUMIER | Prior Year | 2027, BP, Budget | Downgraded Fcst, Forecast, Last Fcst |
| BECKONS | CLN_BECKONS_INCOME_STATEMENT_ACTUALS | CLN_BECKONS_INCOME_STATEMENT_BUDGET | - |
| DAVIDSON | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT |
| HAI_HOSPITALITY | AMOUNT_ACTUAL | AMOUNT_BUDGET | - |
| HERSHA | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT |
| HHG | ACT, PY ACT | FINAL: Budget Amount | KFCST FINAL |
| HICV | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT, FORENOV, FOREOCT, PREVIOUS_FORECAST_AMOUNT |
| INVITED_CLUBS | Central Load, Input, Load, Operations Adj, Proforma Adj | Central Load, Input, Load, Operations Adj, Proforma Adj | Central Load, Central Load | Fcst6_6, Input, Input | Fcst6_6, Load, Operations Adj, Operations Adj | Fcst6_6, Proforma Adj |
| JW_VENICE | ACTUAL, ACTUAL_AMOUNT, LAST YEAR | BUDGET_AMOUNT | FORECAST_AMOUNT |
| KSL_SELECT_SERVICE | Actuals | Budget, Budget 2 | 5 Year Plan 2026 Final, Flex, Forecast 2, Forecast 3, Primary Forecast, RMS - HiltonGRO/IDeaS, RMS - OneYield, Smart Forecast |
| NEWBURY | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT, Forecast10, Forecast9 |
| PEREGRINE_RESORTS | Actuals | Budget, Budget 2, Budget 3 | Flex, Forecast 2, Primary Forecast |
| THE_PIG | ACTUAL_AMOUNT | - | FORECAST_AMOUNT |
| THIRD_SPACE | ACTUAL_AMOUNT | - | FORECAST_AMOUNT |
| UNDER_CANVAS | Actuals | 2026 Budget | 2026 Forecast |
| W_SHERATON_MALDIVES | ACTUAL_AMOUNT | BUDGET_AMOUNT | FORECAST_AMOUNT |
