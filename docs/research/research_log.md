# Research Log

All sources were opened on 2026-12-12.

| Topic | What was found | Used for | Source |
|---|---|---|---|
| Dataset | 3,395 sessions, CC0 1.0 | All core tables | https://doi.org/10.7910/DVN/NFPQLW |
| Field meanings | facilityType: 1 manufacturing, 2 office, 3 R&D, 4 other; distance in miles; dollars = amount paid | FACILITY_TYPE, mapping | https://github.com/asensio-lab/workplace-charging-experiment |
| Public holidays 2026 | 12 official dates | HOLIDAYS (confirmed) | https://www.gov.rw/holidays |
| Public holidays 2027 | 17 dates from a third-party calendar; gov.rw had not published 2027 yet | HOLIDAYS (marked not confirmed) | https://www.officeholidays.com/countries/rwanda/2027 |
| Exchange rate | 1 USD = 1,476.1896 RWF on 2026-12-10 | APP_CONFIG | https://www.mataf.net/en/currency/converter-USD-RWF |
| Cost of electricity for EV chargers | 110 RWF per kWh from 2025-10-01 | Context for our tariff | https://www.reg.rw/customer-service/tariffs/ (as quoted by https://www.pureafricanews.com/2025/09/18/rwanda-electricity-tariffs-updated-for-the-first-time-since-2020/) |

## To check before the defence
- **Exchange rate:** the National Bank of Rwanda page could not be read automatically. Check the rate at https://www.bnr.rw
  and update it with one `UPDATE app_config` statement if you want the official figure.
- **2027 holidays:** check gov.rw again when the list is published. Islamic holidays depend on the moon.
- **Selling price:** our 250 and 300 RWF per kWh are **project assumptions**, not published prices.
