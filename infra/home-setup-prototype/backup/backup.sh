#!/bin/sh
# Dump the database, then store it encrypted in both places. If one place is
# down the other still gets its copy, and the run is reported as failed.
set -eu
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
pg_dump -Fc -f "$dir/finance.dump"
failed=0
for place in nas offsite; do
  case $place in nas) repo=$NAS_REPO ;; offsite) repo=$OFFSITE_REPO ;; esac
  if (cd "$dir" && restic -q -r "$repo" backup --host finance-test --tag finance-test finance.dump); then
    echo "PASS backup stored: $place"
  else
    echo "FAIL backup not stored: $place"; failed=1
  fi
done
exit $failed
