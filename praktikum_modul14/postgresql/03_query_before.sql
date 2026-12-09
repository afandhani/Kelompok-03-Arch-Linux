-- =====================================================================
-- Modul 14 - Query awal (sebelum optimisasi)
-- Kebutuhan: rekap aktivitas "Web Browser" per kelompok pada Oktober 2026.
-- Query memakai WHERE, JOIN, dan agregasi.
-- =====================================================================

SET search_path TO modul14, public;

-- === HASIL QUERY AWAL ===
WITH aplikasi_target AS (
    SELECT id_aplikasi
    FROM aplikasi
    WHERE nama_aplikasi = 'Web Browser'
)
SELECT
    k.nama_kelompok_akses,
    COUNT(*) AS jumlah_aktivitas,
    COUNT(DISTINCT p.id_pengguna) AS pengguna_unik,
    ROUND(AVG(EXTRACT(EPOCH FROM (a.waktu_akses - s.waktu_login)) / 60)::numeric, 2)
        AS rata_menit_sejak_login
FROM aktivitas_sesi a
JOIN aplikasi_target t ON t.id_aplikasi = a.id_aplikasi
JOIN sesi_login s ON s.id_sesi = a.id_sesi
JOIN pengguna p ON p.id_pengguna = s.id_pengguna
JOIN kelompok_akses k ON k.id_kelompok_akses = p.id_kelompok_akses
WHERE a.waktu_akses >= TIMESTAMP '2026-10-01'
  AND a.waktu_akses <  TIMESTAMP '2026-11-01'
GROUP BY k.nama_kelompok_akses
ORDER BY jumlah_aktivitas DESC;

-- === EXPLAIN ANALYZE SEBELUM INDEKS ===
EXPLAIN (ANALYZE, BUFFERS, VERBOSE, FORMAT TEXT)
WITH aplikasi_target AS (
    SELECT id_aplikasi
    FROM aplikasi
    WHERE nama_aplikasi = 'Web Browser'
)
SELECT
    k.nama_kelompok_akses,
    COUNT(*) AS jumlah_aktivitas,
    COUNT(DISTINCT p.id_pengguna) AS pengguna_unik,
    ROUND(AVG(EXTRACT(EPOCH FROM (a.waktu_akses - s.waktu_login)) / 60)::numeric, 2)
        AS rata_menit_sejak_login
FROM aktivitas_sesi a
JOIN aplikasi_target t ON t.id_aplikasi = a.id_aplikasi
JOIN sesi_login s ON s.id_sesi = a.id_sesi
JOIN pengguna p ON p.id_pengguna = s.id_pengguna
JOIN kelompok_akses k ON k.id_kelompok_akses = p.id_kelompok_akses
WHERE a.waktu_akses >= TIMESTAMP '2026-10-01'
  AND a.waktu_akses <  TIMESTAMP '2026-11-01'
GROUP BY k.nama_kelompok_akses
ORDER BY jumlah_aktivitas DESC;
