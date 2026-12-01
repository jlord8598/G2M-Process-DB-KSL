# Build 29 open questions

| Q | Question | Proposal |
|---|---|---|
| Q-01 | **Freeze window:** the request says "<window>". What is it? It is needed only for the parity runs (M5-M6). | Owner to state; recorded in sources.md. |
| Q-02 | **CLN.UTIL is invisible to this role.** Is `Claude outputs/SPROC_RUN_PIPELINE.sql` / `SPROC_PROMOTE.sql` exactly what is deployed? | Owner confirms (or pastes `get_ddl`). Otherwise grant this role USAGE on CLN.UTIL plus read of the procedure definitions. |
| Q-03 | **DEV1 SEM grants (before-state for item 7)** are not visible. | Owner supplies `show grants on table DEV1.SEMANTIC.SEM_AI_*` x 7 and `show future grants in schema DEV1.SEMANTIC`. |
| Q-04 | **Item 6, LAST_SEEN refresh:** do it now? It changes D-47's "SPROC_RUN_PIPELINE stays insert-only" to "inserts new keys and refreshes LAST_SEEN_RUN_ID on keys seen in this execution; nothing else". | **Yes.** Without it the retirement guard has no master-side signal; cost is small (c). |
| Q-05 | **Duplicate check:** exact five-part keys only? 73 case-only pairs exist (DAVIDSON 70, BEAUMIER 1, W_SHERATON_MALDIVES 2) and are distinct keys under D-05. | Exact only; folded pairs logged as information. |
| Q-06 | **Retirement:** which keys, and the D-14 / D-44 exception. Proposed selector: `SPROC_RETIRE_KEYS(P_ENV, P_LANE, P_EXPECTED_COUNT, P_ALLOW_NO_SUCCESSOR default false, P_DEPARTMENT default null)`; candidates = the lane's master keys whose `<env>` snapshot row is not seen in the lane's latest XREF run (optionally one department). Guards: count = expected; 0 reviewed; 0 seen in the current extract; every key has a successor (same site + account key + record type under another department) unless the flag is set. One transaction: history row each, delete from master, `<env>` snapshot and DEV_G2M_AI snapshot. CLAUDE.md gets a D-14 / D-44 exception, "an owner-run retirement under D-54", and a new D-54. | Approve the signature, the successor rule and the CLAUDE.md wording. For UNDER_CANVAS: P_ENV DEV1, expected 1,146, department "All Departments (Excl. SC, A&G, Eng)". |
| Q-07 | **Repo location** for the new CLN.UTIL code (parity walks sql/ by layer folder). | `sql/util/` with parity_check.py extended for a UTIL folder mapped to DEV_G2M_AI.UTIL (the test deployment), so parity covers it. Or keep it in `Claude outputs/` like today (not parity-checked). |
| Q-08 | **Owner role:** confirm G2M_SYSADMIN deploys and runs CLN.UTIL procedures and the retirement; name the replacement if SYSADMIN is revoked. | Owner call; the deploy script grants nothing beyond what exists. |
| Q-09 | **Lock:** where and what timeout? | CLN.UTIL.PIPELINE_RUN_LOCK (one row: holder, query id, started_at, env, lane). Stale after 4 h (a full run is about 15 min; DEV1 866 s). Acquire by a single UPDATE, which Snowflake serialises on the table; release in every exit path the procedure controls; a crashed run is cleared by the stale rule. A refusal reports the holder, start time and env. |
| Q-10 | **Single-lane run:** STG / XREF / XFRM for that lane, the master insert for that lane, then SPROC_SEM_AI_MAIN (which unions every lane, as today). Agreed? | Yes. |

