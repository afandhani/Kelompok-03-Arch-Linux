-- =====================================================================
-- Modul 14 - Pengujian transaksi PostgreSQL
-- Skenario: COMMIT, ROLLBACK, dan transaksi yang gagal.
-- Data uji: modul14.uji_transaksi (saldo utama 100, cadangan 50).
--
-- Kompatibel DBeaver dan psql (tanpa meta-command psql).
--
-- PENTING untuk DBeaver:
--   Ubah mode transaksi ke MANUAL (dropdown "Auto" -> pilih "Manual"),
--   karena pada mode Auto setiap statement langsung di-commit sehingga
--   ROLLBACK tidak akan berpengaruh. Di psql tidak perlu pengaturan ini.
--
-- Skenario 3 memang menghasilkan ERROR (pelanggaran CHECK). Jalankan
-- per blok bila DBeaver diatur berhenti saat error.
-- =====================================================================

SET search_path TO modul14, public;

-- === KONDISI AWAL ===
SELECT * FROM uji_transaksi ORDER BY id;

-- === SKENARIO 1: DUA UPDATE + COMMIT ===
BEGIN;
UPDATE uji_transaksi SET nilai = nilai - 30 WHERE id = 1;
UPDATE uji_transaksi SET nilai = nilai + 30 WHERE id = 2;
SELECT * FROM uji_transaksi ORDER BY id;
COMMIT;

-- Setelah COMMIT, perubahan harus tersimpan.
SELECT * FROM uji_transaksi ORDER BY id;

-- === SKENARIO 2: UPDATE + ROLLBACK ===
BEGIN;
UPDATE uji_transaksi SET nilai = nilai - 20 WHERE id = 1;
-- Di dalam transaksi, nilai id=1 sementara berubah.
SELECT * FROM uji_transaksi ORDER BY id;
ROLLBACK;

-- Setelah ROLLBACK, nilai harus kembali seperti sebelum transaksi.
SELECT * FROM uji_transaksi ORDER BY id;

-- === SKENARIO 3: OPERASI GAGAL + ROLLBACK ===
-- Statement berikut MELANGGAR CHECK (nilai >= 0) dan memang harus error.
BEGIN;
UPDATE uji_transaksi SET nilai = -1 WHERE id = 1;
-- Transaksi menjadi gagal; batalkan seluruh transaksi.
ROLLBACK;

-- Setelah ROLLBACK, data tidak boleh berubah.
SELECT * FROM uji_transaksi ORDER BY id;

-- === VERIFIKASI AKHIR ===
SELECT
    sum(nilai) AS total_saldo,
    count(*) FILTER (WHERE nilai < 0) AS nilai_negatif
FROM uji_transaksi;
