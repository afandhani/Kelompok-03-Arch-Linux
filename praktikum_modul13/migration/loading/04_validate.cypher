// =====================================================================
// Modul 13 | 04_validate.cypher
// Tujuan : memeriksa jumlah, duplikasi, data yatim, dan kesesuaian
//          nilai setelah pemuatan.
//
// Jalankan setelah 03_relationships.cypher.
// Setiap bagian diberi komentar nilai pembanding agar mudah
// dicocokkan dengan tangkapan layar.
// =====================================================================

// ---------------------------------------------------------------------
// 1. Jumlah simpul per label
//    Acuan: Lab 4, Perangkat 10, Pengguna 8, KelompokAkses 5,
//           Aplikasi 6, Sesi 7. Total 40.
// ---------------------------------------------------------------------
UNWIND [
  {label: 'Lab',            acuan: 4},
  {label: 'Perangkat',      acuan: 10},
  {label: 'Pengguna',       acuan: 8},
  {label: 'KelompokAkses',  acuan: 5},
  {label: 'Aplikasi',       acuan: 6},
  {label: 'Sesi',           acuan: 7}
] AS t
CALL {
  WITH t
  MATCH (n)
  WHERE labels(n)[0] = t.label
  RETURN count(n) AS hasil
}
RETURN t.label AS label,
       t.acuan AS acuan,
       hasil,
       hasil = t.acuan AS sesuai
ORDER BY label;

MATCH (n) RETURN count(n) AS total_simpul;

// ---------------------------------------------------------------------
// 2. Jumlah hubungan per tipe
//    Acuan: BERADA_DI 10, TERGABUNG 8, BOLEH_MENGAKSES 19,
//           DILAKUKAN_OLEH 7, DI_PERANGKAT 7, MEMBUKA 5.
//    Total 56.
// ---------------------------------------------------------------------
UNWIND [
  {tipe: 'BERADA_DI',       acuan: 10},
  {tipe: 'TERGABUNG',       acuan: 8},
  {tipe: 'BOLEH_MENGAKSES', acuan: 19},
  {tipe: 'DILAKUKAN_OLEH',  acuan: 7},
  {tipe: 'DI_PERANGKAT',    acuan: 7},
  {tipe: 'MEMBUKA',         acuan: 5}
] AS t
CALL {
  WITH t
  MATCH ()-[r]->()
  WHERE type(r) = t.tipe
  RETURN count(r) AS hasil
}
RETURN t.tipe AS hubungan,
       t.acuan AS acuan,
       hasil,
       hasil = t.acuan AS sesuai
ORDER BY hubungan;

MATCH ()-[r]->() RETURN count(r) AS total_hubungan;

// ---------------------------------------------------------------------
// 3. Pemeriksaan data yatim
//    Semua hasil harus 0, kecuali kelompok tanpa hak akses aplikasi
//    yang memang merupakan kekurangan data sumber (Siswa Animasi = 1).
// ---------------------------------------------------------------------
MATCH (s:Sesi)
WHERE NOT (s)-[:DILAKUKAN_OLEH]->(:Pengguna)
RETURN count(s) AS sesi_tanpa_pengguna;

MATCH (s:Sesi)
WHERE NOT (s)-[:DI_PERANGKAT]->(:Perangkat)
RETURN count(s) AS sesi_tanpa_perangkat;

MATCH (p:Perangkat)
WHERE NOT (p)-[:BERADA_DI]->(:Lab)
RETURN count(p) AS perangkat_tanpa_lab;

MATCH (u:Pengguna)
WHERE NOT (u)-[:TERGABUNG]->(:KelompokAkses)
RETURN count(u) AS pengguna_tanpa_kelompok;

// Kelompok tanpa hak akses aplikasi. Hasil pengujian: 1 baris,
// yaitu Siswa Animasi. Ini bukan data yatim, melainkan kekurangan data
// sumber yang harus dicatat pada laporan.
MATCH (k:KelompokAkses)
WHERE NOT (k)-[:BOLEH_MENGAKSES]->(:Aplikasi)
RETURN k.id AS id_kelompok, k.nama AS kelompok;

// Aplikasi yang tidak boleh diakses kelompok mana pun. Acuan: 0.
MATCH (a:Aplikasi)
WHERE NOT (a)<-[:BOLEH_MENGAKSES]-(:KelompokAkses)
RETURN count(a) AS aplikasi_tanpa_kelompok;

// Simpul terisolasi (tidak memiliki hubungan sama sekali). Acuan: 0.
MATCH (n)
WHERE NOT (n)--()
RETURN labels(n)[0] AS label, n.id AS id
ORDER BY label, id;

// ---------------------------------------------------------------------
// 4. Pemeriksaan duplikasi
// ---------------------------------------------------------------------
MATCH (n)
WITH labels(n)[0] AS label, n.id AS id, count(*) AS jumlah
WHERE jumlah > 1
RETURN label, id, jumlah
ORDER BY label, id;

MATCH (k:KelompokAkses)-[r:BOLEH_MENGAKSES]->(a:Aplikasi)
WITH k.id AS id_kelompok, a.id AS id_aplikasi, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_kelompok, id_aplikasi, jumlah;

