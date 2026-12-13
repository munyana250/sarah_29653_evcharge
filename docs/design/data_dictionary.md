# Data Dictionary

Types, sizes and constraints below were read from the live PDB. The logical design (meaning, required, unique) comes from
Phase II; Phase IV added the types, the reasons and the delete rules. Diagram: [erd.png](erd.png).

## 1. Tables and columns

### FACILITY_TYPE

- **Purpose:** Type of building where chargers stand.
- **3NF:** Removes the transitive dependency site → code → label.
- **Keys:** Natural code 1 to 4 from the dataset, because it is short and stable. `type_name` is unique, so no type exists twice.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| facility_type_id | NUMBER(2) | No | PK `pk_facility_type` | Code used in the dataset (1 to 4) |
| type_name | VARCHAR2(40) | No | UQ `uq_facility_type_type_name` | Readable name, from the authors' dictionary |

### PLATFORM

- **Purpose:** App type a driver uses: ios, android or web.
- **3NF:** Lookup table. Not required by 3NF; it stops spelling variants and lets us add a platform without changing code.
- **Keys:** Surrogate identity. The name is unique.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| platform_id | NUMBER(3) | No | PK `pk_platform`, identity | Number created by the system |
| platform_name | VARCHAR2(20) | No | UQ `uq_platform_platform_name`, CK `ck_platform_platform_name` | Must be lower case without spaces, so `IOS` and `ios ` cannot both exist |

### SITE

- **Purpose:** A place that has charging stations.
- **3NF:** Facility type depends on the site, so it is stored here and not on each session.
- **Keys:** The dataset id, which is already a random surrogate. New sites start at 1,000,000, so the two never clash.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| site_id | NUMBER(10) | No | PK `pk_site`, identity | Identifies the site |
| facility_type_id | NUMBER(2) | No | FK `fk_site_facility_type` | Every site has a type |
| site_name | VARCHAR2(80) | Yes | UQ `uq_site_site_name` | Empty for dataset sites, because the source is anonymous. We did not invent names |

### STATION

- **Purpose:** One charging point.
- **3NF:** The site depends on the station, so sessions do not store the site.
- **Keys:** Dataset id; new stations start at 1,000,000.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| station_id | NUMBER(10) | No | PK `pk_station`, identity | Identifies the station |
| site_id | NUMBER(10) | No | FK `fk_station_site` | A station always stands at a site |
| status | VARCHAR2(20) | No | CK `ck_station_status`, DEFAULT 'AVAILABLE' | AVAILABLE, IN_USE or OUT_OF_SERVICE. Decides if a session can start |

### DRIVER

- **Purpose:** A person who charges a vehicle.
- **3NF:** These facts depend on the driver only (partial dependency removed in 2NF).
- **Keys:** Dataset id (already anonymous); new drivers start at 100,000,000. No name or phone is stored, to protect privacy.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| driver_id | NUMBER(10) | No | PK `pk_driver`, identity | Identifies the driver |
| platform_id | NUMBER(3) | No | FK `fk_driver_platform` | App the driver uses |
| is_manager_vehicle | CHAR(1) | No | CK `ck_driver_is_manager`, DEFAULT 'N' | Y when the car is of a type mostly used by managers |
| has_reported_zip | CHAR(1) | No | CK `ck_driver_has_zip`, DEFAULT 'N' | Y when the driver gave a home zip code. Explains why a distance is missing |
| status | VARCHAR2(10) | No | CK `ck_driver_status`, DEFAULT 'ACTIVE' | SUSPENDED drivers cannot start a session |

### DRIVER_SITE

- **Purpose:** Which drivers use which sites, and how far each one lives from it.
- **3NF:** **Junction table** for the many-to-many relationship. Distance depends on the pair, not on one side.
- **Keys:** Composite natural key (driver_id, site_id): the pair itself is the fact.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| driver_id | NUMBER(10) | No | PK `pk_driver_site`, FK `fk_driver_site_driver` | First half of the pair |
| site_id | NUMBER(10) | No | PK `pk_driver_site`, FK `fk_driver_site_site` | Second half of the pair |
| distance_miles | NUMBER(10,7) | Yes | CK `ck_driver_site_distance` | Home to site, in miles as in the source. Empty when unknown (45 pairs) |

### CHARGING_SESSION

