#!/usr/bin/env bash
# Uninstaller palugada-sh — pasangan install.sh (PRD §4.5).
# Kontrak: rc file kembali IDENTIK byte-per-byte dengan sebelum install,
# dan seluruh state milik kita (~/.palugada) ikut dibersihkan ("nol bekas").
# Idempotent: rc tanpa penanda = tidak ada yang dilakukan, tetap exit 0.
# Run: bash uninstall.sh   (deteksi shell dari $SHELL, sama seperti install.sh)
set -euo pipefail

MARKER="# palugada-sh"
state_home="${PALUGADA_HOME:-$HOME/.palugada}"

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

# Hapus persis baris bertanda penanda.
# grep -vF exit 1 saat SEMUA baris tereliminasi — itu bukan error (final review C4):
# rc yang isinya cuma baris kita harus berakhir kosong, bukan bikin script mati.
tmp="$(mktemp)"
grep -vF "$MARKER" "$rc_file" > "$tmp" || [ $? -eq 1 ]

# Balikkan newline penjagaan: installer mencatat 'guard=1' bila ia menambah \n
# sebelum baris kita (karena rc asli tidak berakhir newline).
if [ -f "$state_home/last-install" ] && grep -q '^guard=1$' "$state_home/last-install" && [ -s "$tmp" ]; then
  # Pangkas SATU newline yang ditambahkan installer.
  printf '%s' "$(cat "$tmp")" > "$tmp"
fi

# Final review M2: rc yang DIBUAT oleh installer dan kini kosong → hapus.
if [ ! -s "$tmp" ]; then
  if [ -f "$state_home/last-install" ] && grep -q '^rc_existed=0$' "$state_home/last-install"; then
    rm -f "$rc_file"
  else
    cat "$tmp" > "$rc_file"
  fi
else
  cat "$tmp" > "$rc_file"
fi
rm -f "$tmp"

# Final review I2: seluruh state milik kita ikut dibersihkan.
rm -f "$state_home/status" "$state_home/last-install"
rmdir "$state_home" 2>/dev/null || true

printf 'palugada: %s dibersihkan. Sampai jumpa, nak.\n' "$rc_file"
