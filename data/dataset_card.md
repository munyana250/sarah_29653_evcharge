# Dataset Card

| Item | Value |
|---|---|
| Title | Replication Data for: A Field Experiment on Workplace Norms and Electric Vehicle Charging Etiquette |
| Authors | Asensio, O. I., Apablaza, C. Z., Lawson, M. C., & Walsh, S. E. |
| Source | https://doi.org/10.7910/DVN/NFPQLW (Harvard Dataverse, version 1, published 2020-07-30) |
| Field definitions | https://github.com/asensio-lab/workplace-charging-experiment |
| Licence | CC0 1.0 (public domain) |
| Raw file | `data/raw/station_data_dataverse.csv`, exactly as downloaded, never edited |
| Format and size | CSV with a header, 455,103 bytes, 3,395 records, 24 columns |
| MD5 | `4dd55954d86ea25f21367d9e8d4f379c` (matches the Dataverse record) |
| Downloaded on | 2026-12-12 |
| Period covered | November 2014 to October 2015 |
| One record is | One charging session: one driver, at one station, from plug-in to unplug |

## Honesty note
This is real data from a **US** workplace-charging programme, not from Rwanda. We found no public session-level dataset
for Rwanda. The Rwandan parts of the project (RWF tariffs, public holidays) come from the system design.
Site numbers are **not** relabelled as Kigali places.

## Personal data
The authors already anonymised the file. Drivers, stations and sites are random numbers, and there are no names, phones
or addresses. `reportedZip` only says *whether* a zip code was given.

## Quality check (counts only, nothing fixed here)
Produced by `scripts/profile_data.py`. Full output: `screenshots/output/profile_data.txt`.

| Issue | Count | Plan for Phase IV |
|---|---|---|
| `created` with the wrong century (`0014`, `0015`) | 3,395 of 3,395 | Change to 2014 / 2015 |
| `ended` with the wrong century | 3,395 of 3,395 | Change to 2014 / 2015 |
| `distance` stored as the text `NA` | 1,065 | Set to NULL |
| …recoverable from another session of the same driver and site | 38 | Solved by storing distance once per driver and site |
| Numbers and dates stored as text | all 24 columns | Convert on load |
| Numeric codes with no label (`facilityType` 1–4) | 3,395 | Lookup table, labels from the authors' dictionary |
| Redundant columns (Mon…Sun, weekday, startTime, endTime, chargeTimeHrs) | 11 columns | Drop: they always agree with `created` / `ended` |
| Sessions with 0 kWh | 55 (1 of them paid) | Keep: plug-in without charging is a real event |
| Sessions longer than 24 hours | 1 (55.2 hours) | Keep and report |
| Average power above 20 kW | 3 | Keep and report |
| Sessions overlapping another on the same station | 18 | Keep: stop clocks may be late. No rule is applied to history |
| Sessions overlapping another of the same driver | 11 | Keep, same reason |
| Duplicate `sessionId` / duplicate rows | 0 / 0 | Still tested during cleaning |
| Blank cells / extra spaces | 0 / 0 | Still trimmed during cleaning |
| Spelling variants of `platform` | 0 (3 clean values) | Still lower-cased during cleaning |

Free sessions: 3,016. Paid sessions: 379.
