# Build 34 - field lineage

No field's lineage changed. Every column in the four lanes' staging, transformation and semantic tables is derived exactly as in the lane's last build:

| Lane | Last build (archive) |
|---|---|
| HERITAGE_GOLF | 19 |
| JW_MARRIOTT_VENICE | 19 (JW_VENICE) |
| NEWBURY_BOSTON | 30 |
| PIG_HOTELS | 21 / 26 |

The SEM lane blocks are as in build 32. Only object names and the lane literal changed:

| Column / text | Old | New |
|---|---|---|
| SOURCE_LANE (every layer) | `'HHG'`, `'JW_VENICE'`, `'NEWBURY'`, `'THE_PIG'` | `'HERITAGE_GOLF'`, `'JW_MARRIOTT_VENICE'`, `'NEWBURY_BOSTON'`, `'PIG_HOTELS'` |
| SEM_AI_PACING ATTRIBUTES `SOURCE_LANE` key (where present) | old lane name | new lane name |
| HERITAGE_GOLF ASSET_NAME_SOURCE (3 staging tables) | `STG_HHG_...` | `STG_HERITAGE_GOLF_...` (a lineage string naming the staging table; the only accepted text mapping, stop 3) |
| Staging / XFRM table names | `STG_<OLD>_*`, `XFRM_<OLD>_*` | `STG_<NEW>_*`, `XFRM_<NEW>_*` |
| CLN source tables | unchanged | unchanged (already named by SOURCE_FOLDER) |

Proof: staging 29 of 32 identical + 3 under the mapping; snapshot 4 of 4; XFRM 20 of 20; SEM 20 of 20 (M3-M6).
