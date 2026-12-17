# Bukti 01 - Query awal sebelum optimisasi

Jalankan `postgresql/03_query_before.sql` **sebelum** indeks dibuat.

Simpan screenshot di folder ini dengan nama:

| Nama file | Isi yang harus terlihat |
|---|---|
| `01-hasil-query.png` | Rekap aktivitas Web Browser per kelompok Oktober 2026 (DKV 859, RPL 649, Multimedia 643, Guru 278, Admin IT 56) |
| `02-explain-sebelum.png` | `EXPLAIN ANALYZE` dengan `Seq Scan`/`Parallel Seq Scan` dan execution time sekitar 164 ms (DBeaver) |

Baseline harus diambil **sebelum** indeks dibuat. Kalau indeks sudah ada,
plan-nya bukan lagi baseline.
