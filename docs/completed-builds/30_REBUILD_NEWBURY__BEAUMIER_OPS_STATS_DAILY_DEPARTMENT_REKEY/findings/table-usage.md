# Build 30 table usage: how were the tables wired?

Every in-scope table (findings/build30_freeze_baseline.csv), with the procedure and column that read it.

| CLN.BOX_INVESTMENT_DATA table | Used | Procedure | Read as |
|---|---|---|---|
| CLN_NEWBURY_BOSTON_FIN_PL_MONTHLY | yes | SPROC_STG_NEWBURY_TRIAL_BALANCE | facts: ACTUAL / BUDGET / FORECAST_AMOUNT, FULL_ACCOUNT_KEY, BUSINESS_UNIT, VALUE_TYPE |
| CLN_NEWBURY_BOSTON_REF_ACCOUNTS | yes | SPROC_STG_NEWBURY_TRIAL_BALANCE (ACCOUNT_DESCRIPTION, DEPARTMENT_DESCRIPTION on FULL_ACCOUNT_STRING); SPROC_STG_NEWBURY_ACCOUNTS | dictionary |
| CLN_NEWBURY_BOSTON_OPS_STATS_DAILY | **yes (new)** | SPROC_STG_NEWBURY_OPS_STATS_DAILY | facts (ACTUAL_AMOUNT, BUDGET_AMOUNT by LINE_ITEM) and pacing (FORECAST_AMOUNT, SNAPSHOT_DATE, FORECAST_VERSION) |
| CLN_NEWBURY_BOSTON_OPS_STATS_DAILY_ACTUAL / _BUDGET / _FORECAST | **no (retired)** | none; read only for the M1 proof | to be dropped by Ingestion after promotion and one clean DEV1 run |
| CLN_NEWBURY_BOSTON_OPS_EVENTS_OOO | yes | SPROC_STG_NEWBURY_OPERATING_STATS_EVENTSANDOOO | dictionary (staged, not routed) |
| CLN_NEWBURY_BOSTON_OPS_LABOR_PRODUCTIVITY | no | none | no deployed procedure reads it (0 in DEV_G2M_AI.INFORMATION_SCHEMA.PROCEDURES); not touched by this build |
| CLN_NEWBURY_BOSTON_OPS_RATE_SHOPS | yes | SPROC_STG_NEWBURY_OPERATING_STATS_SHOPS | pacing (XFRM only, D-51) |
| CLN_NEWBURY_BOSTON_PACE_OTB_DAILY_PICKUP_1DAY / _3DAY | yes | SPROC_STG_NEWBURY_OTB_1DAY_PICKUP / _3DAY_PICKUP | pacing |
| CLN_BEAUMIER_FIN_FORECAST_VERSIONS | yes | SPROC_STG_BEAUMIER_BP | facts: AMOUNT, SCENARIO, LINE_ITEM |
| CLN_BEAUMIER_FIN_BUDGET_MONTHLY | yes | SPROC_STG_BEAUMIER_BUDGET | facts |
| CLN_BEAUMIER_FIN_BUDGET_MONTHLY_USALI | yes | SPROC_STG_BEAUMIER_BUDGET_USALI | facts: BUDGET_AMOUNT |
| CLN_BEAUMIER_OPS_STATS_MONTHLY | yes | SPROC_STG_BEAUMIER_OPS_STATS | statistics, 4 measures unpivoted |
| CLN_BEAUMIER_PACE_CANCELLATIONS_MONTHLY | yes | SPROC_STG_BEAUMIER_CANCELLATIONS | pacing |
| CLN_BEAUMIER_PACE_PRODUCTION_MONTHLY | no | none | no deployed procedure reads it (0); not touched by this build |
| CLN_BEAUMIER_REF_ACCOUNTS | yes | SPROC_STG_BEAUMIER_ACCOUNTS | dictionary |
| CLN_BEAUMIER_REF_ACCOUNT_MAPPING | no | none | no deployed procedure reads it (0); not touched by this build |
| CLN_BEAUMIER_REF_HIERARCHY_PL_LINE | yes | SPROC_STG_BEAUMIER_HIERARCHY | dictionary; **DEPARTMENT on LINE_ITEM is now the key department** (BP, BUDGET, BUDGET_USALI) and its PL_GROUP / LEVEL_2 the USALI section |
| CLN_BEAUMIER_REF_PROPERTIES | yes | SPROC_STG_BEAUMIER_LOCATION_MAP | dictionary |

**Retired objects (D-44):**
- SPROC_STG_NEWBURY_OPERATING_STATS_BGT / _PYACT / _FCST and their STG tables: dropped in DEV_G2M_AI, files removed.
- In DEV1 they are dropped by hand (runbook step 4).
