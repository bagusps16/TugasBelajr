# Panduan Setup & Operasional

Dokumen ini merangkum kondisi server setelah setup, cara memverifikasi layanan,
dan langkah lanjutan yang aman. Jangan menuliskan kata sandi asli di dokumen ini
atau di dalam kode. Kredensial aplikasi hanya berada di `.env`.

## 1. Ringkasan lingkungan

- **OS:** Ubuntu 24.04.5 LTS (VPS)
- **PHP:** 8.3.6, PHP-FPM, ekstensi PDO MySQL, MBString, Intl, GD, Zip, cURL,
  OpenSSL, Fileinfo
- **MySQL:** 8.0.46, hanya listen di `127.0.0.1`
- **Nginx:** 1.24
- **Composer:** 2.7.1
- **Zona waktu:** `Asia/Jakarta`; MySQL `+07:00`
- **Proyek:** `/root/project/tugasbelajar`
- **Web root:** `/var/www/tugasbelajar/public`
- **Database:** `sd_ceria_belajar`
- **User database aplikasi:** `sd_ceria_app`@`localhost` dan `sd_ceria_app`@`127.0.0.1`

### Kenapa web root berbeda dari folder proyek?

Nginx berjalan sebagai `www-data` dan tidak seharusnya menembus direktori `/root`.
Folder proyek di-*bind mount* ke `/var/www/tugasbelajar`:

```text
/root/project/tugasbelajar  ->  /var/www/tugasbelajar
```

Dengan begitu, sumber tetap di lokasi kerja sesi, sementara Nginx mendapat jalur
web yang normal. Entri ini tersimpan di `/etc/fstab` dengan opsi `nofail` dan
`x-systemd.before=nginx.service`, sehingga tetap tersedia setelah reboot.

## 2. Layanan

```bash
sudo systemctl status nginx
sudo systemctl status php8.3-fpm
sudo systemctl status mysql

sudo systemctl restart nginx
sudo systemctl restart php8.3-fpm
sudo systemctl restart mysql
```

Ketiga layanan sudah `enabled`, sehingga otomatis berjalan setelah boot.

Uji konfigurasi Nginx sebelum reload:

```bash
sudo nginx -t
```

## 3. Database

### Akses admin

Root MySQL menggunakan autentikasi socket Ubuntu (tanpa kata sandi teks biasa):

```bash
sudo mysql
```

### Database aplikasi

```bash
mysql -uroot -e "SHOW DATABASES;"
mysql -uroot -e "USE sd_ceria_belajar; SHOW TABLES;"
```

Kredensial aplikasi ada di `.env` (`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`).
File tersebut memiliki izin `640 root:www-data` dan tidak di-commit.

User aplikasi diberi hak penuh **hanya pada database** `sd_ceria_belajar` agar
migrasi skema di masa depan dapat dijalankan tanpa memakai root. User tersebut
tidak memiliki hak global.

### Impor skema & data awal

```bash
cd /root/project/tugasbelajar
sudo mysql < database/schema.sql
sudo mysql < database/seed.sql
```

`database/schema.sql` membuat 18 tabel dan aman dijalankan ulang untuk tabel yang
belum ada. Perubahan struktur berikutnya harus memakai migrasi berversi, bukan
mengedit langsung database produksi.

`database/seed.sql` mengisi:

- 1 baris `school_settings`
- 6 kelas (`Kelas 1`–`Kelas 6`)
- 8 mata pelajaran awal

Periode akademik dan akun admin sengaja tidak di-seed karena bergantung pada
tahun ajaran dan kebijakan sekolah.

### Verifikasi koneksi aplikasi

```bash
cd /root/project/tugasbelajar
php scripts/db-check.php
# Alternatif lewat Composer (wajib memakai flag saat dijalankan sebagai root):
COMPOSER_ALLOW_SUPERUSER=1 composer db:check
```

Contoh keluaran:

```text
OK  Database: sd_ceria_belajar | MySQL: 8.0.46 | Tabel: 18
```

