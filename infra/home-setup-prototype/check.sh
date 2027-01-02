#!/usr/bin/env bash
# Run on the PI: sudo ./check.sh. Read-only.
cd "$(dirname "$0")" || exit 1
val() { sed -n "s/^$1=//p" .env; }
ok=0
t() { if "${@:2}" >/dev/null 2>&1; then echo "PASS $1"; else echo "FAIL $1"; ok=1; fi; }
healthy() { [[ $(docker inspect -f '{{.State.Health.Status}}' "$(docker compose ps -q "$1")") == healthy ]]; }
local_only() { local a; a=$(ss -ltnH "sport = :$1" | awk '{print $4}'); [[ -n $a ]] && ! grep -qv '^127\.0\.0\.1:' <<<"$a"; }
data=$(val DATA_DIR)
on_drive() { [[ $(findmnt -no TARGET -T "$data/postgres") != / ]]; }
t "database is healthy" healthy db
t "web app is healthy" healthy web
t "web app only listens inside the Pi" local_only "$(val WEB_PORT)"
t "database only listens inside the Pi" local_only "$(val DB_PORT)"
t "data is on the separate drive" on_drive
t "starts by itself at boot" systemctl is-enabled finance-test.service
echo "INFO Pi has been $(uptime -p)"
echo "INFO app starts recorded: $(curl -fsS "http://127.0.0.1:$(val WEB_PORT)/health" 2>/dev/null)"
echo "INFO other running containers: $(docker ps --format '{{.Names}}' | grep -vc '^finance-test')"
exit $ok
