# Praktikum Modul 13 — Migrasi Selektif PostgreSQL ke Neo4j

Repositori praktikum **Modul 13: Perintah SQL dengan MySQL** untuk proyek **Nexora Education**. Modul memakai MySQL sebagai contoh, sedangkan proyek ini berjalan di **PostgreSQL 18**. Prinsip migrasi yang diminta modul tetap dipenuhi: memilih sebagian data, memetakan struktur, memindahkan data, menguji operasi, dan menjelaskan *trade-off*.

| Butir | Keterangan |
|---|---|
| Proyek | Nexora Education — Sistem Informasi Manajemen Laboratorium Komputer |
| DBMS sumber | PostgreSQL 18 (skema `nexora`, basis data `nexora_modul11`) |
| DBMS tujuan | Neo4j 5.26 Community (*graph database*) |
| Bahasa kueri tujuan | Cypher |
| Cakupan migrasi | 11 tabel, 64 baris proyeksi (72 baris mentah) |
| Hasil pemuatan | 40 simpul dan 56 hubungan |
| Data yang tetap di sumber | `log_aktivitas`, data master, transaksi harian, dan tiga view |

> **Catatan penting.** Repositori ini tidak mengubah basis data `nexora_modul11`. Seluruh proses hanya membaca sumber dan menulis salinan ke Neo4j. Berkas `source-db/schema/01_database.sql` adalah salinan historis dari Modul 11 dan memuat `DROP DATABASE`; jangan menjalankannya pada basis data yang sudah berisi data.

---

## 1. Ringkasan keputusan migrasi

| Aspek | Keputusan |
|---|---|
| Masalah | Laporan akses dan utilisasi laboratorium menuntut penelusuran lima tabel dengan empat `JOIN`, ditambah tabel penghubung M:N |
| Workload | Pengguna → kelompok → aplikasi; sesi → perangkat → lab; rekap pemakaian lab per kelompok |
| Data dipilih | `lab_komputer`, `perangkat`, `pengguna`, `admin_it`, `guru`, `siswa`, `kelompok_akses`, `aplikasi`, `hak_akses_aplikasi`, `sesi_login`, `aktivitas_sesi` |
| Alasan pemilihan | Nilai analitisnya terletak pada hubungan, bukan pada penyimpanan baris tunggal |
| Keunggulan Neo4j | Relasi M:N native, penelusuran *multi-hop* tanpa `JOIN` berlapis, *index-free adjacency*, skema lentur |
| *Trade-off* | Dua DBMS, konsistensi *eventual*, duplikasi data, tidak ada transaksi lintas DBMS, tidak ada pembatasan akses per baris |
| Data tidak dimigrasikan | `log_aktivitas` (audit), tiga view, dan `password_hash` (alasan keamanan) |

Angka 64 baris proyeksi berasal dari 4 lab + 10 perangkat + 8 pengguna + 5 kelompok + 6 aplikasi + 19 hak akses + 7 sesi + 5 aktivitas. Angka 72 baris mentah muncul karena 8 baris subtipe pengguna (1 admin, 2 guru, 5 siswa) digabung ke simpul `Pengguna`.

---

## 2. Struktur repositori

```text
praktikum-basis-data-modul13/
├── source-db/
│   ├── schema/
│   │   ├── 01_database.sql
│   │   └── 02_tabel.sql
│   └── data/
│       ├── 03_data_awal.sql
│       └── 04_pengujian_json.sql
├── migration/
│   ├── extraction/
│   │   ├── extract.sql
│   │   ├── run_extract.ps1
│   │   └── raw/                    # dihasilkan oleh extract.sql
│   ├── transformation/
│   │   ├── transform.py
│   │   └── clean/                  # dihasilkan oleh transform.py
│   └── loading/
│       ├── 01_constraints.cypher
│       ├── 02_nodes.cypher
│       ├── 03_relationships.cypher
│       └── 04_validate.cypher
├── neo4j-dbms/
│   ├── structure/
│   │   └── schema.cypher
│   ├── crud/
│   │   ├── create.cypher
│   │   ├── read.cypher
│   │   ├── update.cypher
│   │   └── delete.cypher
│   └── workload-query/
│       └── laporan-utilisasi.cypher
├── evidence/
│   └── screenshots/
├── docs/
│   ├── laporan-modul13.docx
│   └── laporan-modul13.pdf
├── docker-compose.yml
├── .env.example
├── .gitignore
└── README.md
```

