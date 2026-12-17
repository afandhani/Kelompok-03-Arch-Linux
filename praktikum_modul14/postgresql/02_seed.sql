-- =====================================================================
-- Modul 14 - Optimisasi Query, Transaksi, dan Evaluasi Jenis Basis Data
-- 02_seed.sql
--
-- Data uji:
--   5 kelompok akses
--   500 pengguna (20 admin, 60 guru, 160 DKV, 140 RPL, 120 Multimedia)
--   5 laboratorium dan 20 perangkat
--   10 aplikasi dan 32 pemetaan hak akses
--   50.000 sesi login dan 150.000 aktivitas
--
-- Jalankan:
--   psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f 02_seed.sql
-- =====================================================================

SET search_path TO modul14, public;

TRUNCATE aktivitas_sesi, sesi_login, uji_transaksi,
         hak_akses_aplikasi, perangkat, lab_komputer,
         pengguna, aplikasi, kelompok_akses
    RESTART IDENTITY CASCADE;

-- ---------------------------------------------------------------------
-- 1. Kelompok akses
-- ---------------------------------------------------------------------
INSERT INTO kelompok_akses (id_kelompok_akses, nama_kelompok_akses, deskripsi)
VALUES
    (1, 'Admin IT', 'Administrator sistem dan perangkat laboratorium'),
    (2, 'Guru', 'Tenaga pendidik yang memakai laboratorium'),
    (3, 'Siswa DKV', 'Siswa jurusan desain komunikasi visual'),
    (4, 'Siswa RPL', 'Siswa jurusan rekayasa perangkat lunak'),
    (5, 'Siswa Multimedia', 'Siswa jurusan multimedia');

-- ---------------------------------------------------------------------
-- 2. Laboratorium dan perangkat
-- ---------------------------------------------------------------------
INSERT INTO lab_komputer (id_lab, nama_lab, lokasi)
VALUES
    (1, 'Lab DKV', 'Gedung A Lantai 2'),
    (2, 'Lab RPL', 'Gedung A Lantai 3'),
    (3, 'Lab Multimedia', 'Gedung B Lantai 1'),
    (4, 'Lab Perpustakaan', 'Gedung C Lantai 1'),
    (5, 'Lab Umum', 'Gedung B Lantai 2');

INSERT INTO perangkat (id_perangkat, nama_perangkat, sistem_operasi, status, id_lab)
SELECT
    i,
    CASE
        WHEN i <= 4  THEN 'PC-DKV-'  || lpad(i::text, 2, '0')
        WHEN i <= 8  THEN 'PC-RPL-'  || lpad((i - 4)::text, 2, '0')
        WHEN i <= 12 THEN 'PC-MM-'   || lpad((i - 8)::text, 2, '0')
        WHEN i <= 16 THEN 'PC-PUS-'  || lpad((i - 12)::text, 2, '0')
        ELSE              'PC-UMUM-' || lpad((i - 16)::text, 2, '0')
    END,
    CASE WHEN i BETWEEN 5 AND 8 OR i BETWEEN 17 AND 20 THEN 'Linux' ELSE 'Windows' END,
    CASE
        WHEN i % 13 = 0 THEN 'bermasalah'
        WHEN i % 5  = 0 THEN 'offline'
        ELSE 'online'
    END,
    CASE
        WHEN i <= 4  THEN 1
        WHEN i <= 8  THEN 2
        WHEN i <= 12 THEN 3
        WHEN i <= 16 THEN 4
        ELSE 5
    END
FROM generate_series(1, 20) AS g(i);

-- ---------------------------------------------------------------------
-- 3. Aplikasi dan hak akses kelompok
-- ---------------------------------------------------------------------
INSERT INTO aplikasi (id_aplikasi, nama_aplikasi, kategori)
VALUES
    (1,  'Blender',            'Multimedia'),
    (2,  'Adobe Photoshop',    'Desain Grafis'),
    (3,  'Adobe Illustrator',  'Desain Grafis'),
    (4,  'Figma',              'Desain Grafis'),
    (5,  'Visual Studio Code', 'Pemrograman'),
    (6,  'Docker Desktop',     'DevOps'),
    (7,  'MySQL Workbench',    'Basis Data'),
    (8,  'Neo4j Browser',      'Basis Data'),
    (9,  'Web Browser',        'Umum'),
    (10, 'Microsoft Office',   'Produktivitas');

