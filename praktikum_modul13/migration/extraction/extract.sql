-- =====================================================================
-- Modul 13 | Ekstraksi data sumber PostgreSQL -> CSV
-- Proyek    : Nexora Education
-- Sumber    : PostgreSQL 18, basis data nexora_modul11, skema nexora
-- Keluaran  : 12 berkas CSV di migration/extraction/raw/
--
-- Prinsip:
--   1. Koneksi hanya membaca (READ ONLY) dan memakai satu snapshot
--      (REPEATABLE READ) agar seluruh berkas konsisten.
--   2. Satu berkas untuk satu jenis simpul atau hubungan.
--   3. Kolom password_hash TIDAK diekspor.
--   4. log_aktivitas TIDAK diekspor karena tetap di PostgreSQL.
--
-- Cara menjalankan (dari akar repositori):
--   psql -h localhost -p 5433 -U nexora -d nexora_modul11 `
--        -v ON_ERROR_STOP=1 -f migration/extraction/extract.sql
--
-- Atau gunakan pembungkus:
--   powershell -ExecutionPolicy Bypass `
--     -File migration/extraction/run_extract.ps1 -Port 5433
-- =====================================================================

\set ON_ERROR_STOP on
\pset footer off

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;

-- ---------------------------------------------------------------------
-- A. Berkas simpul
-- ---------------------------------------------------------------------

-- A1. Lab
\copy (SELECT id_lab AS id, nama_lab AS nama, lokasi FROM nexora.lab_komputer ORDER BY id_lab) TO 'migration/extraction/raw/lab.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- A2. Perangkat
--     Kolom spesifikasi masih berupa JSONB (teks JSON) dan akan
--     diratakan oleh transform.py.
\copy (SELECT id_perangkat AS id, nama_perangkat AS nama, sistem_operasi AS os, status, id_lab, spesifikasi::text AS spesifikasi FROM nexora.perangkat ORDER BY id_perangkat) TO 'migration/extraction/raw/perangkat.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- A3. Pengguna
--     Subtipe admin_it, guru, dan siswa digabung dengan LEFT JOIN agar
--     satu pengguna menghasilkan satu baris. password_hash sengaja
--     tidak dipilih.
\copy (SELECT p.id_pengguna AS id, p.nama, p.email, p.tipe, p.status_aktif, a.hak_akses_perangkat, g.nip, g.mata_pelajaran, s.nis, s.kelas, p.id_kelompok_akses FROM nexora.pengguna p LEFT JOIN nexora.admin_it a ON a.id_pengguna = p.id_pengguna LEFT JOIN nexora.guru g ON g.id_pengguna = p.id_pengguna LEFT JOIN nexora.siswa s ON s.id_pengguna = p.id_pengguna ORDER BY p.id_pengguna) TO 'migration/extraction/raw/pengguna.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- A4. Kelompok akses
\copy (SELECT id_kelompok_akses AS id, nama_kelompok_akses AS nama, deskripsi FROM nexora.kelompok_akses ORDER BY id_kelompok_akses) TO 'migration/extraction/raw/kelompok_akses.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- A5. Aplikasi
--     Kolom metadata masih berupa JSONB dan akan diratakan.
\copy (SELECT id_aplikasi AS id, nama_aplikasi AS nama, kategori, metadata::text AS metadata FROM nexora.aplikasi ORDER BY id_aplikasi) TO 'migration/extraction/raw/aplikasi.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- A6. Sesi
--     Waktu diekspor sebagai teks apa adanya; transform.py mengubahnya
--     menjadi ISO 8601 dan menghitung durasi_menit.
\copy (SELECT id_sesi AS id, id_pengguna, id_perangkat, waktu_login::text AS mulai, waktu_logout::text AS selesai FROM nexora.sesi_login ORDER BY id_sesi) TO 'migration/extraction/raw/sesi.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- ---------------------------------------------------------------------
-- B. Berkas hubungan
-- ---------------------------------------------------------------------

