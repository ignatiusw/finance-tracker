#!/usr/bin/env bash
# Run on the PI: sudo ./remove.sh. Stops the test and removes its units.
# Leaves the test data folder, the secrets and the stored backups in place.
set -euo pipefail
cd "$(dirname "$0")"
systemctl disable --now finance-test-backup.timer finance-test.service || true
docker compose --profile tools down
rm -f /etc/systemd/system/finance-test{.service,-backup.service,-backup.timer}
systemctl daemon-reload
echo "Removed. Test data is still in $(sed -n 's/^DATA_DIR=//p' .env)"
