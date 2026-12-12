#!/bin/bash
# Run a SQL script in the project PDB with SQLcl, and keep the output as evidence.
# Usage: scripts/run_sql.sh [-u clerk|channel|analyst] file.sql [arguments]     (default user: sarah_admin)
set -uo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a
user="$DB_ADMIN_USER"; pass="$DB_ADMIN_PASSWORD"
if [ "$1" = "-u" ]; then
  case "$2" in
    clerk)   user="$CLERK_USER";   pass="$CLERK_PASSWORD" ;;
    channel) user="$CHANNEL_USER"; pass="$CHANNEL_PASSWORD" ;;
    analyst) user="$ANALYST_USER"; pass="$ANALYST_PASSWORD" ;;
  esac
  shift 2
fi
file="$1"; shift
out="screenshots/output/$(basename "$file" .sql).txt"
# The password goes through standard input, so it does not appear in the process list.
sqlcl -S /nolog <<SQL 2>&1 | grep -v '^WARNING:' | tee "$out"
connect $user/"$pass"@$DB_DSN
set sqlformat default
set linesize 170 pagesize 100 feedback on serveroutput on size unlimited
column pdb format a30
column db_user format a14
select sys_context('USERENV','CON_NAME') pdb, user db_user, to_char(sysdate,'YYYY-MM-DD HH24:MI:SS') run_at from dual;
@$file $@
exit
SQL
