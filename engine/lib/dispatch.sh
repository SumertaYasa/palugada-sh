#!/usr/bin/env bash
# Dispatcher wrapper: cetak meme lalu eksekusi command asli (PRD §4.3–4.4).
# Tanpa eval: meme hanya dicetak, args selalu lewat "$@".
# Run: source file ini (switch.sh di-source otomatis di bawah).
set -euo pipefail

if ! type -t palugada_is_off >/dev/null 2>&1; then
  # shellcheck source=switch.sh
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/switch.sh"
fi

# palugada_run <as> <meme> [args...]
#   on : cetak meme ({cmd}/{args} disubstitusi) lalu command asli.
#   off: passthrough sunyi — tanpa output apa pun dari palugada.
# Selalu mengembalikan exit status command asli.
palugada_run() {
  local as_cmd="$1" meme
  shift
  meme="$1"
  shift

  if palugada_is_off; then
    command "$as_cmd" "$@"
    return
  fi

  local line="$meme"
  line="${line//\{cmd\}/$as_cmd}"
  line="${line//\{args\}/$*}"
  printf '%s\n' "$line"

  command "$as_cmd" "$@"
}