- **Purpose:** The central event: one car, one station, from plug-in to unplug.
- **3NF:** Weekday, hours and duration are not stored, because they are calculated from the two dates.
- **Keys:** Dataset id; our own sessions start at 10,000,000. So the number also shows where the row comes from.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| session_id | NUMBER(12) | No | PK `pk_charging_session`, identity | Identifies the session |
| driver_id | NUMBER(10) | No | FK `fk_charging_session_driver` | Who charged |
| station_id | NUMBER(10) | No | FK `fk_charging_session_station` | Where |
| started_at | DATE | No | CK `ck_session_dates` | When charging began |
| ended_at | DATE | Yes | CK `ck_session_dates`, CK `ck_session_status` | Empty while the session is open |
| energy_kwh | NUMBER(8,3) | Yes | CK `ck_session_energy`, CK `ck_session_status` | Energy delivered. 0 is allowed (plug-in without charging) |
| status | VARCHAR2(10) | No | CK `ck_session_status`, DEFAULT 'OPEN' | OPEN or CLOSED. The rule also checks that a closed session has an end and an energy value |
| source_amount_usd | NUMBER(8,2) | Yes | CK `ck_session_source_amount` | What the driver paid in the dataset. Empty for our own sessions |

### TARIFF

- **Purpose:** Price per kWh in RWF, for a time band and a period.
- **3NF:** Price depends on the tariff, not on the session.
- **Keys:** Surrogate identity. (band, effective_from) is unique.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| tariff_id | NUMBER(6) | No | PK `pk_tariff`, identity | Identifies the price |
| band | VARCHAR2(10) | No | UQ `uq_tariff_band_from`, CK `ck_tariff_band` | PEAK or OFF_PEAK |
| price_per_kwh_rwf | NUMBER(8,2) | No | CK `ck_tariff_price` | Selling price. Project assumption |
| effective_from | DATE | No | UQ `uq_tariff_band_from`, CK `ck_tariff_dates` | First day of the price. A new price is a new row, so old invoices keep their price |
| effective_to | DATE | Yes | CK `ck_tariff_dates` | Empty while the price is still valid |

### INVOICE

- **Purpose:** The bill of one session.
- **3NF:** The balance is not stored, because it is calculated from the payments. The amount IS stored: a bill must not change when a price changes later.
- **Keys:** Surrogate identity. `session_id` is unique: one bill per session.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| invoice_id | NUMBER(12) | No | PK `pk_invoice`, identity | Invoice number |
| session_id | NUMBER(12) | No | FK `fk_invoice_charging_session`, UQ `uq_invoice_session_id` | The session that is billed |
| tariff_id | NUMBER(6) | Yes | FK `fk_invoice_tariff`, CK `ck_invoice_price_source` | Price used, for our own sessions |
| usd_rate | NUMBER(12,4) | Yes | CK `ck_invoice_price_source`, CK `ck_invoice_usd_rate` | Exchange rate used, for dataset sessions. Exactly one of tariff_id and usd_rate is filled |
| amount_rwf | NUMBER(12) | No | CK `ck_invoice_amount` | Amount to pay, in whole francs |
| issued_at | DATE | No | CK `ck_invoice_due_date` | When the bill was made |
| due_date | DATE | No | CK `ck_invoice_due_date` | Last day to pay. Not before issued_at |
| status | VARCHAR2(15) | No | CK `ck_invoice_status`, DEFAULT 'UNPAID' | UNPAID, PARTIALLY_PAID, PAID or OVERDUE |

### PAYMENT

- **Purpose:** One attempt to pay an invoice.
- **3NF:** An invoice can have several payments, so they need their own table (one-to-many).
- **Keys:** Surrogate identity. `provider_ref` is unique, so a transaction cannot be counted twice.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| payment_id | NUMBER(12) | No | PK `pk_payment`, identity | Identifies the attempt |
| invoice_id | NUMBER(12) | No | FK `fk_payment_invoice` | Which bill is paid |
| amount_rwf | NUMBER(12) | No | CK `ck_payment_amount` | Amount offered, in whole francs |
| paid_at | DATE | No | — | When |
| method | VARCHAR2(10) | No | CK `ck_payment_method` | MOMO, CARD, CASH, or SOURCE for payments already made in the dataset |
| provider_ref | VARCHAR2(40) | Yes | UQ `uq_payment_provider_ref` | Number from MoMo or the bank. Empty for cash |
| status | VARCHAR2(12) | No | CK `ck_payment_status` | FAILED, APPROVED or RECONCILED. Failed attempts are kept as history |

### EMPLOYEE