---

## 3. Prasyarat

| Kebutuhan | Keterangan |
|---|---|
| PostgreSQL 18 | Basis data `nexora_modul11` dengan skema `nexora` sudah berisi data |
| `psql` | Klien PostgreSQL, biasanya di `C:\Program Files\PostgreSQL\18\bin` |
| Python 3.10+ | Transformasi memakai pustaka standar |
| Docker Desktop | Untuk menjalankan Neo4j 5.26 |
| Neo4j Browser | `http://localhost:7474` |
| Git | Opsional, untuk versioning |

Port PostgreSQL pada komputer pengembang dapat berbeda dari 5432. Periksa `postgresql.conf` atau layanan PostgreSQL, lalu sesuaikan parameter pada perintah di bawah.

---

## 4. Urutan menjalankan

### Langkah 1 — Ekstraksi data dari PostgreSQL

Jalankan dari akar repositori agar path CSV sesuai:

```powershell
cd praktikum-basis-data-modul13
powershell -ExecutionPolicy Bypass -File migration/extraction/run_extract.ps1 `
  -User nexora -Database nexora_modul11 -Port 5433
```

`psql` akan meminta kata sandi satu kali. Kata sandi tidak disimpan di repositori. Setelah selesai, folder `migration/extraction/raw/` berisi 12 berkas CSV:

| Berkas simpul | Berkas hubungan |
|---|---|
| `lab.csv` | `berada_di.csv` |
| `perangkat.csv` | `tergabung.csv` |
| `pengguna.csv` | `boleh_mengakses.csv` |
| `kelompok_akses.csv` | `dilakukan_oleh.csv` |
| `aplikasi.csv` | `di_perangkat.csv` |
| `sesi.csv` | `membuka.csv` |

`extract.sql` memakai satu transaksi `REPEATABLE READ READ ONLY` agar seluruh berkas berasal dari snapshot yang konsisten. Kolom `password_hash` tidak diekspor.

### Langkah 2 — Transformasi data

```powershell
python migration/transformation/transform.py
```

Skrip akan:

1. membaca 12 CSV mentah;
2. meratakan JSONB `spesifikasi` dan `metadata`;
3. menggabungkan atribut subtipe pengguna;
4. mengubah tipe data, boolean, daftar, dan waktu ke ISO 8601;
5. menghitung `durasi_menit`;
6. menulis 12 CSV bersih ke `migration/transformation/clean/`;
7. memeriksa jumlah baris dan menulis `clean/_manifest.json`.

Keluaran yang dihasilkan:

```text
[OK] lab.csv                 4 baris
[OK] perangkat.csv          10 baris
[OK] pengguna.csv            8 baris
[OK] kelompok_akses.csv      5 baris
[OK] aplikasi.csv            6 baris
[OK] sesi.csv                7 baris
[OK] berada_di.csv          10 baris
[OK] tergabung.csv           8 baris
[OK] boleh_mengakses.csv    19 baris
[OK] dilakukan_oleh.csv      7 baris
[OK] di_perangkat.csv        7 baris
[OK] membuka.csv             5 baris
Total simpul: 40
Total hubungan: 56
```

### Langkah 3 — Menjalankan Neo4j

```powershell
Copy-Item .env.example .env
# ubah NEO4J_PASSWORD pada .env menjadi kata sandi lokal yang kuat
docker compose up -d
docker compose ps
```

Buka `http://localhost:7474`, login sebagai `neo4j` dengan kata sandi dari `.env`. Folder `migration/transformation/clean/` dipasang ke `/var/lib/neo4j/import`, sehingga `LOAD CSV` dapat memakai `file:///lab.csv` dan seterusnya.

