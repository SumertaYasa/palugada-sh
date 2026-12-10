#!/usr/bin/env bash
# Test parser pack YAML → TSV.
# Run: bash scripts/test/test_parser.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=framework.sh
source "$SCRIPT_DIR/framework.sh"
# shellcheck source=../../engine/lib/parse-packs.sh
source "$SCRIPT_DIR/../../engine/lib/parse-packs.sh"

FIXTURE="$SCRIPT_DIR/fixtures/minimal.pack.yaml"
TAB="$(printf '\t')"

# TEST_TMPDIR disediakan test ini sendiri (framework tidak menyediakannya).
TEST_TMPDIR="$(new_tmpdir)"
trap 'rm -rf "$TEST_TMPDIR"' EXIT

test_parses_two_commands_into_exact_tsv() {
  local out
  out="$(palugada_parse_packs "$FIXTURE")"
  local expected
  expected="$(printf 'kelar\tclear\tKelar beresin layar.\t0\ncelar\tclear\tCelar? Maksud lu %s? Sama-sama, nak. ({args})\t0' "'kelar'")"
  assert_equals "$expected" "$out" "parser must emit exact TSV lines (4 fields)"
}

test_ignores_comments_blank_lines_and_header() {
  # Output hanya berisi baris command — tidak ada 'pack:', 'description:', atau '#'.
  local out
  out="$(palugada_parse_packs "$FIXTURE")"
  assert_equals 2 "$(printf '%s\n' "$out" | wc -l)" "exactly two command lines"
  # DeepSeek #6: uji di shell yang sama — bash -c tidak melihat fungsi lokal.
  # status 1 = ada baris header/komentar yang bocor ke TSV (harusnya 0).
  # grep di-input lewat herestring, bukan pipe (SC2337: race di pipefail).
  local status=0
  grep -q -e '^#' -e '^pack:' -e '^description:' <<< "$out" && status=1
  assert_equals 0 "$status" "no header or comment lines in TSV output"
}

test_multiple_files_emitted_in_order() {
  local out
  out="$(palugada_parse_packs "$FIXTURE" "$FIXTURE")"
  assert_equals 4 "$(printf '%s\n' "$out" | wc -l)" "two files → four command lines"
  assert_equals "kelar${TAB}clear${TAB}Kelar beresin layar.${TAB}0" "$(printf '%s\n' "$out" | head -1)" "first line of first file"
}

test_meme_with_quotes_and_backslash_preserved_raw() {
  local f="$TEST_TMPDIR/raw.pack.yaml"
  printf 'pack: raw\ndescription: "x"\ncommands:\n  q:\n    as: true\n    meme: "Dia bilang \\"halo\\\\\\" terus."\n' > "$f"
  local out
  out="$(palugada_parse_packs "$f")"
  assert_equals "q$(printf '\t')true$(printf '\t')Dia bilang \"halo\\\" terus.$(printf '\t')0" "$out" "quotes and backslash preserved raw"
}

test_parser_emits_meme_after_field() {
  # Final review I1: field opsional meme_after (default 0) — meme dicetak
  # SETELAH command (untuk command penghapus layar seperti clear).
  local f="$TEST_TMPDIR/after.pack.yaml"
  printf 'pack: a\ndescription: "x"\ncommands:\n  kelar:\n    as: clear\n    meme: "Kelar beresin layar."\n    meme_after: true\n' > "$f"
  local out
  out="$(palugada_parse_packs "$f")"
  assert_equals "$(printf 'kelar\tclear\tKelar beresin layar.\t1')" "$out" "meme_after: true must emit 1 as 4th field"
  local out2
  out2="$(palugada_parse_packs "$FIXTURE")"
  local last_field
  last_field="$(printf '%s\n' "$out2" | head -1 | cut -f4)"
  assert_equals "0" "$last_field" "missing meme_after must default to 0"
}

run_all_tests
