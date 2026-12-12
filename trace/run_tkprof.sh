#!/bin/bash
# Run both traced transactions, then format their trace files with TKPROF (inside the Oracle container).
# sys=no hides Oracle's own internal statements. sort=exeela puts the slowest statements first.
set -euo pipefail
cd "$(dirname "$0")/.."
for pair in "01_trace_single_session single_session" "02_trace_bulk_billing bulk_billing"; do
  set -- $pair
  file=$(scripts/run_sql.sh "trace/$1.sql" </dev/null | grep -o '/opt/.*\.trc' | tail -1)
  docker exec oracle-free bash -c "\$ORACLE_HOME/bin/tkprof $file /tmp/$2.txt sys=no sort=exeela" >/dev/null
  docker exec oracle-free bash -c "tr -d '\\000' < /tmp/$2.txt" > "trace/tkprof_$2.txt"      # TKPROF writes one null character
  echo "trace/tkprof_$2.txt  <-  $file"
done
