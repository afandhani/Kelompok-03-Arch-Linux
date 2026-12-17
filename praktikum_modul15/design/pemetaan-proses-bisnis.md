# Pemetaan Proses Bisnis ke Struktur Database

Proyek Nexora Education mengelola pemakaian laboratorium komputer: siapa
penggunanya, perangkat apa yang dipakai, aplikasi apa yang boleh dibuka, dan
aktivitas apa yang terjadi. Tabel berikut menunjukkan setiap proses bisnis
mendapat wadah data yang sesuai di PostgreSQL dan di Neo4j.

## A. Proses bisnis utama

| No | Proses bisnis | Tabel PostgreSQL (sumber) | Struktur Neo4j (tujuan) | Bukti data |
|---|---|---|---|---|
| 1 | Pendaftaran & pengelompokan pengguna (admin IT, guru, siswa) | `pengguna`, `admin_it`, `guru`, `siswa`, `kelompok_akses` | `(:Pengguna)-[:TERGABUNG]->(:KelompokAkses)`; subtipe menjadi properti `tipe` | 8 pengguna, 5 kelompok, 8 hubungan `TERGABUNG` |
| 2 | Pemberian hak akses aplikasi per kelompok | `aplikasi`, `hak_akses_aplikasi` | `(:KelompokAkses)-[:BOLEH_MENGAKSES]->(:Aplikasi)` | 6 aplikasi, 19 hubungan `BOLEH_MENGAKSES` |
| 3 | Penempatan perangkat di laboratorium | `lab_komputer`, `perangkat` | `(:Perangkat)-[:BERADA_DI]->(:Lab)`; `spesifikasi` JSONB menjadi properti | 4 lab, 10 perangkat, 10 hubungan `BERADA_DI` |
| 4 | Pemakaian perangkat & sesi login | `sesi_login` | `(:Pengguna)<-[:DILAKUKAN_OLEH]-(:Sesi)-[:DI_PERANGKAT]->(:Perangkat)` | 7 sesi, 7 `DILAKUKAN_OLEH`, 7 `DI_PERANGKAT` |
| 5 | Pencatatan aktivitas membuka aplikasi | `aktivitas_sesi` | `(:Sesi)-[:MEMBUKA {waktu_akses, aksi, hasil}]->(:Aplikasi)` | 5 hubungan `MEMBUKA` |
| 6 | Audit/log aktivitas pengguna | `log_aktivitas` | **Tidak dimigrasikan** — tetap di PostgreSQL | 2 baris |

## B. Rekapitulasi migrasi

| Objek sumber | Jenis | Objek tujuan |
|---|---|---|
| `lab_komputer` | tabel | simpul `Lab` (4) |
| `perangkat` | tabel | simpul `Perangkat` (10) |
| `pengguna` + `admin_it` + `guru` + `siswa` | tabel + subtipe | simpul `Pengguna` (8), subtipe jadi `tipe` |
| `kelompok_akses` | tabel | simpul `KelompokAkses` (5) |
| `aplikasi` | tabel | simpul `Aplikasi` (6) |
| `sesi_login` | tabel | simpul `Sesi` (7) |
| `hak_akses_aplikasi` | tabel penghubung | hubungan `BOLEH_MENGAKSES` (19) |
| `aktivitas_sesi` | tabel | hubungan `MEMBUKA` (5) |
| `log_aktivitas` | tabel | tetap di PostgreSQL |

Total: **40 simpul + 56 hubungan**. Angka ini diverifikasi oleh
`target-db/structure/04_validate.cypher` dan sama dengan hasil Modul 13.

## C. Alasan pemilihan graph untuk DBMS tujuan

- Pertanyaan bisnis paling sering berbentuk penelusuran: “aplikasi apa yang
  boleh dibuka pengguna X?”, “perangkat apa yang dipakai pada sesi Y?”. Di
  PostgreSQL pertanyaan itu membutuhkan 3–4 join; di Neo4j cukup satu pola
  `MATCH`.
- `hak_akses_aplikasi` yang di relasional berupa tabel penghubung berubah
  menjadi hubungan langsung, sehingga biaya join hilang.
- `log_aktivitas` sengaja dipertahankan di PostgreSQL karena pola aksesnya
  append-only dan tidak membutuhkan penelusuran multi-hop.
