# AGENTS.md — Aturan untuk AI Agent & Kontributor

Dokumen ini adalah aturan teknis yang **mengikat** untuk AI agent (Coding agent,
Claude, Copilot, dsb.) dan kontributor manusia yang bekerja di repo `palugada-sh`.
Jika aturan di sini bertentangan dengan keinginan sesaat, aturan di sini yang menang
sampai PR mengubah dokumen ini di-merge.

## 1. Konteks Proyek (baca dulu, jangan dilewati)

- **Jiwa proyek:** CLI meme bahasa Indonesia. Typo yang terdengar Indonesia ("celar" →
  "kelar") adalah **konten yang didaftarkan secara sadar**, bukan bug yang diperbaiki mesin.
- **Status:** v1 = SLC (Simple, Lovable, Complete) — 2 pack (`disuruh-emak`, `tongkrongan`).
- Visi lengkap, keputusan desain, dan roadmap: lihat [`PRD.md`](./PRD.md).

## 2. Batasan Keras (jangan pernah dilanggar, termasuk oleh AI agent)

1. **DILARANG mengeksekusi string yang tidak tervalidasi.** Semua command berasal dari
   field `as` di YAML yang telah lolos validasi. Input pengguna (`{args}`) hanya boleh
   dilewatkan sebagai argumen dengan quoting aman (`"$@"` / quoted expansion), **tidak
   pernah** diinterpolasi atau digabungkan ke string shell.
2. **DILARANG memakai `eval` pada input dinamis**, `eval "$user_input"` adalah bug keamanan,
   bukan gaya penulisan.
3. **DILARANG menambah dependensi runtime.** Engine = pure Bash + utilitas POSIX standar
   (`grep`, `sed`, `awk` diperbolehkan untuk pembacaan YAML sederhana). Node/Python/Go =
   pelanggaran arsitektur (lihat PRD §4.1).
4. **DILARANG membuat installer menulis diam-diam.** Setiap penulisan ke file rc pengguna
   wajib ditampilkan dulu ke layar. Installer hanya boleh menambah/menghapus SATU baris
   `source`.
5. **DILARANG memasang hook `command_not_found`** atau mekanisme penebak typo apa pun.
   Strategi intercept adalah "kata kunci terdaftar saja" (PRD §4.3). Fitur saran
   "maksud lu...?" adalah roadmap v1.1+ — jangan dimajukan ke v1.
6. **DILARANG membuat output meme saat `palugada off`.** Mode off = passthrough sunyi.
7. **DILARANG menyimpan state di luar** folder repo + `~/.palugada/`.

## 3. Konvensi Kode (Bash)

