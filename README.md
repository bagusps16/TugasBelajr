# Rumah TUGAS Belajar

Portal tugas, ulangan harian, kuis barcode, dan ringkasan materi untuk siswa SD Kelas 1–6.
Repositori ini sekarang berisi **fondasi lingkungan server** yang siap dipakai untuk
pengembangan aplikasi sesuai blueprint pada [`AGENTS.md`](AGENTS.md).

## Status lingkungan

| Komponen | Versi / lokasi | Status |
| :--- | :--- | :--- |
| PHP | 8.3.6 + PHP-FPM | Aktif |
| MySQL | 8.0.46, database `sd_ceria_belajar` | Aktif, 18 tabel |
| Nginx | 1.24, web root `/var/www/tugasbelajar/public` | Aktif |
| Composer | 2.7.1 | Siap |
| Media privat | `/root/project/tugasbelajar/storage/private_media` | Di luar web root |
| Health check | `http://<IP-VPS>/` | 200 OK |

Halaman health check menampilkan status PHP, ekstensi, MySQL, dan izin penyimpanan
tanpa membocorkan kredensial.

## Stack

- PHP 8.3 (PDO MySQL, MBString, Intl, GD, Zip, cURL, OpenSSL, Fileinfo)
- MySQL 8.0 (InnoDB, `utf8mb4_unicode_ci`, UUID v4 `CHAR(36)`)
- Nginx + PHP-FPM
- Composer + `vlucas/phpdotenv`
- HTML5/CSS3; Tailwind dan Vanilla JS dapat ditambahkan pada tahap UI

## Struktur

```text
.
├── AGENTS.md                  # Panduan kerja & blueprint sistem
├── bootstrap.php              # Bootstrap CLI/web (autoload + .env)
├── composer.json
├── database/
│   ├── schema.sql             # 18 tabel sesuai blueprint
│   └── seed.sql               # Kelas 1–6, mapel, pengaturan sekolah
├── deploy/
│   ├── nginx/tugasbelajar.conf
│   └── php/99-tugasbelajar-*.ini
├── docs/SETUP.md              # Panduan operasional lengkap
├── public/
│   └── index.php              # Health check lingkungan
├── scripts/db-check.php       # Pemeriksaan koneksi & skema
├── src/Support/               # Env, Database, Logger
└── storage/
    ├── logs/                  # Log aplikasi
    ├── private_media/         # Media privat (di luar web root)
    └── tmp/
```

## Mulai cepat

```bash
# Di VPS ini dependensi dan .env sudah terpasang. Untuk instalasi ulang:
COMPOSER_ALLOW_SUPERUSER=1 composer install   # flag hanya diperlukan jika dijalankan sebagai root
cp .env.example .env                          # lalu isi DB_PASSWORD
php scripts/db-check.php                      # verifikasi koneksi + skema MySQL
curl -I http://localhost/                     # health check Nginx + PHP-FPM
```

> **Penting:** `.env` berisi kredensial dan tidak boleh di-commit. Berkas ini sudah
> dibuat di server dengan izin `640 root:www-data` dan tercantum pada `.gitignore`.

Data awal pada `school_settings` memakai nama **SD Ceria Belajar** sesuai blueprint.
Nama produk/repositori adalah **Rumah TUGAS Belajar**; nama sekolah dapat diubah
melalui pengaturan admin saat aplikasi sudah berjalan.

## Keamanan

- Dokumen root Nginx hanya `public/`; `.env`, `database/`, `src/`, dan `storage/`
  tidak dapat diakses dari browser.
- Media privat disimpan di luar web root dan akan disajikan lewat endpoint
  terotorisasi pada tahap aplikasi.
- Koneksi MySQL hanya mendengarkan `127.0.0.1`.
- Kata sandi aplikasi wajib di-hash Argon2id/bcrypt; tidak ada sandi teks biasa.
- Cookie sesi disiapkan `HttpOnly`, `SameSite=Strict`, dan `Secure` diaktifkan
  setelah HTTPS terpasang.
- Unggahan gambar dibatasi 2 MB (PHP `upload_max_filesize = 2M`,
  `post_max_size = 3M`).

## Dokumentasi

- [`docs/SETUP.md`](docs/SETUP.md) — instalasi, layanan, database, deployment,
  rotasi kredensial, dan troubleshooting.
- [`database/schema.sql`](database/schema.sql) — skema awal.
- [`database/seed.sql`](database/seed.sql) — data master awal.
- [`AGENTS.md`](AGENTS.md) — aturan kerja dan blueprint produk.

## Git & CI/CD

Repositori lokal menggunakan branch `main` dengan remote `origin`:
`git@github.com:bagusps16/TugasBelajr.git`. Autentikasi push memakai **SSH
deploy key** berjudul `TugasBelajr VPS (write)` yang sudah terdaftar di
repositori GitHub. Private key tersimpan hanya di VPS pada
`~/.ssh/id_ed25519_tugasbelajar`, dengan konfigurasi host di `~/.ssh/config`.

```bash
ssh -T git@github.com    # verifikasi autentikasi deploy key
git push origin main     # memicu pipeline CI/CD
```

Catatan:

- Jangan pernah menyalin private key ke repositori atau membagikannya.
- Deploy key dapat dilihat/dihapus di GitHub → **Settings → Deploy keys**.
- Remote lama `Tugas-belajar` tidak dipakai; repositori aktif adalah
  `TugasBelajr`.
- Push ke `main` sudah berfungsi dan otomatis menjalankan workflow **CI**
  (`.github/workflows/ci.yml`): validasi Composer, audit dependensi, lint PHP,
  serta impor skema + data awal ke MySQL 8 di runner GitHub.
- Deploy otomatis ke VPS belum aktif. Diperlukan kredensial SSH VPS dan
  workflow deploy terpisah pada tahap berikutnya.
