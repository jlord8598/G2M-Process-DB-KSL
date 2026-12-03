# Build 32 classification coverage (TORTUGA): which accounts are classified, and correctly?

## Coverage
10,891 keys: Revenue 1,507; Expense 7,963; Below the Line 1,079; Statistic 340; Unclassified 2 (findings/M4.md). Rows: 605,013, of which 132 (account '0', all forecast 0.00) Unclassified. H2 from the source hierarchy (D-46, owner Q-07); H3 'MANAGEMENT FEES' 77 keys and 'NON-OPERATING EXPENSE' 277 keys (owner Q-07), otherwise UNCLASSIFIED.

## Sign anomaly (actual table, latest version, accounts with a non-zero total)
| H1 | Accounts | Prevailing sign | Opposite | Opposite amount |
|---|---|---|---|---|
| Revenue | 265 | positive | 52 | -66,013,403.39 |
| Expense | 857 | negative | 61 | 8,433,011.86 |
| Below the Line | 107 | negative | 26 | 215,908,168.55 |

- Candidates, not reclassified. Largest opposites by account (actual table):
  - **Revenue (negative):** IC COST OF FOOD AND BEVERAGE SALES -22,344,528; VALUE-ADDED TAX EXPENSES ON ROOMS SALES -14,568,571; IC COST OF ROOMS SALES -12,919,188; GRATUITIES AND LODGING EXPENSES ON ROOMS SALES -10,982,047; (-) INCENTIVES AND BONUSES -2,210,135. Cost and tax lines the source places under REVENUE: candidates for a reviewer (contra revenue or misclassified cost).
  - **Expense (positive):** EMPLOYEE COST RECOVERY INCOME 1,150,656; HYATT BILLBACKS 1,110,297; RECLASS ROOMS - TA COMM (CONTRA) lines. Recoveries and contras.
  - **Below the Line (positive):** PROPERTY DAMAGE INSURANCE PROCEEDS 84,350,390; OTROS INGRESOS 72,827,678; REALIZED FOREIGN EXCHANGE GAIN 37,475,228; INGRESOS VTA VILLAS FRACCIONAL 8,767,234. Income lines in the BELOW EBITDA section (Other Income / (Expense), Mixed, unsigned).

## Keyword contradiction
- The two NET-ZERO sections (payroll burden, shared services allocation) are expense lines that offset to 0 (+7,954,796 / -7,954,796): correct as booked.
- 137 keys carry two level-3 values (OOD vs F&B) under one account and department; H3 is not seeded from level 3 for them (UNCLASSIFIED).
- Management fees: Operating Expenses here, Below the Line for DAVIDSON (N-91).
