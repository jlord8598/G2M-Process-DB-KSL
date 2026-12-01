# Build 29 promotion (owner, 2026-12-01)

Build 29 hardens the pipeline. No lane logic changed.
- **N-84:** SPROC_RUN_PIPELINE inserts only keys its own XREF MAINs saw (their returned RUN_ID).
- **D-54:** keys are retired only through CLN.UTIL.SPROC_RETIRE_KEYS, which guards the run and removes each key from the master and both snapshots, so it is not re-added.
- **Lane parameter:** SPROC_RUN_PIPELINE(ENV, LANE default null).
- **Run lock:** CLN.UTIL.PIPELINE_RUN_LOCK.
  - 4-hour stale timeout;
  - a refused run names the holder and start time;
  - the lock is released on failure.
- **Duplicate check:** any exact duplicate five-part key fails the run; the 73 case-only key groups are logged (N-85).
- **LAST_SEEN_RUN_ID:** refreshed on every key seen (D-47 amended).
- **N-83:** the seven SEM_AI_* tables rebuild with COPY GRANTS.

Runbook: `findings/deploy/RUNBOOK_BUILD29.sql`, with the DEV1 lessons L1-L4 at its head. Deploy files: `findings/deploy/`. Fault tests FT1-FT7: `findings/fault-tests/`. Freeze evidence: `findings/build29_freeze_*.csv`.

## Results reported by the owner (DEV1)
- **Step 0, master backup:** CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B29: 406,779 = 406,779.
- **Step 1, lock table:** created, 1 row.
- **Steps 2-4, deploy order (deviation, lesson L1):**
  - CREATE of SPROC_RUN_PIPELINE(VARCHAR, VARCHAR DEFAULT NULL) failed with "Cannot overload ... ambiguous" while the old SPROC_RUN_PIPELINE(VARCHAR) existed. A defaulted second argument makes a one-argument call match both signatures, so the runbook's order (create, then drop) could not work.
  - Fixed by dropping the old signature first, then deploying both procedures.
- **Grants (lesson L2):**
  - CLN.UTIL future grants applied USAGE (G2M_CLN_READER, G2M_DATAADMIN, SVC_KSL_API) and MONITOR (G2M_DATAADMIN) to both new procedures automatically.
  - MONITOR for G2M_MCP_AGENT_FILE_INGESTION was granted by hand on the old procedure (11-20); it was re-granted by hand on the new SPROC_RUN_PIPELINE.
  - SPROC_RETIRE_KEYS: the three inherited USAGE grants were revoked. It is Owner-only: OWNERSHIP plus G2M_DATAADMIN MONITOR.
- **Step 3c, task check: not done.** Existing one-argument calls SPROC_RUN_PIPELINE('<env>') resolve to the new signature through the lane default.
- **Step 5, SPROC_PROMOTE:**
  - dry run, then the real run: 214 procedures, 18 classification-source swaps, 2 lanes with no classification;
  - 214 verified in target;
  - SEM grants before the rebuild: SEM_AI_INCOME_STATEMENT_ACTUAL had OWNERSHIP plus SELECT for G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY, KSL_USER, SVC_SIGMA.
- **Step 6, expected new keys:** 0. DEV1's last snapshot predated the 08:44 PT reload (lesson L3).
- **Step 7, first hardened run, SPROC_RUN_PIPELINE('DEV1'):**
  - 20 lanes, 61 MAINs, 939 s;
  - 56 new keys, all from the 08:44 PT reload, as Q-12 allows: PEREGRINE_RESORTS 34, INVITED_CLUBS 6, KSL_SELECT_SERVICE 16. The inserted-by-this-run query matched per lane;
  - 405,152 LAST_SEEN refreshed;
  - duplicate check: 0 exact, 73 case-only;
  - lock held by JLORD / G2M_SYSADMIN from 11:22:06 to 11:37:45; LAST_RESULT = the COMPLETE line.
  - These figures equal the DEV_G2M_AI P1 run (56 new, 405,152 refreshed).
