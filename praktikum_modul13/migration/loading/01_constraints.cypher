// =====================================================================
// Modul 13 | 01_constraints.cypher
// Tujuan : membuat batasan unik dan index sebelum pemuatan data.
//
// Jalankan lebih dahulu agar:
//   1. setiap simpul memiliki identitas yang pasti;
//   2. MERGE tidak menghasilkan simpul ganda;
//   3. pencarian berdasarkan id dan email memakai index.
//
// Neo4j 5.26 Community mendukung seluruh perintah di berkas ini.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Batasan unik simpul
// ---------------------------------------------------------------------
CREATE CONSTRAINT lab_id_unique IF NOT EXISTS
FOR (n:Lab) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT perangkat_id_unique IF NOT EXISTS
FOR (n:Perangkat) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT pengguna_id_unique IF NOT EXISTS
FOR (n:Pengguna) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT kelompok_akses_id_unique IF NOT EXISTS
FOR (n:KelompokAkses) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT aplikasi_id_unique IF NOT EXISTS
FOR (n:Aplikasi) REQUIRE n.id IS UNIQUE;

CREATE CONSTRAINT sesi_id_unique IF NOT EXISTS
FOR (n:Sesi) REQUIRE n.id IS UNIQUE;

// ---------------------------------------------------------------------
// 2. Index pendukung
// ---------------------------------------------------------------------

// Pencarian sesi berdasarkan rentang waktu (workload laporan).
CREATE INDEX sesi_mulai_index IF NOT EXISTS
FOR (s:Sesi) ON (s.mulai);

// Pencarian pengguna berdasarkan email (pengujian Read).
CREATE INDEX pengguna_email_index IF NOT EXISTS
FOR (u:Pengguna) ON (u.email);

// Pencarian perangkat berdasarkan nama/kode (pengujian Update).
CREATE INDEX perangkat_nama_index IF NOT EXISTS
FOR (p:Perangkat) ON (p.nama);

// Pencarian aktivitas berdasarkan waktu akses.
CREATE INDEX membuka_waktu_index IF NOT EXISTS
FOR ()-[r:MEMBUKA]-() ON (r.waktu_akses);

// ---------------------------------------------------------------------
// 3. Verifikasi
// ---------------------------------------------------------------------
SHOW CONSTRAINTS;
SHOW INDEXES;
