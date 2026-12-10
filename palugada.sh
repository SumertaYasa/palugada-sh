#!/usr/bin/env bash
# palugada-sh entry point — satu-satunya file yang di-source dari rc pengguna.
# installer menambahkan baris: [ -f ".../palugada.sh" ] && source ".../palugada.sh"
#
# Ini file kecil dengan tanggung jawab besar: memuat engine + wrapper,
# dan TIDAK MEMASANG hook command_not_found apa pun (PRD §4.3 — kata kunci
# terdaftar saja; command tak dikenal lewat begitu saja).

# Final review C3: BASH_SOURCE tak ada di zsh — pakai fallback $0 (di zsh asli,
# $0 = path script saat di-source). Bentuk ini valid & benar di bash dan zsh.
PALUGADA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

# shellcheck source=engine/lib/switch.sh
source "$PALUGADA_ROOT/engine/lib/switch.sh"
# shellcheck source=engine/lib/dispatch.sh
source "$PALUGADA_ROOT/engine/lib/dispatch.sh"
# shellcheck source=engine/wrappers.sh
source "$PALUGADA_ROOT/engine/wrappers.sh"
unset PALUGADA_ROOT

palugada() {
  case "${1:-}" in
    on) palugada_set on ;;
    off) palugada_set off ;;
    status) palugada_status ;;
    *)
      printf 'palugada — "apa lu mau, gua ada"\n'
      printf 'usage: palugada {on|off|status}   (status sekarang: %s)\n' "$(palugada_status)"
      ;;
  esac
}

# dipanggil-emak: help ala pack disuruh-emak.
# Bukan entry pack (lihat komentar di packs/disuruh-emak.pack.yaml) —
# 'as' wajib command dasar, jadi ia function bawaan entry point ini.
dipanggil-emak() {
  palugada "$@"
}
