#!/usr/bin/env bash
# Validator pack palugada-sh: periksa skema & keamanan kamus YAML.
# Run: scripts/validate-packs.sh packs/*.pack.yaml
# Exit 0 = semua valid; exit 1 = ada pelanggaran (dicetak ke stderr).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../engine/lib/parse-packs.sh
source "$SCRIPT_DIR/../engine/lib/parse-packs.sh"

# DeepSeek review #1: [a-z] pada regex & awk bersifat locale-dependent —
# di en_US.UTF-8, CLEAR dan cléar lolos. Kunci ke C agar invariant deterministik.
export LC_ALL=C

if [ $# -eq 0 ]; then
  echo "usage: validate-packs.sh <pack.yaml>..." >&2
  exit 2
fi

# Final review I5: PRD §5.2 = ALLOWLIST ("command dasar yang diizinkan"),
# bukan denylist — permukaan tertutup, bukan daftar larangan yang bocor.
# Menambah command dasar baru = perubahan eksplisit lewat PR.
PALUGADA_ALLOWED_AS=" clear mkdir touch rmdir sleep true false wait"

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

  # Parser dipanggil SEKALI ke file sementara (DeepSeek #2: rc parser tidak
  # boleh dibuang — parser gagal / menandai baris = pack tidak lolos).
  parse_out="$(mktemp)"
  parse_err="$(mktemp)"
  parse_status=0
  palugada_parse_packs "$pack" > "$parse_out" 2> "$parse_err" || parse_status=$?
  if [ "$parse_status" -ne 0 ]; then
    report "$pack" "gagal mem-parse (parser exit $parse_status)"
  elif [ -s "$parse_err" ]; then
    # Baris tak dikenal di blok commands (mis. indentasi salah) —
    # jangan biarkan hilang senyap (DeepSeek #3).
    while IFS= read -r skipped; do
      report "$pack" "$skipped"
    done < "$parse_err"
  fi
  if [ ! -s "$parse_out" ]; then
    report "$pack" "tidak ada command sama sekali (blok 'commands:' kosong atau salah format)"
  fi

  # Per-command: nama, as, meme, meme_after
  while IFS=$'\t' read -r cmd as_val meme after; do
    case "$cmd" in
      *[!a-z0-9-]* | "" | [0-9]*)
        report "$pack" "nama command tidak sah: '$cmd' (harus ^[a-z][a-z0-9-]*\$ — huruf di depan, tanpa angka depan)"
        continue
        ;;
    esac
    # 'as' wajib SATU KATA huruf-kecil diawali huruf — anchored regex (glob
    # `[a-z][a-z0-9_-]*` diam-diam mengizinkan teks apa pun setelahnya) —
    # lalu WAJIB ada di allowlist (PRD §5.2).
    if [[ ! "$as_val" =~ ^[a-z][a-z0-9_-]*$ ]]; then
      report "$pack" "command '$cmd': 'as' tidak sah: '$as_val' (harus satu kata command dasar, tanpa path/metacharacter)"
    elif [[ " $PALUGADA_ALLOWED_AS " != *" $as_val "* ]]; then
      report "$pack" "command '$cmd': 'as' tidak ada di allowlist: '$as_val' (yang diizinkan:$PALUGADA_ALLOWED_AS)"
    fi
    [ -n "$meme" ] || report "$pack" "command '$cmd': 'meme' wajib non-kosong"
    case "${after:-0}" in
      0 | 1) : ;;
      *)
        report "$pack" "command '$cmd': 'meme_after' tidak sah: '$after' (pakai true/false)"
        ;;
    esac
    # DeepSeek #3: meme berupa block scalar YAML (|, >, |-, >-) tidak sah.
    case "$meme" in
      "|" | ">" | "|-" | ">-")
        report "$pack" "command '$cmd': 'meme' berupa block scalar YAML ('$meme') — tulis punchline dalam satu baris"
        ;;
    esac
  done < "$parse_out"

  rm -f "$parse_out" "$parse_err"
done

if [ "$errors" -gt 0 ]; then
  printf '%d pelanggaran ditemukan.\n' "$errors" >&2
  exit 1
fi
