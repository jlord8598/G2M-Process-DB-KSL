-- scripts/build28_check5.sql (build 28): check 5 for the 19 lanes this build does not rebuild.
-- Per lane: each of the seven semantic tables' slice and its classification rows, full hash excluding RUN_ID / LAST_SEEN_RUN_ID.
-- Their staging and transformation tables are not called by this build; proved unchanged by LAST_ALTERED. Read-only.
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='ALTERRA'
union all
select 'SEMANTIC.SEM_AI_PACING ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='ALTERRA'
union all
select 'XREF ALTERRA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='ALTERRA';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='ATLANTIC_AVIATION'
union all
select 'SEMANTIC.SEM_AI_PACING ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='ATLANTIC_AVIATION'
union all
select 'XREF ATLANTIC_AVIATION' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='ATLANTIC_AVIATION';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='BEAUMIER'
union all
select 'SEMANTIC.SEM_AI_PACING BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='BEAUMIER'
union all
select 'XREF BEAUMIER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='BEAUMIER';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='BECKONS'
union all
select 'SEMANTIC.SEM_AI_PACING BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='BECKONS'
union all
select 'XREF BECKONS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='BECKONS';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='DAVIDSON'
union all
select 'SEMANTIC.SEM_AI_PACING DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='DAVIDSON'
union all
select 'XREF DAVIDSON' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='DAVIDSON';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='HAI_HOSPITALITY'
union all
select 'SEMANTIC.SEM_AI_PACING HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='HAI_HOSPITALITY'
union all
select 'XREF HAI_HOSPITALITY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='HAI_HOSPITALITY';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='HERSHA'
union all
select 'SEMANTIC.SEM_AI_PACING HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='HERSHA'
union all
select 'XREF HERSHA' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='HERSHA';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='HHG'
union all
select 'SEMANTIC.SEM_AI_PACING HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='HHG'
union all
select 'XREF HHG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='HHG';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='HICV'
union all
select 'SEMANTIC.SEM_AI_PACING HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='HICV'
union all
select 'XREF HICV' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='HICV';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='INVITED_CLUBS'
union all
select 'SEMANTIC.SEM_AI_PACING INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='INVITED_CLUBS'
union all
select 'XREF INVITED_CLUBS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='INVITED_CLUBS';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='JW_VENICE'
union all
select 'SEMANTIC.SEM_AI_PACING JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='JW_VENICE'
union all
select 'XREF JW_VENICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='JW_VENICE';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='KSL_SELECT_SERVICE'
union all
select 'SEMANTIC.SEM_AI_PACING KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='KSL_SELECT_SERVICE'
union all
select 'XREF KSL_SELECT_SERVICE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='KSL_SELECT_SERVICE';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='NEWBURY'
union all
select 'SEMANTIC.SEM_AI_PACING NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='NEWBURY'
union all
select 'XREF NEWBURY' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='NEWBURY';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='OUTRIGGER'
union all
select 'SEMANTIC.SEM_AI_PACING OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='OUTRIGGER'
union all
select 'XREF OUTRIGGER' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='OUTRIGGER';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='PEREGRINE_RESORTS'
union all
select 'SEMANTIC.SEM_AI_PACING PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='PEREGRINE_RESORTS'
union all
select 'XREF PEREGRINE_RESORTS' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='PEREGRINE_RESORTS';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='THE_PIG'
union all
select 'SEMANTIC.SEM_AI_PACING THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='THE_PIG'
union all
select 'XREF THE_PIG' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='THE_PIG';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='THIRD_SPACE'
union all
select 'SEMANTIC.SEM_AI_PACING THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='THIRD_SPACE'
union all
select 'XREF THIRD_SPACE' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='THIRD_SPACE';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='WESTIN_HILTON_HEAD'
union all
select 'SEMANTIC.SEM_AI_PACING WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='WESTIN_HILTON_HEAD'
union all
select 'XREF WESTIN_HILTON_HEAD' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='WESTIN_HILTON_HEAD';

select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_BUDGET where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_FORECAST where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_BALANCE_SHEET W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_BALANCE_SHEET where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_OPERATING_METRICS W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_OPERATING_METRICS where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_UNKNOWN W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_UNKNOWN where source_lane='W_SHERATON_MALDIVES'
union all
select 'SEMANTIC.SEM_AI_PACING W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'RUN_ID')) hm from DEV_G2M_AI.SEMANTIC.SEM_AI_PACING where source_lane='W_SHERATON_MALDIVES'
union all
select 'XREF W_SHERATON_MALDIVES' obj, count(*) n, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) h, hash_agg(object_delete(object_construct_keep_null(*),'LAST_SEEN_RUN_ID')) hm from DEV_G2M_AI.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION where source_lane='W_SHERATON_MALDIVES';
