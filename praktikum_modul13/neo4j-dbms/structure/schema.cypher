// =====================================================================
// Modul 13 | schema.cypher
// Model graf Nexora Education untuk analisis akses dan utilisasi lab.
//
// Model ini adalah salinan baca (read model), bukan sumber resmi.
// Sumber resmi tetap PostgreSQL 18.
// =====================================================================
//
// (:Lab {id, nama, lokasi})
// (:Perangkat {id, nama, os, status, cpu, ram_gb, gpu,
//              storage_tipe, storage_gb, monitor_resolusi,
//              monitor_inch, kalibrasi_warna, periferal,
//              virtualisasi, docker_terpasang,
//              jaringan_kecepatan_mbps, ip_statis,
//              mode_kiosk, terhubung_katalog})
// (:Pengguna {id, nama, email, tipe, status_aktif,
//             hak_akses_perangkat, nip, mata_pelajaran, nis, kelas})
// (:KelompokAkses {id, nama, deskripsi})
// (:Aplikasi {id, nama, kategori, model_lisensi, butuh_gpu,
//             os_didukung, min_ram_gb, ekstensi_rekomendasi, driver})
// (:Sesi {id, mulai, selesai, durasi_menit})
//
// Hubungan:
//   (:Perangkat)-[:BERADA_DI]->(:Lab)
//   (:Pengguna)-[:TERGABUNG]->(:KelompokAkses)
//   (:KelompokAkses)-[:BOLEH_MENGAKSES]->(:Aplikasi)
//   (:Sesi)-[:DILAKUKAN_OLEH]->(:Pengguna)
//   (:Sesi)-[:DI_PERANGKAT]->(:Perangkat)
//   (:Sesi)-[r:MEMBUKA {id_aktivitas, waktu_akses, aksi, hasil}]->(:Aplikasi)
//
// Alasan bentuk ini:
//   1. Tabel penghubung hak_akses_aplikasi menjadi hubungan langsung.
//   2. Kunci asing menjadi hubungan, bukan kolom yang harus di-JOIN.
//   3. Entitas lemah aktivitas_sesi menjadi hubungan berproperti.
//   4. Atribut JSONB yang berbeda-beda menjadi properti opsional.
//   5. Subtipe pengguna menjadi satu label dengan properti tambahan.
// =====================================================================

// ---------------------------------------------------------------------
// Batasan unik: satu baris sumber menghasilkan satu simpul.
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
// Index untuk pola akses yang sering dipakai.
// ---------------------------------------------------------------------
CREATE INDEX sesi_mulai_index IF NOT EXISTS
FOR (s:Sesi) ON (s.mulai);

CREATE INDEX pengguna_email_index IF NOT EXISTS
FOR (u:Pengguna) ON (u.email);

CREATE INDEX perangkat_nama_index IF NOT EXISTS
FOR (p:Perangkat) ON (p.nama);

CREATE INDEX membuka_waktu_index IF NOT EXISTS
FOR ()-[r:MEMBUKA]-() ON (r.waktu_akses);

// ---------------------------------------------------------------------
// Verifikasi struktur dan visualisasi.
// ---------------------------------------------------------------------
SHOW CONSTRAINTS;
SHOW INDEXES;
CALL db.schema.visualization();
