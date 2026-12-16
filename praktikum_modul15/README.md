# Praktikum Modul 15 — Proyek Perancangan Basis Data

**Proyek:** Nexora Education — sistem pengelolaan laboratorium komputer sekolah
**Kelompok:** 3 — Arch Linux
**Mata kuliah:** Praktik Basis Data (RPL24108)

## 1. Ringkasan proyek

Nexora Education mengelola pengguna (admin IT, guru, siswa), kelompok hak akses,
aplikasi yang boleh dipakai, laboratorium, perangkat, sesi login, dan aktivitas
penggunaan aplikasi. Modul 15 memfinalisasi rancangan tersebut dan membuktikan
unjuk kerja `SELECT`, `INSERT`, `UPDATE`, dan `DELETE` pada DBMS tujuan migrasi.

| Komponen | Keterangan |
|---|---|
| DBMS sumber | PostgreSQL 18 — basis data `nexora_modul15`, skema `nexora` |
| DBMS tujuan migrasi | Neo4j 5.26 Community (graph database) |
| Data sumber | 12 tabel, 72 baris |
| Data tujuan | 40 simpul, 56 hubungan, 6 label |
| Bukti CRUD | `evidence/01-select.png` … `evidence/04-delete.png` |
| Lembar kerja | `docs/lembar_kerja_modul_15.md` |
| Laporan | `docs/laporan-modul15.docx` (format Modul 14) dan `docs/laporan-modul15.pdf` |

> **Catatan ketentuan DBMS sumber.** Template Modul 15 menyebut MySQL/MariaDB.
> Proyek kelompok ini sudah memakai PostgreSQL sejak Modul 11 dan bermigrasi ke
> Neo4j pada Modul 13, sehingga Modul 15 memakai pasangan **PostgreSQL → Neo4j**.
> Alasan dan penyesuaiannya dijelaskan di `docs/lembar_kerja_modul_15.md`
> bagian E.

## 2. Proses bisnis yang dipetakan

1. **Pendaftaran dan pengelompokan pengguna** — admin IT, guru, dan siswa
   didaftarkan lalu dimasukkan ke kelompok akses.
2. **Pemberian hak akses aplikasi** — setiap kelompok akses memperoleh daftar
   aplikasi yang boleh dibuka.
3. **Penempatan perangkat di laboratorium** — perangkat dicatat beserta lab,
   sistem operasi, status, dan spesifikasi JSONB.
4. **Pemakaian perangkat dan sesi login** — pengguna membuka sesi pada perangkat
   tertentu, lalu aktivitas membuka aplikasi dicatat.
5. **Audit aktivitas** — `log_aktivitas` tetap disimpan di PostgreSQL karena
   bersifat append-only dan tidak membutuhkan penelusuran graph.

Pemetaan lengkap ada di [`design/pemetaan-proses-bisnis.md`](design/pemetaan-proses-bisnis.md).

## 3. Struktur repositori

```text
praktikum_modul15/
├── README.md                     # ringkasan, cara jalan, bukti
├── design/
│   ├── erd.md                    # ERD Mermaid 12 tabel
│   ├── erd.png                   # hasil render ERD untuk laporan
│   └── pemetaan-proses-bisnis.md # proses bisnis -> tabel -> simpul/hubungan
├── postgresql/
│   ├── 01_database.sql           # database, skema, 12 tabel, view, trigger
│   ├── 02_tabel.sql              # kolom JSONB + index GIN
│   ├── 03_data_awal.sql          # 72 baris data uji
│   ├── 04_data_jsonb.sql         # pengisian spesifikasi/metadata JSONB
│   └── README.md
├── target-db/
│   ├── structure/                # constraint, simpul, hubungan, validasi
│   ├── crud/                     # read, create, update, delete
│   ├── data/                     # 12 CSV hasil transformasi
│   ├── docker-compose.yml        # Neo4j 5.26 untuk menjalankan ulang
│   └── README.md
├── evidence/                     # 4 screenshot CRUD Neo4j Browser
└── docs/
    ├── lembar_kerja_modul_15.md
    ├── laporan-modul15.docx        # laporan format Modul 14
    ├── laporan-modul15.pdf         # hasil ekspor untuk pratinjau
    └── alur-demo.md
```

