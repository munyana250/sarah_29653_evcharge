# In-class demo: trace one record (5 minutes)

**Record: `sessionId = 7093670`**

1. Show the raw row: `grep '^7093670' data/raw/station_data_dataverse.csv`
```
7093670,5.61,0,0014-11-18 15:01:17,0014-11-18 18:26:04,15,18,3.413055556,Tue,ios,20.695727,30828105,632920,461655,0,3,0,1,0,0,0,0,0,1
```
2. Say where each value goes:

| Raw value | Ends up in |
|---|---|
| 7093670, 5.61, 0, both dates | CHARGING_SESSION (year 0014 corrected to 2014) |
| 30828105, managerVehicle 0, reportedZip 1 | DRIVER (N, Y) |
| ios | PLATFORM; DRIVER keeps only its id |
| 20.695727 | DRIVER_SITE, for driver 30828105 at site 461655 |
| 632920 | STATION |
| 461655, facilityType 3 | SITE, pointing to FACILITY_TYPE 3 "Research and Development" |
| 15, 18, 3.41, Tue, and the seven flags | Dropped: calculated from the two dates |

3. After Phase IV, show the same record rebuilt from the tables: run `queries/01_trace_one_record.sql`.

**Best point to make:** this driver has a different distance at another site (20.24 miles at site 202527). That proves
distance belongs to the *pair* driver + site, so DRIVER_SITE is needed.