- **Step 8, grants after the rebuild:**
  - all 7 SEM tables have OWNERSHIP plus the 4 SELECT roles;
  - copied grants carry the rebuild timestamp, so DEV1 cannot tell COPY GRANTS from future grants. FT7 in DEV_G2M_AI is the proof.
- **Step 9:**
  - reconcile_UNDER_CANVAS against DEV1: 75 / 75, 0 failures, identical to build 28;
  - check 2(n): 0 in all 18 lanes.
- **Step 10, retirement:**
  - pre-check 1,146 candidates, 0 reviewed, 1,146 in the pooled department;
  - `SPROC_RETIRE_KEYS('DEV1','UNDER_CANVAS',1146)` returned: "candidates 1146 (expected 1146), reviewed 0, seen in latest run RUN_20261201_112954_766: 0, without successor 0, master keys absent from the DEV1 snapshot (not retired) 0 | RETIRED 1146: history 1146, master 1146, DEV1 snapshot 1146, DEV_G2M_AI snapshot 1146".
- **Step 11, SPROC_RUN_PIPELINE('DEV1','UNDER_CANVAS'):**
  - 1 lane, 4 MAINs, 199 s;
  - 0 new keys, 3,350 LAST_SEEN refreshed, duplicate check 0 / 0;
  - UNDER_CANVAS snapshot keys 3,350;
  - semantic row counts identical to the full run.

## Build figures (DEV_G2M_AI)
- **P0 (pre-build code):** 140 semantic object hashes recorded (`scripts/build29_sem_hashes.sql`).
- **P1 (hardened):**
  - 56 new keys (INVITED_CLUBS 6, KSL_SELECT_SERVICE 16, PEREGRINE_RESORTS 34);
  - NEWBURY's 6,118 ALLHZZ keys were correctly not inserted;
  - 405,152 LAST_SEEN refreshed;
  - hashes equal P0 on 140 / 140.
- **P2:** 0 new keys; 405,208 LAST_SEEN refreshed; 140 / 140; grants preserved.
- **Parity:** 216 / 216 (sql/util added).
- **Fault tests:** FT1-FT7 pass. Every SPROC_RETIRE_KEYS guard refuses and changes nothing; the mismatch rollback works (`findings/fault-tests/RETIRE_KEYS_on_copies.md`).
- **Freeze:** two reloads during the build (08:57 and 09:19 PT). Both were proven hash-equal to the 08:50 PT content and re-based; the owner accepted.

## Open items
- **N-77, N-78, N-83, N-84:** closed.
- **N-85:** opened, stays open. 73 case-only key pairs; the W Sheraton 1GSOD pair is flagged for master review.

## Incident: truncation and recovery (agent, 2026-12-01)
- **What happened:** during close-out, before anything was committed, the agent ran a one-line line-ending fix (`open(p,'wb').write(open(p,'rb').read()...)`) over this folder, CLAUDE.md and docs/open-items.md. Opening for write truncates before the read, so all 34 files were emptied.
- **Recovery, from the same session:**
  - docs/open-items.md, the memos and the fault-test memos: from the Python session's variables, or by replaying their original generating code into a temp folder. The replay reproduced M4, M5, M6 and reconciliation.md byte for byte.
  - CLAUDE.md: git HEAD (verified equal to the pre-build-29 copy) plus the transcript's build 29 edits.
  - Deploy procedures: regenerated from sql/util (untouched); the deploy-vs-tested diff came out identical.
  - Freeze CSVs: from the saved build state (122 / 92 / 49 rows).
  - run_build.sql (61 calls) and build29_sem_hashes.sql (140 objects): regenerated.
  - Runbook and promotion.md: from their last written text.
- **Owner-restored:** findings/deployed_run_pipeline.sql (the Owner's capture, 8,147 bytes; the reconstruction's body was identical) and findings/dev1_sem_grants.txt (tab-separated original).
- **Rule added:** CLAUDE.md section 10: no bulk rewrite before the files are committed or copied; read the whole file before opening it for writing.