INSERT INTO hak_akses_aplikasi (id_kelompok_akses, id_aplikasi)
SELECT 1, i FROM generate_series(1, 10) AS g(i)
UNION ALL
SELECT 2, i FROM (VALUES (1), (2), (3), (4), (9), (10)) AS v(i)
UNION ALL
SELECT 3, i FROM (VALUES (1), (2), (3), (4), (9)) AS v(i)
UNION ALL
SELECT 4, i FROM (VALUES (5), (6), (7), (8), (9), (10)) AS v(i)
UNION ALL
SELECT 5, i FROM (VALUES (1), (2), (3), (4), (9)) AS v(i);

-- ---------------------------------------------------------------------
-- 4. 500 pengguna
--    Pembagian: 20 admin, 60 guru, 160 DKV, 140 RPL, 120 Multimedia.
--    Nama memakai daftar fiktif umum, bukan nama anggota kelompok.
-- ---------------------------------------------------------------------
INSERT INTO pengguna (
    id_pengguna, nama, email, password_hash,
    status_aktif, tipe, id_kelompok_akses
)
SELECT
    i,
    (ARRAY['Ahmad', 'Bella', 'Candra', 'Dian', 'Erik',
           'Fani', 'Galih', 'Hesti', 'Iwan', 'Jihan'])[1 + (i % 10)]
        || ' ' ||
    (ARRAY['Kusuma', 'Mahendra', 'Nuraini', 'Oktavia', 'Pangestu',
           'Rachmawati', 'Siswanto', 'Tanjung', 'Utami', 'Wibowo'])[1 + ((i / 10) % 10)]
        || ' ' || i,
    'pengguna' || lpad(i::text, 3, '0') || '@nexora.test',
    '$2b$12$' || substr(md5(i::text), 1, 53),
    (i % 17 <> 0),
    CASE
        WHEN i <= 20  THEN 'admin'
        WHEN i <= 80  THEN 'guru'
        ELSE 'siswa'
    END,
    CASE
        WHEN i <= 20  THEN 1
        WHEN i <= 80  THEN 2
        WHEN i <= 240 THEN 3
        WHEN i <= 380 THEN 4
        ELSE 5
    END
FROM generate_series(1, 500) AS g(i);

-- ---------------------------------------------------------------------
-- 5. 50.000 sesi login
--    Sesi disebar sepanjang 2026; 10 persen masih aktif (logout NULL).
-- ---------------------------------------------------------------------
INSERT INTO sesi_login (
    id_sesi, id_pengguna, id_perangkat, waktu_login, waktu_logout
)
SELECT
    g.i,
    p.id_pengguna,
    CASE p.id_kelompok_akses
        WHEN 3 THEN 1 + ((g.i - 1) % 4)
        WHEN 4 THEN 5 + ((g.i - 1) % 4)
        WHEN 5 THEN 9 + ((g.i - 1) % 4)
        WHEN 1 THEN 17 + ((g.i - 1) % 4)
        ELSE 13 + ((g.i - 1) % 4)
    END,
    TIMESTAMP '2026-01-01 00:00:00'
        + (((g.i * 17) % 335) * INTERVAL '1 day')
        + (((g.i * 7)  % 24)  * INTERVAL '1 hour')
        + (((g.i * 11) % 60)  * INTERVAL '1 minute'),
    CASE
        WHEN g.i % 10 = 0 THEN NULL
        ELSE TIMESTAMP '2026-01-01 00:00:00'
            + (((g.i * 17) % 335) * INTERVAL '1 day')
            + (((g.i * 7)  % 24)  * INTERVAL '1 hour')
            + (((g.i * 11) % 60)  * INTERVAL '1 minute')
            + ((20 + (g.i % 100)) * INTERVAL '1 minute')
    END
