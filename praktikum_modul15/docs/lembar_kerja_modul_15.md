# Lembar Kerja Praktikum Modul 15 — Proyek Perancangan Basis Data

**Mata kuliah:** Praktik Basis Data (RPL24108)
**Pertemuan:** 15
**Tanggal pengujian:** 16 Desember 2026

## A. Identitas Proyek Kelompok

| Komponen | Keterangan |
|---|---|
| Nama kelompok | Kelompok 3 (Arch Linux) |
| Nama proyek | Nexora Education — Sistem Informasi Manajemen Laboratorium Komputer |
| Anggota | 1. Afan Dhani Prasetyo (264311003)<br>2. Dava Al Mustoffa Dachlan (264311010)<br>3. Julian Raka Nugraha (264311018) |
| Objek & proses bisnis | Laboratorium komputer sekolah: pendaftaran pengguna, hak akses aplikasi, penempatan perangkat, sesi login, dan audit aktivitas |
| DBMS sumber | PostgreSQL 18 — `nexora_modul15`, skema `nexora` |
| DBMS tujuan migrasi | Neo4j 5.26 Community |
| Tautan repositori | https://github.com/afandhani/Kelompok-03-Arch-Linux |

### A.1 Skala Data Uji

Data uji Modul 15 sengaja memakai 72 baris, sama dengan data proyek pada Modul 11
dan 13, agar rancangan, hasil migrasi, dan bukti antarmodul tetap konsisten.
Modul 14 sudah menguji performa dengan 500 pengguna dan sekitar 150.000 baris
aktivitas; skala besar itu diperlukan agar perbedaan rencana eksekusi sebelum
dan sesudah indeks benar-benar terlihat. Modul 15 tidak mengulang uji performa
tersebut karena yang dinilai adalah kelengkapan pemetaan proses bisnis dan
kebenaran `SELECT`, `INSERT`, `UPDATE`, serta `DELETE` pada DBMS tujuan. Dengan
72 baris, seluruh tabel dan hubungan terisi, tidak ada simpul yatim, dan setiap
operasi CRUD dapat diverifikasi sampai nilai akhirnya.

## B. Pemetaan Proses Bisnis ke Struktur Database

| No | Proses bisnis utama | Tabel di PostgreSQL | Struktur/koleksi di Neo4j | Bukti |
|---|---|---|---|---|
| 1 | Pendaftaran & pengelompokan pengguna (admin IT, guru, siswa) | `pengguna`, `admin_it`, `guru`, `siswa`, `kelompok_akses` | `(:Pengguna)-[:TERGABUNG]->(:KelompokAkses)`; subtipe menjadi properti `tipe` | 8 pengguna, 5 kelompok |
| 2 | Pemberian hak akses aplikasi per kelompok | `aplikasi`, `hak_akses_aplikasi` | `(:KelompokAkses)-[:BOLEH_MENGAKSES]->(:Aplikasi)` | 6 aplikasi, 19 hubungan |
| 3 | Penempatan perangkat di laboratorium | `lab_komputer`, `perangkat` | `(:Perangkat)-[:BERADA_DI]->(:Lab)`; `spesifikasi` JSONB menjadi properti | 4 lab, 10 perangkat |
| 4 | Pemakaian perangkat & sesi login | `sesi_login` | `(:Pengguna)<-[:DILAKUKAN_OLEH]-(:Sesi)-[:DI_PERANGKAT]->(:Perangkat)` | 7 sesi, 14 hubungan |
| 5 | Pencatatan aktivitas membuka aplikasi | `aktivitas_sesi` | `(:Sesi)-[:MEMBUKA {waktu_akses, aksi, hasil}]->(:Aplikasi)` | 5 hubungan |
| 6 | Audit aktivitas pengguna | `log_aktivitas` | Tidak dimigrasikan, tetap di PostgreSQL | 2 baris |

Hasil akhir migrasi: **40 simpul + 56 hubungan**, tervalidasi oleh
`target-db/structure/04_validate.cypher`.

## C. Bukti Unjuk Kerja CRUD pada DBMS Tujuan (Neo4j)

Klien: Neo4j Browser (`http://localhost:7474`) dan `cypher-shell`.

