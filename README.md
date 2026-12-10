# palugada-sh

[![CI](https://github.com/SumertaYasa/palugada-sh/actions/workflows/ci.yml/badge.svg)](https://github.com/SumertaYasa/palugada-sh/actions/workflows/ci.yml)

> "Apa lu mau, gua ada." — terminal lu, tapi ada emak sama tongkrongannya.

Ketik `clear` jadi `celar`? Di sini malah dibales: *"Celar? Maksud lu 'kelar'? Sama-sama, nak."* — dan layarnya tetap ke-clear. Typo yang terdengar Indonesia itu **konten**, bukan bug.

```bash
$ kelar
Kelar beresin layar. Emak bangga.
$ ngopi 5
Antri kopinya dulu, 5 detik. Yang penting bonding.
```

## Pasang

```bash
git clone https://github.com/SumertaYasa/palugada-sh.git
cd palugada-sh && ./install.sh
```

Installer cuma nambahin **satu baris** `source` ke `.bashrc`/`.zshrc` — dan nampilin barisnya dulu ke layar sebelum nulis. Mau lepas?

```bash
./uninstall.sh
```

Rc file-mu kembali **identik byte-per-byte**. Nol bekas. Diverifikasi otomatis di test.

## Pack

| Pack | Tema | Contoh command |
|---|---|---|
| `disuruh-emak` | Perintah emak, rumahan | `kelar`/`celar` → clear, `siapin-piring` → mkdir, `tempel-stiker` → touch |
| `tongkrongan` | Bahasa anak kos | `ngopi` → sleep, `mantap` → true, `zonk` → false, `antri` → wait |

Nambah command gampang: edit YAML di `packs/`, jalankan `scripts/generate-wrappers.sh`. Nggak bisa coding? Sama saja — pack itu cuma teks. Lihat [AGENTS.md](AGENTS.md) untuk aturannya.

## Saklar darurat

Lagi screen-share di depan bos?

```bash
$ palugada off    # semua command balik normal, sunyi, seketika
$ palugada on     # emak balik
```

## Prinsip

- **Yang ada di kamus, jalan. Yang tidak ada, lewat.** Palugada tidak pernah menebak — typo baru masuk kamus kalau sengaja didaftarkan (dengan punchline sendiri).
- 100% pure Bash. Nol dependensi. Kamu cukup punya git + bash/zsh.
- `palugada off` selalu bisa dipercaya: shell kembali 100% normal dalam sekejap.

## Status

v1 (SLC): 2 pack, Linux/macOS, bash + zsh. PowerShell menyusul — kamusnya sudah disiapkan untuk itu. Roadmap lengkap di [PRD.md](PRD.md).
