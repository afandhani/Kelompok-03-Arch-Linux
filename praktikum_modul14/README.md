# Praktikum Modul 14 - Optimisasi Query, Transaksi, dan Evaluasi Jenis Basis Data

Repositori praktikum **Modul 14** untuk proyek **Nexora Education**.
DBMS utama: **PostgreSQL 18**. DBMS pembanding/evaluasi: **Neo4j 5.26**
(hasil migrasi Modul 13).

Modul asli memakai MySQL/MariaDB; query di sini diadaptasi ke PostgreSQL tanpa
mengubah tujuan praktikum. Basis data uji `nexora_modul14` terpisah dari
`nexora_modul11`, sehingga data proyek utama tidak berubah.

## Struktur repositori

```
praktikum-basis-data-modul14/
├── README.md                        <- indeks dan checklist (file ini)
├── analysis/
│   └── performance-and-tradeoff.md  <- analisis performa + trade-off (Aktivitas 5)
├── postgresql/                      <- skrip SQL siap jalan
│   ├── 00_create_database.sql
│   ├── 01_schema.sql
│   ├── 02_seed.sql
│   ├── 03_query_before.sql
│   ├── 04_index_optimization.sql
│   ├── 05_query_after.sql
│   └── 06_transaction_test.sql
└── evidence/                        <- semua bukti screenshot
    ├── 01-query-sebelum/
    ├── 02-optimisasi-indeks/
    ├── 03-query-sesudah/
    └── 04-transaksi/
```

Setiap subfolder `evidence/` berisi `README.md` yang mencantumkan nama file
screenshot yang harus disimpan di sana.

## Urutan menjalankan

```powershell
$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"
$d = ".\postgresql"

& $psql -h localhost -p 5432 -U postgres -d postgres       -f "$d\00_create_database.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\01_schema.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\02_seed.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\03_query_before.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\04_index_optimization.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\05_query_after.sql"
& $psql -h localhost -p 5432 -U postgres -d nexora_modul14 -f "$d\06_transaction_test.sql"
```

Penting: `03_query_before.sql` dijalankan **sebelum** `04_index_optimization.sql`.
Kalau terbalik, ulangi dari `00_create_database.sql` (atau `DROP INDEX` kelima
indeks lalu ulangi `03`).

Semua skrip kompatibel DBeaver dan psql (tanpa meta-command `\`). Di DBeaver:
buka file, lalu **Ctrl+A** dan **Ctrl+Enter** (atau **Alt+X**). Untuk
`06_transaction_test.sql`, ubah mode transaksi ke **Manual** lebih dulu agar
`ROLLBACK` berfungsi.

## Akses database

| DBMS | Alamat | Basis data / catatan |
|---|---|---|
| PostgreSQL | `localhost:5432` | `nexora_modul14`, user `postgres`, tanpa password, skema `modul14` |

Evaluasi Neo4j memakai hasil migrasi **Modul 13** (tidak ada container atau
skrip Cypher di repositori ini). Analisisnya ada di
`analysis/performance-and-tradeoff.md`.

Di DBeaver: Database > New Database Connection > PostgreSQL > isi host, port,
database, user seperti tabel di atas (password kosong).

## Isi data uji

| Tabel | Jumlah |
|---|---|
| `kelompok_akses` | 5 |
| `pengguna` | 500 (Admin IT 20, Guru 60, DKV 160, RPL 140, Multimedia 120) |
| `lab_komputer` | 5 |
| `perangkat` | 20 |
| `aplikasi` | 10 |
| `hak_akses_aplikasi` | 32 |
| `sesi_login` | 50.000 |
| `aktivitas_sesi` | 150.000 |

## Checklist bukti

- [ ] `evidence/01-query-sebelum/` - hasil query dan EXPLAIN sebelum indeks
- [ ] `evidence/02-optimisasi-indeks/` - proses dan daftar indeks
- [ ] `evidence/03-query-sesudah/` - hasil query dan EXPLAIN sesudah indeks
- [ ] `evidence/04-transaksi/` - COMMIT, ROLLBACK, pelanggaran CHECK
- [ ] `analysis/performance-and-tradeoff.md` - analisis performa dan trade-off

## Catatan keamanan

Jangan menampilkan kata sandi di laporan, README, atau screenshot. Nilai
`password_hash` pada data uji hanya placeholder dan bukan kredensial nyata.
