# Phase II Walkthrough: data and 3NF

**Built:** `data/dataset_card.md`, `scripts/profile_data.py`, `docs/design/normalization.md`, `trace_one_record.md`, data dictionary, ERD.
**Run:** `python3 scripts/profile_data.py` (reads only). The ERD is `docs/design/erd.drawio`; `scripts/draw_erd.py` builds it from the live tables, so it always matches them.

## Likely defence questions
**Why is DRIVER_SITE a junction table?** One driver uses many sites (34 do) and one site has many drivers. Also, distance depends on both together.

**`sessionId` is a single key. Where is the partial dependency?** In the session relation there is none. It is in the second
relation hidden in the file, "driver at a site", whose key is (userId, locationId): platform depends on userId only.

**How do you know a dependency holds?** The script checks all 3,395 rows: for each left value, is there exactly one right value?

**Why drop weekday and duration?** They are calculated from the two dates. We proved that all rows agree before dropping them.

**Is PLATFORM needed for 3NF?** No. It stops spelling variants. This is a choice, not a rule.

**Why not Rwandan data?** We found no public session-level dataset. We say this openly, and the Rwandan part is in the design.

**Why do you keep sessions with 0 kWh?** They are real events: someone plugged in and did not charge. Deleting them would hide it.
