#!/bin/sh
set -eu
file="${1:-$(ls -1t /backups/ibolit_*.dump | head -n 1)}"
test_db="ibolit_restore_test"
dropdb --if-exists "$test_db"
createdb "$test_db"
trap 'dropdb --if-exists "$test_db"' EXIT
pg_restore --exit-on-error --no-owner --dbname="$test_db" "$file"
tables=$(psql --dbname="$test_db" -Atc "select count(*) from information_schema.tables where table_schema = 'public'")
users=$(psql --dbname="$test_db" -Atc "select count(*) from accounts_user")
bookings=$(psql --dbname="$test_db" -Atc "select count(*) from scheduling_appointment")
test "$users" -gt 0
echo "Restore OK: $file, tables: $tables, users: $users, bookings: $bookings"
