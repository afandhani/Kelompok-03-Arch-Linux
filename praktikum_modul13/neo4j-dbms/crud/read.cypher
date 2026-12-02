// =====================================================================
// Modul 13 | read.cypher
// Operasi Read: membaca data melalui penelusuran hubungan.
//
// Contoh utama: daftar aplikasi yang boleh dibuka oleh Rina Lestari
// (Siswa DKV). Di PostgreSQL, query setara memerlukan empat tabel:
// pengguna, kelompok_akses, hak_akses_aplikasi, dan aplikasi.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Aplikasi yang boleh dibuka satu pengguna
//    Pola: Pengguna -TERGABUNG-> KelompokAkses -BOLEH_MENGAKSES-> Aplikasi
//    Acuan: 4 baris.
// ---------------------------------------------------------------------
MATCH (u:Pengguna {email: 'rina.dkv@nexora.test'})
      -[:TERGABUNG]->(k:KelompokAkses)
      -[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN u.nama AS pengguna,
       k.nama AS kelompok,
       a.nama AS aplikasi,
       a.kategori AS kategori
ORDER BY aplikasi;

// ---------------------------------------------------------------------
// 2. Riwayat sesi satu pengguna
//    Pola: Pengguna <-DILAKUKAN_OLEH- Sesi -DI_PERANGKAT-> Perangkat
//          -BERADA_DI-> Lab
//    Acuan: 2 baris untuk Rina, yaitu sesi 1 dan sesi 2.
// ---------------------------------------------------------------------
MATCH (u:Pengguna {email: 'rina.dkv@nexora.test'})
      <-[:DILAKUKAN_OLEH]-(s:Sesi)
      -[:DI_PERANGKAT]->(p:Perangkat)
      -[:BERADA_DI]->(l:Lab)
RETURN u.nama AS pengguna,
       s.id AS id_sesi,
       s.mulai AS mulai,
       s.selesai AS selesai,
       s.durasi_menit AS durasi_menit,
       p.nama AS perangkat,
       l.nama AS lab
ORDER BY mulai;

// ---------------------------------------------------------------------
// 3. Matriks hak akses kelompok terhadap aplikasi
// ---------------------------------------------------------------------
MATCH (k:KelompokAkses)
OPTIONAL MATCH (k)-[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN k.nama AS kelompok,
       collect(a.nama) AS aplikasi,
       count(a) AS jumlah
ORDER BY kelompok;

// ---------------------------------------------------------------------
// 4. Aktivitas membuka aplikasi dalam satu sesi
//    Pola: Sesi -MEMBUKA-> Aplikasi
// ---------------------------------------------------------------------
MATCH (s:Sesi {id: 1})-[r:MEMBUKA]->(a:Aplikasi)
RETURN s.id AS id_sesi,
       r.waktu_akses AS waktu_akses,
       r.aksi AS aksi,
       r.hasil AS hasil,
       a.nama AS aplikasi
ORDER BY waktu_akses;
