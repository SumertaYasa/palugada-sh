#!/usr/bin/env bash
# Parser pack YAML → TSV: command<TAB>as<TAB>meme per baris.
# Dipakai oleh: engine/wrappers.sh generator, validator.
# Run: source file ini lalu panggil palugada_parse_packs <pack.yaml>...
set -euo pipefail

# Palugada pack files memakai subset YAML tetap (lihat PRD §4.2):
#   pack:, description:, commands:, lalu per command: nama, as, meme.
# Parser sengaja hanya mengenali subset itu — YAML penuh bukan tujuan.
palugada_parse_packs() {
  awk '
    BEGIN { in_commands = 0; name = ""; as_val = ""; meme_val = "" }

    # komentar & baris kosong diabaikan
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }

    !in_commands && /^commands:/ { in_commands = 1; next }
    !in_commands { next }  # pack:/description: diabaikan

    # nama command baru: indent-2, "nama:"
    /^  [^ ]/ && /^[^#]/ && /^  [A-Za-z0-9_-]+:/ {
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

    function unquote(s) {
      gsub(/^[ \t]+|[ \t]+$/, "", s)
      if (s ~ /^".*"$/) {
        s = unescape(substr(s, 2, length(s) - 2))
      }
      else if (s ~ /^\x27.*\x27$/) {
        s = substr(s, 2, length(s) - 2)
        gsub(/\x27\x27/, "\x27", s)  # YAML: '' = kutip tunggal literal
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
