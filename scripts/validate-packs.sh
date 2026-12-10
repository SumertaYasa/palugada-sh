#!/usr/bin/env bash
# Validator pack palugada-sh: periksa skema & keamanan kamus YAML.
# Run: scripts/validate-packs.sh packs/*.pack.yaml
# Exit 0 = semua valid; exit 1 = ada pelanggaran (dicetak ke stderr).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../engine/lib/parse-packs.sh
source "$SCRIPT_DIR/../engine/lib/parse-packs.sh"

if [ $# -eq 0 ]; then
  echo "usage: validate-packs.sh <pack.yaml>..." >&2
  exit 2
fi

errors=0
report() {
  printf 'INVALID %s: %s\n' "$1" "$2" >&2
  errors=$((errors + 1))
}

for pack in "$@"; do
  if [ ! -f "$pack" ]; then
    report "$pack" "file tidak ada"
    continue
  fi

  # Header wajib: pack, description, commands
  grep -q '^pack:' "$pack" || report "$pack" "field 'pack:' wajib ada"
  grep -q '^description:' "$pack" || report "$pack" "field 'description:' wajib ada"
  grep -q '^commands:' "$pack" || report "$pack" "field 'commands:' wajib ada"

  # Per-command: nama, as, meme
  while IFS=$'\t' read -r cmd as_val meme; do
    case "$cmd" in
      *[!a-z0-9-]* | "" | -*)
        report "$pack" "nama command tidak sah: '$cmd' (harus ^[a-z0-9][a-z0-9-]*\$)"
        continue
        ;;
    esac
    # 'as' wajib SATU KATA dari kelas [a-z0-9_-] — di-anchoring dengan regex,
    # karena glob `[a-z][a-z0-9_-]*` diam-diam mengizinkan teks apa pun setelahnya
    # (bintang glob menutup sisa string) — celah injeksi.
    [[ "$as_val" =~ ^[a-z][a-z0-9_-]*$ ]] || report "$pack" "command '$cmd': 'as' tidak sah: '$as_val' (harus satu kata command dasar, tanpa path/metacharacter)"
    [ -n "$meme" ] || report "$pack" "command '$cmd': 'meme' wajib non-kosong"
  done < <(palugada_parse_packs "$pack")
done

if [ "$errors" -gt 0 ]; then
  printf '%d pelanggaran ditemukan.\n' "$errors" >&2
  exit 1
fi
