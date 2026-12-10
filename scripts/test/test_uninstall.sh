#!/usr/bin/env bash
# Test uninstall.sh: rc kembali IDENTIK byte-per-byte (PRD §4.5: "tanpa bekas").
# Run: bash scripts/test/test_uninstall.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Setup: rc TANPA newline di akhir (kasus tersulit roundtrip).
setup_and_install() {
  local home="$TEST_TMPDIR/home-$1"
  mkdir -p "$home"
  printf 'echo hi' > "$home/.zshrc"
  ( cd "$REPO" && HOME="$home" SHELL="/bin/zsh" bash install.sh ) >/dev/null 2>&1
  printf '%s' "$home"
}

uninstall_in() {
  ( cd "$REPO" && HOME="$1" SHELL="/bin/zsh" bash uninstall.sh ) >/dev/null 2>&1
}

test_roundtrip_restores_rc_byte_identical() {
  local home before
  home="$(setup_and_install a)"
  before="$TEST_TMPDIR/rc-before-$FUNCNAME"
  # 'before' = isi rc SEBELUM install: 'echo hi' tanpa newline.
  printf 'echo hi' > "$before"
  uninstall_in "$home"
  assert_status 0 -- cmp -s "$before" "$home/.zshrc"
}

test_uninstall_twice_still_ok() {
  local home
  home="$(setup_and_install b)"
  uninstall_in "$home"
  local status=0
  uninstall_in "$home" || status=$?
  assert_equals 0 "$status" "second uninstall must exit 0 (idempotent)"
}

test_rc_without_marker_is_untouched() {
  local home="$TEST_TMPDIR/home-c"
  mkdir -p "$home"
  printf 'alias ll="ls -la"\n' > "$home/.zshrc"
  local before="$TEST_TMPDIR/rc-untouched"
  cp "$home/.zshrc" "$before"
  uninstall_in "$home"
  assert_status 0 -- cmp -s "$before" "$home/.zshrc"
}

run_all_tests
