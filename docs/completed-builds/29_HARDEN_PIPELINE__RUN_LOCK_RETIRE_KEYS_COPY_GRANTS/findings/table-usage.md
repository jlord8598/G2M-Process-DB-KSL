# Build 29 table usage
| Object | Used by | How |
|---|---|---|
| CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY | SPROC_RUN_PIPELINE (deploy); TEST_MASTER in test | read (lanes, duplicate check); insert this execution's new keys; update LAST_SEEN_RUN_ID |
| CLN.XREF.KSL_MASTER_ACCOUNT_HIERARCHY_HISTORY | SPROC_RETIRE_KEYS | insert one row per retired key |
| <env>.XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION | SPROC_RUN_PIPELINE | read this execution's keys (LAST_SEEN_RUN_ID = the XREF MAIN's RUN_ID) |
| <env> and DEV_G2M_AI XREF_SNAPSHOT.XREF_ACCOUNT_CLASSIFICATION | SPROC_RETIRE_KEYS | delete the retired keys |
| CLN.UTIL.PIPELINE_RUN_LOCK (new) | SPROC_RUN_PIPELINE | one-row run lock |
| DEV_G2M_AI.UTIL.* (new schema) | build 29 tests only | TEST_MASTER, TEST_MASTER_HISTORY, TEST_DEV1_SNAPSHOT, TEST_BUILD_SNAPSHOT, PIPELINE_RUN_LOCK; the two procedures under test |
| the 7 SEM_AI tables | SPROC_SEM_AI_* | rebuilt with COPY GRANTS |
| CLN source schemas | the lanes' MAINs, unchanged | read only (freeze for the parity runs) |
