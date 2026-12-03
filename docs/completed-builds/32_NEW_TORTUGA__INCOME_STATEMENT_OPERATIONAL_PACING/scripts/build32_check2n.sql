-- scripts/build32_check2n.sql (build 28 list + TORTUGA, build 32): check 2(n), every lane. SEM_AI_INCOME_STATEMENT_ACTUAL holds only actual scenarios:
-- (lane, SCENARIO) on the approved ACTUAL list in docs/sources.md, and no SCENARIO that reads as a plan. Read-only. Every count must be 0.
with ok as (select * from values ('ALTERRA','ACTUAL_AMOUNT'), ('ATLANTIC_AVIATION','ACTUAL_AMOUNT'), ('BEAUMIER','Prior Year'), ('BECKONS','CLN_BECKONS_INCOME_STATEMENT_ACTUALS'), ('DAVIDSON','ACTUAL_AMOUNT'), ('HAI_HOSPITALITY','AMOUNT_ACTUAL'), ('HERSHA','ACTUAL_AMOUNT'), ('HHG','ACT'), ('HHG','PY ACT'), ('HICV','ACTUAL_AMOUNT'), ('INVITED_CLUBS','Central Load'), ('INVITED_CLUBS','Input'), ('INVITED_CLUBS','Load'), ('INVITED_CLUBS','Operations Adj'), ('INVITED_CLUBS','Proforma Adj'), ('JW_VENICE','ACTUAL'), ('JW_VENICE','ACTUAL_AMOUNT'), ('JW_VENICE','LAST YEAR'), ('KSL_SELECT_SERVICE','Actuals'), ('NEWBURY','ACTUAL_AMOUNT'), ('PEREGRINE_RESORTS','Actuals'), ('THE_PIG','ACTUAL_AMOUNT'), ('THIRD_SPACE','ACTUAL_AMOUNT'), ('W_SHERATON_MALDIVES','ACTUAL_AMOUNT'), ('UNDER_CANVAS','Actuals'), ('TORTUGA','1+11'), ('TORTUGA','2+10'), ('TORTUGA','3+9'), ('TORTUGA','4+8'), ('TORTUGA','5+7'), ('TORTUGA','6+6'), ('TORTUGA','7+5'), ('TORTUGA','8+4'), ('TORTUGA','9+3'), ('TORTUGA','10+2'), ('TORTUGA','11+1') v(source_lane, scenario))
select a.source_lane, count(*) lines,
 count_if(ok.source_lane is null) not_on_list,
 count_if(regexp_like(lower(coalesce(a.scenario,'')), '.*(budget|forecast|fcst|plan|bgt).*')) reads_as_plan,
 listagg(distinct iff(ok.source_lane is null, coalesce(a.scenario,'<null>'), null), ' | ') bad_values
from DEV_G2M_AI.SEMANTIC.SEM_AI_INCOME_STATEMENT_ACTUAL a
left join ok on ok.source_lane = a.source_lane and ok.scenario = a.scenario
group by 1 order by 1;
