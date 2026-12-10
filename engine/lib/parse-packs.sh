#!/usr/bin/env bash
# Parser pack YAML → TSV: command<TAB>as<TAB>meme per baris.
# Dipakai oleh: engine/wrappers.sh generator, validator.
# Run: source file ini lalu panggil palugada_parse_packs <pack.yaml>...
#
# Subset YAML yang dikenali (PRD §4.2): komentar, baris kosong, header
# pack:/description:, lalu blok commands: dengan anak indent-2 (nama) dan
# indent-4 (as:/meme:). Baris lain di dalam blok TIDAK didiamkan — dicetak
# ke stderr sebagai palugada_parse_packs_skip: agar validator menolaknya.
set -uo pipefail

palugada_parse_packs() {
  if [ "$#" -eq 0 ]; then
    printf '%s: butuh minimal satu file pack\n' "${FUNCNAME[0]}" >&2
    return 2
  fi
  # -v sq="'" : kutip tunggal diteruskan sebagai variabel — escape \x27
  # bukan POSIX dan pecah diam-diam di awk macOS (DeepSeek review #4).
  awk -v sq="'" '
    BEGIN { in_commands = 0; name = ""; as_val = ""; meme_val = "" }

    # Reset state per file — tanpa ini, blok commands: file sebelumnya
    # "bocor" ke header file berikutnya (bug multi-file).
    FNR == 1 {
      if (name != "") print name "\t" as_val "\t" meme_val
      in_commands = 0; name = ""; as_val = ""; meme_val = ""
    }

    # komentar & baris kosong diabaikan
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }

    !in_commands && /^commands:/ { in_commands = 1; next }
    !in_commands { next }  # pack:/description: diabaikan

    # nama command baru: indent-2, "nama:"
    /^  [^ ]/ && /^  [A-Za-z0-9_-]+:/ {
      if (name != "") print name "\t" as_val "\t" meme_val
      sub(/^  /, ""); sub(/:.*/, "")
      name = $0; as_val = ""; meme_val = ""
      next
    }

    # field command: indent-4
    /^    as:/ {
      line = $0; sub(/^    as:[ ]*/, "", line)
      as_val = unquote(line); next
    }
    /^    meme:/ {
      line = $0; sub(/^    meme:[ ]*/, "", line)
      meme_val = unquote(line); next
    }

    # DeepSeek #3: baris apa pun di dalam blok yang tidak dikenali —
    # jangan hilang senyap (misal indentasi 4-space konsisten di seluruh pack).
    {
      print "palugada_parse_packs_skip: baris tak dikenal: " $0
      next
    }

    function unquote(s) {
      gsub(/^[ \t]+|[ \t]+$/, "", s)
      if (s ~ /^".*"$/) {
        # kutip-ganda: escape \\ dan \" diproses kiri ke kanan
        s = unescape(substr(s, 2, length(s) - 2))
      }
      else if (s ~ "^" sq ".*" sq "$") {
        # kutip-tunggal YAML: escape = menggandakan kutip (dua kutip jadi satu)
        s = substr(s, 2, length(s) - 2)
        gsub(sq sq, sq, s)
      }
      return s
    }

    # Escape YAML kutip-ganda yang kami dukung: \\ dan \" — diproses kiri ke kanan.
    function unescape(s,  out, c, n) {
      out = ""
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "\\" && i < length(s)) {
          n = substr(s, i + 1, 1)
          if (n == "\\" || n == "\"") { out = out n; i++; continue }
        }
        out = out c
      }
      return out
    }

    END {
      if (name != "") print name "\t" as_val "\t" meme_val
    }
  ' "$@"
}
