#!/usr/bin/env bash
# Installer palugada-sh (PRD §4.5).
# Aturan mengikat:
#   - HANYA menambah SATU baris source ke rc file, dan baris itu
#     DITAMPILKAN ke layar sebelum ditulis — tanpa penulisan diam-diam.
#   - Idempotent: baris yang identik tidak pernah ditulis dua kali.
# Run: bash install.sh   (deteksi shell dari $SHELL)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MARKER="# palugada-sh"

case "${SHELL:-}" in
  */bash) rc_file="$HOME/.bashrc" ;;
  */zsh) rc_file="$HOME/.zshrc" ;;
  *)
    printf 'palugada: shell belum didukung: %s\n' "${SHELL:-<kosong>}" >&2
    printf 'palugada: saat ini bash dan zsh saja (PRD v1). Buka issue kalau mau nambah.\n' >&2
    exit 1
    ;;
esac

line="[ -f \"$REPO_DIR/palugada.sh\" ] && source \"$REPO_DIR/palugada.sh\"  $MARKER"

printf 'palugada: mau menambahkan baris berikut ke %s:\n' "$rc_file"
printf '  %s\n' "$line"

if [ -f "$rc_file" ] && grep -qxF "$line" "$rc_file"; then
  printf 'palugada: baris sudah ada — tidak ada yang ditulis. (idempotent)\n'
  exit 0
fi

# Penjagaan newline: rc tanpa newline di akhir tidak boleh menyatu dengan baris kita.
# Konteks pemulihan untuk uninstall (final review C4/M1/M2): path rc, apakah
# rc sudah ada sebelumnya, dan apakah guard newline ditambahkan.
state_home="${PALUGADA_HOME:-$HOME/.palugada}"
mkdir -p "$state_home"

if [ -f "$rc_file" ]; then rc_existed=1; else rc_existed=0; fi

guard=0
if [ -f "$rc_file" ] && [ -s "$rc_file" ] && [ "$(tail -c 1 "$rc_file" | od -An -c | tr -d ' \n')" != "\n" ]; then
  printf '\n' >> "$rc_file"
  guard=1
fi

printf '%s\n' "$line" >> "$rc_file"
{
  printf 'rc=%s\n' "$rc_file"
  printf 'guard=%s\n' "$guard"
  printf 'rc_existed=%s\n' "$rc_existed"
} > "$state_home/last-install"

printf 'palugada: terpasang. Buka terminal baru, atau: source %s\n' "$rc_file"
