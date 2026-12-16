-- =====================================================================
-- 04_data_jsonb.sql: Pengisian kolom JSONB (bagian data dari 04_pengujian_json.sql Modul 11)
-- Modul 15 | PostgreSQL (proyek Nexora)
-- Hanya memuat BAGIAN 0 (pengisian spesifikasi perangkat & metadata aplikasi).
-- Pengujian JSONB dan pemodelan objek tidak disertakan agar data proyek tetap baku.
-- Jalankan setelah 03_data_awal.sql
-- =====================================================================

-- =====================================================================
-- BAGIAN 0 - Mengisi data dengan JSONB
-- (kolom spesifikasi/metadata dibuat di 02_tabel.sql; baris perangkat dan
--  aplikasi berasal dari 03_data_awal.sql)
-- =====================================================================

SET search_path TO nexora, public;

BEGIN;

-- Lab DKV: perangkat desain (GPU, monitor terkalibrasi, periferal)
UPDATE nexora.perangkat
SET spesifikasi = '{
    "cpu": "Intel Core i7-12700",
    "ram_gb": 32,
    "storage": {"tipe": "NVMe SSD", "kapasitas_gb": 1000},
    "gpu": "NVIDIA RTX 3060 12GB",
    "monitor": {"ukuran_inch": 27, "resolusi": "2560x1440", "kalibrasi_warna": true},
    "periferal": ["Pen Tablet", "Colorimeter"]
}'::jsonb
WHERE nama_perangkat IN ('DKV-01', 'DKV-02', 'DKV-03');

-- Lab RPL: perangkat pemrograman (virtualisasi, docker, jaringan)
UPDATE nexora.perangkat
SET spesifikasi = '{
    "cpu": "Intel Core i5-12400",
    "ram_gb": 16,
    "storage": {"tipe": "SSD SATA", "kapasitas_gb": 512},
    "virtualisasi": true,
    "docker_terpasang": true,
    "jaringan": {"kecepatan_mbps": 1000, "ip_statis": true}
}'::jsonb
WHERE nama_perangkat IN ('RPL-01', 'RPL-02', 'RPL-03', 'RPL-04');

-- Perpustakaan: perangkat umum (kiosk, tanpa GPU)
UPDATE nexora.perangkat
SET spesifikasi = '{
    "cpu": "Intel Core i3-10100",
    "ram_gb": 8,
    "storage": {"tipe": "HDD", "kapasitas_gb": 500},
    "mode_kiosk": true,
    "terhubung_katalog_perpustakaan": true
}'::jsonb
WHERE nama_perangkat IN ('PERPUS-01', 'PERPUS-02');

-- Lab Multimedia: perangkat produksi (render, capture)
UPDATE nexora.perangkat
SET spesifikasi = '{
    "cpu": "Intel Core i9-13900K",
    "ram_gb": 64,
    "storage": {"tipe": "NVMe SSD", "kapasitas_gb": 2000},
    "gpu": "NVIDIA RTX 4070 12GB",
    "monitor": {"ukuran_inch": 32, "resolusi": "3840x2160", "kalibrasi_warna": true},
    "periferal": ["Capture Card", "Audio Interface"]
}'::jsonb
WHERE nama_perangkat = 'MULTI-01';

-- Metadata aplikasi (atribut berbeda-beda per aplikasi)
UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "open source", "butuh_gpu": true,
    "os_didukung": ["Windows", "Linux"], "min_ram_gb": 16
}'::jsonb WHERE nama_aplikasi = 'Blender';

UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "langganan", "butuh_gpu": true,
    "os_didukung": ["Windows"], "min_ram_gb": 16
}'::jsonb WHERE nama_aplikasi = 'Adobe Photoshop';

UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "langganan", "butuh_gpu": false,
    "os_didukung": ["Windows"], "min_ram_gb": 8
}'::jsonb WHERE nama_aplikasi = 'Adobe Illustrator';

UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "gratis", "butuh_gpu": false,
    "os_didukung": ["Windows", "Linux"], "min_ram_gb": 4,
    "ekstensi_rekomendasi": ["PostgreSQL", "Python", "GitLens"]
}'::jsonb WHERE nama_aplikasi = 'Visual Studio Code';

UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "gratis", "butuh_gpu": false,
    "os_didukung": ["Windows", "Linux"], "min_ram_gb": 4,
    "driver": ["PostgreSQL", "MySQL", "MariaDB"]
}'::jsonb WHERE nama_aplikasi = 'DBeaver';

UPDATE nexora.aplikasi SET metadata = '{
    "model_lisensi": "gratis", "butuh_gpu": false,
    "os_didukung": ["Windows", "Linux"], "min_ram_gb": 4
}'::jsonb WHERE nama_aplikasi = 'Web Browser';

COMMIT;

-- Periksa hasil
SELECT nama_perangkat, sistem_operasi, status, spesifikasi
FROM nexora.perangkat
ORDER BY id_perangkat;

SELECT nama_aplikasi, kategori, metadata
FROM nexora.aplikasi
ORDER BY id_aplikasi;
