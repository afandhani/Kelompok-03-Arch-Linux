// =====================================================================
// Modul 13 | 03_relationships.cypher
// Tujuan : memuat 56 hubungan dari 6 berkas CSV.
//
// Prasyarat: 02_nodes.cypher sudah dijalankan. Hubungan dibentuk dengan
// mencocokkan id simpul asal dan tujuan, bukan berdasarkan urutan baris.
//
// Semua hubungan memakai MERGE agar pemuatan ulang tidak menggandakan
// data. Untuk MEMBUKA, kunci idempotensi adalah id_aktivitas yang
// dibentuk dari id_sesi dan waktu_akses.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Perangkat -> Lab (10 hubungan)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///berada_di.csv' AS row
MATCH (p:Perangkat {id: toInteger(row.id_perangkat)})
MATCH (l:Lab {id: toInteger(row.id_lab)})
MERGE (p)-[:BERADA_DI]->(l);

// ---------------------------------------------------------------------
// 2. Pengguna -> KelompokAkses (8 hubungan)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///tergabung.csv' AS row
MATCH (u:Pengguna {id: toInteger(row.id_pengguna)})
MATCH (k:KelompokAkses {id: toInteger(row.id_kelompok)})
MERGE (u)-[:TERGABUNG]->(k);

// ---------------------------------------------------------------------
// 3. KelompokAkses -> Aplikasi (19 hubungan)
//    Menggantikan tabel penghubung hak_akses_aplikasi.
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///boleh_mengakses.csv' AS row
MATCH (k:KelompokAkses {id: toInteger(row.id_kelompok)})
MATCH (a:Aplikasi {id: toInteger(row.id_aplikasi)})
MERGE (k)-[:BOLEH_MENGAKSES]->(a);

// ---------------------------------------------------------------------
// 4. Sesi -> Pengguna (7 hubungan)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///dilakukan_oleh.csv' AS row
MATCH (s:Sesi {id: toInteger(row.id_sesi)})
MATCH (u:Pengguna {id: toInteger(row.id_pengguna)})
MERGE (s)-[:DILAKUKAN_OLEH]->(u);

// ---------------------------------------------------------------------
// 5. Sesi -> Perangkat (7 hubungan)
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///di_perangkat.csv' AS row
MATCH (s:Sesi {id: toInteger(row.id_sesi)})
MATCH (p:Perangkat {id: toInteger(row.id_perangkat)})
MERGE (s)-[:DI_PERANGKAT]->(p);

// ---------------------------------------------------------------------
// 6. Sesi -> Aplikasi (5 hubungan)
//    aktivitas_sesi adalah entitas lemah; atributnya menjadi properti
//    hubungan MEMBUKA. id_aktivitas menjaga ketertelusuran ke baris
//    sumber dan mencegah duplikasi saat pemuatan diulang.
// ---------------------------------------------------------------------
LOAD CSV WITH HEADERS FROM 'file:///membuka.csv' AS row
MATCH (s:Sesi {id: toInteger(row.id_sesi)})
MATCH (a:Aplikasi {id: toInteger(row.id_aplikasi)})
MERGE (s)-[r:MEMBUKA {id_aktivitas: row.id_aktivitas}]->(a)
SET r.waktu_akses = datetime(row.waktu_akses),
    r.aksi = row.aksi,
    r.hasil = row.hasil;

// ---------------------------------------------------------------------
// 7. Pemeriksaan cepat setelah pemuatan hubungan
//    Acuan: 56 hubungan.
// ---------------------------------------------------------------------
MATCH ()-[r]->()
RETURN type(r) AS hubungan, count(*) AS jumlah
ORDER BY hubungan;

MATCH ()-[r]->() RETURN count(r) AS total_hubungan;
