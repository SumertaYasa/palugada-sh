#!/usr/bin/env bash
# Test install.sh: satu baris source, terlihat sebelum ditulis, idempotent.
# Run: bash scripts/test/test_install.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"

# HOME tmp berisi rc zsh TANPA newline di akhir — jebakan klasik installer.
setup_home() {
  local home="$TEST_TMPDIR/home-$1"
  mkdir -p "$home"
  printf 'echo hi' > "$home/.zshrc"
  printf '%s' "$home"
}

install_with() {
  local home="$1" shell_path="$2"
  ( cd "$REPO" && HOME="$home" SHELL="$shell_path" bash install.sh ) >/dev/null 2>&1
}

count_marker() {
  grep -c '# palugada-sh' "$HOME_RC" || true
}

HOME_RC=""

test_installs_exactly_one_source_line() {
  local home
  home="$(setup_home a)"
  HOME_RC="$home/.zshrc"
  install_with "$home" "/bin/zsh"
  assert_equals 1 "$(count_marker)" "exactly one palugada line after install"
  assert_contains "echo hi" "$(cat "$HOME_RC")" "existing rc content preserved"
}

test_second_install_is_idempotent() {
  local home
  home="$(setup_home b)"
  HOME_RC="$home/.zshrc"
  install_with "$home" "/bin/zsh"
  install_with "$home" "/bin/zsh"
  assert_equals 1 "$(count_marker)" "double install still one line"
}

test_untouched_rc_gets_leading_newline() {
  # rc lama tidak berakhir \n → installer menambah \n sebelum baris kita,
  # agar `echo hi` dan baris source tidak menempel.
  local home
  home="$(setup_home c)"
  HOME_RC="$home/.zshrc"
  install_with "$home" "/bin/zsh"
  assert_contains "hi
" "$(cat "$HOME_RC")" "newline guard: original line terminated"
  local line
  line="$(grep '# palugada-sh' "$HOME_RC")"
  assert_contains "source" "$line" "marker line is a source line"
}

test_unknown_shell_fails_cleanly() {
  local home
  home="$(setup_home d)"
  local status=0
  ( cd "$REPO" && HOME="$home" SHELL="/usr/bin/fish" bash install.sh ) >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "unknown shell exits 1"
  assert_equals "echo hi" "$(cat "$home/.zshrc")" "unknown shell must not touch rc"
}

run_all_tests