FROM generate_series(1, 50000) AS g(i)
JOIN pengguna p ON p.id_pengguna = 1 + ((g.i - 1) % 500);

-- ---------------------------------------------------------------------
-- 6. 150.000 aktivitas (tiga aktivitas per sesi)
-- ---------------------------------------------------------------------
INSERT INTO aktivitas_sesi (
    id_aktivitas, id_sesi, waktu_akses, aksi, hasil, id_aplikasi
)
SELECT
    (g.i - 1) * 3 + k.j,
    s.id_sesi,
    s.waktu_login + (k.j * INTERVAL '7 minutes'),
    (ARRAY['membuka aplikasi', 'mengunggah tugas', 'mengakses modul',
           'menjalankan aplikasi', 'mengunduh berkas'])[1 + ((g.i + k.j) % 5)],
    CASE WHEN (g.i + k.j) % 29 = 0 THEN 'ditolak' ELSE 'diizinkan' END,
    CASE p.id_kelompok_akses
        WHEN 1 THEN 1 + ((g.i + k.j) % 10)
        WHEN 2 THEN (ARRAY[1, 2, 3, 4, 9, 10])[1 + ((g.i + k.j) % 6)]
        WHEN 3 THEN (ARRAY[1, 2, 3, 4, 9])[1 + ((g.i + k.j) % 5)]
        WHEN 4 THEN (ARRAY[5, 6, 7, 8, 9, 10])[1 + ((g.i + k.j) % 6)]
        ELSE        (ARRAY[1, 2, 3, 4, 9])[1 + ((g.i + k.j) % 5)]
    END
FROM generate_series(1, 50000) AS g(i)
CROSS JOIN generate_series(1, 3) AS k(j)
JOIN sesi_login s ON s.id_sesi = g.i
JOIN pengguna p ON p.id_pengguna = s.id_pengguna;

-- ---------------------------------------------------------------------
-- 7. Tabel kecil untuk uji transaksi
-- ---------------------------------------------------------------------
INSERT INTO uji_transaksi (id, keterangan, nilai)
VALUES
    (1, 'saldo utama', 100),
    (2, 'saldo cadangan', 50),
    (3, 'batas minimum', 0);

-- ---------------------------------------------------------------------
-- 8. Statistik untuk optimizer
-- ---------------------------------------------------------------------
ANALYZE kelompok_akses;
ANALYZE pengguna;
ANALYZE lab_komputer;
ANALYZE perangkat;
ANALYZE aplikasi;
ANALYZE hak_akses_aplikasi;
ANALYZE sesi_login;
ANALYZE aktivitas_sesi;
ANALYZE uji_transaksi;

-- ---------------------------------------------------------------------
-- 9. Verifikasi jumlah data
-- ---------------------------------------------------------------------
SELECT 'kelompok_akses' AS tabel, count(*) AS jumlah FROM kelompok_akses
UNION ALL SELECT 'pengguna', count(*) FROM pengguna
UNION ALL SELECT 'lab_komputer', count(*) FROM lab_komputer
UNION ALL SELECT 'perangkat', count(*) FROM perangkat
UNION ALL SELECT 'aplikasi', count(*) FROM aplikasi
UNION ALL SELECT 'hak_akses_aplikasi', count(*) FROM hak_akses_aplikasi
UNION ALL SELECT 'sesi_login', count(*) FROM sesi_login
UNION ALL SELECT 'aktivitas_sesi', count(*) FROM aktivitas_sesi;

SELECT k.nama_kelompok_akses, count(*) AS jumlah_pengguna
FROM pengguna p
JOIN kelompok_akses k ON k.id_kelompok_akses = p.id_kelompok_akses
GROUP BY k.id_kelompok_akses, k.nama_kelompok_akses
ORDER BY k.id_kelompok_akses;
