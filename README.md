# Stuck Rupee

**Which banks keep struggling to return money after a failed UPI payment, and who should be checked first?**

## The problem

You pay by UPI. The money leaves your account, but the payment fails. If the bank can't confirm the return straight away, it has to be handled manually, and you wait.

A payments team can't chase every bank at once. It needs to know where this keeps happening.

## The answer

**Nine banks fall below 80% reversal success in most months.** Central Bank of India and Uttar Pradesh Gramin Bank stand out: both have a large number of delayed reversals *and* a high share of them.

| January to November 2026 | |
|:--|--:|
| Debit reversals | 94.64 crore |
| Delayed (my estimate) | 9.97 crore |
| Overall reversal success | 89.5% |

"Stuck" means delayed, not lost. I estimate the delayed count as `reversals × (100 − success %) / 100`, using NPCI's monthly figures for the top 50 paying banks. June is left out (explained below). 1 lakh is 100,000 and 1 crore is 10 million.

## 1. Is it getting better?

Not clearly. Monthly success stayed between 87.6% and 91.2%. The nine weakest banks went from 81% in January to 73% in November, while the rest stayed around 90%.

![Is it improving?](images/01_improving.png)

## 2. Who keeps struggling?

These are the nine banks to investigate:

| Bank | Months below 80% | Share delayed | Number delayed |
|:--|:--:|--:|--:|
| Maharashtra Gramin | 10 of 10 | 52.0% | 11.9 lakh |
| Uttar Pradesh Gramin | 9 of 9 | 44.4% | 64.3 lakh |
| Karnataka Gramin | 8 of 10 | 42.8% | 16.7 lakh |
| Telangana Grameena | 7 of 10 | 41.5% | 11.3 lakh |
| Chaitanya Godavari Grameena | 6 of 10 | 32.5% | 8.4 lakh |
| Central Bank of India | 8 of 10 | 26.9% | 76.9 lakh |
| ESAF Small Finance | 6 of 10 | 25.3% | 4.8 lakh |
| Rajasthan Marudhara Gramin | 6 of 10 | 25.3% | 14.1 lakh |
| IndusInd | 6 of 10 | 23.0% | 30.0 lakh |

**Six of the nine are Regional Rural Banks** (the Gramin and Grameena banks). The other three are Central Bank of India, IndusInd and ESAF Small Finance Bank.

UP Gramin rose from 39% success in February to 68% in November, but is still below 80%.

Size alone would mislead. Punjab National Bank has the most delayed reversals (104.5 lakh), but they are only 12.5% of its total.

![Who keeps struggling?](images/02_persistence.png)

## 3. What should be done first?

| Group | Rule | Suggested check |
|:--|:--|:--|
| **Investigate first** (9 banks) | Below 80% in more than half its months | Error codes, timeouts and manual processing time |
| **High volume, watch** (5 banks) | Among the 8 largest delayed counts in more than half its months | Delays at peak hours or on certain days |
| **Monitor** (11 banks) | Below 80% in at least 3 months | Move to Investigate first if it passes half its months |

Rules apply in that order to banks with at least 6 months of data.

The 80% line is my choice, and it matters. At 75%, only 4 banks qualify and Central Bank drops out. UP Gramin stays in at 75%, 80% and 85%.

![What to do first](images/03_action.png)

## Where the data went wrong

* **June repeats March.** Reversal counts match for all 48 banks with reversals, and success rates for 47 of them, although payment volumes differ. A fresh download gave the same figures. I can't tell which month is wrong, so I left out June. Leaving out March instead gives the same nine banks and figures. Leaving out both gives 11: the same nine, plus Kerala Gramin and Jammu & Kashmir Bank.
* **August looks unusual.** Several banks fall close to 0%. I kept and flagged it. Without June and August, both headline banks still need investigating.
* **Bank names change.** I mapped old and differently written names to one name each.

More in the [data quality report](docs/DATA_QUALITY.md).

## How I built it

**Python** combines the monthly files, **PostgreSQL** checks and groups the banks, and **Power BI** presents the three questions above. Success is weighted by reversal count, so small and large banks are not averaged as equals.

**Look at the work**

* [Combine the monthly files](scripts/combine_files.py)
* [Clean view and checks](sql/02_view_and_checks.sql)
* [Bank grouping](sql/03_persistence.sql)
* [Data quality audit](sql/04_data_quality_audit.sql)
* [Power BI dashboard](dashboard/stuck_rupee.pbix) (opens with the imported data, so no database is needed to explore it)

**Run it from scratch**

1. `pip install -r requirements.txt`, then `python scripts/combine_files.py`
2. Create a PostgreSQL database and run [01_create_table.sql](sql/01_create_table.sql)
3. In `psql`, from the project folder:
   `\copy raw_remitter FROM 'data/upi_remitter_2026_jan_nov.csv' CSV HEADER`
4. Run `sql/02_view_and_checks.sql`, then `sql/03_persistence.sql`
5. Optional: run `sql/04_data_quality_audit.sql` to reproduce the data quality findings

## What this can't tell you

The data shows **where** to look, not **why**. It has monthly totals only, so it can't say how long anyone waited or how much money was involved. A bank can also drop out of the top 50 in some months. Transaction-level data would be the next step.

Source: [NPCI UPI Ecosystem Statistics](https://www.npci.org.in/product/ecosystem-statistics/upi). September's figures were copied by hand because the download failed. For Bank of Baroda and Canara Bank, the figures, including reversal success, matched another published copy.

## About me

I'm Aaron, a BCA graduate from Coimbatore looking for data analyst and business analyst roles.

[LinkedIn](https://www.linkedin.com/in/aaronpeter-10dsd) · [GitHub](https://github.com/aaronleepeter-cop) · aaronleepeter47@gmail.com
