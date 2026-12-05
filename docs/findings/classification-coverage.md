# Build 34 - classification coverage

The new lanes' classification rows are a relabel copy of the old lanes' (Q-03 A). Every column is unchanged except SOURCE_LANE, and the seeder inserted 0 for the new lanes on every run (M4, M6). Figures are from DEV_G2M_AI.XREF_SNAPSHOT, 2026-12-05 12:10 PT.

| Lane (was) | Keys | UNREVIEWED | Reviewed | Not in latest run |
|---|---|---|---|---|
| HERITAGE_GOLF (HHG) | 16,455 | 16,455 | 0 | 30 |
| JW_MARRIOTT_VENICE (JW_VENICE) | 2,408 | 2,408 | 0 | 0 |
| NEWBURY_BOSTON (NEWBURY) | 795 | 795 | 0 | 0 |
| PIG_HOTELS (THE_PIG) | 1,044 | 1,044 | 0 | 0 |
| Total | 20,702 | 20,702 | 0 | 30 |

The 30 HERITAGE_GOLF keys were also not in HHG's latest run: dead under both names. They are G7's dead pairs in the retirement script (stop 4 decision).

The SEED_SOURCE texts are the old lanes', unchanged. They still cite the builds and owner answers that set them; none names the lane.

## SEM_AI_UNKNOWN by reason (identical to the old lanes')

| Lane | Reason | Rows |
|---|---|---|
| HERITAGE_GOLF | DUPLICATE_DETAIL | 7,068 |
| JW_MARRIOTT_VENICE | DUPLICATE_DETAIL | 9,232 |
| JW_MARRIOTT_VENICE | SOURCE_ROLLUP | 9,336 |
| NEWBURY_BOSTON | - | 0 |
| PIG_HOTELS | - | 0 |

The RECORD_TYPE / H1 disagreements and the four review lists are identical to the old lanes', since every XFRM and SEM table is hash-equal (M5, M6). No new classification question arises from this build. Earlier open items (N-3, N-20 and others) still apply and now refer to the lanes by their new names (N-95).
