#!/bin/bash
# Run every SAFE script and check the result. It does not delete or reload the project data.
# Usage: scripts/verify.sh          Output of each script: screenshots/output/
set -uo pipefail
cd "$(dirname "$0")/.."
failed=0
tmp=$(mktemp -d)
echo "EXEC prc_set_test_date(DATE '2026-12-19')" > "$tmp/saturday.sql"
echo "EXEC prc_set_test_date(NULL)" > "$tmp/real_date.sql"
set_date() { scripts/run_sql.sh "$tmp/$1.sql" </dev/null >/dev/null; rm -f "screenshots/output/$1.txt"; }
trap 'set_date real_date; rm -rf "$tmp"' EXIT      # the real date always comes back, even after Ctrl+C

run() {   # run "expected number of failed statements" file...     Some scripts show errors on purpose.
  local expected="$1"; shift
  local output; output=$(scripts/run_sql.sh "$@" </dev/null)
  local errors; errors=$(grep -cE '^(Error starting at line|ERROR at line|Errors: check compiler log)' <<<"$output")
  local name="$1"; [ "$1" = "-u" ] && name="$3 (as $2)"
  if [ "$errors" -eq "$expected" ]; then echo "OK     $name"; else echo "CHECK  $name"; failed=1; fi
}

docker start oracle-free >/dev/null
until [ "$(docker inspect -f '{{.State.Health.Status}}' oracle-free)" = healthy ]; do sleep 2; done

run 0 database/setup/05_verify.sql
set_date saturday                                  # these scripts need a day on which changes are allowed
run 0 database/tests/08_constraint_tests.sql
run 1 database/tests/09_cascade_tests.sql
run 2 queries/02_test_queries.sql
set_date real_date
run 0 database/tests/10_validation.sql
run 0 queries/01_trace_one_record.sql
run 0 queries/03_explain_plan.sql
for f in plsql/analytics/*.sql tests/00*.sql tests/01*.sql tests/02*.sql; do run 0 "$f"; done
run 1 tests/03_test_package.sql
for f in tests/04*.sql tests/05*.sql tests/11*.sql tests/07*.sql tests/09*.sql; do run 0 "$f"; done
run 4 -u clerk tests/08_test_privileges.sql
run 2 -u channel tests/10_test_self_service.sql
run 0 tests/06_show_results.sql
run 0 queries/04_audit_log_queries.sql
run 0 queries/00_verify_everything.sql
grep -E 'RESULT:|STOPPED' screenshots/output/00_verify_everything.txt
echo "Recorded tests: $(grep -E '^(PASS|FAIL) ' screenshots/output/06_show_results.txt | tr -s ' ' | tr '\n' ' ')"
grep -qE ' 0 failed' screenshots/output/00_verify_everything.txt && ! grep -qE '^FAIL ' screenshots/output/06_show_results.txt || failed=1
[ "$failed" -eq 0 ] && echo "EVERYTHING WORKS" || echo "SOMETHING NEEDS A LOOK: open the files marked CHECK in screenshots/output/"
