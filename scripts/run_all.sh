#!/bin/bash
# Rebuild the whole project in the right order (the PDB and tablespaces must exist already).
# WARNING: deletes and reloads all project tables. The audit log and the holidays are kept.
# Usage: scripts/run_all.sh
set -uo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a
failed=0

run() {   # run "expected number of errors" file...    Some tests show errors on purpose.
  local expected="$1"; shift
  local output; output=$(scripts/run_sql.sh "$@" </dev/null)
  local errors; errors=$(grep -cE '^(SQL Error: |Error report -|ERROR at line|ERROR:|PL/SQL: .*ignored)' <<<"$output")
  local name="$1"; [ "$1" = "-u" ] && name="$3 (as $2)"
  if [ "$errors" -eq "$expected" ]; then echo "OK    $name"; else echo "CHECK $name: $errors error lines, expected $expected"; failed=1; fi
}

docker exec oracle-free mkdir -p /opt/oracle/oradata/evcharge_raw
docker cp -q data/raw/station_data_dataverse.csv oracle-free:/opt/oracle/oradata/evcharge_raw/
for f in database/ddl/0[1-4]*.sql database/dml/0[5-7]*.sql database/tests/08*.sql; do run 0 "$f"; done
run 1 database/tests/09_cascade_tests.sql                      # shows ORA-02292
run 0 database/tests/10_validation.sql
for f in plsql/packages/01*.sql plsql/functions/*.sql plsql/procedures/*.sql plsql/packages/12*.sql; do run 0 "$f"; done
run 0 database/dml/11_run_billing.sql
for f in plsql/triggers/0[1-7]*.sql; do run 0 "$f"; done
run 0 plsql/triggers/08_roles_and_users.sql "$CLERK_PASSWORD" "$CHANNEL_PASSWORD" "$ANALYST_PASSWORD"
run 0 queries/01_trace_one_record.sql
run 4 queries/02_test_queries.sql                              # ORA-42399 and ORA-01402, two lines each
run 0 queries/03_explain_plan.sql
for f in plsql/analytics/*.sql tests/00*.sql tests/01*.sql tests/02*.sql; do run 0 "$f"; done
run 2 tests/03_test_package.sql                                # calls a private procedure on purpose
for f in tests/04*.sql tests/05*.sql tests/07*.sql tests/09*.sql; do run 0 "$f"; done
run 8 -u clerk tests/08_test_privileges.sql                    # four refusals, two lines each
run 4 -u channel tests/10_test_self_service.sql                # two refusals
run 0 tests/06_show_results.sql
run 0 queries/04_audit_log_queries.sql
run 0 database/tests/10_validation.sql
grep -E '^(PASS|FAIL) ' screenshots/output/06_show_results.txt
[ "$failed" -eq 0 ] && echo "ALL SCRIPTS BEHAVED AS EXPECTED" || echo "SOME SCRIPTS NEED A LOOK"
