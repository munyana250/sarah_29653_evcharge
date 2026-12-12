/* ==========================================================
   Name      : Sarah Munyana
   Student ID: 29653
   Group     : wed
   Project   : EV Charging Financial and Operations Management System (evcharge)
   File      : 11_run_billing.sql
   Purpose   : Bill the paid sessions of the dataset using pkg_charging
   ========================================================== */
-- Invoices and payments are SYSTEM-GENERATED: our PL/SQL creates them from real sessions and real paid amounts.
DECLARE
  v_invoices PLS_INTEGER;
  v_total    NUMBER;
BEGIN
  pkg_charging.prc_run_billing(p_from => DATE '2014-11-01', p_to => DATE '2015-11-01', p_invoices => v_invoices, p_total_rwf => v_total);
  DBMS_OUTPUT.PUT_LINE('Invoices created: ' || v_invoices || ', total ' || TO_CHAR(v_total, '999G999G999') || ' RWF');
  COMMIT;                                             -- the caller commits, not the package
END;
/
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER)
SELECT status, COUNT(*) AS invoices, SUM(amount_rwf) AS total_rwf FROM invoice GROUP BY status;
SELECT method, status, COUNT(*) AS payments, SUM(amount_rwf) AS total_rwf FROM payment GROUP BY method, status;