| Operasi | Perintah yang dijalankan | Hasil / kondisi data setelah eksekusi | Bukti |
|---|---|---|---|
| `SELECT` | `MATCH (u:Pengguna {email:'rina.dkv@nexora.test'})-[:TERGABUNG]->(k:KelompokAkses)-[:BOLEH_MENGAKSES]->(a:Aplikasi) RETURN u.nama, k.nama, a.nama, a.kategori ORDER BY a.nama` | 4 baris: Adobe Illustrator, Adobe Photoshop, Blender, Web Browser | `evidence/01-select.png` |
| `INSERT` | `MERGE (a:Aplikasi {id:7}) SET a.nama='Figma', ... WITH a MATCH (k:KelompokAkses {nama:'Siswa DKV'}) MERGE (k)-[r:BOLEH_MENGAKSES]->(a) RETURN ...` | Aplikasi 6 → 7, hak Siswa DKV 4 → 5; simpul 41, hubungan 57; Figma id 7 dibuat | `evidence/02-insert.png` |
| `UPDATE` | `MATCH (p:Perangkat {nama:'DKV-01'}) SET p.status='offline', p.diubah_pada=datetime() RETURN ...` | Status DKV-01 berubah `online` → `offline`; setelah itu dipulihkan ke `online` | `evidence/03-update.png` |
| `DELETE` | `MATCH (a:Aplikasi {id:7}) WITH a, a.nama AS data_dihapus DETACH DELETE a WITH data_dihapus MATCH (sisa:Aplikasi) RETURN data_dihapus, count(sisa) AS jumlah_aplikasi_sesudah` | Figma terhapus beserta hubungannya; aplikasi 7 → 6; simpul kembali 40, hubungan 56 | `evidence/04-delete.png` |

Skrip lengkap: `target-db/crud/read.cypher`, `create.cypher`, `update.cypher`,
`delete.cypher`.

## D. Catatan Penyesuaian DBMS Sumber

Template Modul 15 mencantumkan MySQL/MariaDB sebagai DBMS sumber. Proyek
kelompok ini memakai **PostgreSQL 18** karena seluruh rancangan sejak Modul 11
dibangun di PostgreSQL, dan pada Modul 13 data dimigrasikan ke Neo4j sebagai
DBMS tujuan. Penyesuaian yang sama juga dilakukan pada Modul 14 dan dijelaskan
di laporan modul tersebut.

Dengan demikian pasangan DBMS pada proyek ini adalah:

- **Sumber:** PostgreSQL 18 (relasional, mendukung JSONB dan constraint kompleks)
- **Tujuan migrasi:** Neo4j 5.26 (graph, untuk penelusuran hubungan)

Seluruh capaian praktikum tetap terpenuhi: database sumber dan tujuan terbangun,
relasi/referensi terhubung, serta `SELECT`/`INSERT`/`UPDATE`/`DELETE` dibuktikan
langsung pada DBMS tujuan.

## E. Jawaban Post-Test

1. **Keterkaitan proses bisnis dengan struktur database.**
   Setiap proses bisnis utama mendapat wadah data: pendaftaran pengguna menjadi
   `pengguna` + subtipe, pemberian hak akses menjadi `hak_akses_aplikasi`
   (many-to-many), pemakaian perangkat menjadi `sesi_login`, dan aktivitas
   menjadi `aktivitas_sesi`. Di Neo4j, tabel penghubung berubah menjadi
   hubungan langsung sehingga alur bisnis dapat ditelusuri dalam satu pola
   `MATCH`.

2. **Perbedaan cara menjalankan CRUD antara PostgreSQL dan Neo4j.**
   | Operasi | PostgreSQL | Neo4j |
   |---|---|---|
   | Baca | `SELECT ... FROM ... WHERE ...` | `MATCH ... WHERE ... RETURN` |
   | Tambah | `INSERT INTO ... VALUES (...)` | `CREATE` / `MERGE` |
   | Ubah | `UPDATE ... SET ... WHERE ...` | `MATCH ... SET ...` |
   | Hapus | `DELETE FROM ... WHERE ...` | `MATCH ... DETACH DELETE` |

3. **Kendala dan solusi.**
   - Perbedaan model data: tabel penghubung dan subtipe tidak punya padanan
     langsung. Solusi: tabel penghubung menjadi hubungan, subtipe menjadi
     properti `tipe`.
   - Atribut JSONB tidak didukung Neo4j. Solusi: diratakan menjadi properti
     simpul oleh `transform.py`.
   - Data harus konsisten antara sumber dan tujuan. Solusi: migrasi memakai
     `MERGE` + constraint unik dan divalidasi ulang (`04_validate.cypher`).
   - `log_aktivitas` tidak cocok dimigrasikan karena append-only. Solusi:
     dipertahankan di PostgreSQL.

