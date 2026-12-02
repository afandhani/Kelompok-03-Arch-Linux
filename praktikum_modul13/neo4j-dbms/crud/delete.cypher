// =====================================================================
// Modul 13 | delete.cypher
// Operasi Delete: menghapus data uji yang dibuat oleh create.cypher.
//
// Data uji: Aplikasi id 7 (Figma) dan hubungan BOLEH_MENGAKSES dari
// kelompok Siswa DKV. DETACH DELETE menghapus simpul beserta seluruh
// hubungan yang menempel padanya.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Keadaan sebelum operasi
// ---------------------------------------------------------------------
MATCH (a:Aplikasi)
RETURN count(a) AS jumlah_aplikasi_sebelum;

MATCH (:KelompokAkses {nama: 'Siswa DKV'})-[r:BOLEH_MENGAKSES]->(:Aplikasi)
RETURN count(r) AS hak_siswa_dkv_sebelum;

MATCH (a:Aplikasi {id: 7})
RETURN a.id AS id, a.nama AS nama;

// ---------------------------------------------------------------------
// 2. Delete simpul dan hubungan
// ---------------------------------------------------------------------
MATCH (a:Aplikasi {id: 7})
DETACH DELETE a;

// ---------------------------------------------------------------------
// 3. Keadaan sesudah operasi
// ---------------------------------------------------------------------
MATCH (a:Aplikasi)
RETURN count(a) AS jumlah_aplikasi_sesudah;

MATCH (:KelompokAkses {nama: 'Siswa DKV'})-[r:BOLEH_MENGAKSES]->(:Aplikasi)
RETURN count(r) AS hak_siswa_dkv_sesudah;

MATCH (a:Aplikasi {id: 7})
RETURN count(a) AS sisa_data_uji;

// Hasil pengujian:
//   jumlah_aplikasi_sebelum = 7
//   hak_siswa_dkv_sebelum   = 5
//   jumlah_aplikasi_sesudah = 6
//   hak_siswa_dkv_sesudah   = 4
//   sisa_data_uji           = 0