- Shell yang dipakai: `bash` (shebang `#!/usr/bin/env bash`), dengan `set -euo pipefail`
  di setiap **script berdiri sendiri** (install.sh, uninstall.sh, scripts/*.sh, test).
  **KECUALI** (final review C2): file yang di-`source` ke shell pengguna —
  `palugada.sh`, `engine/*.sh`, `engine/lib/*.sh` — **dilarang memanggil `set`**:
  itu mengubah opsi shell interaktif user (errexit/nounset bocor) dan melanggar
  janji `palugada off` = shell 100% normal (PRD §4.4).
- Gaya: [ShellCheck](https://www.shellcheck.net/) **wajib lulus tanpa warning** untuk
  semua file `.sh` (dipasang di CI).
- Nama fungsi internal engine diberi prefix `palugada_` untuk menghindari bentrok
  dengan shell pengguna.
- Semua variabel ekspansi di-quote (`"$var"`, `"$@"`), tanpa kecuali.
- Kompatibilitas: bash 3.2+ (versi bawaan macOS) dan zsh 5+; uji di keduanya.
- Script diuji minimal di: Linux (bash, zsh) dan macOS (bash, zsh) — CI matrix.

## 4. Konvensi Kamus (YAML)

- Satu file per pack di folder `packs/`: `packs/<nama-pack>.pack.yaml`.
- Skema (lihat contoh di PRD §4.2):
  - `pack`: nama pack, kebab-case, satu kataunik.
  - `description`: satu kalimat bahasa Indonesia.
  - `commands`: peta command → `{ as, meme }`.
    - `as`: command asli yang dieksekusi. Hanya command dasar yang diizinkan;
      **dilarang** mengandung metacharacter shell (`;`, `|`, `&&`, `$(`, `` ` ``, `>`,
      `<`, `*`, dsb.).
    - `meme`: teks punchline bahasa Indonesia. Boleh memakai placeholder
      `{cmd}` / `{args}`. Tidak pernah dieksekusi.
- Typo boleh dan memang didorong sebagai command terpisah (dengan punchline sendiri),
  tapi harus ditulis sadar di YAML — bukan dihasilkan otomatis.
- **Setiap PR pack/command baru wajib:**
  1. lulus script validasi (`./scripts/validate-packs.sh`),
  2. lolos review konten: punchline dalam bahasa Indonesia yang natural, tidak menyinggung
     SARA, tidak ber-konten dewasa, tidak mendorong command berbahaya;
  3. menyertakan demo output di deskripsi PR (copy-paste terminal, tangkapan layar boleh).

## 5. Struktur Repo (panduan kontributor)

```
palugada-sh/
├── PRD.md                  # visi, keputusan desain, roadmap
├── AGENTS.md               # dokumen ini
├── README.md               # halaman depan proyek: demo, 2 baris install, tabel pack
├── install.sh              # installer: deteksi shell, tampilkan baris source, tulis
├── uninstall.sh            # hapus baris source, verifikasi bersih
├── palugada.sh             # entry point: loader wrapper + saklar on/off
├── engine/                 # logic engine (pembaca kamus, dispatcher wrapper)
├── packs/                  # kamus konten (YAML, satu file per pack)
├── scripts/
│   ├── validate-packs.sh   # validasi skema & keamanan YAML
│   └── test/               # test (lihat §6)
└── docs/                   # panduan kontribusi pack, dsb.
```

- **Kamus dan engine dipisah total.** Perubahan konten tidak boleh menyentuh `engine/`,
  dan sebaliknya. Ini syarat agar engine PowerShell (v2) bisa ditancapkan tanpa mengubah
  konten.
- Pull request yang mencampur perubahan konten (packs) dan engine harus dipecah.

## 6. Testing & Verifikasi (wajib sebelum klaim "selesai")

### 6a. Setup lingkungan pengembangan

Prasyarat: `bash` 3.2+, `zsh` 5+ (untuk test kompatibilitas), `git`, dan
[ShellCheck](https://www.shellcheck.net/) (`apt install shellcheck` / `brew install shellcheck`
/ `winget install shellcheck`). Tidak ada dependensi lain — test framework-nya bawaan repo.

Perintah kanonis (di root repo):

```bash
bash scripts/test/test_framework.sh        # framework test
bash scripts/test/test_<nama>.sh           # satu file test
for t in scripts/test/test_*.sh; do bash "$t"; done   # seluruh suite
bash scripts/validate-packs.sh packs/*.pack.yaml      # validasi kamus
shellcheck scripts/*.sh engine/*.sh engine/lib/*.sh    # lint
```

Test **tidak pernah** menyentuh rc file atau `$HOME` asli — semuanya lewat `PALUGADA_HOME`
dan `HOME` sementara. Aman dijalankan di mana saja.

### 6b. Aturan wajib

- Semua fitur baru disertai test (`scripts/test/`, framework ringan berbasis assertion
  bash — tanpa dependensi).
- Wajib ada test untuk:
  - install → baris `source` ada tepat satu; uninstall → file rc kembali **identik
    byte-per-byte** dengan sebelumnya;
  - saklar: `palugada off` → wrapper passthrough sunyi; `palugada on` → meme kembali;
  - wrapper: command asli dieksekusi dengan argumen yang benar (`{args}` di-quote);
  - kamus: `validate-packs.sh` menolak YAML dengan metacharacter di `as`.
- CI (GitHub Actions) minimal: ubuntu-latest + macos-latest × bash + zsh.
- **Aturan bagi AI agent:** jangan klaim "beres/passing" tanpa menjalankan test dan
  menampilkan outputnya. Bukti dulu, klaim kemudian.

## 7. Ejaan & Nada (untuk konten meme)

- Bahasa Indonesia santai yang natural (lu/gua atau kamu/aku sesuai konteks pack),
  bukan terjemahan kaku.
- Kopling harus terasa seperti percakapan, bukan lelucon yang dijelaskan.
- Kalau ragu apakah sebuah punchline lucu atau memaksa, tanyakan di PR — jangan
  paksakan masuk.
