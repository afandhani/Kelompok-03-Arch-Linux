# Basis Data Sumber — PostgreSQL 18

Folder ini berisi skrip final pembentuk basis data proyek Nexora pada DBMS
sumber. Skrip diadaptasi dari Praktikum Modul 11 dengan dua penyesuaian:

1. Nama basis data menjadi `nexora_modul15` (agar tidak menghapus
   `nexora_modul11` yang menjadi sumber bukti Modul 13).
2. `04_data_jsonb.sql` hanya memuat **Bagian 0** (pengisian JSONB). Pengujian
   JSONB dan pemodelan objek dari Modul 11 tidak disertakan agar data proyek
   tetap baku.

## Berkas

| Berkas | Isi |
|---|---|
| `01_database.sql` | membuat basis data `nexora_modul15`, skema `nexora`, enum, 12 tabel, view, index, trigger, dan foreign key |
| `02_tabel.sql` | menambah kolom JSONB `perangkat.spesifikasi` dan `aplikasi.metadata`, check constraint, serta index GIN |
| `03_data_awal.sql` | 72 baris data uji (8 pengguna, 5 kelompok, 6 aplikasi, 19 hak akses, 4 lab, 10 perangkat, 7 sesi, 5 aktivitas, 2 log) |
| `04_data_jsonb.sql` | mengisi spesifikasi perangkat dan metadata aplikasi |

## Urutan menjalankan

```powershell
$psql = "C:\Program Files\PostgreSQL\18\bin\psql.exe"

& $psql -h 127.0.0.1 -p 5432 -U postgres -v ON_ERROR_STOP=1 -f 01_database.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f 02_tabel.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f 03_data_awal.sql
& $psql -h 127.0.0.1 -p 5432 -U postgres -d nexora_modul15 -v ON_ERROR_STOP=1 -f 04_data_jsonb.sql
```

Prasyarat:

- PostgreSQL 18 berjalan di port `5432`.
- Role `nexora` sudah ada (dipakai sebagai pemilik objek):
  ```sql
  CREATE ROLE nexora LOGIN;
  ```
- Jalankan `01_database.sql` sebagai superuser (`postgres`), karena skrip
  membuat basis data dan memakai `SET ROLE nexora`.

> **Peringatan:** `01_database.sql` mengeksekusi
> `DROP DATABASE IF EXISTS nexora_modul15`. Jangan jalankan pada basis data
> yang datanya ingin dipertahankan.

## Hasil verifikasi

Pengujian pada 16 Desember 2026:

```text
tables | 12
views  | 2

admin_it            |  1
aktivitas_sesi      |  5
aplikasi            |  6
guru                |  2
hak_akses_aplikasi  | 19
kelompok_akses      |  5
lab_komputer        |  4
log_aktivitas       |  2
pengguna            |  8
perangkat           | 10
sesi_login          |  7
siswa               |  5
```

Jumlah dan isi baris identik dengan `nexora_modul11`, sehingga hasil migrasi
Neo4j pada Modul 13 tetap sahih.

## Melihat data di DBeaver

1. Buat koneksi PostgreSQL: host `127.0.0.1`, port `5432`, database
   `nexora_modul15`, user `postgres`.
2. Buka schema `nexora` → 12 tabel.
3. Query contoh:
   ```sql
   SELECT p.nama, k.nama_kelompok_akses
   FROM nexora.pengguna p
   JOIN nexora.kelompok_akses k USING (id_kelompok_akses)
   ORDER BY p.nama;
   ```
