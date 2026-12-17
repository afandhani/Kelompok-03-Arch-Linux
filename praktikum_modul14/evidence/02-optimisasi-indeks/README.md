# Bukti 02 - Optimisasi indeks

Jalankan `postgresql/04_index_optimization.sql`.

Simpan screenshot di folder ini dengan nama:

| Nama file | Isi yang harus terlihat |
|---|---|
| `02-optimisasi-indeks.png` | Pesan `CREATE INDEX` tanpa error untuk kelima indeks dan/atau hasil `pg_indexes` skema `modul14` |

Indeks yang dibuat:

| Indeks | Kolom | Kegunaan |
|---|---|---|
| `idx_aktivitas_aplikasi_waktu` | `aktivitas_sesi (id_aplikasi, waktu_akses)` | Filter aplikasi + rentang waktu |
| `idx_aktivitas_sesi` | `aktivitas_sesi (id_sesi)` | JOIN ke `sesi_login` |
| `idx_sesi_pengguna` | `sesi_login (id_pengguna)` | JOIN ke `pengguna` |
| `idx_pengguna_kelompok` | `pengguna (id_kelompok_akses)` | JOIN ke `kelompok_akses` |
| `idx_sesi_waktu_login` | `sesi_login (waktu_login)` | Filter/urut waktu sesi |
