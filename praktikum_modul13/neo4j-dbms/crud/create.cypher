// =====================================================================
// Modul 13 | create.cypher
// Operasi Create: menambah satu aplikasi uji dan satu hak akses.
//
// Data uji:
//   Aplikasi id 7, nama Figma, kategori Desain Grafis,
//   diberikan kepada kelompok Siswa DKV.
//
// MERGE dipakai agar skrip aman dijalankan ulang. Pada demonstrasi
// pertama, perintah ini menghasilkan 1 simpul dan 1 hubungan baru.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Keadaan sebelum operasi
// ---------------------------------------------------------------------
MATCH (a:Aplikasi)
RETURN count(a) AS jumlah_aplikasi_sebelum;

MATCH (:KelompokAkses {nama: 'Siswa DKV'})-[r:BOLEH_MENGAKSES]->(:Aplikasi)
RETURN count(r) AS hak_siswa_dkv_sebelum;

// ---------------------------------------------------------------------
// 2. Create simpul Aplikasi
// ---------------------------------------------------------------------
MERGE (a:Aplikasi {id: 7})
ON CREATE SET a.nama = 'Figma',
              a.kategori = 'Desain Grafis',
              a.model_lisensi = 'langganan',
              a.butuh_gpu = false,
              a.os_didukung = ['Windows'],
              a.min_ram_gb = 8
ON MATCH SET  a.nama = 'Figma',
              a.kategori = 'Desain Grafis',
              a.model_lisensi = 'langganan',
              a.butuh_gpu = false,
              a.os_didukung = ['Windows'],
              a.min_ram_gb = 8
RETURN a.id AS id, a.nama AS nama, a.kategori AS kategori;

// ---------------------------------------------------------------------
// 3. Create hubungan BOLEH_MENGAKSES
// ---------------------------------------------------------------------
MATCH (k:KelompokAkses {nama: 'Siswa DKV'})
MATCH (a:Aplikasi {id: 7})
MERGE (k)-[r:BOLEH_MENGAKSES]->(a)
RETURN k.nama AS kelompok, a.nama AS aplikasi, type(r) AS hubungan;

// ---------------------------------------------------------------------
// 4. Keadaan sesudah operasi
// ---------------------------------------------------------------------
MATCH (a:Aplikasi)
RETURN count(a) AS jumlah_aplikasi_sesudah;

MATCH (:KelompokAkses {nama: 'Siswa DKV'})-[r:BOLEH_MENGAKSES]->(:Aplikasi)
RETURN count(r) AS hak_siswa_dkv_sesudah;

// Hasil pengujian:
//   jumlah_aplikasi_sebelum   = 6
//   hak_siswa_dkv_sebelum     = 4
//   jumlah_aplikasi_sesudah   = 7
//   hak_siswa_dkv_sesudah     = 5
