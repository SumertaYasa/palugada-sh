#!/usr/bin/env bash
# Framework test ringan palugada-sh — tanpa dependensi.
# Pakai: source framework.sh, definisikan fungsi test_*, lalu panggil run_all_tests.
# Run: bash scripts/test/<nama>.sh  (test selalu dijalankan dengan bash, bukan zsh)
set -uo pipefail

# Counter: PASS menghitung fungsi test yang lulus; FAIL menghitung assertion
# yang gagal (via _assert_fail) ditambah fungsi test yang gagal tanpa assertion.
PASS=0
FAIL=0

_assert_fail() {
  local label="$1" detail="$2"
  printf 'FAIL: %s\n      %s\n' "$label" "$detail" >&2
  FAIL=$((FAIL + 1))
  return 1
}

assert_equals() {
  local expected="$1" actual="$2" label="$3"
  if [ "$expected" = "$actual" ]; then
    return 0
  fi
  _assert_fail "$label" "expected '$expected', got '$actual'"
}

assert_contains() {
  local needle="$1" haystack="$2" label="$3"
  case "$haystack" in
    *"$needle"*) return 0 ;;
    *) _assert_fail "$label" "substring '$needle' not found in: $haystack" ;;
  esac
}

assert_status() {
  if [ "$#" -lt 1 ]; then
    _assert_fail "exit status" "usage: assert_status <expected> -- <cmd...>"
    return 1
  fi
  local expected="$1"
  shift
  if [ "${1:-}" = "--" ]; then
    shift
  fi
  if [ "$#" -eq 0 ]; then
    _assert_fail "exit status" "no command given"
    return 1
  fi
  local rc=0
  "$@" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq "$expected" ]; then
    return 0
  fi
  _assert_fail "exit status" "expected $expected, got $rc from: $*"
}

new_tmpdir() {
  mktemp -d "${TMPDIR:-/tmp}/palugada-test.XXXXXX"
}

run_all_tests() {
  local t rc before total=0
  for t in $(declare -F | awk '$3 ~ /^test_/ {print $3}'); do
    total=$((total + 1))
    before=$FAIL
    rc=0
    "$t" || rc=$?
    if [ "$FAIL" -gt "$before" ]; then
      # Assertion di dalam fungsi sudah mencatat kegagalan + detail di stderr.
      printf '  [FAIL] %s\n' "$t"
    elif [ "$rc" -ne 0 ]; then
      # Fungsi gagal tanpa assertion pun yang gagal (mis. crash set -u).
      printf '  [FAIL] %s (exit %d)\n' "$t" "$rc"
      FAIL=$((FAIL + 1))
    else
      printf '  [ ok ] %s\n' "$t"
      PASS=$((PASS + 1))
    fi
  done
  if [ "$total" -eq 0 ]; then
    printf 'run_all_tests: tidak ada fungsi test_* ditemukan\n' >&2
    return 1
  fi
  printf '%d passed, %d failed\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}
