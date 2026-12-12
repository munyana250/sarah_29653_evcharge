/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 02_constraints.sql
   Purpose   : Add named primary key, unique, check and foreign key constraints
   ========================================================== */
WHENEVER SQLERROR EXIT FAILURE
-- ===== Primary keys (their indexes go to the index tablespace) =====
ALTER TABLE facility_type      ADD CONSTRAINT pk_facility_type      PRIMARY KEY (facility_type_id)  USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE platform           ADD CONSTRAINT pk_platform           PRIMARY KEY (platform_id)       USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE site               ADD CONSTRAINT pk_site               PRIMARY KEY (site_id)           USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE station            ADD CONSTRAINT pk_station            PRIMARY KEY (station_id)        USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE driver             ADD CONSTRAINT pk_driver             PRIMARY KEY (driver_id)         USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE driver_site        ADD CONSTRAINT pk_driver_site        PRIMARY KEY (driver_id, site_id) USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE tariff             ADD CONSTRAINT pk_tariff             PRIMARY KEY (tariff_id)         USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE employee           ADD CONSTRAINT pk_employee           PRIMARY KEY (employee_id)       USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE app_config         ADD CONSTRAINT pk_app_config         PRIMARY KEY (config_key)        USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE charging_session   ADD CONSTRAINT pk_charging_session   PRIMARY KEY (session_id)        USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE invoice            ADD CONSTRAINT pk_invoice            PRIMARY KEY (invoice_id)        USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE payment            ADD CONSTRAINT pk_payment            PRIMARY KEY (payment_id)        USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE maintenance_ticket ADD CONSTRAINT pk_maintenance_ticket PRIMARY KEY (ticket_id)         USING INDEX TABLESPACE evcharge_idx;

-- ===== Unique =====
ALTER TABLE facility_type ADD CONSTRAINT uq_facility_type_type_name UNIQUE (type_name)     USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE platform      ADD CONSTRAINT uq_platform_platform_name  UNIQUE (platform_name) USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE site          ADD CONSTRAINT uq_site_site_name          UNIQUE (site_name)     USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE tariff        ADD CONSTRAINT uq_tariff_band_from        UNIQUE (band, effective_from) USING INDEX TABLESPACE evcharge_idx;
ALTER TABLE employee      ADD CONSTRAINT uq_employee_db_username    UNIQUE (db_username)   USING INDEX TABLESPACE evcharge_idx;
-- One invoice per session. This index also serves the foreign key on session_id.
ALTER TABLE invoice       ADD CONSTRAINT uq_invoice_session_id      UNIQUE (session_id)    USING INDEX TABLESPACE evcharge_idx;
-- The same provider transaction can never be recorded twice.
ALTER TABLE payment       ADD CONSTRAINT uq_payment_provider_ref    UNIQUE (provider_ref)  USING INDEX TABLESPACE evcharge_idx;

-- ===== Check: lists of allowed values =====
ALTER TABLE platform         ADD CONSTRAINT ck_platform_platform_name CHECK (platform_name = LOWER(TRIM(platform_name)));
ALTER TABLE station          ADD CONSTRAINT ck_station_status         CHECK (status IN ('AVAILABLE','IN_USE','OUT_OF_SERVICE'));
ALTER TABLE driver           ADD CONSTRAINT ck_driver_is_manager      CHECK (is_manager_vehicle IN ('Y','N'));
ALTER TABLE driver           ADD CONSTRAINT ck_driver_has_zip         CHECK (has_reported_zip IN ('Y','N'));
ALTER TABLE driver           ADD CONSTRAINT ck_driver_status          CHECK (status IN ('ACTIVE','SUSPENDED'));
ALTER TABLE tariff           ADD CONSTRAINT ck_tariff_band            CHECK (band IN ('PEAK','OFF_PEAK'));
ALTER TABLE employee         ADD CONSTRAINT ck_employee_job_role      CHECK (job_role IN ('ADMIN','FINANCE','OPERATIONS','TECHNICIAN'));
ALTER TABLE invoice          ADD CONSTRAINT ck_invoice_status         CHECK (status IN ('UNPAID','PARTIALLY_PAID','PAID','OVERDUE'));
ALTER TABLE payment          ADD CONSTRAINT ck_payment_status         CHECK (status IN ('FAILED','APPROVED','RECONCILED'));
-- SOURCE = payment already made in the dataset, where the method is unknown
ALTER TABLE payment          ADD CONSTRAINT ck_payment_method         CHECK (method IN ('MOMO','CARD','CASH','SOURCE'));

