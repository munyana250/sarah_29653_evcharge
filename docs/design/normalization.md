# Normalization: UNF → 1NF → 2NF → 3NF

All rows are real rows from `data/raw/station_data_dataverse.csv`. The dependencies were tested on all 3,395 rows by
`scripts/profile_data.py`, not guessed.

## UNF: the raw file

One wide row per session, 24 columns. The same fact "which day was it" is spread over seven columns.

| sessionId | kwhTotal | dollars | created | platform | distance | userId | stationId | locationId | managerVehicle | facilityType | Mon | Tues | Wed | Thurs | Fri | Sat | Sun | reportedZip |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1366563 | 7.78 | 0 | 0014-11-18 15:40:26 | android | NA | 35897499 | 582873 | 461655 | 0 | 3 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| 4228788 | 6.76 | 0.58 | 0014-11-21 12:05:46 | android | NA | 35897499 | 129465 | 461655 | 0 | 3 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 |
| 7093670 | 5.61 | 0 | 0014-11-18 15:01:17 | ios | 20.695727 | 30828105 | 632920 | 461655 | 0 | 3 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |
| 4568756 | 3.36 | 0 | 0015-01-06 13:11:03 | ios | 20.2365124 | 30828105 | 792421 | 202527 | 0 | 3 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |

(`ended`, `startTime`, `endTime`, `chargeTimeHrs` and `weekday` are left out here to save width.)

## 1NF: remove the repeating group

**Removed: repeating group.** Mon, Tues, … Sun repeat one fact in seven columns, so they become one value, `weekday`.
Every column now holds one value. **Key: `sessionId`.**

| **sessionId** | kwhTotal | dollars | created | weekday | platform | distance | userId | stationId | locationId | managerVehicle | facilityType | reportedZip |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1366563 | 7.78 | 0 | 0014-11-18 15:40:26 | Tue | android | NA | 35897499 | 582873 | 461655 | 0 | 3 | 0 |
| 4228788 | 6.76 | 0.58 | 0014-11-21 12:05:46 | Fri | android | NA | 35897499 | 129465 | 461655 | 0 | 3 | 0 |
| 7093670 | 5.61 | 0 | 0014-11-18 15:01:17 | Tue | ios | 20.695727 | 30828105 | 632920 | 461655 | 0 | 3 | 1 |
| 4568756 | 3.36 | 0 | 0015-01-06 13:11:03 | Tue | ios | 20.2365124 | 30828105 | 792421 | 202527 | 0 | 3 | 1 |

## 2NF: remove partial dependencies

A partial dependency needs a composite key. `sessionId` is a single column, so the session relation has none. But the file
also hides a second relation: facts about **a driver at a site**. We separate it first. Its key is `(userId, locationId)`:

| **userId** | **locationId** | distance | platform | managerVehicle | reportedZip | facilityType |
|---|---|---|---|---|---|---|
| 35897499 | 461655 | NA | android | 0 | 0 | 3 |
| 30828105 | 461655 | 20.695727 | ios | 0 | 1 | 3 |
| 30828105 | 202527 | 20.2365124 | ios | 0 | 1 | 3 |
| 30828105 | 566549 | 20.5987886 | ios | 0 | 1 | 3 |

Driver 30828105 is stored three times as "ios". The splits:

| Dependency removed | Sentence | New table |
|---|---|---|
| **Partial:** `userId → platform, managerVehicle, reportedZip` | These describe the driver only, not the driver at a site. | DRIVER |
| **Partial:** `locationId → facilityType` | The facility type describes the site only. | SITE |
| (what remains) `(userId, locationId) → distance` | Distance needs both parts of the key. | DRIVER_SITE |

**DRIVER_SITE is a junction table.** One driver uses many sites (34 drivers do) and one site has many drivers, so the
relationship is many-to-many. It holds 156 pairs.

| DRIVER: **driver_id** | platform | is_manager_vehicle | has_reported_zip |
|---|---|---|---|
| 35897499 | android | N | N |
| 30828105 | ios | N | Y |

| DRIVER_SITE: **driver_id** | **site_id** | distance_miles |
|---|---|---|
| 35897499 | 461655 | (null) |
| 30828105 | 461655 | 20.695727 |
| 30828105 | 202527 | 20.2365124 |

