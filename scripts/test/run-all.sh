#!/usr/bin/env bash
# Jalankan seluruh suite test — dipakai juga oleh CI (Task 10).
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

fail=0
for t in scripts/test/test_*.sh; do
  echo "== $t"
  if ! bash "$t"; then
    fail=1
  fi
done
exit "$fail"
