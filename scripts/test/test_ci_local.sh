#!/usr/bin/env bash
# Test pra-CI: jalankan langkah yang sama dengan CI, di lokal.
# Run: bash scripts/test/test_ci_local.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

run_ci_step() {
  local label="$1"
  shift
  local out status=0
  out="$(cd "$REPO" && "$@" 2>&1)" || status=$?
  if [ "$status" -ne 0 ]; then
    printf '%s\n' "$out" >&2
  fi
  return "$status"
}

test_shellcheck_available_and_clean() {
  if ! command -v shellcheck >/dev/null 2>&1; then
    # Ruling: lokal tanpa shellcheck = SKIP (CI tetap menegakkan).
    printf 'SKIP: shellcheck tidak terpasang — pasang dulu: apt install shellcheck / brew install shellcheck / winget install shellcheck\n' >&2
    return 0
  fi
  # Semua .sh di repo, satu per satu — tanpa xargs (daftar kosong / path
  # ber-spasi membuat xargs menggantung atau pecah).
  local f status=0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    shellcheck "$REPO/${f#./}" || status=1
  done < <(cd "$REPO" && find . -name '*.sh' -not -path './.git/*' -not -path './.superpowers/*')
  assert_equals 0 "$status" "shellcheck must pass for all .sh files"
}

test_packs_still_valid() {
  run_ci_step "validate" bash "$REPO/scripts/validate-packs.sh" "$REPO"/packs/*.pack.yaml
}

test_wrappers_are_fresh() {
  # engine/wrappers.sh harus identik dengan hasil regenerate — kalau tidak,
  # ada pack yang diedit tanpa regenerate.
  local regenerated="$TEST_TMPDIR/wrappers-regen.sh"
  bash "$REPO/scripts/generate-wrappers.sh" "$REPO"/packs/*.pack.yaml > "$regenerated"
  assert_status 0 -- cmp -s "$regenerated" "$REPO/engine/wrappers.sh"
}

test_full_test_suite_passes() {
  run_ci_step "suite" bash "$REPO/scripts/test/run-all.sh"
}

run_all_tests
