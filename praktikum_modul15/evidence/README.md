# Bukti Unjuk Kerja CRUD — Neo4j 5.26

Semua screenshot diambil dari Neo4j Browser pada 16 Desember 2026, dengan
instance `neo4j://localhost:7687` dan database `neo4j`.

| Berkas | Operasi | Yang terlihat |
|---|---|---|
| `01-select.png` | `SELECT` | Query penelusuran hak akses Rina Lestari dan tabel hasil 4 aplikasi |
| `02-insert.png` | `INSERT` | Hasil `MERGE` Figma id 7, hubungan `BOLEH_MENGAKSES`, sidebar 41 simpul/57 hubungan, status “Created 1 node, created 1 relationship” |
| `03-update.png` | `UPDATE` | Status DKV-01 menjadi `offline`, `diubah_pada` terisi, status “Set 2 properties” |
| `04-delete.png` | `DELETE` | Figma terhapus, jumlah aplikasi kembali 6, sidebar 40 simpul/56 hubungan, status “Deleted 1 node, deleted 1 relationship” |

Urutan pengambilan bukti mengikuti urutan skrip di `target-db/crud/`. Kondisi
akhir sama dengan kondisi awal, sehingga demonstrasi dapat diulang.
