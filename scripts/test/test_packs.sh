#!/usr/bin/env bash
# Test pack MVP: valid, jumlah command sesuai, wrapper terdefinisi.
# Run: bash scripts/test/test_packs.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"
# shellcheck source=../../engine/lib/parse-packs.sh
source "$SCRIPT_DIR/../../engine/lib/parse-packs.sh"

PACKS="$SCRIPT_DIR/../../packs"
TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

test_packs_pass_validator() {
  assert_status 0 -- bash "$SCRIPT_DIR/../validate-packs.sh" "$PACKS"/*.pack.yaml
}

test_total_commands_is_nine() {
  # disuruh-emak: kelar, celar, siapin-piring, tempel-stiker, sapu-debu (5)
  # tongkrongan : ngopi, mantap, zonk, antri (4)
  local count
  count="$(palugada_parse_packs "$PACKS"/*.pack.yaml | wc -l)"
  assert_equals 9 "$count" "9 commands across 2 packs"
}

test_all_wrappers_defined_after_source() {
  local dir="$TEST_TMPDIR/engine"
  mkdir -p "$dir/lib"
  cp "$SCRIPT_DIR/../../engine/lib/dispatch.sh" "$SCRIPT_DIR/../../engine/lib/switch.sh" "$dir/lib/"
  bash "$SCRIPT_DIR/../generate-wrappers.sh" "$PACKS"/*.pack.yaml > "$dir/wrappers.sh"
  local missing
  missing="$(bash -c "
    source '$dir/wrappers.sh'
    for c in kelar celar siapin-piring tempel-stiker sapu-debu ngopi mantap zonk antri; do
      type -t \"\$c\" >/dev/null 2>&1 || echo \"\$c\"
    done
  ")"
  assert_equals "" "$missing" "every pack command must have a wrapper function"
}

test_origin_story_command_works() {
  # 'celar' — asal-usul proyek — harus tetap meng-clear dengan meme sendiri.
  local out
  out="$(bash -c "
    export PALUGADA_HOME='$TEST_TMPDIR/home'
    source '$SCRIPT_DIR/../../palugada.sh'
    celar
  " 2>&1 | head -1)"
  assert_contains "kelar" "$out" "celar punchline must mention kelar"
}

run_all_tests
