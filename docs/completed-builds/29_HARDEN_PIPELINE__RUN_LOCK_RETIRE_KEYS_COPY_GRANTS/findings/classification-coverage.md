# Build 29 classification coverage
- **No classification changed.** The pipeline never writes classification columns; the DEV_G2M_AI snapshot took 0 inserts in P1 / P2.
- Exact duplicate keys: 0 in the master and both snapshots. **73 case-only key pairs** (DAVIDSON 70, BEAUMIER 1, W_SHERATON_MALDIVES 2) are distinct keys under D-05. Logged as N-85; one W Sheraton pair ("MISCELLANEOUS INCOME" Unclassified vs "Miscellaneous Income" Revenue) is for master review.
- **Keys not seen in the current extract**, the retirement candidates by lane (M1 c): UNDER_CANVAS 1,146, INVITED_CLUBS 355, HHG 30, PEREGRINE_RESORTS 29, BECKONS 14, KSL_SELECT_SERVICE 14, HAI_HOSPITALITY 5. Only UNDER_CANVAS is to be retired now.
