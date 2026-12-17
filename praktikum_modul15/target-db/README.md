# DBMS Tujuan — Neo4j 5.26

Folder ini berisi struktur, data, dan skrip CRUD untuk DBMS tujuan migrasi.
Data berasal dari 12 tabel PostgreSQL yang ditransformasi menjadi 6 label
simpul dan 6 tipe hubungan.

## Isi folder

| Path | Isi |
|---|---|
| `structure/01_constraints.cypher` | constraint unik dan index untuk 6 label |
| `structure/02_nodes.cypher` | memuat 40 simpul dari 6 CSV |
| `structure/03_relationships.cypher` | memuat 56 hubungan dari 6 CSV |
| `structure/04_validate.cypher` | validasi jumlah, duplikasi, dan data yatim |
| `crud/read.cypher` | `SELECT` — penelusuran hak akses dan sesi |
| `crud/create.cypher` | `INSERT` — menambah aplikasi Figma + hubungannya |
| `crud/update.cypher` | `UPDATE` — mengubah status perangkat DKV-01 |
| `crud/delete.cypher` | `DELETE` — menghapus data uji Figma |
| `data/*.csv` | 12 CSV hasil transformasi (total 40 simpul + 56 hubungan) |
| `docker-compose.yml` | Neo4j 5.26 mandiri, port 7475 (HTTP) dan 7688 (Bolt) |

## Pilihan A — memakai container Modul 13

Container `neo4j-modul13` sudah berisi data yang sama dan menjadi bukti
Modul 13. Cukup jalankan:

```powershell
docker start neo4j-modul13
```

Buka `http://localhost:7474`, lalu jalankan skrip di `crud/` dari Neo4j
Browser atau `cypher-shell`.

## Pilihan B — container mandiri Modul 15

```powershell
Copy-Item .env.example .env
# ubah NEO4J_AUTH di .env, lalu:
docker compose up -d
```

Muat struktur dan data:

```powershell
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/01_constraints.cypher
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/02_nodes.cypher
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/03_relationships.cypher
docker exec neo4j-modul15 cypher-shell -u neo4j -p "<kata-sandi>" -f /scripts/structure/04_validate.cypher
```

Skrip memakai `LOAD CSV` dengan path `file:///nama.csv`. Folder `data/`
di-mount ke `/var/lib/neo4j/import`, jadi nama berkas harus tetap seperti
aslinya.

## Urutan unjuk kerja CRUD

Jalankan berurutan. Semua operasi memakai `MERGE` atau data uji yang
dikembalikan, sehingga dapat diulang.

| Urutan | Skrip | Keadaan sebelum | Keadaan sesudah |
|---|---|---|---|
| 1 | `crud/read.cypher` | 6 aplikasi, 4 hak Siswa DKV | 4 baris hasil (tanpa perubahan) |
| 2 | `crud/create.cypher` | 6 aplikasi, 4 hak | 7 aplikasi, 5 hak; Figma id 7 |
| 3 | `crud/update.cypher` | DKV-01 `online` | `offline` lalu dipulihkan `online` |
| 4 | `crud/delete.cypher` | 7 aplikasi, 5 hak | 6 aplikasi, 4 hak; Figma terhapus |

Hasil pengujian 16 Desember 2026 (via `cypher-shell`):

```text
create : 6 -> 7 aplikasi, 4 -> 5 hak
update : online -> offline -> online
delete : 7 -> 6 aplikasi, 4 hak, sisa_data_uji = 0
```

## Catatan

- `log_aktivitas` tidak dimigrasikan; tabel itu tetap berada di PostgreSQL.
- Password Neo4j **tidak** disimpan di repositori. Isi `.env` secara lokal.
- Jika container dijalankan ulang dengan volume `neo4j-data/` baru, jalankan
  ulang `01`–`03` untuk memuat data.
