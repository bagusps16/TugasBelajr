🤖 AI Coding Agent Guidelines
 
Dokumen ini berisi standar kerja & aturan wajib bagi AI Agent di repository ini.
 
---
 
## 1. Project Context & Environment
- **Environment:** Linux / VPS (Ubuntu 24.04, Nginx, PHP 8.x, MySQL).
- **Project Type:** Web Application (PHP Native / Laravel).
- Gunakan environment variables (`.env`) untuk data sensitif. Jangan pernah simpan kredensial/API keys langsung di dalam kode.
 
---
 
## 2. Code Quality & Security
- Tulis kode yang modular, mudah dibaca, dan aman dari kerentanan umum (SQL Injection & XSS).
- Sebelum menyelesaikan tugas, pastikan kode telah divalidasi dan bebas dari kesalahan sintaks (`php -l` atau unit test jika ada).
 
---
 
## 3. Git Workflow & Mandatory CI/CD Trigger (WAJIB)
1. **Granular Commit:** Lakukan `git commit` untuk setiap 1 tugas/fitur kecil yang selesai dikerjakan. Gunakan format konvensi pesan commit (contoh: `feat: ...` atau `fix: ...`).
2. **Auto Push:** Setelah komit berhasil dan dipastikan bebas error, kamu **WAJIB** menjalankan perintah:
   `git push origin main`
 
   > ⚠️ **Catatan Penting:** Perintah `git push` ini adalah pemicu (*trigger*) otomatis untuk pipeline CI/CD (GitHub Actions) agar perubahan ter-deploy langsung ke VPS.
 
---
 
## 4. Restrictions (Yang Dilarang)
- ❌ Dilarang melakukan `git push` jika kodingan masih bermasalah/error.
- ❌ Dilarang menjalankan perintah terminal berskala destruktif (`rm -rf /`, `DROP DATABASE`, dll) tanpa persetujuan[cite: 1].
- ❌ Dilarang mengubah struktur folder utama aplikasi tanpa instruksi spesifik[cite: 1].


# 📘 Blueprint & Spesifikasi Sistem: SD Ceria Belajar
**Portal Tugas, Ulangan Harian, Kuis Barcode & Ringkasan Materi Interaktif**

---

## 1. Ringkasan Eksekutif & Tujuan Produk
**SD Ceria Belajar** adalah aplikasi web pembelajaran dan evaluasi interaktif untuk jenjang Sekolah Dasar (Kelas 1–6). Aplikasi ini dirancang dengan arsitektur *Client–Server* yang aman, terukur, dan ramah anak untuk memfasilitasi:
1. **Evaluasi Fleksibel & Terukur**: Tugas Mandiri (dengan atau tanpa batas waktu), Ulangan Harian berwaktu yang dikendalikan server (*server-authoritative timer* dengan *grace period* jaringan), dan Kuis Interaktif berbasis pemindaian kartu *QR/Barcode* fisik siswa di kelas (ala Plickers) dengan dukungan antrean *offline* dan transaksi terkunci.
2. **Rapor Berbobot Otomatis & Histori Kenaikan Kelas**: Kalkulasi nilai akhir siswa per mata pelajaran maupun keseluruhan per semester berdasarkan pembobotan standar (Kuis 20%, Tugas 30%, Ulangan Harian 50%) dengan **Normalisasi Proporsional Otomatis**, pencatatan histori kelas per tahun ajaran (`student_enrollments`), serta fitur ekspor ke **Excel (.xlsx)** dan **PDF (.pdf)**.
3. **Media Pembelajaran, Bank Soal & Migrasi Terpadu**: Modul ringkasan materi tiap mata pelajaran dengan pemutar video YouTube mode privasi (`youtube-nocookie.com`), penyimpanan media privat terproteksi RBAC dengan siklus status otomatis, impor bank soal & akun siswa massal dari Excel, Kartu Login QR untuk siswa kelas rendah, serta utilitas migrasi dari prototipe lokal.

---

## 2. Arsitektur Teknologi & Dependensi

