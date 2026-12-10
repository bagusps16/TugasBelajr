-- ============================================================================
-- Rumah TUGAS Belajar / SD Ceria Belajar
-- Skema awal MySQL 8.0+ (InnoDB, utf8mb4_unicode_ci, UUID v4 CHAR(36))
-- Sumber: blueprint pada AGENTS.md
--
-- Sifat: idempotent untuk pembuatan tabel baru. Perubahan struktur lanjutan
-- harus dilakukan melalui migrasi berversi, bukan dengan mengubah file ini.
-- ============================================================================

SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS sd_ceria_belajar
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE sd_ceria_belajar;

-- 1. Konfigurasi umum sekolah & pembobotan rapor
CREATE TABLE IF NOT EXISTS school_settings (
  id CHAR(36) PRIMARY KEY,
  school_name VARCHAR(150) NOT NULL DEFAULT 'SD Ceria Belajar',
  weight_kuis DECIMAL(5,2) NOT NULL DEFAULT 20.00,
  weight_tugas DECIMAL(5,2) NOT NULL DEFAULT 30.00,
  weight_ulangan DECIMAL(5,2) NOT NULL DEFAULT 50.00,
  max_upload_bytes INT UNSIGNED NOT NULL DEFAULT 2097152,
  submit_grace_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 15,
  max_tab_switch_count TINYINT UNSIGNED NOT NULL DEFAULT 3,
  max_tab_away_seconds SMALLINT UNSIGNED NOT NULL DEFAULT 20,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Periode akademik / semester
CREATE TABLE IF NOT EXISTS academic_periods (
  id CHAR(36) PRIMARY KEY,
  academic_year VARCHAR(20) NOT NULL,
  semester ENUM('Ganjil', 'Genap') NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 0,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_year_semester (academic_year, semester)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Master jenjang kelas (Kelas 1 - Kelas 6)
CREATE TABLE IF NOT EXISTS classes (
  id CHAR(36) PRIMARY KEY,
  code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(50) NOT NULL UNIQUE,
  grade_level TINYINT UNSIGNED NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Master mata pelajaran (wajib & muatan lokal)
CREATE TABLE IF NOT EXISTS subjects (
  id CHAR(36) PRIMARY KEY,
  code VARCHAR(32) NOT NULL UNIQUE,
  name VARCHAR(100) NOT NULL UNIQUE,
  icon VARCHAR(16) NOT NULL DEFAULT '📘',
  badge_color VARCHAR(100) NOT NULL DEFAULT 'bg-sky-100 text-sky-800 border-sky-200',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Pengguna (admin, guru, siswa) dengan soft delete
CREATE TABLE IF NOT EXISTS users (
  id CHAR(36) PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  username VARCHAR(60) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  must_change_password TINYINT(1) NOT NULL DEFAULT 0,
  role ENUM('admin', 'guru', 'siswa') NOT NULL DEFAULT 'siswa',
  current_class_id CHAR(36) NULL,
  avatar VARCHAR(16) DEFAULT '🎓',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT fk_users_class FOREIGN KEY (current_class_id) REFERENCES classes(id) ON DELETE SET NULL,
  INDEX idx_users_role_class (role, current_class_id, deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Riwayat penempatan kelas siswa per periode akademik
CREATE TABLE IF NOT EXISTS student_enrollments (
  id CHAR(36) PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  academic_period_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  student_number VARCHAR(30) NULL,
  status ENUM('active', 'promoted', 'graduated', 'transferred') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_student_period (student_id, academic_period_id),
  CONSTRAINT fk_enroll_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_enroll_period FOREIGN KEY (academic_period_id) REFERENCES academic_periods(id) ON DELETE CASCADE,
  CONSTRAINT fk_enroll_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE RESTRICT,
  INDEX idx_enroll_period_class (academic_period_id, class_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Pivot penugasan guru per kelas & mata pelajaran
CREATE TABLE IF NOT EXISTS teacher_assignments (
  id CHAR(36) PRIMARY KEY,
  teacher_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_teacher_class_subject (teacher_id, class_id, subject_id),
  CONSTRAINT fk_ta_teacher FOREIGN KEY (teacher_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_ta_class FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
  CONSTRAINT fk_ta_subject FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Sesi login & perlindungan rate-limit
CREATE TABLE IF NOT EXISTS user_sessions (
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS login_attempts (
  id CHAR(36) PRIMARY KEY,
  username VARCHAR(60) NOT NULL,
  ip_address VARCHAR(45) NOT NULL,
  failed_count TINYINT UNSIGNED NOT NULL DEFAULT 1,
  locked_until DATETIME NULL,
  last_attempt_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_login_user_ip (username, ip_address)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Registri aset media privat (temporary -> active -> purged)
CREATE TABLE IF NOT EXISTS media_assets (
  id CHAR(36) PRIMARY KEY,
  storage_key VARCHAR(255) NOT NULL,
  mime_type VARCHAR(60) NOT NULL DEFAULT 'image/jpeg',
  file_size_bytes INT UNSIGNED NOT NULL DEFAULT 0,
  status ENUM('temporary', 'active', 'purged') NOT NULL DEFAULT 'temporary',
  owner_type ENUM('question', 'material', 'submission_overall', 'submission_answer') NOT NULL,
  owner_id CHAR(36) NULL,
  uploaded_by CHAR(36) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  purged_at TIMESTAMP NULL DEFAULT NULL,
  CONSTRAINT fk_media_uploader FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_media_lifecycle (status, owner_type, owner_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Paket tugas, ulangan harian & kuis barcode
CREATE TABLE IF NOT EXISTS quizzes (
  id CHAR(36) PRIMARY KEY,
  academic_period_id CHAR(36) NOT NULL,
  title VARCHAR(200) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  mode ENUM('tugas', 'ulangan', 'kuis') NOT NULL DEFAULT 'tugas',
  duration_minutes SMALLINT UNSIGNED NOT NULL DEFAULT 0,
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. Butir pertanyaan (7 tipe soal)
CREATE TABLE IF NOT EXISTS quiz_questions (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  question_type ENUM(
    'mc',
    'mc_complex',
    'true_false',
    'matching',
    'short',
    'essay',
    'file_upload'
  ) NOT NULL,
  prompt TEXT NOT NULL,
  media_asset_id CHAR(36) NULL,
  points DECIMAL(6,2) NOT NULL DEFAULT 25.00,
  question_config JSON NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_questions_quiz FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE,
  CONSTRAINT fk_questions_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE SET NULL,
  INDEX idx_questions_quiz_order (quiz_id, sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. Sesi pengerjaan siswa (timer server, pelanggaran tab & retake)
CREATE TABLE IF NOT EXISTS exam_attempts (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  student_id CHAR(36) NOT NULL,
  attempt_number TINYINT UNSIGNED NOT NULL DEFAULT 1,
  status ENUM('in_progress', 'submitted', 'expired', 'reset_by_teacher') NOT NULL DEFAULT 'in_progress',
  question_order JSON NULL,
  draft_answers JSON NULL,
  current_slide_index SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  tab_violation_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
  total_tab_away_seconds INT UNSIGNED NOT NULL DEFAULT 0,
  started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NULL DEFAULT NULL,
  last_heartbeat_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_quiz_student_attempt (quiz_id, student_id, attempt_number),
  CONSTRAINT fk_attempt_quiz FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE,
  CONSTRAINT fk_attempt_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_attempt_active (quiz_id, student_id, status),
  INDEX idx_attempt_expiry_worker (status, expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. Hasil pengumpulan & rekap nilai akhir
CREATE TABLE IF NOT EXISTS submissions (
  id CHAR(36) PRIMARY KEY,
  quiz_id CHAR(36) NOT NULL,
  student_id CHAR(36) NOT NULL,
  attempt_id CHAR(36) NULL,
  class_id_snapshot CHAR(36) NOT NULL,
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. Rincian jawaban & analisis butir soal
CREATE TABLE IF NOT EXISTS submission_answers (
  id CHAR(36) PRIMARY KEY,
  submission_id CHAR(36) NOT NULL,
  question_id CHAR(36) NOT NULL,
  answer_data JSON NULL,
  media_asset_id CHAR(36) NULL,
  max_points_snapshot DECIMAL(6,2) NOT NULL DEFAULT 25.00,
  awarded_score DECIMAL(6,2) NOT NULL DEFAULT 0.00,
  is_correct TINYINT(1) NULL,
  UNIQUE KEY uq_sub_question (submission_id, question_id),
  CONSTRAINT fk_ans_submission FOREIGN KEY (submission_id) REFERENCES submissions(id) ON DELETE CASCADE,
  CONSTRAINT fk_ans_question FOREIGN KEY (question_id) REFERENCES quiz_questions(id) ON DELETE CASCADE,
  CONSTRAINT fk_ans_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE SET NULL,
  INDEX idx_ans_question_stats (question_id, is_correct)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. Ringkasan materi pembelajaran
CREATE TABLE IF NOT EXISTS materials (
  id CHAR(36) PRIMARY KEY,
  academic_period_id CHAR(36) NOT NULL,
  title VARCHAR(200) NOT NULL,
  subject_id CHAR(36) NOT NULL,
  class_id CHAR(36) NOT NULL,
  youtube_video_id VARCHAR(20) NULL,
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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. Gambar ilustrasi ringkasan materi
CREATE TABLE IF NOT EXISTS material_images (
  id CHAR(36) PRIMARY KEY,
  material_id CHAR(36) NOT NULL,
  media_asset_id CHAR(36) NOT NULL,
  sort_order SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  CONSTRAINT fk_mat_img_material FOREIGN KEY (material_id) REFERENCES materials(id) ON DELETE CASCADE,
  CONSTRAINT fk_mat_img_media FOREIGN KEY (media_asset_id) REFERENCES media_assets(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 17. Log audit aktivitas penting
CREATE TABLE IF NOT EXISTS audit_logs (
  id CHAR(36) PRIMARY KEY,
  actor_id CHAR(36) NULL,
  action VARCHAR(80) NOT NULL,
  target_type VARCHAR(50) NOT NULL,
  target_id CHAR(36) NOT NULL,
  details JSON NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_actor_time (actor_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
