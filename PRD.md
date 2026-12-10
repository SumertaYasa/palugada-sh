# PRD — palugada-sh

> "Apa lu mau, gua ada." — terminal, tapi dengan emak dan tongkrongan.

## 1. Visi

`palugada-sh` adalah CLI/shell wrapper bertema meme berbahasa dan berbudaya Indonesia.
Premis dasarnya lahir dari pengalaman universal: mengetik `clear` menjadi `celar`,
lalu sadar bahwa "celar" terdengar seperti "kelar" — dan bahwa momen typo seperti itu
seharusnya dipeluk, bukan dihapus.

**Prinsip inti:** typo yang terdengar seperti kata Indonesia adalah *konten*, bukan *bug*.
Setiap command di kamus ditulis dan didaftarkan secara sadar oleh kontributor, lengkap
dengan punchline-nya. Tidak ada penebakan otomatis dari mesin.

**Orientasi:** proyek meme viral (bukan tool produktivitas serius). Keberhasilan diukur
dari: orang memasang karena lucu, membagikan tangkapan layarnya, dan tertawa sejak
detik pertama pemakaian.

## 2. Tujuan (Goals) & Non-Tujuan

### Goals
- Pengguna bisa memasang, memakai, meng-copas tangkapan layar, dan melepas palugada
  **tanpa meninggalkan bekas apa pun** di shell mereka.
- SLC (Simple, Lovable, Complete): lengkap untuk cakupan yang dipilih, bukan setengah jalan untuk banyak hal.
- Nol dependensi runtime: 100% pure Bash. Pengguna cukup punya git + bash/zsh.
- Kontributor non-programmer bisa menambah command baru hanya dengan mengedit YAML.

### Non-goals (untuk v1)
- Dukungan PowerShell / Windows (arsitektur disiapkan, engine-nya belum).
- Situs web (README yang bagus adalah halaman depannya; situs statis menyusul jika ada traksi).
- Mesin fuzzy matching / penebak typo otomatis.
- Kontrol pack per-pack (hanya saklar global).

### Anti-goals (yang membuat proyek ini gagal walau secara teknis jalan)
- **Eksekusi otomatis tanpa konfirmasi** atas command yang tidak terdaftar di kamus.
- Instalasi yang menulis diam-diam ke banyak file, atau uninstall yang meninggalkan sampah.
- Kopling yang dipaksakan sampai mengganggu command asli pengguna saat `palugada off`.

## 3. Ruang Lingkup MVP (SLC)

**"Complete" didefinisikan sebagai: 2 pack dengan isi command yang mengena.**

| Pack | Tema | Contoh |
|---|---|---|
| `disuruh-emak` | Perintah emak, rumahan, pengasuhan | `dipanggil-emak` (help), `siapin-piring` (mkdir), `kelar`/`celar` (clear) |
| `tongkrongan` | Bahasa anak kos, tongkrongan, nongkrong | *(diisi kontributor — kualitas kopling di atas kuantitas)* |

- Fokus MVP: **kualitas punchline per command**, bukan jumlah pack atau jumlah command.
- Setiap command asli wajib dieksekusi dengan benar — memenya adalah bumbu, bukan penggantinya.

## 4. Arsitektur

### 4.1 Prinsip terpenting: kamus terpisah total dari engine

```
┌─────────────────────────────┐
│  Kamus (YAML, per pack)     │  ← konten, ditulis kontributor
├─────────────────────────────┤
│  Engine (pure Bash)         │  ← membaca kamus, memasang wrapper,
│  - install.sh / uninstall.sh│     mengeksekusi command asli
│  - saklar on/off            │
└─────────────────────────────┘
```

Engine kedua (misal PowerShell) nantinya cukup "ditancapkan" ke kamus yang sama,
tanpa mengubah satu baris konten.

### 4.2 Format kamus: YAML

- Ramah ditulis tangan; mendukung komentar panduan di dalam file pack.
- Satu file YAML per pack, dengan skema tetap:

```yaml
# pack: disuruh-emak
# Variabel yang tersedia di meme:
#   {cmd}  → command asli yang akan dieksekusi
#   {args} → argumen yang diketik user
pack: disuruh-emak
description: "Perintah-perintah emak untuk terminal lu."
commands:
  kelar:
    as: clear
    meme: "Kelar beresin layar. Emak bangga."
  celar:                      # typo didaftarkan sebagai konten
    as: clear
    meme: "Celar? Maksud lu 'kelar'? Sama-sama, nak."
  siapin-piring:
    as: mkdir
    meme: "Waduh adik-adiknya mau makan, ya? Piring udah disiapin, {args} piring."
```