### Langkah 4 — Pemuatan data

Jalankan berurutan. Jangan memuat hubungan sebelum simpul.

```powershell
docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/loading/01_constraints.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/loading/02_nodes.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/loading/03_relationships.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/loading/04_validate.cypher
```

`$env:NEO4J_PASSWORD` harus diisi pada sesi PowerShell, misalnya:

```powershell
$env:NEO4J_PASSWORD = "kata-sandi-lokal-anda"
```

Jangan menuliskan kata sandi asli ke README, laporan, atau tangkapan layar.

### Langkah 5 — Pengujian operasi dan workload

```powershell
docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/neo4j-dbms/crud/create.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/neo4j-dbms/crud/read.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/neo4j-dbms/crud/update.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/neo4j-dbms/crud/delete.cypher

docker exec -i neo4j-modul13 cypher-shell -u neo4j -p $env:NEO4J_PASSWORD `
  -f /scripts/neo4j-dbms/workload-query/laporan-utilisasi.cypher
```

Simpan tangkapan layar setiap operasi ke `evidence/screenshots/` dengan nama yang menjelaskan isinya, misalnya `05-crud-create.png`.

### Langkah 6 — Validasi dan bukti

`04_validate.cypher` menampilkan:

1. jumlah simpul per label dan totalnya;
2. jumlah hubungan per tipe dan totalnya;
3. pemeriksaan data yatim;
4. pemeriksaan duplikasi;
5. pemeriksaan nilai contoh terhadap PostgreSQL.

Semua pemeriksaan data yatim harus bernilai **0**. Jumlah simpul harus **40** dan hubungan **56**.

---

## 5. Hasil pemuatan dan validasi

| Pemeriksaan | Acuan |
|---|---|
| Lab | 4 simpul |
| Perangkat | 10 simpul |
| Pengguna | 8 simpul |
| KelompokAkses | 5 simpul |
| Aplikasi | 6 simpul |
| Sesi | 7 simpul |
| **Total simpul** | **40** |
| `BERADA_DI` | 10 |
| `TERGABUNG` | 8 |
| `BOLEH_MENGAKSES` | 19 |
| `DILAKUKAN_OLEH` | 7 |
| `DI_PERANGKAT` | 7 |
| `MEMBUKA` | 5 |
| **Total hubungan** | **56** |
| Data yatim | 0 |
| Duplikasi simpul/hubungan | 0 |

Workload utama memakai periode **1 Oktober–1 Desember 2026** agar seluruh sesi yang sudah selesai ikut terukur. Pada data contoh, hasil pengujiannya adalah tiga baris:

| Lab | Kelompok | Jumlah sesi | Total menit |
|---|---|---|---|
| Lab DKV | Siswa DKV | 1 | 90 |
| Lab DKV | Siswa RPL | 1 | 50 |
| Lab Multimedia | Siswa Animasi | 1 | 120 |

Sesi yang masih aktif (`waktu_logout` kosong) tidak dihitung pada total durasi. Jika periode diubah menjadi November 2026, hanya sesi 7 yang memenuhi syarat.

---

## 6. Catatan teknis

### 6.1 Mengapa `password_hash` tidak dimigrasikan

`password_hash` adalah data sensitif dan tidak dibutuhkan untuk analisis hubungan. Kolom itu sengaja dihilangkan pada tahap ekstraksi. Dengan demikian, Neo4j tidak pernah menerima kredensial pengguna.

### 6.2 Mengapa `log_aktivitas` tetap di PostgreSQL

`log_aktivitas` adalah catatan audit yang terus bertambah, membutuhkan ACID, retensi jangka panjang, dan sering difilter per kolom. Data ini tidak membutuhkan penelusuran hubungan, sehingga tetap berada di PostgreSQL.

### 6.3 Mengapa memakai `MERGE`

`MERGE` dipakai dengan kunci `id` agar pemuatan ulang tidak menggandakan simpul. Untuk `MEMBUKA`, kunci `id_aktivitas` dibentuk dari `id_sesi` dan `waktu_akses` karena tabel `aktivitas_sesi` memakai kunci utama gabungan.

### 6.4 Edisi Neo4j

Seluruh skrip menggunakan fitur Neo4j Community: constraint unik simpul, index, `LOAD CSV`, `MERGE`, dan query Cypher. Tidak ada perintah RBAC yang memerlukan edisi Enterprise.

### 6.5 Batasan pengujian performa

Data contoh hanya berisi 40 simpul dan 56 hubungan. Perbedaan waktu eksekusi antara PostgreSQL dan Neo4j pada data sekecil ini tidak bermakna. Laporan harus menjelaskan keunggulan **struktural** (jumlah tabel dan `JOIN` yang dihindari), bukan mengklaim Neo4j lebih cepat berdasarkan angka kecil.

---

## 7. Pemecahan masalah

| Gejala | Sebab | Penanganan |
|---|---|---|
| `psql: command not found` | folder `bin` PostgreSQL belum ada di `PATH` | jalankan `run_extract.ps1 -PsqlPath "C:\Program Files\PostgreSQL\18\bin\psql.exe"` |
| `connection refused` | port PostgreSQL berbeda | periksa `postgresql.conf`, lalu sesuaikan `-Port` |
| `password authentication failed` | pengguna atau kata sandi salah | gunakan `-User` yang benar; jangan menyimpan kata sandi di skrip |
| `Couldn't load the external resource at: file:///...` | CSV tidak berada di folder import | pastikan volume `clean` terpasang dan berkas ada |
| `Unable to connect` di Neo4j Browser | container belum berjalan | `docker compose up -d`, lalu `docker compose ps` |
| Jumlah simpul 0 | `LOAD CSV` gagal atau path salah | periksa pesan galat dan isi `clean/` |
| Hubungan yatim | simpul belum dimuat | jalankan `02_nodes.cypher` sebelum `03_relationships.cypher` |
| Data bertambah saat diulang | memakai `CREATE`, bukan `MERGE` | gunakan skrip yang disediakan |

