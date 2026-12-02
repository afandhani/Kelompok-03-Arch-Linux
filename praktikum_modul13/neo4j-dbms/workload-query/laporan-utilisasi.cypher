// =====================================================================
// Modul 13 | laporan-utilisasi.cypher
// Workload utama: laporan akses dan utilisasi laboratorium.
//
// Pertanyaan bisnis:
//   Berapa jumlah sesi dan total durasi pemakaian setiap lab oleh
//   setiap kelompok akses pada satu periode?
//
// Baseline PostgreSQL memerlukan lima tabel dan empat JOIN:
//
//   SELECT l.nama_lab,
//          ka.nama_kelompok_akses,
//          count(*)                    AS jumlah_sesi,
//          sum(s.waktu_logout - s.waktu_login) AS total_waktu
//   FROM nexora.sesi_login s
//   JOIN nexora.perangkat      p  ON p.id_perangkat = s.id_perangkat
//   JOIN nexora.lab_komputer   l  ON l.id_lab = p.id_lab
//   JOIN nexora.pengguna       u  ON u.id_pengguna = s.id_pengguna
//   JOIN nexora.kelompok_akses ka ON ka.id_kelompok_akses = u.id_kelompok_akses
//   WHERE s.waktu_login >= '2026-10-01'
//     AND s.waktu_login <  '2026-12-01'
//     AND s.waktu_logout IS NOT NULL
//   GROUP BY l.nama_lab, ka.nama_kelompok_akses
//   ORDER BY total_waktu DESC;
//
// Pada graf, kebutuhan yang sama dijawab satu pola penelusuran:
//   KelompokAkses <- TERGABUNG - Pengguna
//                 <- DILAKUKAN_OLEH - Sesi
//                 - DI_PERANGKAT -> Perangkat
//                 - BERADA_DI -> Lab
//
// =====================================================================

// ---------------------------------------------------------------------
// Q1. Laporan utama: pemakaian lab per kelompok
//     Hanya sesi yang sudah selesai (selesai IS NOT NULL).
//
// ---------------------------------------------------------------------
MATCH (k:KelompokAkses)<-[:TERGABUNG]-(:Pengguna)
      <-[:DILAKUKAN_OLEH]-(s:Sesi)-[:DI_PERANGKAT]->(:Perangkat)
      -[:BERADA_DI]->(l:Lab)
WHERE s.mulai >= datetime('2026-10-01T00:00:00')
  AND s.mulai <  datetime('2026-12-01T00:00:00')
  AND s.selesai IS NOT NULL
RETURN l.nama        AS lab,
       k.nama        AS kelompok,
       count(s)      AS jumlah_sesi,
       sum(s.durasi_menit) AS total_menit
ORDER BY total_menit DESC, lab, kelompok;

// ---------------------------------------------------------------------
// Q2. Variasi periode November 2026
//     Hanya sesi 7 (Lab Multimedia, Siswa Animasi, 120 menit) yang
//     memenuhi syarat karena sesi lain masih aktif atau di luar periode.
// ---------------------------------------------------------------------
MATCH (k:KelompokAkses)<-[:TERGABUNG]-(:Pengguna)
      <-[:DILAKUKAN_OLEH]-(s:Sesi)-[:DI_PERANGKAT]->(:Perangkat)
      -[:BERADA_DI]->(l:Lab)
WHERE s.mulai >= datetime('2026-11-01T00:00:00')
  AND s.mulai <  datetime('2026-12-01T00:00:00')
  AND s.selesai IS NOT NULL
RETURN l.nama AS lab,
       k.nama AS kelompok,
       count(s) AS jumlah_sesi,
       sum(s.durasi_menit) AS total_menit
ORDER BY total_menit DESC, lab;

// ---------------------------------------------------------------------
// Q3. Rekap per lab tanpa kelompok
//     Pola lebih pendek: Lab <- PERANGKAT <- SESI.
//
// ---------------------------------------------------------------------
MATCH (l:Lab)<-[:BERADA_DI]-(:Perangkat)<-[:DI_PERANGKAT]-(s:Sesi)
WHERE s.mulai >= datetime('2026-10-01T00:00:00')
  AND s.mulai <  datetime('2026-12-01T00:00:00')
  AND s.selesai IS NOT NULL
RETURN l.nama AS lab,
       count(s) AS jumlah_sesi,
       sum(s.durasi_menit) AS total_menit
ORDER BY total_menit DESC, lab;

// ---------------------------------------------------------------------
// Q4. Sesi yang masih aktif
// ---------------------------------------------------------------------
MATCH (s:Sesi)-[:DI_PERANGKAT]->(p:Perangkat)-[:BERADA_DI]->(l:Lab)
WHERE s.selesai IS NULL
RETURN l.nama AS lab,
       p.nama AS perangkat,
       s.id AS id_sesi,
       s.mulai AS mulai
ORDER BY lab, perangkat;

// ---------------------------------------------------------------------
// Q5. Matriks hak akses kelompok terhadap aplikasi
//     Hasil pengujian:
// ---------------------------------------------------------------------
MATCH (k:KelompokAkses)
OPTIONAL MATCH (k)-[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN k.nama AS kelompok,
       count(a) AS jumlah_aplikasi,
       collect(a.nama) AS daftar_aplikasi
ORDER BY kelompok;

// ---------------------------------------------------------------------
// Q6. Jumlah perangkat per lab
// ---------------------------------------------------------------------
MATCH (l:Lab)<-[:BERADA_DI]-(p:Perangkat)
RETURN l.nama AS lab, count(p) AS jumlah_perangkat
ORDER BY lab;

// ---------------------------------------------------------------------
// Q7. Perangkat yang memiliki GPU
// ---------------------------------------------------------------------
MATCH (p:Perangkat)
WHERE p.gpu IS NOT NULL
RETURN p.nama AS perangkat, p.os AS os, p.gpu AS gpu
ORDER BY perangkat;

// ---------------------------------------------------------------------
// Q8. Jumlah sesi seluruh lab
// ---------------------------------------------------------------------
MATCH (l:Lab)<-[:BERADA_DI]-(:Perangkat)<-[:DI_PERANGKAT]-(s:Sesi)
RETURN l.nama AS lab, count(s) AS jumlah_sesi
ORDER BY jumlah_sesi DESC, lab;

// ---------------------------------------------------------------------
// Q9. Akses aplikasi satu pengguna (penelusuran dua hop)
// ---------------------------------------------------------------------
MATCH (u:Pengguna {email: 'rina.dkv@nexora.test'})
      -[:TERGABUNG]->(k:KelompokAkses)
      -[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN u.nama AS pengguna, k.nama AS kelompok, a.nama AS aplikasi
ORDER BY aplikasi;

// ---------------------------------------------------------------------
// Q10. Bukti rencana eksekusi 
// ---------------------------------------------------------------------
// PROFILE MATCH (k:KelompokAkses)<-[:TERGABUNG]-(:Pengguna)
//               <-[:DILAKUKAN_OLEH]-(s:Sesi)-[:DI_PERANGKAT]->(:Perangkat)
//               -[:BERADA_DI]->(l:Lab)
// WHERE s.mulai >= datetime('2026-10-01T00:00:00')
//   AND s.mulai <  datetime('2026-12-01T00:00:00')
//   AND s.selesai IS NOT NULL
// RETURN l.nama AS lab, k.nama AS kelompok,
//        count(s) AS jumlah_sesi, sum(s.durasi_menit) AS total_menit
// ORDER BY total_menit DESC, lab;

// ---------------------------------------------------------------------
