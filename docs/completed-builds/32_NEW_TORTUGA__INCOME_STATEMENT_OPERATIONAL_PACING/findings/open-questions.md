# Build 32 open questions (TORTUGA)

## Stop 1
| # | Question | Evidence | Proposed |
|---|---|---|---|
| Q-01 | **Freeze end time:** the brief reads "<time> MT". | brief | Owner to state it; recorded in sources.md. |
| Q-02 | **Lane and scope:** lane TORTUGA (unused everywhere checked), tables CLN_TORTUGA_INCOME_STATEMENT and CLN_TORTUGA_OPERATIONAL_PACING; the other three DATA_SHARE tables out of scope. | M1 a | Confirm; owner to confirm the master holds no TORTUGA. |
| Q-03 | **Key:** site = PROPERTY_ID; DEPARTMENT verbatim (two spellings across operators kept, e.g. F&B / FNB); ACCOUNT_KEY = ACCOUNT_NUM, else SOURCE_ITEM_ID = ACCOUNT_DESCRIPTION, else HIERARCHY_LEVEL_3; RECORD_TYPE STATISTIC on level 1 KPI. 10,891 keys. | M1 g | Approve. |
| Q-04 | **Version 11+1** is one property (13,442 rows) and its actuals stop at month 10 (no November actual). Partial version, or an extract still loading? | M1 c | Carry as is; ask Ingestion (N-item). |
| Q-05 | **Actual restatements (D-48):** each month's actuals repeat identically in every later version (81,626 of 90,369 cells; 0 differ). Rule: within CLN_TORTUGA_INCOME_STATEMENT, for ACTUAL, the latest AS_OF_MONTH wins per property + month; older versions' actual rows go to UNKNOWN as DUPLICATE_DETAIL. Income statement actual 90,369 rows, UNKNOWN 400,279. Forecast rows: every version kept (distinct named scenarios, D-17), 114,365. | M1 c | Approve the rule (added to D-48 at close-out). |
| Q-06 | **Sign convention PROFIT** (D-50), proved by structure (924 of 1,013 expense accounts net negative; revenue 225 of 277 positive); no source total to tie. | M1 c | Approve PROFIT. A tie to an owner EBITDA figure would prove it (see Q-11). |
| Q-07 | **H1/H2 mapping** as in M1 c, notably NON-OPERATING EXPENSE (insurance, rent, taxes) and MANAGEMENT FEES above EBITDA as Operating Expenses; BELOW EBITDA as Below the Line with D&A, Income Taxes and Other Income / (Expense); KPI H2 = level 2 verbatim, METRIC_UNIT null, STOCK for room-count / FTE / headcount KPIs, FLOW for the rest. | M1 c | Approve. |
| Q-08 | **Pacing:** all to SEM_AI_PACING (k = 81, units / additivity / vantage as M1 d); nothing to operating metrics, because every snapshot restates past months. Stock / flow kept in sources.md (no column). | M1 d | Approve. |
| Q-09 | **SEM_AI_PACING size:** TORTUGA adds 43,153,641 rows (532,761 x 81), against 10,584,380 today. Alternatively declare fewer columns (e.g. without GRS revenue): an all-null cell of an undeclared column is not emitted, a value always is, so nothing is lost. | M1 d | Declare all 81 (simplest, lossless); say if you prefer a smaller declared list. |
| Q-10 | **Personal data:** pacing VP holds people's first names (Paul, Dwight, Miguel). Carry it in ATTRIBUTES verbatim (as every other column), or leave it out of SEM_AI_PACING (staging and XFRM keep it)? | M1 f | Owner decision. |
| Q-11 | **iLevel tie-out:** reading CLN.XREF.XREF_INCOME_STATEMENT_DATA_ITEM_MAPPING goes beyond D-03 (master only, for key-match and conflicts). Authorise a read-only look for this build, or supply the data items and EBITDA definition? | M1 h | Owner decision; not read. |
| Q-12 | **Overlap:** pacing room revenue is close to, not equal to, income statement rooms revenue (different measures). No rule; both kept. | M1 e | Approve. |

