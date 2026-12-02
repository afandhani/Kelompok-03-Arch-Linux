// =====================================================================
// Modul 13 | update.cypher
// Operasi Update: mengubah status satu perangkat.
//
// Perangkat DKV-01 diubah dari online menjadi offline, lalu dikembalikan
// ke online agar salinan Neo4j tetap sesuai dengan PostgreSQL.
// Blok pemulihan boleh dihapus jika perubahan ingin dipertahankan.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Keadaan sebelum operasi
// ---------------------------------------------------------------------
MATCH (p:Perangkat {nama: 'DKV-01'})
RETURN p.id AS id, p.nama AS nama, p.status AS status_sebelum,
       p.diubah_pada AS diubah_pada_sebelum;

// ---------------------------------------------------------------------
// 2. Update properti
// ---------------------------------------------------------------------
MATCH (p:Perangkat {nama: 'DKV-01'})
SET p.status = 'offline',
    p.diubah_pada = datetime()
RETURN p.id AS id, p.nama AS nama, p.status AS status_sesudah,
       p.diubah_pada AS diubah_pada_sesudah;

// ---------------------------------------------------------------------
// 3. Pemulihan (opsional)
//    Dijalankan agar status perangkat kembali sesuai sumber.
// ---------------------------------------------------------------------
MATCH (p:Perangkat {nama: 'DKV-01'})
SET p.status = 'online',
    p.diubah_pada = null
RETURN p.id AS id, p.nama AS nama, p.status AS status_dipulihkan;

// Hasil pengujian:
//   status_sebelum    = 'online'
//   status_sesudah    = 'offline'
//   status_dipulihkan = 'online'
