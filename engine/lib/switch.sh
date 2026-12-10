#!/usr/bin/env bash
# Saklar global palugada: satu file bendera untuk semua pack (PRD §4.4).
# Run: source file ini lalu panggil palugada_set / palugada_is_off / palugada_status.
#
# CATATAN (final review C2): file ini DI-SOURCE ke shell pengguna — dilarang
# memanggil `set` di sini: itu mengubah opsi shell interaktif user (errexit/
# nounset bocor, prompt/completion/script user bisa rusak). `set -euo pipefail`
# hanya untuk script berdiri sendiri (install/uninstall/validator/tests).

palugada_flag_file() {
  printf '%s/status\n' "${PALUGADA_HOME:-$HOME/.palugada}"
}

palugada_set() {
  local value="${1:-}"
  case "$value" in
    on | off) : ;;
    *)
      printf "palugada: nilai tidak sah '%s' (pakai: on | off)\n" "$value" >&2
      return 1
      ;;
  esac
  mkdir -p "$(dirname "$(palugada_flag_file)")"
  printf '%s\n' "$value" > "$(palugada_flag_file)"
}

# Exit 0 hanya bila bendera tertulis 'off'; file tidak ada / rusak = on.
palugada_is_off() {
  local flag
  flag="$(palugada_flag_file)"
  [ -f "$flag" ] && [ "$(<"$flag")" = "off" ]
}

palugada_status() {
  if palugada_is_off; then
    printf 'off\n'
  else
    printf 'on\n'
  fi
}