| Komponen | Teknologi / Pustaka | Peran & Kegunaan |
| :--- | :--- | :--- |
| **Antarmuka (Frontend)** | HTML5, Tailwind CSS, Google Fonts (`Fredoka` & `Inter`), Vanilla JS / REST API Client | Antarmuka ramah anak (*playful*), responsif (*mobile-first*), pembaruan DOM parsial saat pemindaian kamera, *debounced auto-save* jawaban, dan antrean *offline* kuis barcode. |
| **Layanan Backend (API)** | Node.js (Express/Fastify) atau PHP (Laravel) | *RESTful API*, *middleware* otorisasi RBAC, pengendali waktu ujian & pelanggaran tab berbasis waktu server, *row-level locking* pemindaian barcode, *streaming* media terproteksi, serta *rate-limiting* login. |
| **Basis Data Utama** | **MySQL 8.0+** (Engine `InnoDB`, Charset `utf8mb4_unicode_ci`) | Menyimpan data relasional berbasis **`CHAR(36)` (UUID v4)** seragam untuk periode akademik, rombongan belajar tahunan, master mata pelajaran, pengguna, penugasan guru, paket soal berversi, sesi ujian, rincian jawaban, dan registri media. |
| **Penyimpanan Media Privat** | Private Object Storage (S3/MinIO) atau Direktori Privat di Luar *Web Root* (`/storage/private_media`) | Menyimpan file fisik gambar soal, ilustrasi materi, dan foto karya siswa terkompresi (maks. `2 MB`) yang hanya dapat diakses melalui endpoint terotorisasi `GET /api/v1/media/:id`. |
| **Keamanan & Sesi** | `Argon2id` / `bcrypt`, `UUID v4` (RFC 4122), `HttpOnly; Secure; SameSite=Strict` Cookies + `X-CSRF-Token` | Hashing sandi satu arah di server, pencegahan enumerasi ID (*anti-IDOR* via UUID), perlindungan CSRF/XSS, validasi *magic bytes* unggahan, dan pembatasan percobaan login berbasis IP & username. |
| **Pemindai & Ekspor** | `html5-qrcode`, `qrcode.js`, `SheetJS (xlsx)`, `jsPDF` + `jsPDF-AutoTable`, Web Audio API | Pemindaian kartu QR dengan umpan balik suara *beep*, generator kartu QR kuis & kartu login QR PDF A4, impor/ekspor Excel, dan cetak rapor PDF. |

---

## 3. Keamanan Akun, Privasi Anak & Kontrol Akses (*RBAC*)

1. **Standardisasi Identifier `UUID v4` (Anti-IDOR & Polimorfik Aman)**:
   - Seluruh *Primary Key* (`id`) dan *Foreign Key* pada semua tabel MySQL menggunakan tipe **`CHAR(36)` (UUID v4)** yang dibangkitkan secara kriptografis. Pendekatan ini mencegah penebakan ID berurutan pada URL API (*Insecure Direct Object Reference*) sekaligus menjamin konsistensi referensi polimorfik pada tabel `media_assets`.
2. **Kebijakan Kata Sandi Tanpa Teks Biasa & Kartu Login QR Kelas Rendah**:
   - Kata sandi di-*hash* sepenuhnya di sisi server menggunakan **Argon2id** (atau **bcrypt** cost 12). Tidak ada kolom penyimpan sandi teks terbuka (`plainPasswordHint`).
   - Fitur admin untuk membantu pengguna lupa sandi menggunakan mekanisme **Generate Sandi Sementara** sekali pakai (`must_change_password = 1`) yang mewajibkan pengguna membuat sandi baru saat login berikutnya.
   - Untuk siswa kelas rendah (`Kelas 1`–`Kelas 2`) yang belum mahir mengetik kata sandi, sistem menyediakan **Kartu Login QR Siswa** bertoken sementara terenkripsi agar siswa cukup memindai kartu untuk masuk ke portal kelasnya.
3. **Manajemen Sesi, CSRF & Perlindungan *Brute-Force* di Server**:
   - Token sesi (`UUID v4`) disimpan di tabel `user_sessions` dan dikirim ke klien melalui cookie `HttpOnly; Secure; SameSite=Strict`.
   - Seluruh permintaan mutasi (`POST`, `PUT`, `PATCH`, `DELETE`) wajib menyertakan header `X-CSRF-Token` yang divalidasi oleh server (*Double Submit Cookie* / *Synchronizer Token*).
   - Pencatatan kegagalan login dilakukan di tabel `login_attempts` (atau Redis) berdasarkan kombinasi `username` dan alamat IP. Jika gagal $\ge 5$ kali, akun/IP dikunci selama 30 detik di tingkat server.
4. **Perlindungan Privasi Foto Siswa (*Authorized Media Streaming*)**:
   - Seluruh berkas gambar (terutama foto hasil tugas dan foto karya praktik siswa SD) disimpan di direktori privat di luar *web root* (bukan folder publik `/uploads/`).
   - Akses gambar dilayani melalui endpoint `GET /api/v1/media/:id` yang memverifikasi sesi aktif dan memastikan peminta adalah siswa pemilik karya, guru pengampu kelas/mapel terkait, atau administrator.
   - Backend memeriksa *magic bytes* berkas (hanya mengizinkan `image/jpeg`, `image/png`, `image/webp`) dan membatasi ukuran maksimal `2 MB` per gambar. Berkas berstatus `temporary` yang tidak disimpan dalam 24 jam dibersihkan otomatis oleh *cron job* harian.
