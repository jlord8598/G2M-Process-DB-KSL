# Build 27 classification coverage
- **No classification column changed** in any of the 16 lanes: H1-H5, P_L_SECTION, NORMAL_BALANCE, VALUE_SIGN, METRIC_UNIT, AGGREGATION_TYPE, SEED_SOURCE and REVIEW_STATUS are identical P0 -> P1 on every key (M4.md).
- The only XREF changes are D-53 attribute fills: 40,472 keys across HHG, DAVIDSON, KSL_SELECT_SERVICE, PEREGRINE_RESORTS and BEAUMIER, every one blank -> value.
- **New keys from today's loads** were seeded at P0 by the build 26 code, with derivation unchanged: 6,366 in the 16 lanes (M2.md). In the master merge they are 6,333 inserts, because 33 are already in the master.
- **Unclassified / unknown:** unchanged from P0. Every XFRM and SEM UNKNOWN object is identical on the full hash, UNKNOWN_REASON included, except BEAUMIER's, which changes only through DEPARTMENT_NAME. NOT_IN_MASTER: 0 lines.
- **Excluded lanes:** UNDER_CANVAS (1,771 P0 keys, 1,482 of them moved keys, N-78) and NEWBURY (6,118 ALLHZZ keys, N-79) are not examined further in this build.