## Answers (owner, stop 1)
- **Q-01:** freeze until 22:00 MT 2026-12-03.
- **Q-02:** confirmed: lane TORTUGA, the two tables; the master holds no TORTUGA.
- **Q-03:** approved. DEPARTMENT verbatim, F&B / FNB included; the two spellings noted in sources.md.
- **Q-04:** carry 11+1 as it is; N-item for Ingestion (partial version, or still loading?).
- **Q-05:** approved: for ACTUAL, the latest AS_OF_MONTH wins per property + month; older versions' actuals to UNKNOWN as DUPLICATE_DETAIL; every forecast version kept. Added to D-48 at close-out.
- **Q-06:** PROFIT, proved by structure; the iLevel tie (Q-11) is the confirmation.
- **Q-07:** approved, one change: H2 as proposed (management fees and non-operating expense Operating Expenses, inside EBITDA), H3 = the source level verbatim ('MANAGEMENT FEES', 'NON-OPERATING EXPENSE') so GOP and EBITDA can both be derived. N-item: management fees are Below the Line for DAVIDSON (build 24), inside EBITDA here; to be harmonised.
- **Q-08:** approved: all pacing to SEM_AI_PACING.
- **Q-09:** report at M3: (1) non-null cells emitted for TORTUGA; (2) SEM_AI_PACING rebuild time in DEV_G2M_AI with and without TORTUGA. All 81 if the added runtime is under about 2 minutes per run; otherwise propose a core list.
- **Q-10:** VP (staff names) in staging only: not in transformation, not in SEM_AI_PACING ATTRIBUTES (as build 18's labor data).
- **Q-11:** authorised: a one-off read-only look at CLN.XREF.XREF_INCOME_STATEMENT_DATA_ITEM_MAPPING for TORTUGA, discovery and tie-out only; recorded as a D-03 exception in sources.md. If iLevel values are available, tie EBITDA by property-month for the latest actual.
- **Q-12:** approved: no rule; both kept.

## Stop 3
| # | Question | Evidence | Proposed |
|---|---|---|---|
| Q-13 | **SEM_AI_PACING runtime (Q-09).** TORTUGA adds ~151 s per rebuild with all 81 metrics (over the 2-minute line). A core list cannot get under ~114 s, because D-51 emits every non-null value (38.0M of 43.2M cells). The cost is ATTRIBUTES (13 s without it). Options: **A** all 81 as D-51 states, accept ~151 s; **B** ATTRIBUTES for TORTUGA carry only the descriptive columns not already in the semantic columns, a D-51 exception for this lane (time to be measured); **C** ATTRIBUTES null for TORTUGA, a SOURCE_LINE_KEY join to XFRM_TORTUGA_PACING giving every column (13 s), also a D-51 exception. | M3 Q-09 table | **C**, recorded as a D-51 exception: every value is still emitted and every attribute is one join away by line key; the runtime cost goes away. A only if you prefer no exception. |

## Answers (owner, stop 3)
- **Q-13:** time option B first (ATTRIBUTES = only the descriptive columns not already in SEM_AI_PACING's own columns); B if it adds under about 30 s per rebuild, otherwise C. Either way, record the D-51 exception in sources.md, noting that semantic consumers are granted on SEMANTIC only and cannot join XFRM_TORTUGA_PACING. VP stays out (Q-10). **Measured: B adds 67-81 s (two runs) -> C** (M6; +15 s as built).
- **iLevel (N-92):** the tie-out is left for now; the owner requests the grant separately.

## Stop 4
| # | Question | Evidence | Proposed |
|---|---|---|---|
| Q-14 | **KPI aggregation types, two corrections to the M1 proposal.** (1) GUESTS PER ROOM (15 keys, METRIC_UNIT 'ratio') was seeded FLOW; a ratio should be STOCK so no one sums it across months (as THIRD_SPACE, build 31). (2) AVAILABLE ROOMS (19 keys) was proposed STOCK at M1 but is monthly room nights (about 12,100 a month against ROOMS about 405), so it was seeded FLOW, like SOLD ROOMS. The merge is insert-only; changing (1) in the snapshot is a write to the classification table beyond the seeder's MERGE, so it waits for you. | M4 | (1) Change GUESTS PER ROOM to STOCK: correct the seeder branch and update the 15 snapshot rows (AGGREGATION_TYPE only) before the merge, so the master gets STOCK; or leave FLOW and correct it in the master. (2) Keep FLOW. |
| Q-15 | **Sign-anomaly candidates** (classification-coverage.md): cost and tax lines under source REVENUE (IC cost of F&B sales -22.3M, VAT on rooms -14.6M ...) and income lines in BELOW EBITDA (insurance proceeds +84.4M, otros ingresos +72.8M). As booked; for the master review. | classification-coverage.md | No build change; listed for the classification work. |

## Answers (owner, stop 4)
Approved.
- **Q-14:** (1) the seeder rule corrected (GUESTS PER ROOM seeds STOCK, ratio) and the 15 TORTUGA keys re-seeded in the DEV_G2M_AI snapshot before promotion (AGGREGATION_TYPE only, SEED_SOURCE noting it; TORTUGA is not in the master, so the merge carries the corrected values). (2) AVAILABLE ROOMS FLOW accepted. Done: M6 addendum.
- **Q-15:** listed for master review; nothing changes in the build.
- New N-item: N-93 (TORTUGA descriptive attributes not in SEMANTIC).