5. **Matriks Penugasan & Hak Akses Dinamis (`teacher_assignments`)**:
   - **Administrator (`admin`)**: Akses penuh ke seluruh periode akademik, kenaikan kelas massal, master mata pelajaran, manajemen akun & impor Excel, pengaturan bobot sekolah, log audit, utilitas migrasi prototipe, dan pemeliharaan kapasitas media server.
   - **Guru (`guru`)**: Hak akses ditentukan melalui tabel pivot `teacher_assignments` yang fleksibel—mendukung pola **Guru Kelas** (seluruh mapel di 1 kelas), **Guru Bidang Studi Lintas Kelas** (misal: PJOK & Pendidikan Agama untuk Kelas 1–6), maupun **Guru Mapel Kelas Tertentu** (misal: Bahasa Inggris khusus Kelas 4–6).
   - **Siswa (`siswa`)**: Hanya dapat mengakses paket soal, materi pembelajaran, dan rekap rapor yang terhubung dengan penempatan kelasnya pada `academic_period_id` terkait.

---

## 4. Struktur Basis Data Relasional (MySQL 8.0+)

Seluruh tabel menggunakan engine **`InnoDB`**, charset **`utf8mb4`**, identifier **`CHAR(36)` (UUID v4)**, normalisasi penuh ke tabel master `subjects` dan `classes`, serta menerapkan pola ***Soft Delete*** (`deleted_at TIMESTAMP NULL`) pada entitas master agar riwayat nilai rapor lintas tahun ajaran tetap utuh.

### 4.1. Diagram Relasi Entitas (*ERD Overview*)
* `academic_periods` (1) ──< (N) `student_enrollments`, `quizzes`, & `materials` (Pemisahan rapor & histori kelas per semester/tahun ajaran)
* `classes` (1) ──< (N) `users`, `student_enrollments`, `teacher_assignments`, `quizzes`, & `materials`
* `subjects` (1) ──< (N) `teacher_assignments`, `quizzes`, & `materials` (Normalisasi penuh tanpa teks mapel duplikat)
* `users` (1) ──< (N) `user_sessions`, `student_enrollments`, `teacher_assignments`, `quizzes`, & `exam_attempts`
* `quizzes` (1) ──< (N) `quiz_questions`, `exam_attempts`, & `submissions`
* `submissions` (1) ──< (N) `submission_answers` (Analisis statistik per butir soal & *snapshot* kelas saat pengerjaan)
* `media_assets` (1) ──< (0..1) `quiz_questions`, `material_images`, `submissions`, & `submission_answers`

### 4.2. Skema DDL Tabel MySQL

