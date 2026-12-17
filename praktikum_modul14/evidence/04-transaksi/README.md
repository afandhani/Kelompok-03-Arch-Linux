# Bukti 04 - Transaksi

Jalankan `postgresql/06_transaction_test.sql`. Tabel uji: `modul14.uji_transaksi`
dengan `CHECK (nilai >= 0)`.

Simpan screenshot di folder ini dengan nama:

| Nama file | Isi yang harus terlihat |
|---|---|
| `01-commit.png` | Dua `UPDATE` lalu `COMMIT`; nilai tersimpan (70/80/0) |
| `02-rollback.png` | `UPDATE` lalu `ROLLBACK`; nilai sementara 50/80/0 di dalam transaksi |
| `02b-rollback-setelah.png` | Setelah `ROLLBACK`, nilai kembali 70/80/0 |
| `03-error-check.png` | `UPDATE ... nilai = -1` ditolak oleh `CHECK`, pesan error terlihat |
| `03b-setelah-error.png` | Setelah `ROLLBACK`, data tetap 70/80/0 |

Poin yang dibuktikan: atomicity, consistency, dan perbedaan COMMIT vs ROLLBACK.
Di DBeaver, ubah mode transaksi ke **Manual** agar ROLLBACK berpengaruh.
