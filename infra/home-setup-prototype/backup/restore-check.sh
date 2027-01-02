#!/bin/sh
# Restore the newest backup from each place into a scratch database.
# The live database is only read. Usage: restore-check.sh [nas|offsite]
set -eu
failed=0
for place in ${1:-nas offsite}; do
  case $place in nas) repo=$NAS_REPO ;; offsite) repo=$OFFSITE_REPO ;; *) echo "unknown place"; exit 2 ;; esac
  dir=$(mktemp -d)
  dropdb --if-exists restore_check
  if restic -q -r "$repo" check \
    && restic -q -r "$repo" restore latest --tag finance-test --target "$dir" \
    && createdb restore_check \
    && pg_restore --exit-on-error -d restore_check "$dir/finance.dump" \
    && starts=$(psql -d restore_check -Atc 'select count(*) from app_starts') \
    && [ "$starts" -gt 0 ]; then
    csv=$(psql -d restore_check -Atc "select count(*) from sample_transactions" 2>/dev/null || echo "none loaded")
    echo "PASS restore: $place (app starts: $starts, sample transactions: $csv)"
  else
    echo "FAIL restore: $place"; failed=1
  fi
  dropdb --if-exists restore_check; rm -rf "$dir"
done
exit $failed
