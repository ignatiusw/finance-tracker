#!/usr/bin/env bash
# Run on the PI: sudo ./setup.sh
# Only adds: a folder on the drive, .env, secrets/restic-password, three systemd
# units and the finance-test containers. Does not touch Tailscale, Home Assistant
# or anything else. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")"; KIT_DIR=$PWD
[[ $EUID == 0 ]] || { echo "Run with sudo."; exit 1; }
[[ $KIT_DIR != *[[:space:]\|\&]* ]] || { echo "Move the kit to a path without spaces or symbols."; exit 1; }
MOUNT=${MOUNT:-/mnt/nvme}
mountpoint -q "$MOUNT" || { echo "$MOUNT is not mounted. Stopping."; exit 1; }
umask 077
if [[ ! -f .env ]]; then
  sed -e "s|^DATA_DIR=.*|DATA_DIR=$MOUNT/finance-tracker-test|" \
      -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$(openssl rand -hex 24)|" .env.example > .env
fi
[[ -f secrets/restic-password ]] || openssl rand -base64 32 > secrets/restic-password
DATA_DIR=$(sed -n 's/^DATA_DIR=//p' .env)
install -d -m 755 "$DATA_DIR" "$DATA_DIR/postgres"
for u in finance-test.service finance-test-backup.service finance-test-backup.timer; do
  sed -e "s|@KIT_DIR@|$KIT_DIR|g" -e "s|@DATA_DIR@|$DATA_DIR|g" "systemd/$u" > "/etc/systemd/system/$u"
  chmod 644 "/etc/systemd/system/$u"
done
systemctl daemon-reload
docker compose build
docker compose --profile tools build backup
systemctl enable finance-test.service
systemctl restart finance-test.service
./check.sh