```sql
CREATE DATABASE IF NOT EXISTS sd_ceria_belajar
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE sd_ceria_belajar;

-- 1. Tabel Konfigurasi Umum Sekolah & Pembobotan Rapor
CREATE TABLE school_settings (
  id CHAR(36) PRIMARY KEY,
  school_name VARCHAR(150) NOT NULL DEFAULT 'SD Ceria Belajar',
  weight_kuis DECIMAL(5,2) NOT NULL DEFAULT 20.00,
  weight_tugas DECIMAL(5,2) NOT NULL DEFAULT 30.00,
  weight_ulangan DECIMAL(5,2) NOT NULL DEFAULT 50.00,
  max_upload_bytes INT UNSIGNED NOT NULL DEFAULT 2097152, -- 2 MB
  submit_grace_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 15, -- Toleransi latensi jaringan saat submit ulangan
  max_tab_switch_count TINYINT UNSIGNED NOT NULL DEFAULT 3,
  max_tab_away_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 20,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Tabel Periode Akademik / Semester (Memisahkan Nilai Ganjil & Genap)
CREATE TABLE academic_periods (
  id CHAR(36) PRIMARY KEY,
  academic_year VARCHAR(20) NOT NULL,       -- Contoh: '2026/2027'
  semester ENUM('Ganjil', 'Genap') NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 0,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_year_semester (academic_year, semester)
) ENGINE=InnoDB;

-- 3. Tabel Master Jenjang Kelas (Kelas 1 - Kelas 6)
CREATE TABLE classes (
  id CHAR(36) PRIMARY KEY,
  code VARCHAR(20) NOT NULL UNIQUE,         -- Contoh: 'KLS-1', 'KLS-4'
  name VARCHAR(50) NOT NULL UNIQUE,         -- Contoh: 'Kelas 1', 'Kelas 4'
  grade_level TINYINT UNSIGNED NOT NULL,    -- 1 sampai 6 (memudahkan kenaikan kelas otomatis)
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 4. Tabel Master Mata Pelajaran (Mendukung Mapel Wajib & Muatan Lokal)
CREATE TABLE subjects (
  id CHAR(36) PRIMARY KEY,
  code VARCHAR(32) NOT NULL UNIQUE,         -- Contoh: 'matematika', 'bindo', 'ipas', 'pjok', 'agama'
  name VARCHAR(100) NOT NULL UNIQUE,        -- Contoh: 'Matematika', 'Bahasa Indonesia'
  icon VARCHAR(16) NOT NULL DEFAULT '📘',
  badge_color VARCHAR(100) NOT NULL DEFAULT 'bg-sky-100 text-sky-800 border-sky-200',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 5. Tabel Pengguna (Admin, Guru, Siswa) dengan Soft Delete
CREATE TABLE users (
  id CHAR(36) PRIMARY KEY,                  -- RFC 4122 UUID v4 (identitas kartu QR & API)
  name VARCHAR(120) NOT NULL,
  username VARCHAR(60) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,      -- Hash Argon2id / bcrypt (tanpa teks biasa)
  must_change_password TINYINT(1) NOT NULL DEFAULT 0,
  role ENUM('admin', 'guru', 'siswa') NOT NULL DEFAULT 'siswa',
  current_class_id CHAR(36) NULL,           -- Kelas aktif siswa saat ini; NULL untuk guru/admin
  avatar VARCHAR(16) DEFAULT '🎓',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL DEFAULT NULL,   -- Soft delete menjaga integritas rapor historis
  CONSTRAINT fk_users_class FOREIGN KEY (current_class_id) REFERENCES classes(id) ON DELETE SET NULL,
  INDEX idx_users_role_class (role, current_class_id, deleted_at)
) ENGINE=InnoDB;

-- 6. Tabel Riwayat Penempatan Kelas Siswa per Periode Akademik (Kenaikan Kelas Tahunan)
CREATE TABLE student_enrollments (
  id CHAR(36) PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  academic_period_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  student_number VARCHAR(30) NULL,          -- NIS / Nomor Absen pada periode tersebut
  status ENUM('active', 'promoted', 'graduated', 'transferred') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_student_period (student_id, academic_period_id),
  CONSTRAINT fk_enroll_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_enroll_period FOREIGN KEY (academic_period_id) REFERENCES academic_periods(id) ON DELETE CASCADE,
  CONSTRAINT fk_enroll_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE RESTRICT,
  INDEX idx_enroll_period_class (academic_period_id, class_id)
) ENGINE=InnoDB;

-- 7. Tabel Pivot Penugasan Guru (Fleksibel per Kelas & Mata Pelajaran)
CREATE TABLE teacher_assignments (
  id CHAR(36) PRIMARY KEY,
  teacher_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_teacher_class_subject (teacher_id, class_id, subject_id),
  CONSTRAINT fk_ta_teacher FOREIGN KEY (teacher_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_ta_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
  CONSTRAINT fk_ta_subject FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 8. Tabel Sesi Login & Perlindungan Rate-Limit
CREATE TABLE user_sessions (
  id CHAR(36) PRIMARY KEY,
  session_token CHAR(36) NOT NULL UNIQUE,
  csrf_token CHAR(36) NOT NULL,
  user_id CHAR(36) NOT NULL,
  ip_address VARCHAR(45) NULL,
  user_agent VARCHAR(255) NULL,
  expires_at DATETIME NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_sessions_expiry (expires_at)
) ENGINE=InnoDB;

CREATE TABLE login_attempts (
  id CHAR(36) PRIMARY KEY,
  username VARCHAR(60) NOT NULL,
  ip_address VARCHAR(45) NOT NULL,
  failed_count TINYINT UNSIGNED NOT NULL DEFAULT 1,
  locked_until DATETIME NULL,
  last_attempt_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_login_user_ip (username, ip_address)
) ENGINE=InnoDB;

-- 9. Tabel Registri Aset Media Privat Server (Siklus Status: temporary -> active -> purged)
CREATE TABLE media_assets (
  id CHAR(36) PRIMARY KEY,
  storage_key VARCHAR(255) NOT NULL,        -- Path relatif di direktori privat di luar web root
  mime_type VARCHAR(60) NOT NULL DEFAULT 'image/jpeg',
  file_size_bytes INT UNSIGNED NOT NULL DEFAULT 0,
  status ENUM('temporary', 'active', 'purged') NOT NULL DEFAULT 'temporary',
  owner_type ENUM('question', 'material', 'submission_overall', 'submission_answer') NOT NULL,
  owner_id CHAR(36) NULL,                   -- UUID entitas induk; NULL saat masih 'temporary'
  uploaded_by CHAR(36) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  purged_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT fk_media_uploader FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_media_lifecycle (status, owner_type, owner_id, created_at)
) ENGINE=InnoDB;

-- 10. Tabel Paket Tugas, Ulangan Harian & Kuis Barcode
CREATE TABLE quizzes (
  id CHAR(36) PRIMARY KEY,
  academic_period_id CHAR(36) NOT NULL,
  title VARCHAR(200) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  mode ENUM('tugas', 'ulangan', 'kuis') NOT NULL DEFAULT 'tugas',
  duration_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 0, -- 0 = Tanpa Batas Waktu; > 0 khusus 'ulangan'
  shuffle_questions TINYINT(1) NOT NULL DEFAULT 0,
  shuffle_options TINYINT(1) NOT NULL DEFAULT 0,
  require_photo TINYINT(1) NOT NULL DEFAULT 0,
  photo_instruction VARCHAR(255) NULL,
  version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  created_by CHAR(36) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT fk_quizzes_period FOREIGN KEY (academic_period_id) REFERENCES academic_periods(id) ON DELETE RESTRICT,
  CONSTRAINT fk_quizzes_subject FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE RESTRICT,
  CONSTRAINT fk_quizzes_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
  CONSTRAINT fk_quizzes_creator FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_quiz_period_class_subj (academic_period_id, class_id, subject_id, mode, deleted_at)
) ENGINE=InnoDB;

-- 11. Tabel Butir Pertanyaan (Mendukung 7 Tipe Soal)
CREATE TABLE quiz_questions (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  question_type ENUM(
    'mc',          -- Pilihan Ganda (1 Jawaban; wajib 4 opsi jika quiz.mode = 'kuis')
    'mc_complex',  -- Pilihan Ganda Kompleks (>1 Jawaban)
    'true_false',  -- Benar / Salah
    'matching',    -- Menjodohkan (wajib pair_id unik tiap pasangan)
    'short',       -- Isian Singkat (mendukung multi-kunci '|' & normalisasi desimal ',' / '.')
    'essay',       -- Uraian / Esai
    'file_upload'  -- Upload Foto / Karya Praktik
  ) NOT NULL,
  prompt TEXT NOT NULL,
  media_asset_id CHAR(36) NULL,
  points DECIMAL(6,2) NOT NULL DEFAULT 25.00,
  question_config JSON NOT NULL,            -- Konfigurasi opsi, kunci jawaban, pair_id menjodohkan, atau aturan normalisasi
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_questions_quiz FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE,
  CONSTRAINT fk_questions_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE SET NULL,
  INDEX idx_questions_quiz_order (quiz_id, sort_order)
) ENGINE=InnoDB;

-- 12. Tabel Sesi Pengerjaan Siswa (Server-Authoritative Timer, Pelanggaran Tab & Retake)
CREATE TABLE exam_attempts (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  student_id CHAR(36) NOT NULL,
  attempt_number TINYINT UNSIGNED NOT NULL DEFAULT 1,
  status ENUM('in_progress', 'submitted', 'expired', 'reset_by_teacher') NOT NULL DEFAULT 'in_progress',
  question_order JSON NULL,                 -- Urutan UUID soal & opsi teracak khusus siswa ini
  draft_answers JSON NULL,                  -- Auto-save progres tiap perpindahan slide
  current_slide_index SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  tab_violation_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
  total_tab_away_seconds INT UNSIGNED NOT NULL DEFAULT 0,
  started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NULL DEFAULT NULL,    -- NULL apabila duration_minutes = 0 (Tanpa Batas Waktu)
  last_heartbeat_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_quiz_student_attempt (quiz_id, student_id, attempt_number),
  CONSTRAINT fk_attempt_quiz FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE,
  CONSTRAINT fk_attempt_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_attempt_active (quiz_id, student_id, status),
  INDEX idx_attempt_expiry_worker (status, expires_at)
) ENGINE=InnoDB;

-- 13. Tabel Hasil Pengumpulan & Rekap Nilai Akhir Paket Soal
CREATE TABLE submissions (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  student_id CHAR(36) NOT NULL,
  attempt_id CHAR(36) NULL,
  class_id_snapshot CHAR(36) NOT NULL,      -- Snapshot kelas siswa saat mengerjakan
  quiz_version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  status ENUM('active', 'reset_by_teacher') NOT NULL DEFAULT 'active',
  total_score DECIMAL(7,2) NOT NULL DEFAULT 0.00,
  max_score DECIMAL(7,2) NOT NULL DEFAULT 0.00,
  normalized_score DECIMAL(5,2) GENERATED ALWAYS AS (
    CASE WHEN max_score > 0 THEN ROUND((total_score / max_score) * 100, 2) ELSE 0.00 END
  ) STORED,
  is_graded TINYINT(1) NOT NULL DEFAULT 0,
  teacher_note TEXT NULL,
  overall_media_id CHAR(36) NULL,
  exited_early TINYINT(1) NOT NULL DEFAULT 0,
  submitted_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sub_quiz FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE,
  CONSTRAINT fk_sub_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_sub_attempt FOREIGN KEY (attempt_id) REFERENCES exam_attempts(id) ON DELETE SET NULL,
  CONSTRAINT fk_sub_class_snap FOREIGN KEY (class_id_snapshot) REFERENCES classes(id) ON DELETE RESTRICT,
  CONSTRAINT fk_sub_media FOREIGN KEY (overall_media_id) REFERENCES media_assets(id) ON DELETE SET NULL,
  INDEX idx_sub_quiz_student (quiz_id, student_id, status),
  INDEX idx_sub_student_graded (student_id, status, is_graded)
) ENGINE=InnoDB;

-- 14. Tabel Rincian Jawaban & Analisis Butir Soal
CREATE TABLE submission_answers (
  id CHAR(36) PRIMARY KEY,
  submission_id CHAR(36) NOT NULL,
  question_id CHAR(36) NOT NULL,
  answer_data JSON NULL,                    -- Indeks pilihan, array indeks, boolean, map pair_id, atau teks
  media_asset_id CHAR(36) NULL,             -- Diisi jika tipe soal 'file_upload'
  max_points_snapshot DECIMAL(6,2) NOT NULL DEFAULT 25.00,
  awarded_score DECIMAL(6,2) NOT NULL DEFAULT 0.00,
  is_correct TINYINT(1) NULL,               -- NULL untuk uraian/upload sebelum dikoreksi guru
  UNIQUE KEY uq_sub_question (submission_id, question_id),
  CONSTRAINT fk_ans_submission FOREIGN KEY (submission_id) REFERENCES submissions(id) ON DELETE CASCADE,
  CONSTRAINT fk_ans_question FOREIGN KEY (question_id) REFERENCES quiz_questions(id) ON DELETE CASCADE,
  CONSTRAINT fk_ans_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE SET NULL,
  INDEX idx_ans_question_stats (question_id, is_correct)
) ENGINE=InnoDB;

-- 15. Tabel Ringkasan Materi Pembelajaran
CREATE TABLE materials (
  id CHAR(36) PRIMARY KEY,
  academic_period_id CHAR(36) NOT NULL,
  title VARCHAR(200) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  youtube_video_id VARCHAR(20) NULL,        -- ID video 11 karakter untuk embed youtube-nocookie.com
  summary LONGTEXT NOT NULL,
  created_by CHAR(36) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT fk_mat_period FOREIGN KEY (academic_period_id) REFERENCES academic_periods(id) ON DELETE RESTRICT,
  CONSTRAINT fk_mat_subject FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE RESTRICT,
  CONSTRAINT fk_mat_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
  CONSTRAINT fk_mat_creator FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_mat_period_class_subject (academic_period_id, class_id, subject_id, deleted_at)
) ENGINE=InnoDB;

-- 16. Tabel Gambar Ilustrasi Ringkasan Materi
CREATE TABLE material_images (
  id CHAR(36) PRIMARY KEY,
  material_id CHAR(36) NOT NULL,
  media_asset_id CHAR(36) NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  CONSTRAINT fk_mat_img_material FOREIGN KEY (material_id) REFERENCES materials(id) ON DELETE CASCADE,
  CONSTRAINT fk_mat_img_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 17. Tabel Log Audit Aktivitas Penting
CREATE TABLE audit_logs (
  id CHAR(36) PRIMARY KEY,
  actor_id CHAR(36) NULL,
  action VARCHAR(80) NOT NULL,              -- Contoh: 'TEMP_PASSWORD', 'ALLOW_RETAKE', 'PROMOTE_CLASS', 'RECALC_SCORES', 'PURGE_MEDIA'
  target_type VARCHAR(50) NOT NULL,
  target_id CHAR(36) NOT NULL,
  details JSON NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_actor_time (actor_id, created_at)
) ENGINE=InnoDB;
```

