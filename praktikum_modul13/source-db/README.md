# Basis Data Sumber

Folder ini menyimpan salinan skrip pembentuk basis data sumber dari Praktikum Modul 11. Berkas disalin apa adanya untuk keperluan reproduksibilitas, bukan untuk dijalankan ulang pada basis data yang sudah berisi data.

| Berkas | Isi | Catatan |
|---|---|---|
| `schema/01_database.sql` | pembuatan basis data `nexora_modul11`, skema `nexora`, 12 tabel, 3 view, enum, indeks, trigger, dan foreign key | memuat `DROP DATABASE`; **jangan dijalankan** pada basis data yang sudah ada |
| `schema/02_tabel.sql` | penambahan kolom JSONB `perangkat.spesifikasi` dan `aplikasi.metadata`, check constraint, serta index GIN | dijalankan setelah `01_database.sql` |
| `data/03_data_awal.sql` | data awal 12 tabel | 72 baris mentah |
| `data/04_pengujian_json.sql` | pengisian JSONB, pengujian JSONB, dan pemodelan objek | untuk migrasi hanya Bagian 0 yang relevan |

## Urutan pembentukan dari nol

```powershell
$env:PGPASSWORD = "<kata-sandi-lokal>"
psql -h localhost -p 5433 -U postgres -f source-db/schema/01_database.sql
psql -h localhost -p 5433 -U nexora -d nexora_modul11 -f source-db/schema/02_tabel.sql
psql -h localhost -p 5433 -U nexora -d nexora_modul11 -f source-db/data/03_data_awal.sql
psql -h localhost -p 5433 -U nexora -d nexora_modul11 -f source-db/data/04_pengujian_json.sql
```

## Peringatan

`01_database.sql` menghapus basis data `nexora_modul11` jika sudah ada. Jangan menjalankannya pada lingkungan yang datanya ingin dipertahankan. Untuk praktikum Modul 13, cukup gunakan basis data yang sudah ada dan jalankan proses **baca-saja** pada `migration/extraction/extract.sql`.
