#!/usr/bin/env bash
# Smoke test zsh: palugada.sh harus hidup di zsh juga (README/PRD menjanjikan).
# Final review C3: ${BASH_SOURCE[0]} kosong di zsh → path salah → source gagal.
# Run: bash scripts/test/test_zsh.sh  (SKIP bila zsh tidak terpasang)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

if ! command -v zsh >/dev/null 2>&1; then
  printf 'SKIP: zsh tidak terpasang — leg CI zsh yang menguji ini.\n' >&2
  exit 0
fi

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"

STUB_BIN="$TEST_TMPDIR/bin"
mkdir -p "$STUB_BIN"
cat > "$STUB_BIN/clear" <<'EOF'
#!/usr/bin/env bash
printf 'CLEARED:%s\n' "$*"
EOF
chmod +x "$STUB_BIN/clear"

# zsh -c: source entry point lalu jalankan aksi.
zrun() {
  PATH="$STUB_BIN:$PATH" PALUGADA_HOME="$TEST_TMPDIR/home" zsh -c "
    source '$REPO/palugada.sh'
    $1
  " 2>&1
}

test_zsh_source_defines_wrapper() {
  assert_contains "kelar: function" "$(zrun 'whence -w kelar')" "kelar must be a function in zsh"
}

test_zsh_palugada_command_works() {
  assert_contains "on" "$(zrun 'palugada status')" "palugada status must work in zsh"
}

test_zsh_wrapper_prints_meme() {
  assert_contains "Kelar beresin layar." "$(zrun 'kelar')" "meme must print in zsh"
  assert_contains "CLEARED:" "$(zrun 'kelar')" "real command must run in zsh"
}

test_zsh_off_is_silent() {
  assert_equals "CLEARED:" "$(zrun 'palugada off; kelar')" "off must be silent passthrough in zsh"
}

run_all_tests
