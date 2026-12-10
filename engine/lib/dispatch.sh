#!/usr/bin/env bash
# Dispatcher wrapper: cetak meme lalu eksekusi command asli (PRD §4.3–4.4).
# Tanpa eval: meme hanya dicetak, args selalu lewat "$@".
# Run: source file ini (switch.sh di-source otomatis di bawah).
#
# CATATAN (final review C2): file ini DI-SOURCE ke shell pengguna — dilarang
# memanggil `set` (lihat catatan di switch.sh).

if ! type -t palugada_is_off >/dev/null 2>&1; then
  # shellcheck source=switch.sh
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/switch.sh"
fi

# palugada_run <as> <meme> <meme_after 0|1> [args...]
#   off            : passthrough sunyi — tanpa output apa pun dari palugada.
#   on, meme_after=0: cetak meme ({cmd}/{args} disubstitusi) lalu command asli.
#   on, meme_after=1: command asli DULU, meme sesudahnya (final review I1 —
#                     command penghapus layar seperti `clear` memusnahkan
#                     meme yang dicetak sebelum dia).
# Selalu mengembalikan exit status command asli.
palugada_run() {
  local as_cmd="$1" meme after
  shift
  meme="$1"
  shift
  after="${1:-0}"
  shift

  if palugada_is_off; then
    command "$as_cmd" "$@"
    return
  fi

  local line="$meme"
  line="${line//\{cmd\}/$as_cmd}"
  line="${line//\{args\}/$*}"

  if [ "$after" = "1" ]; then
    local rc=0
    command "$as_cmd" "$@"
    rc=$?
    printf '%s\n' "$line"
    return "$rc"
  fi

  printf '%s\n' "$line"
  command "$as_cmd" "$@"
}
