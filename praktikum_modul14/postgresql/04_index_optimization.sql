-- =====================================================================
-- Modul 14 - Optimisasi indeks
-- Dijalankan setelah EXPLAIN sebelum optimisasi diambil.
-- Indeks disesuaikan dengan pola filter dan JOIN pada query.
-- =====================================================================

SET search_path TO modul14, public;

-- Filter utama: id_aplikasi + rentang waktu_akses.
CREATE INDEX IF NOT EXISTS idx_aktivitas_aplikasi_waktu
    ON aktivitas_sesi (id_aplikasi, waktu_akses);

-- JOIN aktivitas -> sesi.
CREATE INDEX IF NOT EXISTS idx_aktivitas_sesi
    ON aktivitas_sesi (id_sesi);

-- JOIN sesi -> pengguna dan filter kelompok.
CREATE INDEX IF NOT EXISTS idx_sesi_pengguna
    ON sesi_login (id_pengguna);

-- Filter kelompok pada tabel pengguna.
CREATE INDEX IF NOT EXISTS idx_pengguna_kelompok
    ON pengguna (id_kelompok_akses);

-- Rentang waktu login, berguna untuk query periode lain.
CREATE INDEX IF NOT EXISTS idx_sesi_waktu_login
    ON sesi_login (waktu_login);

ANALYZE aktivitas_sesi;
ANALYZE sesi_login;
ANALYZE pengguna;

-- === INDEKS YANG DIBUAT ===
SELECT
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'modul14'
ORDER BY tablename, indexname;
