# Bukti 03 - Query sesudah optimisasi

Jalankan `postgresql/05_query_after.sql` (query sama dengan tahap 01).

Simpan screenshot di folder ini dengan nama:

| Nama file | Isi yang harus terlihat |
|---|---|
| `01-hasil-query.png` | Hasil query identik dengan sebelum optimisasi |
| `02-explain-sesudah.png` | Rencana memakai `Bitmap Index Scan on idx_aktivitas_aplikasi_waktu` dan waktu jauh lebih kecil |
| `03-perbandingan.png` | (opsional) tabel/daftar waktu sebelum vs sesudah |

Kesimpulan yang diharapkan: hasil sama, waktu turun dari 164,498 ms menjadi
11,313 ms (DBeaver), biaya (`cost`) menurun.
