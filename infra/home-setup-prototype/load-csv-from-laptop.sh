#!/usr/bin/env bash
# Run on the LAPTOP while the SSH tunnel in README.md is open.
set -euo pipefail
cd "$(dirname "$0")"
read -rsp "Test database password (DB_PASSWORD in the Pi's .env): " PGPASSWORD; echo
export PGPASSWORD
docker run --rm -e PGPASSWORD -v "$PWD:/kit:ro" postgres:18-alpine \
  psql -v ON_ERROR_STOP=1 -h host.docker.internal -p "${TUNNEL_PORT:-55432}" -U app -d finance -f /kit/load-csv.sql
