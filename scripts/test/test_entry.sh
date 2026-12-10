#!/usr/bin/env bash
# Test entry point palugada.sh — file yang di-source dari rc pengguna.
# Run: bash scripts/test/test_entry.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT
export PALUGADA_HOME="$TEST_TMPDIR/palugada-home"

# Stub clear untuk mengamati perilaku wrapper.
STUB_BIN="$TEST_TMPDIR/bin"
mkdir -p "$STUB_BIN"
cat > "$STUB_BIN/clear" <<'EOF'
#!/usr/bin/env bash
printf 'CLEARED:%s\n' "$*"
EOF
chmod +x "$STUB_BIN/clear"
export PATH="$STUB_BIN:$PATH"

REPO="$SCRIPT_DIR/../.."

# Sourcing entry point di subshell — seperti yang dilakukan rc file.
entry() {
  bash -c "source '$REPO/palugada.sh'; $1"
}

test_source_defines_wrappers_and_command() {
  local out
  out="$(entry 'type -t kelar; type -t palugada')"
  assert_contains "function" "$out" "wrapper kelar must be a function"
  local lines
  lines="$(printf '%s\n' "$out" | wc -l)"
  assert_equals 2 "$lines" "kelar and palugada both defined"
}

test_palugada_subcommands_work() {
  local home="$TEST_TMPDIR/home-subcommands"
  assert_equals "on" "$(PALUGADA_HOME="$home" entry 'palugada status')" "default status on"
  assert_equals "off" "$(PALUGADA_HOME="$home" entry 'palugada off; palugada status')" "off flips status"
  assert_equals "on" "$(PALUGADA_HOME="$home" entry 'palugada off; palugada on; palugada status')" "on restores"
  local out
  out="$(PALUGADA_HOME="$home" entry 'palugada')"
  assert_contains "usage" "$out" "no args prints usage"
  assert_contains "on" "$out" "usage includes current status"
}

test_source_installs_no_typo_hunter_hook() {
  local out
  out="$(entry 'type -t command_not_found_handle; type -t command_not_found_handler')"
  assert_equals "" "$out" "no command_not_found hook of any kind"
}

test_off_makes_wrapper_silent() {
  local home="$TEST_TMPDIR/home-silent"
  local out
  out="$(PALUGADA_HOME="$home" entry 'palugada off; kelar')"
  assert_equals "CLEARED:" "$out" "off: silent passthrough only"
  out="$(PALUGADA_HOME="$home" entry 'palugada on; kelar')"
  assert_contains "Kelar beresin layar." "$out" "on: meme back"
}

test_source_does_not_change_shell_options() {
  # Final review C2: library yang di-source DILARANG mengubah opsi shell user —
  # errexit/nounset aktif bisa mematikan prompt/completion/script user.
  local out
  out="$(bash -c 'a="$-"; source "'"$REPO"'/palugada.sh" >/dev/null 2>&1; b="$-"; if [ "$a" = "$b" ]; then echo SAME; else echo "CHANGED:$a->$b"; fi')"
  assert_equals "SAME" "$out" "sourcing must not change shell options"
}

run_all_tests