---

## 5. Kontrak REST API & Keamanan Payload

Seluruh *endpoint* berada di bawah prefiks `/api/v1` dengan format pertukaran data `application/json` (kecuali unggah berkas `multipart/form-data` dan *streaming* biner media). Permintaan mutasi wajib menyertakan header `X-CSRF-Token`.

| Modul | Method & Endpoint | Peran Diizinkan | Deskripsi & Aturan Keamanan Payload |
| :--- | :--- | :--- | :--- |
| **Autentikasi** | `POST /auth/login` & `POST /auth/qr-login` | Publik | Validasi rate-limit IP/username, verifikasi hash Argon2id atau kartu login QR kelas rendah, set cookie `HttpOnly` & kembalikan `csrf_token`. |
| **Autentikasi** | `POST /auth/change-password` | Semua Peran | Mengganti sandi sementara (`must_change_password = 1`) atau pembaruan sandi profil. |
| **Akun & Kelas** | `GET/POST/PATCH /users` & `POST /users/import-excel` | Admin, Guru (Siswa Kelasnya) | CRUD akun, impor massal siswa via Excel, pivot `teacher_assignments`, `POST /users/:id/temp-password`, serta `POST /enrollments/promote-bulk`. |
| **Master Data** | `GET/POST/PATCH /subjects` & `/academic-periods` | Admin (Tulis), Semua (Baca) | Pengelolaan daftar mata pelajaran (termasuk muatan lokal) dan pergantian semester aktif. |
| **Paket Soal** | `GET/POST/PUT/DELETE /quizzes` | Admin, Guru Mapel/Kelas | CRUD paket soal & impor Excel. Validasi ketat: mode `'kuis'` wajib seluruh soal bertipe `'mc'` dengan 4 opsi (`A–D`); tipe `'matching'` wajib memiliki `pair_id` unik. |
| **Kuis Barcode** | `POST /quizzes/:id/barcode-scan` & `/recalculate-scores` | Admin, Guru Mapel/Kelas | Mencatat hasil scan QR menggunakan transaksi `SELECT ... FOR UPDATE` & `scan_uuid` (*idempotency key*), serta rekalkulasi massal jika kunci jawaban diperbaiki. |
| **Sesi Ujian** | `POST /quizzes/:id/attempts/start` | Siswa | Membuat/memulihkan `exam_attempts`, menetapkan `expires_at` (`NULL` jika durasi `0`), dan mengirimkan soal **tanpa kunci jawaban** (opsi kanan `matching` diacak server). |
| **Sesi Ujian** | `PATCH /attempts/:id/autosave` & `POST /attempts/:id/violation` | Siswa | Menyimpan `draft_answers` tiap perpindahan slide dan mencatat kejadian `visibilitychange` (otomatis mengunci ujian jika melewati batas pelanggaran). |
| **Sesi Ujian** | `POST /attempts/:id/submit` | Siswa | Memvalidasi batas waktu dengan *grace period* 15 detik, mengevaluasi skor otomatis (termasuk normalisasi koma/titik desimal isian singkat), dan menulis `submissions` + `submission_answers`. |
| **Koreksi** | `PATCH /submissions/:id/grade` & `POST /submissions/:id/allow-retake` | Admin, Guru Mapel/Kelas | Menyimpan skor manual esai/karya serta `teacher_note`, atau mereset pengerjaan (`status = 'reset_by_teacher'`) untuk memberi kesempatan ulang terjejak. |
| **Rapor** | `GET /reports/weighted` | Admin, Guru, Siswa | Menghitung nilai akhir berbobot pada `academic_period_id` aktif dengan normalisasi proporsional otomatis. |
| **Materi** | `GET/POST/PUT/DELETE /materials` | Admin, Guru (Tulis), Siswa (Baca) | CRUD ringkasan materi dengan ekstraksi `youtube_video_id` dan relasi `material_images`. |
| **Media Privat** | `POST /media/upload`, `GET /media/:id`, & `DELETE /media/purge` | Terotorisasi RBAC | Unggah tervalidasi *magic bytes* ($\le 2\text{ MB}$), *streaming* gambar privat sesuai hak akses kelas/pemilik, serta pembersihan arsip semester lama. |
| **Migrasi** | `POST /admin/import-legacy-db` | Admin | Utilitas impor satu kali untuk memindahkan data JSON & gambar dari versi prototipe lokal (`sd_ceria_belajar_db_v4`) ke skema MySQL. |