### Rotasi kata sandi database

Jalankan sebagai root, lalu simpan kata sandi baru hanya di `.env`:

```bash
cd /root/project/tugasbelajar
read -rsp "Kata sandi baru: " NEW_DB_PASS; echo
mysql -uroot <<SQL
ALTER USER 'sd_ceria_app'@'localhost' IDENTIFIED BY '${NEW_DB_PASS}';
ALTER USER 'sd_ceria_app'@'127.0.0.1' IDENTIFIED BY '${NEW_DB_PASS}';
FLUSH PRIVILEGES;
SQL
# perbarui DB_PASSWORD pada .env, lalu:
composer db:check
```

Hindari menempelkan kata sandi langsung di riwayat shell atau kode sumber.

## 4. PHP

Konfigurasi tambahan dipasang sebagai file `conf.d`, bukan dengan mengubah
`php.ini` bawaan:

- `/etc/php/8.3/fpm/conf.d/99-tugasbelajar.ini`
- `/etc/php/8.3/cli/conf.d/99-tugasbelajar.ini`

Sumbernya ada di `deploy/php/` agar dapat di-version-control.

Nilai penting:

| Setelan | Nilai |
| :--- | :--- |
| `upload_max_filesize` | `2M` |
| `post_max_size` | `3M` |
| `memory_limit` FPM | `256M` |
| `display_errors` FPM | `Off` |
| `date.timezone` | `Asia/Jakarta` |
| `session.cookie_httponly` | `1` |
| `session.cookie_samesite` | `Strict` |
| `session.cookie_secure` | `0` sementara (aktifkan setelah HTTPS) |
| `expose_php` | `Off` |

Setelah mengubah konfigurasi:

```bash
sudo systemctl restart php8.3-fpm
```

## 5. Nginx

- Konfigurasi aktif: `/etc/nginx/sites-available/tugasbelajar`
- Symlink: `/etc/nginx/sites-enabled/tugasbelajar`
- Sumber: `deploy/nginx/tugasbelajar.conf`
- Default site Ubuntu sudah dinonaktifkan.
- Akses hanya diarahkan ke `public/`; dotfile dan berkas sensitif diblokir.

```bash
sudo nginx -t
sudo systemctl reload nginx
```

Domain dan HTTPS belum dikonfigurasi. `server_name _` menerima semua hostname
agar server dapat diuji lewat IP. Setelah domain tersedia, ganti `server_name`,
pasang sertifikat TLS, lalu ubah `SESSION_COOKIE_SECURE=true` dan
`session.cookie_secure=1`.

## 6. Pemeriksaan kesehatan

```bash
curl -I http://127.0.0.1/
curl -s http://127.0.0.1/ | grep -E "Lingkungan siap|tabel"
```

Halaman status akan menampilkan:

- versi PHP dan kelengkapan ekstensi;
- koneksi MySQL, versi server, dan jumlah tabel;
- izin tulis `storage/private_media`, `storage/logs`, dan `storage/tmp`.

Log error aplikasi ditulis ke `storage/logs/app.log` dan tidak dapat diakses
dari browser.

Halaman status ini bersifat sementara untuk verifikasi instalasi. Sebelum produksi,
lindungi dengan autentikasi admin atau hapus/ubah menjadi endpoint health minimal
agar versi server tidak terekspos ke publik.

## 7. Izin berkas

- `.env`: `640 root:www-data`
- `storage/`: dimiliki `www-data:www-data`, mode `2775`, dengan ACL default
  untuk `www-data`
- Direktori publik: `755`, berkas: `644`
- `storage/` berada di luar web root

Jika ada masalah izin setelah menambah file dari CLI:

```bash
cd /root/project/tugasbelajar
sudo chown -R www-data:www-data storage
sudo chmod -R 2775 storage
```

## 8. Keamanan & langkah lanjutan

