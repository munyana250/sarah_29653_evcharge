#!/bin/bash
# Run a setup script as SYSDBA inside the Oracle container, and keep the output as evidence.
# Uses the container's own OS login, so no SYS password is needed or stored.
# Usage: scripts/run_sys.sh database/setup/01_create_pdb.sql [arguments]
set -uo pipefail
cd "$(dirname "$0")/.."
file="$1"; shift
out="screenshots/output/$(basename "$file" .sql).txt"
docker exec -i oracle-free bash -c 'cat > /tmp/run.sql' < "$file"
docker exec oracle-free sqlplus -s -l / as sysdba @/tmp/run.sql "$@" < /dev/null 2>&1 | tee "$out"
