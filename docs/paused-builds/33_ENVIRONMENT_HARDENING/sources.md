# Sources - build 33 (environment hardening)

**This build declares no lanes and stages nothing.** It changes only the CLN.UTIL utilities, built and tested in `DEV_G2M_AI.UTIL`. No lane logic changes; the 21 existing lanes must stay hash-identical in semantic (brief).

Records of previous builds are in `docs/completed-builds/`. They are history, not evidence about this build.

---

## Source schema

Build 33 reads, without staging anything new, the sources the 21 existing lanes read: three schemas, 77 tables, *measured* 2026-12-04 from `CLN.INFORMATION_SCHEMA.TABLES`, joined to every `SOURCE_TABLE` in the seven SEM tables.

| Schema | Tables | `last_altered` (PT) |
|---|---|---|
| `CLN.BOX_INVESTMENT_DATA` | 58 | 2026-12-04 10:01-10:41 (reloaded after build 32's last run) |
| `CLN.CLEAN` | 14 | 2026-12-04 01:16 (reloaded after build 32's last run) |
| `CLN.DATA_SHARE` | 5 | 2026-12-03 10:11 (unchanged since build 32) |

Every table's row count and `last_altered` is in `docs/findings/build33_source_baseline.csv`. Before each parity run, compare against it (D-43).

**Load freeze window: not stated.** The brief reads "Freeze: `<window>`, for the parity runs only", which is a placeholder (Q-01).

## Lane declaration

| Lane | Source tables | Notes |
|---|---|---|
| none new | | All 21 existing lanes are read-only for this build. None is rebuilt (D-44). Whether they are re-run at all for the parity baseline is Q-02. |

**Granted tables.** The role sees CLN schemas BOX_INVESTMENT_DATA, CLEAN, DATA_SHARE, TRUSTYOU and XREF (USAGE). None is in scope for staging in this build. The master (`CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY`, 417,127 rows, 0 reviewed) is read only as D-03 allows, to report conflicts with reviewed rows.

## Utilities in scope (instead of lanes)

| Object | Source of truth for M1 | Test copy |
|---|---|---|
| `CLN.UTIL.SPROC_PROMOTE` | `Claude outputs/SPROC_PROMOTE.sql` (deployed text not readable by this role, Q-05) | none yet |
| `CLN.UTIL.SPROC_RUN_PIPELINE` | `docs/completed-builds/29_*/findings/deploy/CLN_UTIL_SPROC_RUN_PIPELINE.sql` | `DEV_G2M_AI.UTIL.SPROC_RUN_PIPELINE` = `sql/util/SPROC_RUN_PIPELINE.sql` (MD5 equal) |
| `CLN.UTIL.SPROC_RETIRE_KEYS` | `docs/completed-builds/30_*/findings/deploy/CLN_UTIL_SPROC_RETIRE_KEYS.sql` | `DEV_G2M_AI.UTIL.SPROC_RETIRE_KEYS` = `sql/util/SPROC_RETIRE_KEYS.sql` (MD5 equal) |
| D-47 merge | `Claude outputs/MASTER_MERGE_D47.sql` (script) | none |
| `CLN.UTIL.PIPELINE_RUN_LOCK` | build 29 | `DEV_G2M_AI.UTIL.PIPELINE_RUN_LOCK` (1 row) |

## Corrections

None yet.
