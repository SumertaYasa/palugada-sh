# palugada-sh v1 (SLC) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** CLI meme bahasa Indonesia pure-Bash yang menyadap command terdaftar dari kamus YAML, dengan saklar global `palugada on/off` dan install/uninstall yang meninggalkan nol bekas.

**Architecture:** Kamus YAML (satu file per pack) dipisah total dari engine pure Bash. Parser awk membaca pack menjadi TSV; generator mengubah TSV menjadi file `engine/wrappers.sh` yang di-commit (runtime bebas `eval`); dispatcher menjalankan meme lalu command asli via `command`. Saklar membaca satu file bendera `~/.palugada/status`.

**Tech Stack:** Bash 3.2+, zsh 5+ (target), awk/grep/sed POSIX, GitHub Actions.

**Spec:** [`PRD.md`](../../../PRD.md) + [`AGENTS.md`](../../../AGENTS.md) di root repo.

## Global Constraints

- Pure Bash + utilitas POSIX (`awk`, `grep`, `sed`). Dilarang Node/Python/Go/yq/jq.
- Dilarang `eval` pada input dinamis, di mana pun, termasuk di generator.
- Semua script: shebang `#!/usr/bin/env bash`, `set -euo pipefail`, ShellCheck lulus tanpa warning.
- Semua ekspansi variabel di-quote (`"$var"`, `"$@"`).
- Fungsi internal engine berprefix `palugada_`.
- State hanya boleh di folder repo + `${PALUGADA_HOME:-$HOME/.palugada}/`.
- Mode `off` = passthrough sunyi; dilarang mencetak apa pun.
- Kompatibel bash 3.2+ (macOS) dan zsh 5+; test berjalan di keduanya.
- Test framework ringan buatan sendiri, tanpa dependensi, di `scripts/test/`.

## Review Focus

1. **Meme mengandung `"` atau `\`** — harus tercetak persis, tidak merusak file yang di-generate maupun output. (Task 5, test generator-escape & print.)
2. **Argumen dengan spasi/kutip** (mis. `siapin-piring "nama folder"`) — diteruskan utuh ke command asli. (Task 5, test dispatcher.)
3. **rc file tanpa newline di akhir** — install lalu uninstall harus mengembalikan file byte-per-byte. (Task 7 & 8, test roundtrip.)
4. **Pengguna punya alias/function sendiri dengan nama sama** — wrapper memakai `command` sehingga tidak rekursi dan tidak menimpa milik pengguna saat `off`. (Task 5.)
5. **Command tak terdaftar** (mis. `clera`) — lewat begitu saja, shell yang menyapa. (Task 6, test entry point tidak memasang hook `command_not_found`.)

---

### Task 0: Fondasi repo

**Files:**
- Create: `.gitignore`
- Commit: `PRD.md`, `AGENTS.md`, `docs/superpowers/plans/2026-12-10-palugada-sh-v1.md`

**Interfaces:**
- Produces: Repo dengan riwayat bersih — dokumen desain ter-commit sebelum satu baris kode pun, `.gitignore` siap (abaikan `*.log`, `tmp/`, artefak editor).

- [ ] **Step 1: Tulis `.gitignore`** — minimal: `*.log`, `tmp/`, `.DS_Store`, `*.swp`.

- [ ] **Step 2: Commit dokumen desain** — Run: `git add .gitignore PRD.md AGENTS.md docs/ && git commit -m "docs: PRD, AGENTS rules, and v1 implementation plan"` → Expected: working tree bersih.

- [ ] **Step 3: Verifikasi** — Run: `git log --oneline` → Expected: commit `docs:` di atas `Initial commit`.

### Task 1: Test framework

**Files:**
- Create: `scripts/test/framework.sh`
- Test: `scripts/test/test_framework.sh`

**Interfaces:**
- Produces (dipakai semua task berikutnya): `assert_equals <expected> <actual> <label>`, `assert_contains <needle> <haystack> <label>`, `assert_status <expected_code> -- <cmd...>`, `new_tmpdir` (echo path tmp baru), dan `run_all_tests` (menjalankan semua fungsi `test_*` di file pemanggil, keluar non-zero bila ada yang gagal, mencetak ringkasan `N passed, M failed`).

- [ ] **Step 1: Tulis test yang gagal** — `scripts/test/test_framework.sh` menguji: `assert_equals` lolos pada 2 string sama, `run_all_tests` exit non-zero saat ada fungsi `test_*` yang gagal, `new_tmpdir` menghasilkan path yang ada.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_framework.sh` → Expected: FAIL / error file tidak ada.

