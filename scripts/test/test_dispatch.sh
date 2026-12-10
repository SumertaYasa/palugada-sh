#!/usr/bin/env bash
# Test dispatcher palugada_run (on/off, argumen, exit status).
# Run: bash scripts/test/test_dispatch.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

export PALUGADA_HOME="$TEST_TMPDIR/palugada-home"
# shellcheck source=../../engine/lib/switch.sh
source "$SCRIPT_DIR/../../engine/lib/switch.sh"
# shellcheck source=../../engine/lib/dispatch.sh
source "$SCRIPT_DIR/../../engine/lib/dispatch.sh"

# Stub 'clear' yang bocor argumen + exit status yang bisa diatur.
STUB_BIN="$TEST_TMPDIR/bin"
mkdir -p "$STUB_BIN"
cat > "$STUB_BIN/clear" <<'EOF'
#!/usr/bin/env bash
printf 'CLEARED:%s\n' "$*"
exit "${STUB_EXIT:-0}"
EOF
chmod +x "$STUB_BIN/clear"
export PATH="$STUB_BIN:$PATH"

MEME="Kelar beresin layar. {cmd}"

test_on_prints_meme_then_runs_command() {
  palugada_set on
  local out
  out="$(palugada_run clear "$MEME" 0)"
  assert_contains "Kelar beresin layar. clear" "$out" "meme printed with {cmd} substituted"
  assert_contains "CLEARED:" "$out" "real command executed"
}

test_off_is_silent_passthrough() {
  palugada_set off
  local out
  out="$(palugada_run clear "$MEME" 0)"
  assert_equals "CLEARED:" "$out" "off = real command only, silent"
  palugada_set on
}

test_args_passed_intact() {
  local out
  out="$(palugada_run clear "Siapin piring." 0 "dua kata" "ber'kutip")"
  assert_contains "CLEARED:dua kata ber'kutip" "$out" "args forwarded intact"
}

test_meme_after_runs_command_first() {
  # Final review I1: meme_after=1 → CLEARED harus TERCETAK DULU, meme kemudian
  # (clear menghapus layar — meme yang dicetak sebelum clear hilang dari layar).
  local out
  out="$(palugada_run clear "Kelar beresin layar. {cmd}" 1)"
  local first last
  first="$(printf '%s\n' "$out" | head -1)"
  last="$(printf '%s\n' "$out" | tail -1)"
  assert_equals "CLEARED:" "$first" "command output must come first when meme_after"
  assert_equals "Kelar beresin layar. clear" "$last" "meme must come last when meme_after"
}

test_exit_status_forwarded() {
  local status=0
  STUB_EXIT=3 palugada_run clear "meme" 0 >/dev/null 2>&1 || status=$?
  assert_equals 3 "$status" "exit status of real command must be forwarded"
}

run_all_tests
