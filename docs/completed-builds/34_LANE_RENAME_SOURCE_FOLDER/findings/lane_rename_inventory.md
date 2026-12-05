# Lane rename inventory (read-only, 2026-12-04)

Data: `lane_rename_inventory.csv`, one row per lane. Nothing was created or written in any database.

## Method

- **Lanes:** the 21 SOURCE_LANE values in `DEV_G2M_AI` (classification table and the seven SEMANTIC tables). OUTRIGGER and WESTIN_HILTON_HEAD are in SEMANTIC only; they are pacing-only and have no classification rows.
- **Source tables:** each lane's in-scope CLN tables are the distinct `SOURCE_TABLE` values across its 130 `STG_<LANE>_*` staging tables, facts, pacing and dictionaries included. That gives 128 lane/table pairs. `CLN.CLEAN.CUR_PROFITSWORD_DEPARTMENTS` is shared by KSL_SELECT_SERVICE and PEREGRINE_RESORTS.
- **Folder column:** whether `SOURCE_FOLDER` exists was checked in `CLN.INFORMATION_SCHEMA.COLUMNS`. Where it does, the distinct values and row counts come from the table itself.
- **PROPOSED_LANE** = `upper(SOURCE_FOLDER)`, with every non-alphanumeric run replaced by `_` and leading and trailing `_` trimmed. It is given only where a lane has exactly one folder value.
- **MASTER_KEY_COUNT** is `count(*)` per lane in `CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY`. The 21 counts sum to 417,127, the whole master.

## Findings

- **4 lanes would change name:**

  | Current lane | Proposed lane | Master keys |
  |---|---|---|
  | HHG | HERITAGE_GOLF | 16,455 |
  | JW_VENICE | JW_MARRIOTT_VENICE | 2,408 |
  | NEWBURY | NEWBURY_BOSTON | 795 |
  | THE_PIG | PIG_HOTELS | 1,044 |

- **12 lanes keep their name:** ALTERRA, ATLANTIC_AVIATION, BEAUMIER, DAVIDSON, HERSHA, HICV, INVITED_CLUBS, OUTRIGGER, THIRD_SPACE, UNDER_CANVAS, WESTIN_HILTON_HEAD, W_SHERATON_MALDIVES. `W & Sheraton Maldives` derives to `W_SHERATON_MALDIVES`, so it is unchanged.
- **5 lanes have no SOURCE_FOLDER on any table,** so no name can be proposed:
  - BECKONS, HAI_HOSPITALITY and TORTUGA (CLN.DATA_SHARE);
  - KSL_SELECT_SERVICE and PEREGRINE_RESORTS (CLN.CLEAN PROFITSWORD).
- **1 table without the column in an otherwise folder-bearing lane:** `CLN_BEAUMIER_REF_PROPERTIES` (BEAUMIER).
- **No lane has more than one folder value. No proposed name collides** with another lane's current or proposed name.

## Note for any rename

A lane name is a key part of every master row (D-31/D-32). A rename would have to move the four changing lanes' 20,702 master keys (16,455 + 2,408 + 795 + 1,044), and the rows in their snapshots, without losing review state. Today no row is reviewed (0 of 417,127). This inventory changes nothing; how a rename would be carried out is not assessed here.
