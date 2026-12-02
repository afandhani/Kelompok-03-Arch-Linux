// =====================================================================
// Modul 13 | 02_nodes.cypher
// Tujuan : memuat 40 simpul dari 6 berkas CSV.
//
// Prasyarat:
//   1. 01_constraints.cypher sudah dijalankan.
//   2. Berkas CSV berada di folder import Neo4j.
//      Pada docker-compose.yml, folder migration/transformation/clean
//      dipasang ke /var/lib/neo4j/import, sehingga URL file:///lab.csv
//      menunjuk ke berkas clean/lab.csv.
//
// Semua pemuatan memakai MERGE pada properti id agar aman diulang.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Lab (4 simpul)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///lab.csv' AS row
MERGE (l:Lab {id: toInteger(row.id)})
SET l.nama = row.nama,
    l.lokasi = CASE WHEN row.lokasi = '' THEN null ELSE row.lokasi END;

// ---------------------------------------------------------------------
// 2. Perangkat (10 simpul)
//    Atribut JSONB sudah diratakan oleh transform.py. Properti yang
//    tidak dimiliki suatu perangkat tidak dibuat (bernilai null).
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///perangkat.csv' AS row
MERGE (p:Perangkat {id: toInteger(row.id)})
SET p.nama = row.nama,
    p.os = row.os,
    p.status = row.status,
    p.cpu = CASE WHEN row.cpu = '' THEN null ELSE row.cpu END,
    p.ram_gb = CASE WHEN row.ram_gb = '' THEN null ELSE toInteger(row.ram_gb) END,
    p.gpu = CASE WHEN row.gpu = '' THEN null ELSE row.gpu END,
    p.storage_tipe = CASE WHEN row.storage_tipe = '' THEN null ELSE row.storage_tipe END,
    p.storage_gb = CASE WHEN row.storage_gb = '' THEN null ELSE toInteger(row.storage_gb) END,
    p.monitor_resolusi = CASE WHEN row.monitor_resolusi = '' THEN null ELSE row.monitor_resolusi END,
    p.monitor_inch = CASE WHEN row.monitor_inch = '' THEN null ELSE toInteger(row.monitor_inch) END,
    p.kalibrasi_warna = CASE WHEN row.kalibrasi_warna = '' THEN null ELSE toBoolean(row.kalibrasi_warna) END,
    p.periferal = CASE WHEN row.periferal = '' THEN null ELSE split(row.periferal, ';') END,
    p.virtualisasi = CASE WHEN row.virtualisasi = '' THEN null ELSE toBoolean(row.virtualisasi) END,
    p.docker_terpasang = CASE WHEN row.docker_terpasang = '' THEN null ELSE toBoolean(row.docker_terpasang) END,
    p.jaringan_kecepatan_mbps = CASE WHEN row.jaringan_kecepatan_mbps = '' THEN null ELSE toInteger(row.jaringan_kecepatan_mbps) END,
    p.ip_statis = CASE WHEN row.ip_statis = '' THEN null ELSE toBoolean(row.ip_statis) END,
    p.mode_kiosk = CASE WHEN row.mode_kiosk = '' THEN null ELSE toBoolean(row.mode_kiosk) END,
    p.terhubung_katalog = CASE WHEN row.terhubung_katalog = '' THEN null ELSE toBoolean(row.terhubung_katalog) END;

// ---------------------------------------------------------------------
// 3. Pengguna (8 simpul)
//    Subtipe admin_it, guru, dan siswa sudah digabung. password_hash
//    tidak pernah diekspor sehingga tidak ada di CSV.
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///pengguna.csv' AS row
MERGE (u:Pengguna {id: toInteger(row.id)})
SET u.nama = row.nama,
    u.email = row.email,
    u.tipe = row.tipe,
    u.status_aktif = toBoolean(row.status_aktif),
    u.hak_akses_perangkat = CASE WHEN row.hak_akses_perangkat = '' THEN null ELSE row.hak_akses_perangkat END,
    u.nip = CASE WHEN row.nip = '' THEN null ELSE row.nip END,
    u.mata_pelajaran = CASE WHEN row.mata_pelajaran = '' THEN null ELSE row.mata_pelajaran END,
    u.nis = CASE WHEN row.nis = '' THEN null ELSE row.nis END,
    u.kelas = CASE WHEN row.kelas = '' THEN null ELSE row.kelas END;

// ---------------------------------------------------------------------
// 4. KelompokAkses (5 simpul)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///kelompok_akses.csv' AS row
MERGE (k:KelompokAkses {id: toInteger(row.id)})
SET k.nama = row.nama,
    k.deskripsi = CASE WHEN row.deskripsi = '' THEN null ELSE row.deskripsi END;

// ---------------------------------------------------------------------
// 5. Aplikasi (6 simpul)
//    Atribut metadata JSONB sudah diratakan.
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///aplikasi.csv' AS row
MERGE (a:Aplikasi {id: toInteger(row.id)})
SET a.nama = row.nama,
    a.kategori = CASE WHEN row.kategori = '' THEN null ELSE row.kategori END,
    a.model_lisensi = CASE WHEN row.model_lisensi = '' THEN null ELSE row.model_lisensi END,
    a.butuh_gpu = CASE WHEN row.butuh_gpu = '' THEN null ELSE toBoolean(row.butuh_gpu) END,
    a.os_didukung = CASE WHEN row.os_didukung = '' THEN null ELSE split(row.os_didukung, ';') END,
    a.min_ram_gb = CASE WHEN row.min_ram_gb = '' THEN null ELSE toInteger(row.min_ram_gb) END,
    a.ekstensi_rekomendasi = CASE WHEN row.ekstensi_rekomendasi = '' THEN null ELSE split(row.ekstensi_rekomendasi, ';') END,
    a.driver = CASE WHEN row.driver = '' THEN null ELSE split(row.driver, ';') END;

// ---------------------------------------------------------------------
// 6. Sesi (7 simpul)
//    waktu_login dan waktu_logout sudah berbentuk ISO 8601.
//    durasi_menit dihitung sekali saat transformasi (denormalisasi
//    terkendali) agar agregasi tidak menghitung ulang selisih waktu.
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///sesi.csv' AS row
MERGE (s:Sesi {id: toInteger(row.id)})
SET s.mulai = datetime(row.mulai),
    s.selesai = CASE WHEN row.selesai = '' THEN null ELSE datetime(row.selesai) END,
    s.durasi_menit = CASE WHEN row.durasi_menit = '' THEN null ELSE toInteger(row.durasi_menit) END;

// ---------------------------------------------------------------------
// 7. Pemeriksaan cepat setelah pemuatan simpul
//    Acuan: 40 simpul.
// ---------------------------------------------------------------------
MATCH (n)
RETURN labels(n)[0] AS label, count(*) AS jumlah
ORDER BY label;

MATCH (n) RETURN count(n) AS total_simpul;
