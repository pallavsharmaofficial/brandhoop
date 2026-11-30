#!/usr/bin/env bash
# One-time setup inside the codespace: PostgreSQL + build the HoopLock server.
set -euo pipefail
cd "$(dirname "$0")/../../server"
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq postgresql > /dev/null
sudo service postgresql start
PG="sudo runuser -u postgres --"   # codespace user may sudo as root only, not as postgres
$PG psql -qtc "select 1 from pg_roles where rolname='hooplock'" | grep -q 1 || $PG psql -qc "create role hooplock login password 'hooplock'"
$PG psql -qtc "select 1 from pg_database where datname='hooplock'" | grep -q 1 || $PG createdb -O hooplock hooplock
npm ci --no-audit --no-fund
npm run build
echo "HoopLock server built."
