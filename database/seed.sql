-- ============================================================================
-- Data awal statis Rumah TUGAS Belajar
-- Aman dijalankan berulang (INSERT IGNORE / NOT EXISTS).
-- Periode akademik dan akun admin sengaja tidak di-seed: keduanya bergantung
-- pada tahun ajaran berjalan dan harus dibuat melalui alur aplikasi/admin.
-- ============================================================================

SET NAMES utf8mb4;

USE sd_ceria_belajar;

-- Konfigurasi sekolah (satu baris)
INSERT INTO school_settings (
  id,
  school_name,
  weight_kuis,
  weight_tugas,
  weight_ulangan,
  max_upload_bytes,
  submit_grace_seconds,
  max_tab_switch_count,
  max_tab_away_seconds
)
SELECT
  '84e4fc4e-f661-475f-8e66-d2318467cc6d',
  'SD Ceria Belajar',
  20.00,
  30.00,
  50.00,
  2097152,
  15,
  3,
  20
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM school_settings LIMIT 1);

-- Master kelas
INSERT IGNORE INTO classes (id, code, name, grade_level) VALUES
  ('39645231-8462-4f84-b6d8-24fe43cac31a', 'KLS-1', 'Kelas 1', 1),
  ('a81eb44a-3d57-4d54-b166-c1d393e322d8', 'KLS-2', 'Kelas 2', 2),
  ('e3069d77-084d-4b00-bfe6-f49895d92237', 'KLS-3', 'Kelas 3', 3),
  ('71367d8a-5070-4474-add3-a3ec3ab56983', 'KLS-4', 'Kelas 4', 4),
  ('393a91cd-f9ae-4c02-8283-d32e35e24ba6', 'KLS-5', 'Kelas 5', 5),
  ('f086d6ae-5f70-4821-8f0b-ad7df7d07df2', 'KLS-6', 'Kelas 6', 6);

-- Master mata pelajaran (wajib & muatan lokal)
INSERT IGNORE INTO subjects (id, code, name, icon, badge_color) VALUES
  ('b474abb8-8bbb-4d7e-850a-515368d29ba1', 'matematika', 'Matematika', '📘', 'bg-sky-100 text-sky-800 border-sky-200'),
  ('4d79e259-0426-4081-97e1-f76568465eea', 'bindo', 'Bahasa Indonesia', '📖', 'bg-rose-100 text-rose-800 border-rose-200'),
  ('d5a7c570-686b-4312-836e-7c22b3d1841e', 'ipas', 'IPAS', '🔬', 'bg-emerald-100 text-emerald-800 border-emerald-200'),
  ('eb81100d-4e74-499c-9d00-4ddc2eea8bd5', 'pjok', 'PJOK', '⚽', 'bg-orange-100 text-orange-800 border-orange-200'),
  ('888b44a8-0cc6-4937-bd5f-7c4ae6146650', 'agama', 'Pendidikan Agama', '🕌', 'bg-violet-100 text-violet-800 border-violet-200'),
  ('77cf5606-f80a-489a-8425-9a17cee41719', 'pancasila', 'Pendidikan Pancasila', '🇮🇩', 'bg-red-100 text-red-800 border-red-200'),
  ('b9a02cfe-548d-4d1c-8935-d7b185ada043', 'seni', 'Seni Budaya', '🎨', 'bg-pink-100 text-pink-800 border-pink-200'),
  ('69ad6bbd-432a-4aa6-a6ef-9d285aa6e546', 'inggris', 'Bahasa Inggris', '🌍', 'bg-indigo-100 text-indigo-800 border-indigo-200');
