# Build 34 promotion (owner, 2026-12-05)

Build 34 renames four lanes to their SOURCE_FOLDER names, with no logic change (D-32 as amended; D-44 rename exception, Q-02):

| Old lane | New lane | Master keys |
|---|---|---|
| HHG | HERITAGE_GOLF | 16,455 |
| JW_VENICE | JW_MARRIOTT_VENICE | 2,408 |
| NEWBURY | NEWBURY_BOSTON | 795 |
| THE_PIG | PIG_HOTELS | 1,044 |
| **Total** | | **20,702** |

The build had three parts:
- **Code:** 48 procedures were re-created under the new names, the 4 seeder branches and 27 semantic lane blocks were renamed, and the old 48 procedures and 52 tables were dropped.
- **Classification rows:** a relabel copy (Q-03 A).
- **Old keys:** retired by `findings/deploy/RETIRE_RENAMED_LANES_B34.sql` under a D-54 exception (Q-04 B), using the split guard G5/G7 (Q-10 A).

Every table was proven hash-equal to the old lane's on the same extract (M3-M6). The runbook is `findings/deploy/RUNBOOK_BUILD34.sql`; the reconcile scripts are in `scripts/` and their outputs in `findings/reconcile/`.

## Results reported by the owner (DEV1)

| Step | What was run | Result |
|---|---|---|
| 0 | Backup | CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B34 taken, and kept. BK_B32 dropped. |
| 2 | D-47 merge of the 4 new lanes | 20,702 inserts, 0 updates, as expected. |
| 3 | SPROC_PROMOTE | 223 procedures, 19 swaps, 2 lanes with no classification. |
| 4 | Drop the old objects in DEV1 | 48 procedures and 52 tables dropped; residue 0. |
| 5 | First run, `SPROC_RUN_PIPELINE('DEV1')` | 21 lanes, 64 MAINs. 782 new keys from the morning reload (INVITED_CLUBS 731, KSL_SELECT_SERVICE 28, PEREGRINE_RESORTS 18, W_SHERATON_MALDIVES 5); 0 for the renamed lanes. DEV1 snapshot classification equals the master for the 4 new lanes (0 mismatches). |
| 6 | Dead-pair preview | 30, equal to DEV_G2M_AI. |
| 7 | RETIRE_RENAMED_LANES_B34 | 20,702 retired: history, master, DEV1 snapshot and DEV_G2M_AI snapshot 20,702 each. Master 417,909 (417,127 + 782 new keys); 0 old-lane keys left. |
| 8 | Single-lane reruns (HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON, PIG_HOTELS) | 0 new keys each. |
| 9 | Reconciles on DEV1 | reconcile_HERITAGE_GOLF, reconcile_JW_MARRIOTT_VENICE, reconcile_NEWBURY_BOSTON, reconcile_PIG_HOTELS: TOTAL FAILURES 0 each. reconcile_PACING (v_db DEV1): 0. build34_check2n: 0 on every line, including no old lane name in SEMANTIC. SEM_AI_INCOME_STATEMENT_ACTUAL by lane, new names only: HERITAGE_GOLF 191,956, JW_MARRIOTT_VENICE 1,160, NEWBURY_BOSTON 13,092, PIG_HOTELS 12,144 (equal to DEV_G2M_AI). |
| 10 | SEM grants | OWNERSHIP + the 4 SELECT roles, intact. BK_B34 kept as the latest master backup. |

## Close-out

- **CLAUDE.md:**
  - D-32 now says a lane's name is derived from its SOURCE_FOLDER; a lane without a folder is named by the owner (BECKONS, HAI_HOSPITALITY, TORTUGA, KSL_SELECT_SERVICE, PEREGRINE_RESORTS).
  - D-44 gains the rename note (mechanical rebuild, relabel copy, owner retirement script).
  - D-48, D-50, D-51 and D-52 use the new lane names. That is 12 replacements of lane labels and STG object names; CLN table names are unchanged.
- **Open items:**
  - N-95: rename map; reports, filters and mappings outside the pipeline need the new names.
  - N-96: a RENAMED scope for SPROC_RETIRE_KEYS, for build 33.
  - N-97: four CLN tables from the 2026-12-05 reload that no lane reads.
- **`Claude outputs/`** (gitignored; originals backed up in `%TEMP%\b34_claude_outputs_bk`): 6 SQL files that filter on or read the old names now use the new lane names and object names, with CLN names unchanged:
  - reconcile_HHG_DEV1.sql and reconcile_HHG_DEV1-1.sql;
  - reconcile_NEWBURY_DEV1.sql and reconcile_NEWBURY_DEV1-1.sql;
  - rpt_ilevel_compare.sql;
  - rpt_timeframe_poc.sql.

  The file names are unchanged. Dated reports and `archive/` are history and were left as written. The two NEWBURY files also read STG_*_OPERATING_STATS_BGT/PYACT/FCST, which build 30 retired; that predates this build and was not changed.
- **DEV_G2M_AI:** the working table UTIL.BUILD34_HASHES and the retirement test copies (UTIL.B34_TEST_*) are dropped.
- **Archive:** done by the agent at the owner's instruction (2026-12-05), not by the owner as CLAUDE.md section 2 describes.
