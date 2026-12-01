# Build 28 field lineage (changed fields only, UNDER_CANVAS fact staging)
| Column | Source |
|---|---|
| MEASURE_COLUMN | SCENARIO by keyword: `actual%` ACTUAL, `%budget%` BUDGET, `%forecast%` FORECAST, else null (was the constant ACTUAL) |
| SOURCE_AMOUNT (STAT_VALUE for statistics) | the scenario's own column: ACTUAL_AMOUNT, BUDGET_AMOUNT or FORECAST_AMOUNT (was ACTUAL_AMOUNT always) |
| ACTUAL_AMOUNT, BUDGET_AMOUNT, FORECAST_AMOUNT | raw, verbatim |
| SOURCE_LINE_KEY | file name (last path segment of SOURCE_FILE_PATH) \| SOURCE_ROW_NUMBER (was row number; CONSOLIDATED_PL was LINE_ORDER \| PERIOD_TYPE) |
| ACCOUNT_DESC | ACCOUNT (LINE_ITEM for CONSOLIDATED_PL), en / em dash -> hyphen, whitespace collapsed; raw kept in ACCOUNT / LINE_ITEM |
| CATEGORY (transformation) | MEASURE_COLUMN, unchanged mapping |
