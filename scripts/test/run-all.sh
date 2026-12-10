#!/usr/bin/env bash
# Jalankan seluruh suite test — dipakai juga oleh CI (Task 10).
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

fail=0
for t in scripts/test/test_*.sh; do
  # test_ci_local.sh menjalankan run-all.sh → rekursi tanpa dasar.
  # Dia meta-runner: dijalankan sendiri, bukan bagian dari suite yang ia jalankan.
  [[ "$t" == *test_ci_local.sh ]] && continue
  echo "== $t"
  if ! bash "$t"; then
    fail=1
  fi
done
exit "$fail"
