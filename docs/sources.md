# Sources - build 34 (lane rename from SOURCE_FOLDER)

**This build stages no new source and changes no logic.** It rebuilds four existing lanes under names derived from `SOURCE_FOLDER`. Inputs: `docs/findings/lane_rename_inventory.csv/.md`.

## Source schema

- **Source:** `CLN.BOX_INVESTMENT_DATA`.
- **Freeze:** 2026-12-05, until 22:00 MT (21:00 PT), as read from the brief; to be confirmed (Q-01). The reload before the freeze was 07:36-07:41 PT.
- **Baseline:** `last_altered` of the 30 in-scope tables, taken 09:59 PT, is in `docs/findings/build34_freeze_baseline.csv`.

## Lane declaration

The new names are derived, not typed: `upper(SOURCE_FOLDER)`, each non-alphanumeric run replaced by `_`, then trimmed. Every in-scope table of each lane carries the column, with one value.

| Current lane | SOURCE_FOLDER | New lane | In-scope tables | Rebuilt (D-44) |
|---|---|---|---|---|
| HHG | Heritage Golf | HERITAGE_GOLF | 12 | yes, pending Q-02 |
| JW_VENICE | JW Marriott Venice | JW_MARRIOTT_VENICE | 8 | yes, pending Q-02 |
| NEWBURY | Newbury Boston | NEWBURY_BOSTON | 7 | yes, pending Q-02 |
| THE_PIG | Pig Hotels | PIG_HOTELS | 3 | yes, pending Q-02 |

**Out of scope:** 4 tables created by today's reload under these prefixes, read by no lane (Q-05):

- `CLN_JW_VENICE_FIN_PL_OWNER`
- `CLN_JW_VENICE_FIN_UTILITIES_MONTHLY`
- `CLN_JW_VENICE_OPS_STATS_MONTHLY`
- `CLN_NEWBURY_BOSTON_OPS_LABOR_PRODUCTIVITY`

**Unchanged:**

- Lanes declared by the Owner, because their source has no SOURCE_FOLDER: BECKONS, HAI_HOSPITALITY and TORTUGA (CLN.DATA_SHARE); KSL_SELECT_SERVICE and PEREGRINE_RESORTS (CLN.CLEAN ProfitSword).
- The other 12 lanes already equal their folder name.

**Name check (D-32):** the four new names collide with no current or proposed lane name (inventory). The master holds no rows under any of them; it holds 20,702 rows under the four old names.

## Per-lane findings

The source shape, keys, H2 mappings, D-48 rules and D-50 conventions are unchanged. They are those of each lane's latest archived build, under `docs/completed-builds/`. Nothing about them is re-measured here, because the rename must reproduce them exactly. The equivalence proof (M1 §4) is the measurement.

## Corrections

None yet.
