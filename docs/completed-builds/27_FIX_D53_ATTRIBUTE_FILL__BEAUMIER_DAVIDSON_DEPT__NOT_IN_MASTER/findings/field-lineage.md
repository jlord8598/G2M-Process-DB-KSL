# Build 27 field lineage (changed fields only)
| Column | Lane / table | Source |
|---|---|---|
| DEPARTMENT_NAME | BEAUMIER BP, BUDGET, BUDGET_USALI | `STG_BEAUMIER_HIERARCHY.DEPARTMENT` (CLN_BEAUMIER_REF_HIERARCHY_PL_LINE) on `LINE_ITEM`; `SPA` -> `Spa` |
| DEPARTMENT_NAME | DAVIDSON HOTEL_MONTHLY_REPORT, HOTEL_BUDGET, FULL_YEAR_PL | `STG_DAVIDSON_DEPARTMENTS.DEPARTMENT_NAME` (CLN_DAVIDSON_REF_DEPARTMENTS) on `DEPARTMENT_CODE` = staged DEPARTMENT; FULL_YEAR_PL's DEPARTMENT is a name, so it matches none (N-80) |
| DEPARTMENT_NAME_SOURCE (new) | the six tables above | names the join and decision (build 27 Q-02 / Q-03); null where no name |
| ASSET_NAME, DEPARTMENT_NAME, ACCOUNT_DESC | XREF_ACCOUNT_CLASSIFICATION, all branches | at insert as before; on an existing key filled from the seeder's own proposal only where stored is null / blank (D-53) |
| UNKNOWN_REASON | every XFRM_<LANE>_UNKNOWN and SEM_AI_UNKNOWN | adds `NOT_IN_MASTER`: no classification row, CATEGORY resolved (N-77) |