---

## 6. Spesifikasi Fitur & Aturan Bisnis Terkalibrasi

### 6.1. Kalkulasi Rapor Berbobot dengan Normalisasi Proporsional
Setiap pengumpulan siswa berstatus `'active'` terlebih dahulu dinormalisasi ke skala $0\text{–}100$ melalui kolom `normalized_score`. Selanjutnya, rata-rata tiap kategori ($\bar{X}_{\text{Kuis}}$, $\bar{X}_{\text{Tugas}}$, $\bar{X}_{\text{UH}}$) dihitung pada periode semester aktif:

$$\text{Nilai Akhir} = \frac{(W_{\text{Kuis}} \cdot \bar{X}_{\text{Kuis}}) + (W_{\text{Tugas}} \cdot \bar{X}_{\text{Tugas}}) + (W_{\text{UH}} \cdot \bar{X}_{\text{UH}})}{W_{\text{Aktif}}}$$

* **Aturan Normalisasi Proporsional Otomatis**: $W_{\text{Aktif}}$ adalah jumlah bobot dari kategori yang **sudah memiliki minimal 1 nilai** pada mata pelajaran tersebut. Sebagai contoh, jika guru baru mengadakan *Tugas* ($30\%$) dan *Ulangan Harian* ($50\%$) sementara *Kuis* ($20\%$) belum dilaksanakan, maka $W_{\text{Aktif}} = 30 + 50 = 80$, sehingga nilai akhir tetap terskala penuh $0\text{–}100$ tanpa merugikan nilai siswa.
* **Transparansi Rapor Siswa**: Portal siswa menampilkan nilai rapor keseluruhan sekaligus rincian kartu nilai per mata pelajaran beserta predikat (`A`: $\ge 88$, `B`: $75\text{–}87$, `C`: $60\text{–}74$, `D`: $< 60$).