-- B1. Perangkat -> Lab
\copy (SELECT id_perangkat, id_lab FROM nexora.perangkat ORDER BY id_perangkat) TO 'migration/extraction/raw/berada_di.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- B2. Pengguna -> KelompokAkses
\copy (SELECT id_pengguna, id_kelompok_akses FROM nexora.pengguna ORDER BY id_pengguna) TO 'migration/extraction/raw/tergabung.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- B3. KelompokAkses -> Aplikasi (tabel penghubung M:N)
\copy (SELECT id_kelompok_akses AS id_kelompok, id_aplikasi FROM nexora.hak_akses_aplikasi ORDER BY id_kelompok_akses, id_aplikasi) TO 'migration/extraction/raw/boleh_mengakses.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- B4. Sesi -> Pengguna
\copy (SELECT id_sesi, id_pengguna FROM nexora.sesi_login ORDER BY id_sesi) TO 'migration/extraction/raw/dilakukan_oleh.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- B5. Sesi -> Perangkat
\copy (SELECT id_sesi, id_perangkat FROM nexora.sesi_login ORDER BY id_sesi) TO 'migration/extraction/raw/di_perangkat.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- B6. Sesi -> Aplikasi (entitas lemah aktivitas_sesi)
--     Kunci utama aktivitas_sesi adalah (id_sesi, waktu_akses). Kedua
--     nilai digabung menjadi id_aktivitas agar hubungan MEMBUKA dapat
--     dimuat ulang tanpa menggandakan data.
--     Baris tanpa id_aplikasi tidak dapat membentuk hubungan dan
--     dipisahkan (tidak dimuat).
\copy (SELECT id_sesi, id_aplikasi, waktu_akses::text AS waktu_akses, aksi, hasil, id_sesi::text || '|' || replace(waktu_akses::text, ' ', 'T') AS id_aktivitas FROM nexora.aktivitas_sesi WHERE id_aplikasi IS NOT NULL ORDER BY id_sesi, waktu_akses) TO 'migration/extraction/raw/membuka.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

COMMIT;

-- ---------------------------------------------------------------------
-- C. Ringkasan ekstraksi (tampil di layar, bukan berkas CSV)
-- ---------------------------------------------------------------------
\echo ''
\echo '=== Ringkasan baris yang diekstraksi ==='

SELECT 'lab_komputer' AS tabel, count(*) AS baris FROM nexora.lab_komputer
UNION ALL SELECT 'perangkat',          count(*) FROM nexora.perangkat
UNION ALL SELECT 'pengguna',           count(*) FROM nexora.pengguna
UNION ALL SELECT 'admin_it',           count(*) FROM nexora.admin_it
UNION ALL SELECT 'guru',               count(*) FROM nexora.guru
UNION ALL SELECT 'siswa',              count(*) FROM nexora.siswa
UNION ALL SELECT 'kelompok_akses',     count(*) FROM nexora.kelompok_akses
UNION ALL SELECT 'aplikasi',           count(*) FROM nexora.aplikasi
UNION ALL SELECT 'hak_akses_aplikasi', count(*) FROM nexora.hak_akses_aplikasi
UNION ALL SELECT 'sesi_login',         count(*) FROM nexora.sesi_login
UNION ALL SELECT 'aktivitas_sesi',     count(*) FROM nexora.aktivitas_sesi
ORDER BY tabel;

\echo ''
\echo '=== Baris yang sengaja tidak dimigrasikan ==='

SELECT 'log_aktivitas (tetap di PostgreSQL)' AS keterangan, count(*) AS baris
FROM nexora.log_aktivitas
UNION ALL
SELECT 'aktivitas_sesi tanpa id_aplikasi', count(*)
FROM nexora.aktivitas_sesi
WHERE id_aplikasi IS NULL;

\echo ''
\echo 'Ekstraksi selesai. Periksa 12 berkas CSV di migration/extraction/raw/.'