---

## 8. Berkas yang tidak boleh diunggah

| Berkas | Alasan |
|---|---|
| `.env` | memuat kata sandi Neo4j |
| `neo4j-data/` | data biner berukuran besar dan memuat informasi autentikasi |
| `migration/extraction/raw/pengguna.csv` | memuat email pengguna; unggah hanya jika dosen meminta |
| tangkapan layar berisi kata sandi | kredensial tidak boleh terlihat |
| `__pycache__/` | berkas turunan Python |

---

## 9. Daftar keluaran

| Berkas | Keterangan |
|---|---|
| `docs/laporan-modul13.docx` | laporan A–H siap diedit dan diekspor ke PDF |
| `docs/laporan-modul13.pdf` | hasil ekspor laporan siap cetak |
| `migration/extraction/extract.sql` | ekstraksi 11 tabel menjadi 12 CSV |
| `migration/transformation/transform.py` | transformasi dan validasi jumlah |
| `migration/loading/*.cypher` | constraint, simpul, hubungan, validasi |
| `neo4j-dbms/crud/*.cypher` | pengujian Create, Read, Update, Delete |
| `neo4j-dbms/workload-query/laporan-utilisasi.cypher` | query workload dan pembanding |
| `evidence/screenshots/` | bukti tangkapan layar |

---

## 10. Anggota dan pembagian tugas

| Nama | NIM | Tugas |
|---|---|---|
| Afan Dhani Prasetyo | 264311003 | analisis kebutuhan, pemetaan model, dan pemuatan Neo4j |
| Dava Al Mustoffa Dachlan | 264311010 | ekstraksi, transformasi, dan validasi data |
| Julian Raka Nugraha | 264311018 | pengujian CRUD, workload, laporan, dan presentasi |
