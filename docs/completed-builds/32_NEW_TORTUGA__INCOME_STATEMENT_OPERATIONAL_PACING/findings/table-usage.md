# Build 32 table usage (TORTUGA): how were the tables wired?

| Table | In scope | Used by (procedure / column) |
|---|---|---|
| CLN.DATA_SHARE.CLN_TORTUGA_INCOME_STATEMENT | yes | SPROC_STG_TORTUGA_INCOME_STATEMENT (every column; PROPERTY_ID site, ACCOUNT_NUM / ACCOUNT_DESCRIPTION / HIERARCHY_LEVEL_3 account key, AMOUNT_ACTUAL / AMOUNT_FORECAST measures) |
| CLN.DATA_SHARE.CLN_TORTUGA_OPERATIONAL_PACING | yes | SPROC_STG_TORTUGA_OPERATIONAL_PACING (every column); SPROC_XFRM_TORTUGA (every column but VP); SPROC_SEM_AI_PACING (81 metric columns, HOTEL_CODE, SNAPSHOT_DATE, stay dates, SEGMENT_NAME, BASE_CURRENCY_CODE) |
| CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_ACTUALS | no (BECKONS, build 26) | not read by this build |
| CLN.DATA_SHARE.CLN_BECKONS_INCOME_STATEMENT_BUDGET | no (BECKONS, build 26) | not read by this build |
| CLN.DATA_SHARE.CLN_HAI_HOSPITALITY_INCOME_STATEMENT | no (HAI_HOSPITALITY, build 26) | not read by this build |
| CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY | read only (D-03) | M1 lane-name and key-match check (0 TORTUGA keys) |
| CLN.XREF.XREF_INCOME_STATEMENT_DATA_ITEM_MAPPING | owner-authorised one-off (Q-11) | not visible to G2M_MCP_AGENT; not read (N-92) |
