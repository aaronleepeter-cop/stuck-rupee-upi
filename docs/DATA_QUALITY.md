## Data quality

**Scope:** 550 rows, 10 columns, 51 standardised banks, January to November 2026. All numeric values in the combined CSV match the monthly source files (550 rows compared, 0 mismatches). September was copied by hand, so its source is that manual copy, not an NPCI download.

Row-level findings are in `data_quality_findings.csv` (166 rows), produced by `data_quality_audit.sql`. The source data is never edited.

### Confirmed errors

| Issue | Evidence | Treatment |
|---|---|---|
| March and June reversal figures repeat | Counts match for 48 of 48 banks with reversals, success rates for 47 of 48. Volumes differ. Re-downloads gave the same result. | Exclude June reversal fields in the view. Which month is wrong is unknown; June is excluded by convention. |
| August file is titled "Jul'26" | File header. Its figures differ from July's. | Treat as a labelling error and keep the data. |

### Potential anomalies (kept)

| Issue | Evidence | Treatment |
|---|---|---|
| August reversal success collapses at several banks | 10 of the 16 success-rate outliers are in August, e.g. Kerala Gramin 0.08%, Bandhan 0.79%, Bank median values are far higher. | Keep, flag, and check results with and without August. |
| Other success-rate outliers | Bank of India 1.08% and Indian Bank 17.92% in April, among others. | Keep and flag. |
| Exactly 0% or 100% success on a positive count | 6 rows: Maharashtra Gramin 0% (August); DBS (April), HDFC, Slice, AU and Ujjivan (August) 100%. | Keep and flag. Possible reporting fault; not proven. |
| Technical decline spikes | 6 rows, highest UP Gramin 10.17% in March. | Keep. These can be real outages. |
| Reversal count jumps | 4 rows (Kerala Gramin, Equitas, Telangana Grameena). | Keep. |
| 100% approval | 19 rows: Tri O Tech (11) and One Mobikwik (8). | Keep out of reversal rankings. The reason is not stated in the source. |
| UP Gramin absent in January | Its volume in other months (about 75 to 124 mn) is far above the lowest listed bank, so the top 50 cut-off does not explain it. | Report as 10 months. Do not impute. |

### Legitimate or expected edge cases

| Issue | Evidence | Treatment |
|---|---|---|
| No reversal count | 14 NULLs: Tri O Tech (January to August), One Mobikwik (January and April to August). Source shows "-" with 0.00% success. | Keep NULL, and set success % to NULL in the view. |
| Zero reversal count | 6 rows: the same two entities, September to November. | Success % is undefined; set to NULL. |
| Missing bank-months | One Mobikwik (February, March), RBL (May to November), Sarva Haryana Gramin (April), UP Gramin (January). | The first three have volumes near the lowest listed bank, so dropping out of the top 50 is the likely reason. This is not proof of incomplete reporting. |
| Name variants | Mostly capitalisation; "Karnataka Bank" and "Karnataka Bank Ltd." | Standardise in `bank`. |
| Baroda U.P. Bank mapped to Uttar Pradesh Gramin Bank | Old name used in February to August and October. It merged into UP Gramin in May 2025. | Keep the mapping. |
| North East Small Finance Bank mapped to Slice | Used in June. The March source label itself reads "Slice Small Finance Bank Limited(North East Small Finance Bank Limited)". | Keep the mapping. |

`bank_raw` has had leading and trailing spaces and non-breaking spaces removed, so it is not byte-for-byte the source text.

### Checks that passed

- No duplicate month and bank combinations.
- Approved + business decline + technical decline is between 99.99% and 100.01% in every row.
- No negative values or percentages above 100.
- No reversal count exceeds that month's failed transactions.
- `unsuccessful_reversals_mn` agrees with `count × (1 − success/100)` within 0.0000005 mn, with matching NULLs. This column was calculated by this project, so the check tests the arithmetic, not NPCI's data.
- No transaction volume or approval rate outliers under the rule below.

### Outlier rule

Each value is compared with the same bank's own history. It is flagged when the modified z-score (median and median absolute deviation) is above 3.5 **and** the gap is material: 30% of the median for volume, 100% for reversal count, 8 points for approval and business decline, 2 points for technical decline, 30 points for reversal success. These thresholds are judgement calls. A flag means "look at this", not "this is wrong". Banks with no variation in a measure are not scored.
