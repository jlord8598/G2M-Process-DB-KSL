# Sources: build 29

**Build 29 is pipeline hardening: no lane, no source table, no lane logic.** No CLN source schema is read for the build. The freeze (window to be confirmed, Q-01) covers the parity runs only: every lane's sources, so the before and after semantic hashes describe one extract.

**Objects in scope:** CLN.UTIL.SPROC_RUN_PIPELINE (repo copy; Q-02), a new owner-run retirement procedure, a run lock, and the seven DEV_G2M_AI SPROC_SEM_AI_* procedures (COPY GRANTS, N-83). Test copies in DEV_G2M_AI.UTIL (M1 d).

**Measured (M1):** findings/M1.md, sections a-f.

## Freeze record
- Window: until 22:00 MT 2026-12-01 (Q-01).
- 122 source tables of the 20 lanes. Baseline 08:52 PT (`findings/build29_freeze_baseline.csv`).
- Two Ingestion rewrites before P1 (08:57-09:19 PT, 92 tables; 09:19-09:47 PT, 49 tables), each proven hash-equal to the 08:50 PT content and re-based (owner accepted).
