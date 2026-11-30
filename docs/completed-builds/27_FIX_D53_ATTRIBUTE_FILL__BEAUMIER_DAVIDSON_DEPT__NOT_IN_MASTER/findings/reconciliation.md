# Build 27 reconciliation
- **16 lanes**, each with its latest archived `reconcile_<LANE>.sql` (row count and every numeric sum, CLN -> STG -> XFRM -> SEM): **0 failures in each.**
  - ALTERRA, ATLANTIC_AVIATION and INVITED_CLUBS use build 16's script; HERSHA, HHG and JW_VENICE build 19's; THE_PIG build 21's; THIRD_SPACE and W_SHERATON_MALDIVES build 22's; HICV and BEAUMIER build 23's; DAVIDSON build 24's; KSL_SELECT_SERVICE and PEREGRINE_RESORTS build 25's; BECKONS and HAI_HOSPITALITY build 26's.
- `reconcile_PACING.sql`: 1,194 / 1,194 PASS (XFRM = SEM on every lane's pacing, the excluded lanes included).
- **No amount moved in this build.** P1 equals P0 on every staged, transformed and semantic object with attributes masked (313 / 313), so the totals are those of P0, today's loads under the build 26 code.
- Excluded: UNDER_CANVAS and NEWBURY were not reconciled. Their staging holds 11-30 data against older transformation tables, so a reconcile would fail by construction.