## 4. Cara menjalankan

### 4.1 Membangun ulang basis data sumber (opsional)

Basis data `nexora_modul15` sudah terpasang di PostgreSQL lokal. Untuk
membangunnya dari nol:

```powershell
$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"

& $psql -h 127.0.0.1 -p 5432 -U postgres -v ON_ERROR_STOP=1 -f postgresql\01_database.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f postgresql\02_tabel.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f postgresql\03_data_awal.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f postgresql\04_data_jsonb.sql
```

> `01_database.sql` menghapus `nexora_modul15` jika sudah ada. Jangan
> menjalankannya pada basis data yang datanya ingin dipertahankan.

Hasil uji: **12 tabel, 2 view, 72 baris** — sama dengan basis data sumber
`nexora_modul11` yang dipakai pada Modul 13.

### 4.2 Menyiapkan DBMS tujuan (Neo4j)

Pilihan A — memakai container Modul 13 yang sudah berisi data:

```powershell
docker start neo4j-modul13
```

Pilihan B — menjalankan container khusus Modul 15 (port 7475/7688):

```powershell
cd target-db
Copy-Item .env.example .env      # lalu ubah NEO4J_AUTH
docker compose up -d
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/01_constraints.cypher
```

Memuat ulang data dari CSV (aman diulang karena memakai `MERGE`):

```powershell
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/02_nodes.cypher
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/03_relationships.cypher
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/04_validate.cypher
```

### 4.3 Menjalankan unjuk kerja CRUD

Buka Neo4j Browser di `http://localhost:7474` (atau `http://localhost:7475`
untuk container Modul 15), lalu jalankan berurutan:

| Urutan | Berkas | Hasil yang diharapkan |
|---|---|---|
| 1 | `target-db/crud/read.cypher` | 4 aplikasi yang boleh dibuka Rina Lestari |
| 2 | `target-db/crud/create.cypher` | Aplikasi 6 → 7, hak Siswa DKV 4 → 5 |
| 3 | `target-db/crud/update.cypher` | DKV-01 `online` → `offline` → dipulihkan |
| 4 | `target-db/crud/delete.cypher` | Aplikasi 7 → 6, sisa data uji 0 |

Semua skrip sudah diuji pada 16 Desember 2026 dan berakhir pada kondisi awal
(40 simpul, 56 hubungan), sehingga aman dijalankan berulang.

## 5. Bukti unjuk kerja

| Operasi | Perintah kunci | Hasil | Bukti |
|---|---|---|---|
| `SELECT` | `MATCH (u:Pengguna)-[:TERGABUNG]->(k)-[:BOLEH_MENGAKSES]->(a)` | 4 baris aplikasi Rina Lestari | `evidence/01-select.png` |
| `INSERT` | `MERGE (a:Aplikasi {id: 7})` + `MERGE` hubungan | Figma dibuat, 41 simpul/57 hubungan | `evidence/02-insert.png` |
| `UPDATE` | `SET p.status = 'offline'` | status DKV-01 menjadi offline | `evidence/03-update.png` |
| `DELETE` | `DETACH DELETE a` | Figma terhapus, 40 simpul/56 hubungan | `evidence/04-delete.png` |

## 6. Checklist luaran Modul 15

- [x] Dokumen/diagram rancangan database berbasis proses bisnis (`design/`)
- [x] Skrip pembuatan database proyek: PostgreSQL (`postgresql/`) dan Neo4j (`target-db/structure/`)
- [x] Skrip dan bukti CRUD pada DBMS tujuan (`target-db/crud/`, `evidence/`)
- [x] Lembar Kerja Modul 15 terisi (`docs/lembar_kerja_modul_15.md`)
- [x] Repositori rapi dan siap presentasi
