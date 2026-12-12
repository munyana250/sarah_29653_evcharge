# Window-function analyses

Results come from the dataset (November 2014 to October 2015), so they describe US workplace drivers, not Rwanda.

| File | Business question | What the result says | Decision it supports |
|---|---|---|---|
| 01_rank_sites.sql (RANK, DENSE_RANK, RATIO_TO_REPORT) | Which sites earn the most? | Site 461655 is first with 15.4% of revenue. Site 493904 has the most sessions (524) but is only 8th: most of its sessions are free | Review the free-charging policy at site 493904 |
| 02_month_over_month.sql (LAG) | Is the business growing? | Sessions grew every month until September 2015 (760). The fall of 87.5% in October is **not** real: the data stops on 4 October | Plan capacity for growth; never compare an incomplete month |
| 03_running_energy.sql (running SUM) | When does the busiest station reach each 500 kWh? | Station 369001 needed 68, then 56, then 50 days per 500 kWh. It is used faster and faster | Plan maintenance by energy delivered, not by calendar |
| 04_waiting_gap.sql (LEAD) | Where are drivers waiting? | At station 474204, 57% of same-day changes happen within 30 minutes (median 19 minutes). At 369001 it is 12% | Add a station beside 474204 first |
| 05_top_drivers.sql (RANK, cumulative SUM) | How concentrated is the demand? | 14 of 85 drivers use 51% of all energy | Offer these drivers a subscription; losing a few of them matters |

A short gap suggests waiting, but does not prove it. The dataset does not record queues.
