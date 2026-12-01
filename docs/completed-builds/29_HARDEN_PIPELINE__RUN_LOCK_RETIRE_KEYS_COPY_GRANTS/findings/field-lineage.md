# Build 29 field lineage
- **No semantic column changed** (parity 140 / 140).
- **Master columns written by SPROC_RUN_PIPELINE:** on insert, every column from the snapshot row as before (PROMOTED_FROM_RUN_ID = LAST_SEEN_RUN_ID, PROMOTED_AT, LAST_UPDATED_AT = now). On refresh, LAST_SEEN_RUN_ID only, from the snapshot row seen in this execution (D-47 as amended).
- **New tables:** CLN.UTIL.PIPELINE_RUN_LOCK (LOCK_NAME, HOLDER, HOLDER_QUERY_ID = session, ENV, LANE, STARTED_AT, RELEASED_AT, LAST_RESULT). History rows from SPROC_RETIRE_KEYS: the master row + archive time + reason.