1. **HTTPS:** pasang domain dan sertifikat (mis. Let's Encrypt), redirect HTTP ke
   HTTPS, lalu aktifkan cookie `Secure`.
2. **Firewall:** UFW saat ini tidak aktif. Jika diaktifkan, izinkan SSH terlebih
   dahulu agar tidak terkunci:
   ```bash
   sudo ufw allow OpenSSH
   sudo ufw allow 'Nginx Full'
   sudo ufw enable
   ```
3. **Backup:** jadwalkan dump MySQL dan salinan `storage/private_media` secara
   terenkripsi. Uji proses restore.
4. **Cron media:** nanti tambahkan pembersih berkas `temporary` yang lebih lama
   dari 24 jam dan arsip media semester lama.
5. **Argon2id:** gunakan `password_hash($password, PASSWORD_ARGON2ID)` untuk akun
   aplikasi; sediakan alur sandi sementara dengan `must_change_password = 1`.
6. **Rate limit login:** implementasikan tabel `login_attempts` (sudah tersedia)
   dan kunci 30 detik setelah 5 kegagalan.
7. **Monitoring:** pantau `nginx`, `php8.3-fpm`, `mysql`, kapasitas disk, dan
   ukuran `storage/`.

## 9. Git & CI/CD

Repo lokal berada pada branch `main` dengan remote
`git@github.com:bagusps16/TugasBelajr.git`. Autentikasi push memakai **SSH
deploy key** berjudul `TugasBelajr VPS (write)` yang sudah terdaftar di
repositori GitHub dengan akses write.

- Private key: `~/.ssh/id_ed25519_tugasbelajar` (hanya di VPS)
- Konfigurasi host: `~/.ssh/config`
- Public key: `~/.ssh/id_ed25519_tugasbelajar.pub`

Verifikasi dan push:

```bash
cd /root/project/tugasbelajar
ssh -T git@github.com     # harus muncul: Hi bagusps16/TugasBelajr!
git push origin main
```

Mencabut akses cukup melalui GitHub → **Settings → Deploy keys** → hapus
`TugasBelajr VPS (write)`. Jangan menyalin private key ke repositori atau
membagikannya. Remote lama `Tugas-belajar` tidak dipakai.

Workflow CI aktif di `.github/workflows/ci.yml` dan berjalan otomatis pada
setiap push ke `main`, pull request, atau manual dispatch. Dua job dijalankan:

- **Lint & dependencies** — `composer validate --strict`, `composer audit`,
  instalasi dependensi, dan `php -l` untuk seluruh berkas PHP.
- **MySQL schema & seed** — menjalankan MySQL 8 sebagai service, mengimpor
  `database/schema.sql` dan `database/seed.sql`, lalu memverifikasi koneksi
  aplikasi serta jumlah data awal (6 kelas, 8 mapel, 1 pengaturan sekolah).

Hasil pipeline dapat dilihat di GitHub → **Actions**. Deploy otomatis ke VPS
belum aktif: diperlukan kredensial SSH VPS (host, user, private key) dan
workflow deploy terpisah. Jangan menyimpan kredensial VPS di dalam workflow;
gunakan **Secrets**. AGENTS.md mewajibkan `git push origin main` setelah setiap
commit yang sudah lolos validasi.

## 10. Troubleshooting singkat

| Gejala | Pemeriksaan |
| :--- | :--- |
| `502 Bad Gateway` | `systemctl status php8.3-fpm`; cek socket `/run/php/php8.3-fpm.sock` |
| `403 Forbidden` untuk `.env` | Normal; Nginx memang memblokir dotfile |
| Halaman status: DB gagal | `php scripts/db-check.php`; cocokkan `.env` dengan user MySQL |
| `storage` tidak bisa ditulis | `setfacl`/`chown` pada `storage/`, lalu restart PHP-FPM |
| Nginx root kosong setelah reboot | `findmnt /var/www/tugasbelajar`; cek entri fstab |
| Perubahan `.env` tidak terbaca | Restart PHP-FPM; OPcache tidak menyimpan isi `.env` |
