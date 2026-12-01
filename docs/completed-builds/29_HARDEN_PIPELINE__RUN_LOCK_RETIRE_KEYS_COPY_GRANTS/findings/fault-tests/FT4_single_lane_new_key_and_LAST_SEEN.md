# Fault test 4: a single-lane run inserts a seeded new key, and LAST_SEEN advances only on keys seen (owner point 1)

**Seeds** (in the test master, before one `SPROC_RUN_PIPELINE('DEV_G2M_AI', 'THIRD_SPACE')`):
1. **Removed:** Mayfair / KPIs / "Beginning Membership Count" / STATISTIC deleted from the master.
2. **Existing, aged:** Battersea / KPIs / "Beginning Membership Count" / STATISTIC, LAST_SEEN set to RUN_20261101_000000_000.
3. **Absent from the run, same lane:** a THIRD_SPACE master row the extract does not produce (B29_FT4_ABSENT_KEY), LAST_SEEN RUN_20261101_000000_000.
4. **Absent from the run, other lane:** ALTERRA Sugarbush / Revenue / "Revenue - Rentals & Repairs - Ski Butlers", LAST_SEEN RUN_20261201_102240_612.

**Result: PASS.** The run returned "RUN_PIPELINE DEV_G2M_AI lane THIRD_SPACE COMPLETE: 1 lanes, 4 MAINs, 1 new keys to master, 812 LAST_SEEN refreshed, 139s". The THIRD_SPACE XREF MAIN returned RUN_20261201_104023_946.

| Seed | After |
|---|---|
| 1 removed | re-inserted (1 new key): LAST_SEEN RUN_20261201_104023_946, PROMOTED_AT 2026-12-01 10:40:29.899 -0800 |
| 2 existing, aged | **LAST_SEEN advanced** RUN_20261101_000000_000 -> RUN_20261201_104023_946; PROMOTED_AT unchanged (2026-11-13 13:45:21.309 -0800) |
| 3 absent, same lane | **kept** RUN_20261101_000000_000 |
| 4 absent, other lane | **kept** RUN_20261201_102240_612 |

- **The refresh covers every existing key seen, not only inserts:** 812 refreshed = 813 THIRD_SPACE keys seen - 1 inserted (already current).
- **The refresh changes nothing else:** after five runs, the other 812 THIRD_SPACE test-master rows hash equal to the real master on every column except LAST_SEEN_RUN_ID (813 = 813 rows).
