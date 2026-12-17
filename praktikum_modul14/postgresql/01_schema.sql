-- =====================================================================
-- Modul 14 - Optimisasi Query, Transaksi, dan Evaluasi Jenis Basis Data
-- 01_schema.sql
--
-- Skema uji yang mengikuti inti model Nexora Education.
-- Jalankan setelah basis data nexora_modul14 dibuat, dengan:
--   psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f 01_schema.sql
-- =====================================================================

DROP SCHEMA IF EXISTS modul14 CASCADE;
CREATE SCHEMA modul14;

SET search_path TO modul14, public;

-- ---------------------------------------------------------------------
-- Tabel master
-- ---------------------------------------------------------------------

CREATE TABLE kelompok_akses (
    id_kelompok_akses integer PRIMARY KEY,
    nama_kelompok_akses varchar(100) NOT NULL UNIQUE,
    deskripsi varchar(255)
);

CREATE TABLE pengguna (
    id_pengguna integer PRIMARY KEY,
    nama varchar(100) NOT NULL,
    email varchar(120) NOT NULL UNIQUE,
    password_hash varchar(255) NOT NULL,
    status_aktif boolean NOT NULL DEFAULT true,
    tipe varchar(10) NOT NULL
        CHECK (tipe IN ('admin', 'guru', 'siswa')),
    id_kelompok_akses integer NOT NULL
        REFERENCES kelompok_akses (id_kelompok_akses)
);

CREATE TABLE lab_komputer (
    id_lab integer PRIMARY KEY,
    nama_lab varchar(100) NOT NULL,
    lokasi varchar(100)
);

CREATE TABLE perangkat (
    id_perangkat integer PRIMARY KEY,
    nama_perangkat varchar(100) NOT NULL,
    sistem_operasi varchar(10) NOT NULL
        CHECK (sistem_operasi IN ('Linux', 'Windows')),
    status varchar(12) NOT NULL DEFAULT 'offline'
        CHECK (status IN ('online', 'offline', 'bermasalah')),
    id_lab integer NOT NULL
        REFERENCES lab_komputer (id_lab)
);

CREATE TABLE aplikasi (
    id_aplikasi integer PRIMARY KEY,
    nama_aplikasi varchar(100) NOT NULL,
    kategori varchar(50)
);

CREATE TABLE hak_akses_aplikasi (
    id_kelompok_akses integer NOT NULL
        REFERENCES kelompok_akses (id_kelompok_akses),
    id_aplikasi integer NOT NULL
        REFERENCES aplikasi (id_aplikasi),
    PRIMARY KEY (id_kelompok_akses, id_aplikasi)
);

-- ---------------------------------------------------------------------
-- Tabel transaksional
-- ---------------------------------------------------------------------

CREATE TABLE sesi_login (
    id_sesi bigint PRIMARY KEY,
    id_pengguna integer NOT NULL
        REFERENCES pengguna (id_pengguna),
    id_perangkat integer NOT NULL
        REFERENCES perangkat (id_perangkat),
    waktu_login timestamp NOT NULL,
    waktu_logout timestamp,
    CONSTRAINT ck_sesi_waktu
        CHECK (waktu_logout IS NULL OR waktu_logout >= waktu_login)
);

CREATE TABLE aktivitas_sesi (
    id_aktivitas bigint PRIMARY KEY,
    id_sesi bigint NOT NULL
        REFERENCES sesi_login (id_sesi),
    waktu_akses timestamp NOT NULL,
    aksi varchar(150) NOT NULL,
    hasil varchar(10) NOT NULL
        CHECK (hasil IN ('diizinkan', 'ditolak')),
    id_aplikasi integer
        REFERENCES aplikasi (id_aplikasi)
);

-- Tabel kecil khusus pengujian COMMIT, ROLLBACK, dan kesalahan.
CREATE TABLE uji_transaksi (
    id integer PRIMARY KEY,
    keterangan varchar(50) NOT NULL,
    nilai integer NOT NULL
        CHECK (nilai >= 0)
);

COMMENT ON SCHEMA modul14 IS
    'Skema uji Modul 14; tidak mengubah skema nexora pada nexora_modul11.';
COMMENT ON TABLE pengguna IS
    'Berisi 500 pengguna uji yang tersebar pada lima kelompok akses.';
COMMENT ON TABLE uji_transaksi IS
    'Tabel kecil untuk membuktikan COMMIT, ROLLBACK, dan atomicity.';
