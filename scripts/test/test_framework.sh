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

test_assert_status_without_command_fails_gracefully() {
  # DeepSeek temuan #3: assert_status 0 (lupa command) tidak boleh matikan suite (set -u).
  # Subshell: kegagalan yang sengaja tidak boleh mencemari counter FAIL global.
  local status=0
  ( assert_status 0 ) >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "missing command must fail with rc 1, not crash"
}

test_assert_status_empty_command_after_dashdash_fails() {
  # DeepSeek temuan #4: assert_status 0 -- (command kosong) tidak boleh lulus hampa.
  local status=0
  ( assert_status 0 -- ) >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "empty command after -- must fail, not vacuous pass"
}

test_run_all_tests_marks_mixed_test_failed() {
  # DeepSeek temuan #2: test dengan assertion gagal di awal lalu lulus tetap harus FAIL.
  local script="$TEST_TMPDIR/mixed_suite.sh"
  cat > "$script" <<'EOF'
  source "$FRAMEWORK_PATH"
  test_mixed() { assert_equals a b "must fail"; assert_equals x x "must pass"; }
  run_all_tests
EOF
  local out status=0
  out="$(FRAMEWORK_PATH="$SCRIPT_DIR/framework.sh" bash "$script" 2>&1)" || status=$?
  assert_equals 1 "$status" "mixed test must make suite exit non-zero"
  assert_contains "[FAIL] test_mixed" "$out" "mixed test must be labelled FAIL"
}

test_run_all_tests_fails_when_zero_tests_found() {
  # DeepSeek temuan #5: suite tanpa test_* tidak boleh hijau.
  local script="$TEST_TMPDIR/empty_suite.sh"
  cat > "$script" <<'EOF'
  source "$FRAMEWORK_PATH"
  helper_not_a_test() { :; }
  run_all_tests
EOF
  local status=0
  FRAMEWORK_PATH="$SCRIPT_DIR/framework.sh" bash "$script" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "zero tests must exit non-zero"
}

# Catatan: di file ini, TEST_TMPDIR disediakan manual karena framework-nya
# sendiri yang sedang diuji (chicken-and-egg).
TEST_TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

run_all_tests
