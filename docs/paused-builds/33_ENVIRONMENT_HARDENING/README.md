# Build 33 - Environment hardening (PAUSED)

- **Paused 2026-12-04 at stop 1.** M1 discovery only.
- **Nothing was deployed.** No DDL and no CALL in DEV_G2M_AI or CLN. The DEV_G2M_AI.UTIL test copies are unchanged.
- **The stop 1 answers were not applied.** Q-01 to Q-17 in `open-questions.md` are unanswered. The Owner's ruling on Q-04 (`scripts/export_nontied.sql`) is that it belongs to a different project and stays out of this pipeline.
- **Superseded by the lane rename (build 34).** Build 34 renames HHG, JW_VENICE, NEWBURY and THE_PIG to HERITAGE_GOLF, JW_MARRIOTT_VENICE, NEWBURY_BOSTON and PIG_HOTELS. Every lane name, count and object figure in these records predates that rename.
- **On resume, build 33 starts a fresh M1 against the new lane names.** These records are history and input, not current findings.

Contents:

| File | What |
|---|---|
| `M1.md` | Build 33 M1 findings (items a-e) |
| `open-questions.md` | Q-01 to Q-17, unanswered |
| `build33_source_baseline.csv` | `last_altered` of the 77 lane source tables, 2026-12-04 |
| `sources.md` | Build 33's `docs/sources.md` |
