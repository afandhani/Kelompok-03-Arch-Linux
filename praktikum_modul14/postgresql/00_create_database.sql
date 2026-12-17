-- =====================================================================
-- Modul 14 - Optimisasi Query, Transaksi, dan Evaluasi Jenis Basis Data
-- 00_create_database.sql
--
-- Tujuan : membuat basis data uji terpisah agar data proyek pada
--          nexora_modul11 tidak berubah.
-- Jalankan sebagai superuser postgres pada port 5432.
-- =====================================================================

DROP DATABASE IF EXISTS nexora_modul14;

CREATE DATABASE nexora_modul14
    WITH OWNER = postgres
         ENCODING = 'UTF8'
         TEMPLATE = template0;

COMMENT ON DATABASE nexora_modul14 IS
    'Basis data uji Modul 14; salinan terpisah dari nexora_modul11.';
