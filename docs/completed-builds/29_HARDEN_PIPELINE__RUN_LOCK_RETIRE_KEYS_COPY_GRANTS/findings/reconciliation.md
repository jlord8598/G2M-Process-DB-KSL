# Build 29 reconciliation
- No lane logic changed. **Semantic parity: P0 (current code) = P1 = P2 (hardened pipeline) on all 140 objects** (7 SEM_AI tables x 20 lanes, full hash excluding RUN_ID; `scripts/build29_sem_hashes.sql`). Every record arrives as before.
- Lane reconciles are unchanged from their builds; none was re-run. Parity is the stronger statement here: identical content, not only equal totals.