## 3NF: remove transitive dependencies

| Dependency removed | Sentence | New table or action |
|---|---|---|
| **Transitive:** `sessionId → stationId → locationId` | The site depends on the station, not directly on the session. | STATION (station_id, site_id) |
| **Transitive:** `locationId → facilityType → label` | The label "manufacturing" depends on the code, not on the site. | FACILITY_TYPE |
| **Transitive:** `sessionId → created → weekday, startTime` | Weekday and hour are calculated from `created`. | Columns dropped |
| **Derived:** `created, ended → endTime, chargeTimeHrs` | Calculated from the two timestamps. | Columns dropped |
| Lookup for `platform` | The name does not determine another column, so this is **not** needed for 3NF. We add the table to stop spelling variants. | PLATFORM |

| CHARGING_SESSION: **session_id** | driver_id | station_id | started_at | energy_kwh | source_amount_usd |
|---|---|---|---|---|---|
| 1366563 | 35897499 | 582873 | 2014-11-18 15:40:26 | 7.78 | 0 |
| 4228788 | 35897499 | 129465 | 2014-11-21 12:05:46 | 6.76 | 0.58 |
| 7093670 | 30828105 | 632920 | 2014-11-18 15:01:17 | 5.61 | 0 |

| STATION: **station_id** | site_id |
|---|---|
| 582873 | 461655 |
| 129465 | 461655 |
| 792421 | 202527 |

| SITE: **site_id** | facility_type_id |
|---|---|
| 461655 | 3 |
| 202527 | 3 |

| FACILITY_TYPE: **facility_type_id** | type_name |
|---|---|
| 1 | Manufacturing |
| 2 | Office |
| 3 | Research and Development |
| 4 | Other |

**Result:** seven tables from the raw data: FACILITY_TYPE, PLATFORM, SITE, STATION, DRIVER, DRIVER_SITE, CHARGING_SESSION.

## Tables the system adds (not from the raw file)

| Table | Why |
|---|---|
| TARIFF | Price per kWh in RWF, by time band and date. Price depends on the tariff, not on the session |
| INVOICE | One bill per paid session |
| PAYMENT | One invoice can have several payment attempts (one-to-many) |
| EMPLOYEE | Staff, linked to their database username |
| MAINTENANCE_TICKET | A station can have many faults over time |
| APP_CONFIG | Values that may change (exchange rate, peak hours, due days) |
| HOLIDAYS, AUDIT_LOG | Phase VI rule and auditing |

## Field mapping: every raw field

This is also the cleaning checklist for Phase IV.

| Raw field | Target | Conversion |
|---|---|---|
| sessionId | CHARGING_SESSION.session_id | text → number |
| kwhTotal | CHARGING_SESSION.energy_kwh | text → number |
| dollars | CHARGING_SESSION.source_amount_usd | text → number, kept in USD |
| created | CHARGING_SESSION.started_at | `00yy` → `20yy`, then text → date |
| ended | CHARGING_SESSION.ended_at | `00yy` → `20yy`, then text → date |
| startTime | dropped | derived: hour of started_at |
| endTime | dropped | derived: hour of ended_at |
| chargeTimeHrs | dropped | derived: ended_at − started_at |
| weekday | dropped | derived from started_at |
| platform | PLATFORM.platform_name, DRIVER.platform_id | lower case, replaced by its id |
| distance | DRIVER_SITE.distance_miles | `NA` → null, text → number |
| userId | DRIVER.driver_id, CHARGING_SESSION.driver_id, DRIVER_SITE.driver_id | text → number |
| stationId | STATION.station_id, CHARGING_SESSION.station_id | text → number |
| locationId | SITE.site_id, STATION.site_id, DRIVER_SITE.site_id | text → number |
| managerVehicle | DRIVER.is_manager_vehicle | 0/1 → N/Y |
| facilityType | FACILITY_TYPE.facility_type_id, SITE.facility_type_id | text → number |
| Mon, Tues, Wed, Thurs, Fri, Sat, Sun (7 fields) | dropped | repeating group, derived from started_at |
| reportedZip | DRIVER.has_reported_zip | 0/1 → N/Y |
