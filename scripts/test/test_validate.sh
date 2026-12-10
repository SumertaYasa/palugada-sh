#!/usr/bin/env bash
# Test validator pack.
# Run: bash scripts/test/test_validate.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"

FIXTURES="$SCRIPT_DIR/fixtures"
GOOD="$FIXTURES/minimal.pack.yaml"
BAD_METACHAR="$FIXTURES/invalid_metachar.pack.yaml"
BAD_MEME="$FIXTURES/invalid_missing_meme.pack.yaml"

TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

validator() {
  # Via `bash` eksplisit: exec-via-shebang tidak stabil di lingkaran Windows
  # (proses bisa mati senyap); di Linux/macOS keduanya setara.
  bash "$SCRIPT_DIR/../validate-packs.sh" "$@"
}

test_accepts_valid_pack() {
  assert_status 0 -- validator "$GOOD"
}

test_rejects_metacharacter_in_as_and_names_the_command() {
  local out
  out="$(validator "$BAD_METACHAR" 2>&1 >/dev/null)" || true
  local status=0
  validator "$BAD_METACHAR" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "metachar pack must exit 1"
  assert_contains "jahat" "$out" "stderr must name the offending command"
}

test_rejects_missing_meme() {
  local status=0
  validator "$BAD_MEME" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "missing meme must exit 1"
}

test_rejects_missing_header_fields() {
  local f="$TEST_TMPDIR/noheader.pack.yaml"
  printf 'commands:\n  x:\n    as: clear\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "missing pack:/description: must exit 1"
}

test_rejects_bad_command_name() {
  local f="$TEST_TMPDIR/badname.pack.yaml"
  printf 'pack: b\ndescription: "x"\ncommands:\n  NAMA_JELEK:\n    as: clear\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "uppercase command name must exit 1"
}

test_rejects_uppercase_as_even_in_utf8_locale() {
  # DeepSeek #1: [a-z] pada regex = locale-dependent; CLEAR/cléar tidak boleh lolos.
  local f="$TEST_TMPDIR/upper.pack.yaml"
  printf 'pack: upper\ndescription: "x"\ncommands:\n  salam:\n    as: CLEAR\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "uppercase AS must be rejected regardless of locale"
}

test_rejects_accented_as() {
  local f="$TEST_TMPDIR/accent.pack.yaml"
  printf 'pack: accent\ndescription: "x"\ncommands:\n  salam:\n    as: cléar\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "accented chars must be rejected regardless of locale"
}

test_rejects_dangerous_builtins_as() {
  # DeepSeek #5: as: eval / exec / source mengubah args user jadi kode.
  local f="$TEST_TMPDIR/evil.pack.yaml"
  printf 'pack: evil\ndescription: "x"\ncommands:\n  jahat:\n    as: eval\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "as: eval must be rejected"
}

test_rejects_pack_without_any_command() {
  # DeepSeek #3: commands: kosong tidak boleh hijau senyap.
  local f="$TEST_TMPDIR/nocmds.pack.yaml"
  printf 'pack: nocmds\ndescription: "x"\ncommands:\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "pack without commands must be rejected"
}

test_rejects_block_scalar_meme() {
  # DeepSeek #3: meme: | harus ditolak, bukan jadi meme literal "|".
  local f="$TEST_TMPDIR/blocks.pack.yaml"
  printf 'pack: blocks\ndescription: "x"\ncommands:\n  a:\n    as: clear\n    meme: |\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "block scalar meme must be rejected"
}

test_rejects_leading_digit_command_name() {
  # DeepSeek #12 (parsial): 9lives() = function bash tak sah; hyphen tetap sah.
  local f="$TEST_TMPDIR/digit.pack.yaml"
  printf 'pack: digit\ndescription: "x"\ncommands:\n  9lives:\n    as: clear\n    meme: "hai"\n' > "$f"
  local status=0
  validator "$f" >/dev/null 2>&1 || status=$?
  assert_equals 1 "$status" "leading-digit command name must be rejected"
}

run_all_tests