### 6.2. Pemindai Kuis Barcode Tahan Gangguan Jaringan & Konkurensi Tinggi
* **Generator Kartu Cetak PDF A4**: Mencetak kartu QR siswa format grid siap gunting & laminasi dengan kode QR `SDCERIA|{user.id}|{A|B|C|D}`, serta kartu QR Login khusus siswa kelas rendah.
* **Antrean Sinkronisasi Lokal & *Row-Level Locking* di MySQL**:
  * Setiap pemindaian kartu memutar nada konfirmasi *beep* (Web Audio API) dan menyimpan catatan ke `localStorage` queue dengan `scan_uuid` unik (*idempotency key*) agar tahan gangguan Wi-Fi kelas.
  * Di sisi backend, `POST /api/v1/quizzes/:id/barcode-scan` menjalankan transaksi database dengan `SELECT ... FOR UPDATE` pada baris `submissions` siswa terkait sebelum memperbarui `submission_answers` dan menjumlahkan ulang `total_score = SUM(awarded_score)`. Pendekatan ini mencegah *race condition* ketika guru memindai ulang kartu siswa yang mengganti jawaban secara cepat.
  * Tersedia endpoint `POST /api/v1/quizzes/:id/recalculate-scores` apabila guru perlu mengoreksi kunci jawaban setelah sesi kuis selesai dipindai.

