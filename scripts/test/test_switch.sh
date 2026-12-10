#!/usr/bin/env bash
# Test saklar global palugada on/off/status.
# Run: bash scripts/test/test_switch.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT
export PALUGADA_HOME="$TEST_TMPDIR/palugada-home"
# shellcheck source=../../engine/lib/switch.sh
source "$SCRIPT_DIR/../../engine/lib/switch.sh"

test_default_is_on_when_flag_file_missing() {
  assert_equals "on" "$(palugada_status)" "missing flag file = on"
  local is_off_rc=0
  palugada_is_off || is_off_rc=$?
  assert_equals 1 "$is_off_rc" "palugada_is_off must exit 1 by default"
}

test_set_off_flips_state() {
  palugada_set off
  assert_equals "off" "$(palugada_status)" "status must read off"
  local is_off_rc=0
  palugada_is_off || is_off_rc=$?
  assert_equals 0 "$is_off_rc" "palugada_is_off must exit 0 when off"
}

test_set_on_restores_state() {
  palugada_set off
  palugada_set on
  assert_equals "on" "$(palugada_status)" "status must read on again"
  local is_off_rc=0
  palugada_is_off || is_off_rc=$?
  assert_equals 1 "$is_off_rc" "palugada_is_off must exit 1 when on"
}

test_rejects_invalid_value() {
  local status=0
  palugada_set maybe >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "invalid value must exit 1"
  assert_equals "on" "$(palugada_status)" "state unchanged after invalid value"
}

run_all_tests
