#!/usr/bin/env bash
# Test untuk framework test itu sendiri.
# Run: bash scripts/test/test_framework.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

test_assert_equals_passes_on_equal_strings() {
  assert_equals "hello" "hello" "equal strings must pass"
}

test_assert_equals_fails_on_different_strings() {
  # Balikkan hasil: assertion ini HARUS gagal, jadi kita tangkap statusnya.
  # Subshell: agar counter FAIL global tidak terhitung oleh kegagalan yang sengaja ini.
  local status=0
  ( assert_equals "a" "b" "different strings must fail" ) || status=$?
  assert_equals 1 "$status" "assert_equals must return 1 on mismatch"
}

test_run_all_tests_exits_nonzero_when_a_test_fails() {
  # Shell baru: satu test lulus, satu test gagal → run_all_tests harus exit non-zero.
  local script="$TEST_TMPDIR/failing_suite.sh"
  cat > "$script" <<'EOF'
  source "$FRAMEWORK_PATH"
  test_ok() { assert_equals 1 1 "ok"; }
  test_bad() { assert_equals 1 2 "bad"; }
  run_all_tests
EOF
  local status=0
  FRAMEWORK_PATH="$SCRIPT_DIR/framework.sh" bash "$script" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "suite with a failing test must exit non-zero"
}

test_run_all_tests_exits_zero_when_all_pass() {
  local script="$TEST_TMPDIR/passing_suite.sh"
  cat > "$script" <<'EOF'
  source "$FRAMEWORK_PATH"
  test_ok() { assert_equals 1 1 "ok"; }
  run_all_tests
EOF
  local status=0
  FRAMEWORK_PATH="$SCRIPT_DIR/framework.sh" bash "$script" >/dev/null 2>&1 || status=$?
  assert_equals 0 "$status" "all-passing suite must exit zero"
}

test_new_tmpdir_produces_existing_path() {
  local dir
  dir="$(new_tmpdir)"
  assert_status 0 -- test -d "$dir"
  assert_contains "palugada-test" "$dir" "tmpdir name must be namespaced"
}

# Catatan: di file ini, TEST_TMPDIR disediakan manual karena framework-nya
# sendiri yang sedang diuji (chicken-and-egg).
TEST_TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

run_all_tests