- **Purpose:** Staff who work with the system.
- **3NF:** Role and login depend on the employee only.
- **Keys:** Surrogate identity. `db_username` is unique.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| employee_id | NUMBER(6) | No | PK `pk_employee`, identity | Identifies the employee |
| full_name | VARCHAR2(80) | No | — | Demo role names, not real people |
| db_username | VARCHAR2(128) | Yes | UQ `uq_employee_db_username` | Links the person to a database login. Empty for staff without one |
| job_role | VARCHAR2(20) | No | CK `ck_employee_job_role` | ADMIN, FINANCE, OPERATIONS or TECHNICIAN |

### MAINTENANCE_TICKET

- **Purpose:** A fault reported at a station.
- **3NF:** A station can have many faults over time, so they cannot be columns of STATION.
- **Keys:** Surrogate identity.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| ticket_id | NUMBER(10) | No | PK `pk_maintenance_ticket`, identity | Identifies the ticket |
| station_id | NUMBER(10) | No | FK `fk_maintenance_ticket_station` | Where the fault is |
| employee_id | NUMBER(6) | Yes | FK `fk_maintenance_ticket_employee` | Who solved it. Empty until then, or if the person left |
| fault_description | VARCHAR2(200) | No | — | What is wrong |
| opened_at | DATE | No | CK `ck_ticket_dates` | When it was reported |
| closed_at | DATE | Yes | CK `ck_ticket_dates` | Empty while open, so no separate status column is needed |

### APP_CONFIG

- **Purpose:** Settings that may change: exchange rate, peak hours, due days, limits.
- **3NF:** Keeps changeable values out of the code.
- **Keys:** Natural key: the name of the setting.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| config_key | VARCHAR2(40) | No | PK `pk_app_config` | Name of the setting |
| config_value | VARCHAR2(100) | No | — | Value as text; the code converts it |
| description | VARCHAR2(400) | No | — | Meaning and source of the value |

### HOLIDAYS

- **Purpose:** Public holidays in Rwanda (Phase VI rule).
- **3NF:** All facts depend on the date.
- **Keys:** Natural key: the date. One day is a holiday only once.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| holiday_date | DATE | No | PK `pk_holidays`, CK `ck_holidays_date` | The day, without a time part |
| holiday_name | VARCHAR2(80) | No | — | Name of the holiday |
| is_confirmed | CHAR(1) | No | CK `ck_holidays_confirmed` | Y = official government list, N = other source |
| source | VARCHAR2(200) | No | — | Web address of the list |

### AUDIT_LOG

- **Purpose:** Every attempt to change a protected table (Phase VI).
- **3NF:** History table. It has no foreign keys on purpose, so a log row survives whatever happens to the data.
- **Keys:** Surrogate identity.

| Column | Data type | Null? | Constraints | Why / description |
|---|---|---|---|---|
| audit_id | NUMBER | No | PK `pk_audit_log`, identity | Order of the attempts |
| db_user | VARCHAR2(128) | No | — | Who was logged in |
| logged_at | TIMESTAMP(6) | No | — | The real date and time in Kigali |
| rule_date | DATE | No | — | The date the rule used (different only during tests) |
| table_name | VARCHAR2(128) | No | — | Which table |
| operation | VARCHAR2(10) | No | CK `ck_audit_log_operation` | INSERT, UPDATE, DELETE or CONFIG (test date changed) |
| result | VARCHAR2(10) | No | CK `ck_audit_log_result` | ALLOWED or DENIED |
| rows_affected | NUMBER(10) | Yes | — | Number of rows, filled by the compound trigger |
| message | VARCHAR2(400) | Yes | — | Reason, in clear words |
| program | VARCHAR2(128) | Yes | — | Program used, for example SQLcl or python |

Support tables that are not part of the model: `EXT_CHARGING_SESSION` and `STG_CHARGING_SESSION` (raw data as text),
`CLEANING_LOG` (rows changed per cleaning step) and `TEST_RESULT` (test evidence).

## 2. Constraints that protect this project

| Constraint | What it prevents |
|---|---|
| `ck_session_status` | A closed session without an end or energy, or an open session with them |
| `idx_session_open_station` (unique, function-based) | Two cars on one station at the same time |
| `idx_session_open_driver` (unique, function-based) | One driver charging in two places at the same time |
| `ck_invoice_price_source` | An invoice with no explanation of its price, or with two |
| `uq_payment_provider_ref` | Counting the same MoMo transaction twice |
| `ck_platform_platform_name` | Spelling variants coming back after the cleaning |