### 4.3 Strategi intercept: kata kunci terdaftar saja (opsi 1)

- Palugada hanya menyadap command yang **terdaftar di kamus** (via shell function per command).
- Command yang tidak dikenal **lewat begitu saja** — perilaku shell normal, tanpa hook
  `command_not_found`.
- Typo liar tetap dijangkau dengan cara menambahkannya ke kamus sebagai konten.
- Janji yang bisa diucapkan satu kalimat: *"Yang ada di kamus, jalan. Yang tidak ada, lewat."*

### 4.4 Saklar universal: `palugada on` / `palugada off`

- Satu file bendera (flag), misal `~/.palugada/status`.
- Setiap wrapper memeriksa bendera sebelum menjalankan paket meme. Saat `off`,
  semua wrapper (semua pack) langsung mengeksekusi command asli — **seketika,
  tanpa re-source, tanpa buka tab baru**, dan **sunyi** (tanpa meme "emak pergi belanja";
  orang yang menyalakan saklar biasanya sedang serius, misalnya screen-share).
- Saklar bersifat global, karena pengguna bisa mengaktifkan lebih dari satu pack sekaligus.
- Kontrol per-pack adalah fitur lanjutan pasca-MVP.

### 4.5 Instalasi & uninstall yang bersih

```bash
git clone https://github.com/SumertaYasa/palugada-sh.git
cd palugada-sh
./install.sh
```

Aturan installer (mengikat):
- Hanya menambahkan **SATU baris** `source` ke `~/.bashrc` / `~/.zshrc`.
- Baris tersebut **ditampilkan ke layar sebelum ditulis** — tidak ada penulisan diam-diam.
- Installer mendeteksi shell aktif dan tidak pernah menyentuh file lain.
- `uninstall.sh` menghapus persis baris itu, memverifikasi bersih, lalu (opsional) menghapus folder repo.
- Definisi selesai: *uninstall bersih = tidak ada bekas* (tidak ada baris sisa, tidak ada file cache yang tertinggal).

## 5. Keamanan

1. **Tidak ada input pengguna yang masuk mentah ke shell.** Wrapper hanya mengeksekusi
   string command dari kamus yang tervalidasi; `{args}` dilewatkan sebagai argumen
   dengan quoting yang benar, tidak pernah diinterpolasi mentah ke string shell.
2. **Validasi kamus otomatis.** Skrip validasi memeriksa skema YAML sebelum pack dipakai
   (dan wajib lulus di CI sebelum PR pack baru di-merge):
   - `as` hanya boleh berupa command dasar yang diizinkan;
   - tidak ada karakter/metacharacter shell (`;`, `|`, `&&`, `$(`, backtick, `>`, `<`, dsb.) di `as`;
   - `meme` adalah teks polos, tidak pernah dieksekusi.
3. **Permukaan instalasi minimal.** Installer hanya menambah satu baris yang ditampilkan
   di layar; tidak ada `curl | bash`, tidak ada modifikasi `PATH`, tidak ada file di luar
   folder repo + satu baris di rc file.
4. **Tidak ada penebakan.** Dengan opsi 1, sistem tidak pernah memutuskan command apa
   yang dijalankan — pengguna (melalui kamus terdaftar) yang memutuskan.
5. **Saklar sebagai jalan darurat.** `palugada off` selalu bisa dipercaya mengembalikan
   shell ke perilaku 100% normal dalam hitungan mikrodetik.

## 6. Roadmap

| Versi | Isi |
|---|---|
| **v1 (SLC, MVP)** | 2 pack (`disuruh-emak`, `tongkrongan`), pure Bash, install/uninstall bersih, saklar global, README + demo |
| **v1.1** | Opsi 3-lite: saran "maksud lu `kelar`?" untuk typo tak terdaftar — **hanya menyarankan**, tanpa eksekusi otomatis; user mengetik ulang sendiri |
| **v1.2** | Opsi 3 penuh: saran + konfirmasi `y` sebelum eksekusi |
| **v2** | Engine PowerShell membaca kamus YAML yang sama; kontrol pack per-pack |
| **Tidak akan masuk roadmap** | Eksekusi otomatis tanpa konfirmasi atas command tak terdaftar (opsi 2 murni) |
| **Pasca-traksi** | Situs statis (GitHub Pages) dengan playground typo |

## 7. Ukuran keberhasilan

- Waktu dari `git clone` sampai meme muncul pertama kali: **di bawah 1 menit**.
- `uninstall.sh` meninggalkan **nol** bekas (diverifikasi otomatis di CI).
- Orang membagikan tangkapan layar output palugada — metrik viral yang sebenarnya.