### 6.3. Keamanan Lembar Pengerjaan Siswa (*Anti-Leak, Server Timer & Normalisasi Jawaban*)
* **Sanitasi Payload Soal & Pasangan Menjodohkan**: Endpoint `POST /quizzes/:id/attempts/start` menghapus properti kunci jawaban (`correctIndex`, `correctIndices`, `correctBool`, `sampleAnswer`) dari `question_config` sebelum dikirim ke browser siswa, dan mengacak urutan kolom kanan pada tipe soal menjodohkan (`matching`) dengan referensi `pair_id` unik.
* **Normalisasi Jawaban Isian Singkat (`short`)**: Backend mendukung pemisahan variasi jawaban benar dengan tanda `|` serta konfigurasi opsional `normalize_decimal_separator` di `question_config` agar jawaban pecahan desimal seperti `0,5` dan `0.5` dinilai setara pada soal Matematika SD.
* **Timer Otoritatif, *Grace Period* & *Auto-Submit Worker***:
  * Untuk mode tanpa batas waktu (`duration_minutes = 0`), kolom `expires_at` bernilai `NULL`.
  * Untuk ulangan berwaktu, `expires_at` dihitung oleh server saat mulai, dengan *grace period* 15 detik (`submit_grace_seconds`) saat pengumpulan akhir, serta *background worker* tiap menit untuk menutup sesi yang melewati batas waktu.
  * Kejadian `visibilitychange` dilaporkan ke `POST /attempts/:id/violation`; jika melewati batas konfigurasi, ujian otomatis dikunci dengan `exited_early = 1`.
* **Mekanisme *Retake* Terjejak**: Tombol **"Izinkan Ulang"** menandai pengumpulan lama menjadi `status = 'reset_by_teacher'`, mencatatnya ke `audit_logs`, dan mengizinkan siswa memulai sesi baru dengan `attempt_number + 1`.

### 6.4. Ringkasan Materi & Siklus Hidup Media Privat
* **Video YouTube Mode Privasi**: Merender pemutar video menggunakan domain `https://www.youtube-nocookie.com/embed/{youtube_video_id}?rel=0&modestbranding=1` untuk melindungi privasi siswa SD dari pelacakan cookie iklan pihak ketiga.
* **Penyajian Media Privat (`GET /api/v1/media/:id`) & Siklus Status (`temporary` → `active` → `purged`)**:
  * Seluruh gambar disajikan melalui endpoint terotorisasi yang memvalidasi hak akses pengguna terhadap kelas atau kepemilikan karya siswa.
  * Dashboard admin menampilkan pemakaian ruang penyimpanan dari `SUM(file_size_bytes)` pada tabel `media_assets` (`status = 'active'`).
  * Tombol **Hapus Arsip Media Semester Lama** menghapus berkas fisik semester lampau dan mengubah status asetnya menjadi `'purged'` sehingga UI menampilkan pemberitahuan *"Arsip gambar semester lama telah dibersihkan"* secara rapi tanpa ikon gambar rusak.
