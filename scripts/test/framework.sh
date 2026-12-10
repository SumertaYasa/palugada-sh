#!/usr/bin/env bash
# Framework test ringan palugada-sh — tanpa dependensi.
# Pakai: source framework.sh, definisikan fungsi test_*, lalu panggil run_all_tests.
# Run: bash scripts/test/<nama>.sh
set -uo pipefail

PASS=0
FAIL=0

_assert_fail() {
  local label="$1" detail="$2"
  printf 'FAIL: %s\n      %s\n' "$label" "$detail"
  FAIL=$((FAIL + 1))
  return 1
}

assert_equals() {
  local expected="$1" actual="$2" label="$3"
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
    return 0
  fi
  _assert_fail "$label" "expected '$expected', got '$actual'"
}

assert_contains() {
  local needle="$1" haystack="$2" label="$3"
  case "$haystack" in
    *"$needle"*)
      PASS=$((PASS + 1))
      return 0
      ;;
    *)
      _assert_fail "$label" "substring '$needle' not found in: $haystack"
      ;;
  esac
}

assert_status() {
  local expected="$1"
  shift
  [ "$1" = "--" ] && shift
  local rc=0
  "$@" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq "$expected" ]; then
    PASS=$((PASS + 1))
    return 0
  fi
  _assert_fail "exit status" "expected $expected, got $rc from: $*"
}

new_tmpdir() {
  mktemp -d "${TMPDIR:-/tmp}/palugada-test.XXXXXX"
}

run_all_tests() {
  local t rc
  for t in $(declare -F | awk '$3 ~ /^test_/ {print $3}'); do
    rc=0
    "$t" >/dev/null 2>&1 || rc=$?
    if [ "$rc" -ne 0 ]; then
      printf '  [FAIL] %s\n' "$t"
      FAIL=$((FAIL + 1))
    else
      printf '  [ ok ] %s\n' "$t"
      PASS=$((PASS + 1))
    fi
  done
  printf '%d passed, %d failed\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}