## Answers (owner, stop 1)
- **Q-01:** freeze until 22:00 MT 2026-12-01.
- **Q-02:** deployed DDL supplied (deployed_run_pipeline.sql). **Diff: no logic difference** once GET_DDL's quoting is undone. The only differences are `\\n` for `\n` in four log strings and the unqualified, quoted header. Also: add an exception handler that releases the lock on failure, and parse each XREF MAIN's run ID from its full return value, failing the run if one is missing.
- **Q-03:** before-state in dev1_sem_grants.txt: OWNERSHIP G2M_SYSADMIN + SELECT to G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY, KSL_USER, SVC_SIGMA. After the change a rebuilt table must carry the same; fault-test it. Document in CLAUDE.md and the runbook that, with COPY GRANTS, a role added to the future grants later must also be granted on the existing SEM tables directly.
- **Q-04:** yes. Amend D-47: the pipeline inserts new keys and refreshes LAST_SEEN_RUN_ID only; classification and attribute changes go through the D-47 merge.
- **Q-05:** exact duplicates only. Log the 73 case-only pairs as a new N-item, and call out the W Sheraton pair classified two ways for master review.
- **Q-06:**
  - signature: lane, expected count, explicit opt-in for keys with no successor (default refuse);
  - candidates: the lane's keys not seen in its latest run;
  - guards as build 28;
  - one transaction: history row per key, then delete from the master and from the DEV1 and DEV_G2M_AI snapshots;
  - CLAUDE.md exception: master and snapshot rows may be deleted only through SPROC_RETIRE_KEYS, owner-run, with a history row per key.
- **Q-07:** sql/util/; parity extended to include it.
- **Q-08:** build and test with G2M_SYSADMIN as today; the replacement-role list stays in M1.md.
- **Q-09:** one lock row, 4 h stale timeout; the refusal names the holder and start time.
- **Q-10:** a single-lane run ends with the full semantic rebuild.

## Raised at M2
| Q | Question | Proposal |
|---|---|---|
| Q-11 | **Grants fault test.** Proving the four DEV1 roles survive a rebuild means granting SELECT on DEV_G2M_AI SEM tables to G2M_MCP_REPORTING_AGENT, KSL_ADMIN_READONLY, KSL_USER and SVC_SIGMA. This role owns the tables, so it can. The grants are inert (none of the four has USAGE on DEV_G2M_AI), but they are grants to outside roles. | Approve at stop 3. Grant the four on one DEV_G2M_AI SEM table, rebuild, compare, then revoke. Until then the test uses a role already above this one (G2M_SYSADMIN). |

## Answers (owner, stop 3)
- **LAST_SEEN:** the refresh covers every existing master key seen; fault-tested (FT4).
- **Q-11 declined:** tested with G2M_SYSADMIN (FT7); the 4 DEV1 roles are checked by the owner after promotion (runbook step 7).
- **Refusals:** fixed tags RUN_PIPELINE_LOCKED: / RUN_PIPELINE_DUPLICATE_KEYS: / RETIRE_KEYS_GUARD: / RETIRE_KEYS_ROLLBACK:, with RUN_PIPELINE_STEP / RETIRE_KEYS_STEP set to the same text (first 250 characters: session variables hold 256 bytes).
- **Stop 4:** the tested-vs-deploy diff is included.
- **Freeze:** re-base accepted; evidence kept.

## Raised at stop 4
| Q | Question | Proposal |
|---|---|---|
| Q-12 | "0 new keys expected" at promotion: DEV_G2M_AI's extract has 56 keys new since the 08:44 reload that the master does not hold. DEV1 may see them too. | Run runbook step 5 first; expect its total (0 or 56), never the 1,146 or ALLHZZ. |
| Q-13 | The old `CLN.UTIL.SPROC_RUN_PIPELINE(VARCHAR)` is a separate signature and would stay callable. | Drop it (runbook step 2), so nothing can reach the unhardened version. |

## Stop 4 answers (Owner)

- Stop 4 approved.
- Q-12: accepted. The first DEV1 run must insert exactly the step-6 figure (0 or 56). Runbook step 7 now has a STOP if new keys exceed it, or if any lane step 6 did not list appears.
- Q-13: drop the old SPROC_RUN_PIPELINE(VARCHAR); with both deployed, a one-argument call resolves to the old version. Runbook step 3 (new): show grants on the old signature, re-apply its USAGE grants to (VARCHAR, VARCHAR), and check no task calls it. Step 4 drops it.
- Backup name: CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_BK_B29 (runbook step 0).
- No commit until the Owner sends the DEV1 runbook results.
