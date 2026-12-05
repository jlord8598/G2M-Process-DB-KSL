# Build 34 - reconciliation

The four lanes were renamed with no logic change, so the reconciles are the lanes' latest archived scripts with the rename rules applied. CLN-side expressions are unchanged. Output is in `findings/reconcile/`. Run 2026-12-05, 11:57-12:00 PT, freeze in force (0 of 34 CLN tables changed).

| Lane (was) | Script (from build) | Rows | PASS | FAIL | TOTAL FAILURES |
|---|---|---|---|---|---|
| HERITAGE_GOLF (HHG) | reconcile_HERITAGE_GOLF.sql (19) | 20 | 20 | 0 | 0 |
| JW_MARRIOTT_VENICE (JW_VENICE) | reconcile_JW_MARRIOTT_VENICE.sql (19) | 24 | 24 | 0 | 0 |
| NEWBURY_BOSTON (NEWBURY) | reconcile_NEWBURY_BOSTON.sql (30) | 44 | 44 | 0 | 0 |
| PIG_HOTELS (THE_PIG) | reconcile_PIG_HOTELS.sql (21) | 71 | 71 | 0 | 0 |
| All 12 pacing lanes | reconcile_PACING.sql (32) | 9,999 | 9,999 | 0 | 0 |

PACING rows per lane:

| Lane | Rows |
|---|---|
| ALTERRA | 461 |
| BEAUMIER | 25 |
| HICV | 1 |
| JW_MARRIOTT_VENICE | 1 |
| KSL_SELECT_SERVICE | 313 |
| NEWBURY_BOSTON | 341 |
| OUTRIGGER | 113 |
| PEREGRINE_RESORTS | 53 |
| PIG_HOTELS | 241 |
| TORTUGA | 8,263 |
| UNDER_CANVAS | 185 |
| WESTIN_HILTON_HEAD | 1 |
| TOTAL | 1 |

The lanes with one row have a coverage row only, by the script's design (the same as build 32's output). NEWBURY_BOSTON's 341 rows against 333 in build 32 come from snapshots added by later reloads.

Beyond the reconciles, every SEM table for the four lanes is hash-identical to the old lane's output on the same extract (M6: 20 of 20), so every amount equals the old lane's row for row.