-- ===== Check: sensible numbers and dates =====
ALTER TABLE driver_site      ADD CONSTRAINT ck_driver_site_distance   CHECK (distance_miles > 0);
ALTER TABLE tariff           ADD CONSTRAINT ck_tariff_price           CHECK (price_per_kwh_rwf > 0);
ALTER TABLE tariff           ADD CONSTRAINT ck_tariff_dates           CHECK (effective_to > effective_from);
ALTER TABLE charging_session ADD CONSTRAINT ck_session_energy         CHECK (energy_kwh >= 0);
ALTER TABLE charging_session ADD CONSTRAINT ck_session_source_amount  CHECK (source_amount_usd >= 0);
ALTER TABLE charging_session ADD CONSTRAINT ck_session_dates          CHECK (ended_at >= started_at);
-- An OPEN session has no end and no energy. A CLOSED session must have both.
ALTER TABLE charging_session ADD CONSTRAINT ck_session_status CHECK (
     (status = 'OPEN'   AND ended_at IS NULL     AND energy_kwh IS NULL)
  OR (status = 'CLOSED' AND ended_at IS NOT NULL AND energy_kwh IS NOT NULL));
ALTER TABLE invoice          ADD CONSTRAINT ck_invoice_amount         CHECK (amount_rwf > 0);
ALTER TABLE invoice          ADD CONSTRAINT ck_invoice_due_date       CHECK (due_date >= issued_at);
-- An invoice is priced either by a tariff or by converting the dataset's dollars, never both or neither.
ALTER TABLE invoice          ADD CONSTRAINT ck_invoice_price_source CHECK (
     (tariff_id IS NOT NULL AND usd_rate IS NULL) OR (tariff_id IS NULL AND usd_rate IS NOT NULL));
ALTER TABLE invoice          ADD CONSTRAINT ck_invoice_usd_rate       CHECK (usd_rate > 0);
ALTER TABLE payment          ADD CONSTRAINT ck_payment_amount         CHECK (amount_rwf > 0);
ALTER TABLE maintenance_ticket ADD CONSTRAINT ck_ticket_dates         CHECK (closed_at >= opened_at);

-- ===== Foreign keys =====
-- NO ACTION is Oracle's default, so nothing is written for it.
ALTER TABLE site               ADD CONSTRAINT fk_site_facility_type        FOREIGN KEY (facility_type_id) REFERENCES facility_type;
ALTER TABLE station            ADD CONSTRAINT fk_station_site              FOREIGN KEY (site_id)          REFERENCES site;
ALTER TABLE driver             ADD CONSTRAINT fk_driver_platform           FOREIGN KEY (platform_id)      REFERENCES platform;
ALTER TABLE driver_site        ADD CONSTRAINT fk_driver_site_driver        FOREIGN KEY (driver_id)        REFERENCES driver ON DELETE CASCADE;
ALTER TABLE driver_site        ADD CONSTRAINT fk_driver_site_site          FOREIGN KEY (site_id)          REFERENCES site   ON DELETE CASCADE;
ALTER TABLE charging_session   ADD CONSTRAINT fk_charging_session_driver   FOREIGN KEY (driver_id)        REFERENCES driver;
ALTER TABLE charging_session   ADD CONSTRAINT fk_charging_session_station  FOREIGN KEY (station_id)       REFERENCES station;
ALTER TABLE invoice            ADD CONSTRAINT fk_invoice_charging_session  FOREIGN KEY (session_id)       REFERENCES charging_session;
ALTER TABLE invoice            ADD CONSTRAINT fk_invoice_tariff            FOREIGN KEY (tariff_id)        REFERENCES tariff;
ALTER TABLE payment            ADD CONSTRAINT fk_payment_invoice           FOREIGN KEY (invoice_id)       REFERENCES invoice;
ALTER TABLE maintenance_ticket ADD CONSTRAINT fk_maintenance_ticket_station  FOREIGN KEY (station_id)     REFERENCES station;
ALTER TABLE maintenance_ticket ADD CONSTRAINT fk_maintenance_ticket_employee FOREIGN KEY (employee_id)    REFERENCES employee ON DELETE SET NULL;

PROMPT Constraints that are not enabled and validated (expected: no rows)
SELECT constraint_name, status, validated FROM user_constraints
WHERE  (status <> 'ENABLED' OR validated <> 'VALIDATED') AND table_name NOT LIKE 'BIN$%'
AND    constraint_type IN ('P','R','U','C')   -- view rules (types O and V) are never validated by Oracle;