## 3. Referential actions

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | The child rows are deleted together with the parent | When the child has no meaning alone. A distance between a driver and a site means nothing without the driver |
| ON DELETE SET NULL | Supported (FK column must be nullable) | The child rows stay, and their FK column becomes empty | When the child is still useful without the parent. A repair ticket is still true after the technician leaves |
| NO ACTION / RESTRICT | NO ACTION is the default. The RESTRICT keyword does not exist in Oracle | The delete is refused with ORA-02292 if children exist | When history must not be lost. This is the right rule for money: sessions, invoices, payments |
| ON UPDATE CASCADE | Not supported in Oracle | Oracle refuses to change a parent key that has children | Not needed if keys never change. See the note below |

### Foreign-key decisions

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_charging_session_driver | CHARGING_SESSION | DRIVER | NO ACTION | Charging and billing history must never be lost. To stop a driver, set the status to SUSPENDED |
| fk_charging_session_station | CHARGING_SESSION | STATION | NO ACTION | Same: history must stay |
| fk_driver_platform | DRIVER | PLATFORM | NO ACTION | A platform in use must not disappear |
| fk_driver_site_driver | DRIVER_SITE | DRIVER | ON DELETE CASCADE | The pair has no meaning without the driver |
| fk_driver_site_site | DRIVER_SITE | SITE | ON DELETE CASCADE | The pair has no meaning without the site |
| fk_invoice_charging_session | INVOICE | CHARGING_SESSION | NO ACTION | A bill is a financial document. It must not vanish because a session is deleted |
| fk_invoice_tariff | INVOICE | TARIFF | NO ACTION | We must always be able to show which price was used |
| fk_maintenance_ticket_employee | MAINTENANCE_TICKET | EMPLOYEE | ON DELETE SET NULL | The repair stays on record when the person leaves |
| fk_maintenance_ticket_station | MAINTENANCE_TICKET | STATION | NO ACTION | Fault history helps to decide when to replace a station |
| fk_payment_invoice | PAYMENT | INVOICE | NO ACTION | Money received must always belong to a bill |
| fk_site_facility_type | SITE | FACILITY_TYPE | NO ACTION | A type in use must not disappear |
| fk_station_site | STATION | SITE | NO ACTION | Closing a site must not silently remove its stations and their history |

All three rules are demonstrated in `database/tests/09_cascade_tests.sql`.

### Changing a key without ON UPDATE CASCADE
Our primary keys are surrogate numbers without a meaning, so there is no business reason to change them.
If it is ever necessary, for example to merge two records of one driver, we use one transaction: insert the new parent,
update the children to point to it, then delete the old parent. If one step fails we roll back.
In this way no child is ever without a parent. Part 4 of the same test script shows it with 48 sessions.

## 4. Indexes

Primary and unique keys get an index automatically. Foreign keys do not, so we add them. All are in `EVCHARGE_IDX`.

| Index | Type | Reason |
|---|---|---|
| idx_site_facility_type_id, idx_station_site_id, idx_driver_platform_id, idx_driver_site_site_id, idx_invoice_tariff_id, idx_payment_invoice_id, idx_maintenance_ticket_station_id, idx_maintenance_ticket_employee_id | Foreign key | Faster joins; deleting a parent does not lock the whole child table |
| idx_charging_session_driver_start | Composite (driver_id, started_at) | One driver's history in a period. Also covers the FK |
| idx_charging_session_station_start | Composite (station_id, started_at) | One station's use over time. Also covers the FK |
| idx_invoice_status_due_date | Composite (status, due_date) | Finds invoices that became overdue |
| idx_session_open_station, idx_session_open_driver | Unique and function-based | Business rule: one open session per station and per driver |
| idx_audit_log_result_logged_at | Composite | Lists refused attempts by time |

**Before and after** (`queries/03_explain_plan.sql`): one driver's sessions in June 2015. Without the index: full table scan,
cost 9. With it: index range scan, cost 3.

## 5. Views

| View | Purpose | Protection |
|---|---|---|
| vw_session_details | Reporting: joins eight tables into one readable row per session | – |
| vw_monthly_site_summary | GROUP BY: sessions, drivers, energy and billing per site and month | – |
| vw_invoice_balance | Money paid and still owed per invoice | WITH READ ONLY: money can be read here, never changed |
| vw_active_driver | Active drivers, can be edited by the administrator | WITH CHECK OPTION: an edit may not push a row out of the view |
| vw_station_status | Station board with open tickets, for the app | WITH READ ONLY |
| vw_open_ticket | Faults that are not repaired yet, for the app | WITH READ ONLY |
| vw_upcoming_holidays | Holidays of next month | WITH READ ONLY |