- [ ] **Step 3: Implementasi `scripts/test/framework.sh`** — Helpers assertion murni bash (`[[ ]]`, counter `PASS`/`FAIL`), `run_all_tests` iterasi via `declare -F test_ | cut -d' ' -f3`. Tidak ada dependensi.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_framework.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: minimal test framework"`

### Task 2: Parser pack YAML → TSV

**Files:**
- Create: `engine/lib/parse-packs.sh`
- Test: `scripts/test/test_parser.sh`
- Fixture: `scripts/test/fixtures/minimal.pack.yaml`

**Interfaces:**
- Consumes: `assert_*` dari Task 1.
- Produces: `palugada_parse_packs <pack.yaml>...` — mencetak ke stdout satu baris per command, format `command<TAB>as<TAB>meme` (dari semua file argumen, berurutan). Baris kosong/komentar diabaikan. `meme` dipertahankan mentah (termasuk `"` dan `\`).

- [ ] **Step 1: Tulis test gagal** — Fixture berisi 2 command (satu tanpa kutip, satu `meme` berkutip dan memuat `{args}`) + komentar. Test: output = 2 baris TSV persis, komentar terabaikan.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_parser.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — `palugada_parse_packs` memakai SATU proses awk dengan mesin state sederhana: sebelum `commands:` baca `pack:`/`description:` (abaikan); setelahnya, baris ber-indent-2 tanpa `as:`/`meme:` = nama command baru; `as:`/`meme:` mengisi field command terakhir; baris `as`/`meme` di-trim dan dibuang kutip pembungkusnya. Output TSV via `printf "%s\t%s\t%s\n"`.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_parser.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: yaml pack parser emitting TSV"`

### Task 3: Validator pack (`scripts/validate-packs.sh`)

**Files:**
- Create: `scripts/validate-packs.sh`
- Test: `scripts/test/test_validate.sh`
- Fixture: `scripts/test/fixtures/invalid_metachar.pack.yaml`, `invalid_missing_meme.pack.yaml`

**Interfaces:**
- Consumes: `palugada_parse_packs` (Task 2) untuk pemeriksaan per-field.
- Produces: `validate-packs.sh packs/*.pack.yaml` — exit 0 bila semua valid; exit 1 dengan daftar pelanggaran ke stderr. Aturan: nama command cocok `^[a-z0-9][a-z0-9-]*$`; `as` cocok `^[a-z][a-z0-9_-]*$` (satu kata, tanpa path/metacharacter `;|&$\`><*?~#(){}[]`); `meme` wajib ada (boleh kosong isinya? — tidak, wajib non-kosong); `pack` & `description` wajib ada.

- [ ] **Step 1: Tulis test gagal** — Pack valid → exit 0; pack dengan `as: "rm -rf $HOME"` → exit 1 dan stderr menyebut nama command; pack tanpa `meme` → exit 1.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_validate.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — Loop per file: cek header (`pack:`, `description:`, `commands:` ada), lalu loop hasil parser memvalidasi regex di atas. Kumpulkan error, cetak semua di akhir.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_validate.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: pack validator blocking metacharacters in 'as'"`

### Task 4: Saklar `palugada on/off/status`

**Files:**
- Create: `engine/lib/switch.sh`
- Test: `scripts/test/test_switch.sh`

**Interfaces:**
- Consumes: `assert_*` (Task 1).
- Produces: `palugada_set <on|off>` (menulis `on`/`off` ke `${PALUGADA_HOME:-$HOME/.palugada}/status`), `palugada_is_off` (exit 0 hanya bila isi file = `off`; file tidak ada = dianggap `on`), `palugada_status` (mencetak `on`/`off`). `PALUGADA_HOME` harus dihormati agar test terisolasi.

- [ ] **Step 1: Tulis test gagal** — Dengan `PALUGADA_HOME=$(new_tmpdir)`: default = `on` (status file belum ada); `palugada_set off` → `palugada_is_off` exit 0 dan `palugada_status` = `off`; `palugada_set on` → kembali.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_switch.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — Flag file dibaca dengan `[[ "$(<"$flag")" == "off" ]]`; mkdir -p sebelum tulis; nilai selain `on|off` ditolak dengan exit 1.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_switch.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: global on/off switch via flag file"`

### Task 5: Dispatcher + generator wrapper

**Files:**
- Create: `engine/lib/dispatch.sh`, `scripts/generate-wrappers.sh`
- Create (generated & committed): `engine/wrappers.sh`
- Test: `scripts/test/test_dispatch.sh`, `scripts/test/test_generate.sh`

**Interfaces:**
- Consumes: `palugada_is_off` (Task 4); output TSV parser (Task 2).
- Produces:
  - `palugada_run <as> <meme> [args...]` — bila `palugada_is_off`: `command "$as" "$@"` (sunyi). Bila on: cetak meme (substitusi `{cmd}`→`$as`, `{args}`→`"$*"` via `${meme//...}`, `printf '%s\n'` — tanpa eval) lalu `command "$as" "$@"`. Selalu mengembalikan exit status command asli.
  - `scripts/generate-wrappers.sh <pack.yaml>... > engine/wrappers.sh` — mengubah TSV parser menjadi definisi function `nama() { palugada_run <as> '<meme>' "$@"; }`, dengan escape `\`→`\\` dan `'`→`'\''` pada meme. Header file: komentar AUTO-GENERATED + `source` absolut-guard `lib/dispatch.sh` (relatif `BASH_SOURCE`).

- [ ] **Step 1: Tulis test gagal (dispatch)** — Buat stub executable `clear` di tmpdir yang mencetak `CLEARED:$@`; `PATH` diarahkan ke sana. Test: on → stdout berisi meme lalu `CLEARED:`; off → hanya `CLEARED:` (tanpa teks lain, `palugada_is_off`); argumen `"dua kata"` diteruskan utuh; exit status command asli diteruskan (stub exit 3 → `palugada_run` exit 3).

- [ ] **Step 2: Tulis test gagal (generate)** — Dari fixture Task 2 (meme berkutip/berbackslash): output generator dapat di-`source` tanpa error, function `kelar` terdefinisi, dan meme berkutip tercetak persis saat dipanggil.

- [ ] **Step 3: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_dispatch.sh && bash scripts/test/test_generate.sh` → Expected: FAIL.

- [ ] **Step 4: Implementasi keduanya** — `dispatch.sh` murni bash + `command` builtin. Generator: loop TSV, tulis definisi function dengan escape 2 karakter di atas, tulis sekali ke stdout (redirect di luar script agar test mudah).

- [ ] **Step 5: Jalankan, pastikan lulus** — Run: kedua test file → Expected: PASS.

- [ ] **Step 6: Commit** — `git commit -m "feat: eval-free dispatcher and wrapper generator"`

### Task 6: Entry point `palugada.sh`

**Files:**
- Create: `palugada.sh`
- Test: `scripts/test/test_entry.sh`

**Interfaces:**
- Consumes: `switch.sh`, `wrappers.sh` (Task 4–5).
- Produces: File yang di-`source` dari rc pengguna. Saat di-source: mendefinisikan semua wrapper dari `engine/wrappers.sh` + function `palugada` (subcommand `on|off|status`, tanpa argumen → cetak usage + `palugada status`). Tidak memasang hook `command_not_found` (assert pada test: setelah source, `command_not_found_handle`/`_handler` tidak terdefinisi).

- [ ] **Step 1: Tulis test gagal** — Di bash subshell dengan `PALUGADA_HOME` tmp (pack belum ada di task ini, jadi `engine/wrappers.sh` masih kosong — buat stub wrappers tmp untuk test): source `palugada.sh` dari stub; function wrapper stub terdefinisi; `palugada status` mencetak `on`; `palugada off` mengubah perilaku stub; `type -t command_not_found_handle` kosong (tidak ada hook penebak).

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_entry.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — `source` 3 file engine dengan path relatif `BASH_SOURCE[0]`; function `palugada` mem-parse `$1` dan memanggil `palugada_set`/`palugada_status`.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_entry.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: palugada.sh entry point sourcing engine and wrappers"`

### Task 7: `install.sh`

**Files:**
- Create: `install.sh`
- Test: `scripts/test/test_install.sh`

**Interfaces:**
- Consumes: `palugada.sh` (Task 6).
- Produces: Installer yang: (a) deteksi shell dari `$SHELL` (bash→`.bashrc`, zsh→`.zshrc`; lainnya → pesan error exit 1), (b) menghitung baris `[ -f "$PALUGADA_DIR/palugada.sh" ] && source "$PALUGADA_DIR/palugada.sh"  # palugada-sh` dengan `PALUGADA_DIR` absolut, (c) **mencetak baris + file tujuan ke layar sebelum menulis**, (d) menulis hanya bila baris yang identik persis belum ada (`grep -qxF` — idempotent), (e) append diikuti penjagaan newline (bila rc tidak berakhir `\n`, tambahkan `\n` dulu sebelum baris).

- [ ] **Step 1: Tulis test gagal** — rc tmp tanpa newline di akhir: jalankan installer dengan `SHELL=/bin/zsh HOME=<tmp>`; assert baris source ada tepat satu; jalankan dua kali → tetap satu; jalankan uninstall (Task 8) → file rc byte-per-byte identik dengan sebelum install (`cmp`).

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_install.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — Sesuai (a)–(e); semua tulisan ke rc lewat `printf` yang di-echo dulu.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_install.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: idempotent installer writing one visible source line"`

### Task 8: `uninstall.sh`

**Files:**
- Create: `uninstall.sh`
- Test: `scripts/test/test_uninstall.sh`

**Interfaces:**
- Consumes: format baris yang sama dengan Task 7 (deteksi via komentar penanda `# palugada-sh`).
- Produces: Menghapus persis baris bertanda itu (dan newline yang diberishkan Task 7 bila rc menjadi kosong), memverifikasi, mencetak hasil. Exit 0 bahkan bila baris tidak ditemukan (idempotent).

- [ ] **Step 1: Tulis test gagal** — Skenario sama dengan test install (roundtrip `cmp` byte-per-byte, termasuk kasus rc tanpa newline akhir); uninstall dua kali → exit 0.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_uninstall.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi** — `grep -vF` baris penanda → tulis ke file sementara → `mv`. Jaga newline: bila sebelum install rc tidak berakhir `\n` dan kini berakhir `\n` karena baris kita, pangkas.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_uninstall.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: clean uninstall restoring rc byte-identical"`

### Task 9: Isi pack `disuruh-emak` & `tongkrongan`

**Files:**
- Create: `packs/disuruh-emak.pack.yaml`, `packs/tongkrongan.pack.yaml`
- Regenerate: `engine/wrappers.sh`
- Test: `scripts/test/test_packs.sh`

**Interfaces:**
- Consumes: validator (Task 3), generator (Task 5).
- Produces: Konten MVP. `disuruh-emak` minimal: `kelar`/`celar`→`clear` (dengan punchline asal-usul "celar"), `siapin-piring`→`mkdir`, `dipanggil-emak`→`palugada-help`* (lihat catatan). `tongkrongan` minimal 4 command seeds: `ngopi`→`sleep`, `mantap`→`true`, `zonk`→`false`, `antri`→`wait`. Semua punchline bahasa Indonesia natural, placeholder `{args}` bila relevan. (*`dipanggil-emak` sebagai help: `as` harus command dasar — gunakan `palugada` tanpa argumen sebagai usage, jadi `as: palugada` **tidak** memenuhi validator; keputusan: `dipanggil-emak` adalah function bawaan entry point, bukan entry pack — didefinisikan di `palugada.sh`, dicetak usage `palugada`. Catat ini di file pack sebagai komentar.)

- [ ] **Step 1: Tulis test gagal** — `validate-packs.sh packs/*.pack.yaml` exit 0; generator berjalan tanpa error; jumlah baris TSV = jumlah command yang diharapkan (8+); setiap wrapper function hasil generate terdefinisi saat di-source.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_packs.sh` → Expected: FAIL (pack belum ada).

- [ ] **Step 3: Tulis kedua YAML, jalankan validator & generator** — `scripts/generate-wrappers.sh packs/*.pack.yaml > engine/wrappers.sh` (file generated di-update di commit yang sama).

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_packs.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: disuruh-emak and tongkrongan packs with punchlines"`

### Task 10: CI + README

**Files:**
- Create: `.github/workflows/ci.yml`, `README.md`
- Test: `scripts/test/test_ci_local.sh` (menjalankan suite lengkap sebagaimana CI)

**Interfaces:**
- Consumes: semua test sebelumnya.
- Produces: CI matrix `ubuntu-latest + macos-latest × bash + zsh` yang menjalankan: `shellcheck` (semua `.sh`), `scripts/validate-packs.sh packs/*.pack.yaml`, cek `engine/wrappers.sh` mutakhir (regenerate lalu `git diff --exit-code`), dan seluruh `scripts/test/test_*.sh`. README: demo ASCII/animasi terminal, 2 baris install, tabel pack, badge CI.

- [ ] **Step 1: Tulis test gagal** — `test_ci_local.sh` menjalankan keempat langkah CI di lokal; gagal bila shellcheck tidak terpasang (pesan cara pasang) atau ada file `.sh` bermasalah / wrappers kadaluarsa.

- [ ] **Step 2: Jalankan, pastikan gagal** — Run: `bash scripts/test/test_ci_local.sh` → Expected: FAIL.

- [ ] **Step 3: Implementasi workflow + README** — CI memakai `apt-get install shellcheck` / `brew install shellcheck` sesuai runner.

- [ ] **Step 4: Jalankan, pastikan lulus** — Run: `bash scripts/test/test_ci_local.sh` → Expected: PASS.

- [ ] **Step 5: Commit** — `git commit -m "feat: CI matrix and README landing page"`

---

## Urutan & Ketergantungan

Task 0 → 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8 → 9 → 10, sekuensial. Task 7–8 saling terkait (test roundtrip); kerjakan berurutan dan jalankan test keduanya di Task 8.
