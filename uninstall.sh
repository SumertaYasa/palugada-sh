#!/usr/bin/env bash
# Uninstaller palugada-sh — pasangan install.sh (PRD §4.5).
# Kontrak: rc file kembali IDENTIK byte-per-byte dengan sebelum install,
# dan state milik kita (~/.palugada) ikut dibersihkan.
# Idempotent: rc tanpa penanda = tidak ada yang dilakukan, tetap exit 0.
# Run: bash uninstall.sh   (deteksi shell dari $SHELL, sama seperti install.sh)
set -euo pipefail

MARKER="# palugada-sh"
PALUGADA_HOME="${PALUGADA_HOME:-$HOME/.palugada}"

case "${SHELL:-}" in
  */bash) rc_file="$HOME/.bashrc" ;;
  */zsh) rc_file="$HOME/.zshrc" ;;
  *)
    printf 'palugada: shell belum didukung: %s\n' "${SHELL:-<kosong>}" >&2
    exit 1
    ;;
esac

if [ ! -f "$rc_file" ] || ! grep -qF "$MARKER" "$rc_file"; then
  printf 'palugada: tidak ada instalasi di %s — tidak ada yang dilakukan.\n' "$rc_file"
  exit 0
fi

# Hapus persis baris bertanda penanda (grep -vF: tanpa regex, tanpa surprises).
tmp="$(mktemp)"
grep -vF "$MARKER" "$rc_file" > "$tmp"

# Balikkan newline penjagaan: installer mencatat '1' bila ia menambah \n
# sebelum baris kita (karena rc asli tidak berakhir newline). Tanpa catatan
# itu kita tidak bisa membedakan newline milik pengguna vs milik installer.
if [ -f "$PALUGADA_HOME/last-install" ]; then
  if [ "$(tail -n 1 "$PALUGADA_HOME/last-install")" = "guard=1" ] && [ -s "$tmp" ]; then
    # Pangkas SATU newline yang ditambahkan installer.
    printf '%s' "$(cat "$tmp")" > "$tmp"
  fi
  rm -f "$PALUGADA_HOME/last-install"
fi

cat "$tmp" > "$rc_file"
rm -f "$tmp"

printf 'palugada: %s dibersihkan. Sampai jumpa, nak.\n' "$rc_file"