MATCH ()-[r:MEMBUKA]->()
WITH r.id_aktivitas AS id_aktivitas, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_aktivitas, jumlah;

MATCH (s:Sesi)-[r:DI_PERANGKAT]->(:Perangkat)
WITH s.id AS id_sesi, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_sesi, jumlah;

MATCH (s:Sesi)-[r:DILAKUKAN_OLEH]->(:Pengguna)
WITH s.id AS id_sesi, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_sesi, jumlah;

MATCH (u:Pengguna)-[r:TERGABUNG]->(:KelompokAkses)
WITH u.id AS id_pengguna, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_pengguna, jumlah;

MATCH (p:Perangkat)-[r:BERADA_DI]->(:Lab)
WITH p.id AS id_perangkat, count(r) AS jumlah
WHERE jumlah > 1
RETURN id_perangkat, jumlah;

// ---------------------------------------------------------------------
// 5. Pemeriksaan nilai dan relasi contoh terhadap sumber PostgreSQL
// ---------------------------------------------------------------------

// 5a. Lab
MATCH (l:Lab)
RETURN l.id AS id, l.nama AS nama, l.lokasi AS lokasi
ORDER BY id;

// 5b. Perangkat dan atribut JSONB yang sudah diratakan
MATCH (p:Perangkat)
RETURN p.id AS id, p.nama AS nama, p.os AS os, p.status AS status,
       p.ram_gb AS ram_gb, p.gpu AS gpu, p.storage_tipe AS storage_tipe,
       p.monitor_resolusi AS monitor_resolusi, p.periferal AS periferal
ORDER BY id;

// 5c. Pengguna dan kelompoknya
MATCH (u:Pengguna)-[:TERGABUNG]->(k:KelompokAkses)
RETURN u.id AS id, u.nama AS nama, u.tipe AS tipe,
       u.status_aktif AS aktif, k.nama AS kelompok
ORDER BY id;

// 5d. Sesi dan durasinya
MATCH (s:Sesi)
RETURN s.id AS id, s.mulai AS mulai, s.selesai AS selesai,
       s.durasi_menit AS durasi_menit
ORDER BY id;

// 5e. Jumlah aplikasi yang boleh diakses tiap kelompok
MATCH (k:KelompokAkses)
OPTIONAL MATCH (k)-[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN k.nama AS kelompok, count(a) AS jumlah_aplikasi
ORDER BY kelompok;

// 5f. Aplikasi yang boleh dibuka Rina Lestari (Siswa DKV)
//     Acuan: 4 baris (Blender, Adobe Photoshop, Adobe Illustrator,
//     Web Browser).
MATCH (u:Pengguna {email: 'rina.dkv@nexora.test'})
      -[:TERGABUNG]->(:KelompokAkses)
      -[:BOLEH_MENGAKSES]->(a:Aplikasi)
RETURN u.nama AS pengguna, a.nama AS aplikasi
ORDER BY aplikasi;

// 5g. Jumlah perangkat per lab
MATCH (l:Lab)<-[:BERADA_DI]-(p:Perangkat)
RETURN l.nama AS lab, count(p) AS jumlah_perangkat
ORDER BY lab;

// 5h. Jumlah sesi per lab
MATCH (l:Lab)<-[:BERADA_DI]-(:Perangkat)<-[:DI_PERANGKAT]-(s:Sesi)
RETURN l.nama AS lab, count(s) AS jumlah_sesi
ORDER BY lab;

// ---------------------------------------------------------------------
// 6. Ringkasan satu baris
//    Acuan: 40 simpul, 56 hubungan, seluruh pemeriksaan yatim = 0.
// ---------------------------------------------------------------------
CALL { MATCH (n) RETURN count(n) AS simpul }
CALL { MATCH ()-[r]->() RETURN count(r) AS hubungan }
CALL {
  MATCH (s:Sesi) WHERE NOT (s)-[:DILAKUKAN_OLEH]->(:Pengguna)
  RETURN count(s) AS yatim_sesi_pengguna
}
CALL {
  MATCH (s:Sesi) WHERE NOT (s)-[:DI_PERANGKAT]->(:Perangkat)
  RETURN count(s) AS yatim_sesi_perangkat
}
CALL {
  MATCH (p:Perangkat) WHERE NOT (p)-[:BERADA_DI]->(:Lab)
  RETURN count(p) AS yatim_perangkat_lab
}
CALL {
  MATCH (u:Pengguna) WHERE NOT (u)-[:TERGABUNG]->(:KelompokAkses)
  RETURN count(u) AS yatim_pengguna_kelompok
}
RETURN simpul,
       hubungan,
       yatim_sesi_pengguna,
       yatim_sesi_perangkat,
       yatim_perangkat_lab,
       yatim_pengguna_kelompok,
       simpul = 40 AND hubungan = 56
         AND yatim_sesi_pengguna = 0
         AND yatim_sesi_perangkat = 0
         AND yatim_perangkat_lab = 0
         AND yatim_pengguna_kelompok = 0 AS status_valid;
