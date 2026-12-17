# Analisis Performa dan Trade-off DBMS

Proyek: **Nexora Education** (pengelolaan komputer laboratorium sekolah)
DBMS utama: **PostgreSQL 18** - DBMS tambahan: **Neo4j 5.26** (Graph Database)

Dokumen ini menjawab Aktivitas 4 dan Aktivitas 5 Modul 14: perbandingan
eksekusi query sebelum/sesudah optimisasi, pengujian transaksi, serta analisis
trade-off penggunaan DBMS tambahan. Bagian evaluasi DBMS tambahan merujuk pada
keputusan migrasi selektif Modul 13 kelompok Nexora.

---

## 1. Optimisasi query

### 1.1 Query yang diuji

Rekap aktivitas aplikasi **Web Browser** per kelompok akses pada Oktober 2026:

```sql
SELECT k.nama_kelompok_akses,
       COUNT(*) AS jumlah_aktivitas,
       COUNT(DISTINCT p.id_pengguna) AS pengguna_unik
FROM aktivitas_sesi a
JOIN aplikasi      ap ON ap.id_aplikasi = a.id_aplikasi
JOIN sesi_login    s  ON s.id_sesi      = a.id_sesi
JOIN pengguna      p  ON p.id_pengguna  = s.id_pengguna
JOIN kelompok_akses k ON k.id_kelompok_akses = p.id_kelompok_akses
WHERE ap.nama_aplikasi = 'Web Browser'
  AND a.waktu_akses >= TIMESTAMP '2026-10-01'
  AND a.waktu_akses <  TIMESTAMP '2026-11-01'
GROUP BY k.nama_kelompok_akses
ORDER BY jumlah_aktivitas DESC;
```

Data uji: 500 pengguna, 50.000 sesi, 150.000 aktivitas.

### 1.2 Hasil sebelum dan sesudah indeks

| Aspek | Sebelum indeks | Sesudah indeks |
|---|---|---|
| Rencana akses utama | `Seq Scan` pada `aktivitas_sesi` | `Bitmap Index Scan` pada `idx_aktivitas_aplikasi_waktu` |
| Indeks dipakai | tidak ada | `idx_aktivitas_aplikasi_waktu (id_aplikasi, waktu_akses)` |
| Execution time (DBeaver) | **164,498 ms** | **16,348 ms** |
| Execution time (psql) | ±48 ms | ±5,6 ms |
| Hasil query | DKV 859, RPL 649, Multimedia 643, Guru 278, Admin IT 56 | identik |

Angka absolut berbeda antara DBeaver dan psql karena pengaruh cache, jumlah
parallel worker, dan beban mesin. Yang dibandingkan adalah **cara ukur yang
sama**: sebelum vs sesudah di DBeaver. Penurunan waktu sekitar 14x, sementara
hasil query tidak berubah - ini bukti bahwa indeks hanya mengubah cara akses,
bukan hasil.

### 1.3 Indeks yang dibuat

| Indeks | Kolom | Alasan |
|---|---|---|
| `idx_aktivitas_aplikasi_waktu` | `aktivitas_sesi (id_aplikasi, waktu_akses)` | Seleksi aplikasi + rentang waktu sekaligus; kolom komposit mengikuti urutan filter |
| `idx_aktivitas_sesi` | `aktivitas_sesi (id_sesi)` | Mempercepat JOIN ke `sesi_login` |
| `idx_sesi_pengguna` | `sesi_login (id_pengguna)` | Mempercepat JOIN ke `pengguna` |
| `idx_pengguna_kelompok` | `pengguna (id_kelompok_akses)` | Mempercepat JOIN ke `kelompok_akses` |
| `idx_sesi_waktu_login` | `sesi_login (waktu_login)` | Filter/urut berdasarkan waktu sesi |

### 1.4 Trade-off indeks

Indeks mempercepat **baca**, tetapi bukan tanpa biaya:

- **Biaya tulis** - setiap `INSERT`/`UPDATE`/`DELETE` harus memperbarui indeks.
- **Ruang penyimpanan** - lima indeks menambah ukuran basis data.
- **Biaya pemeliharaan** - `VACUUM`/`ANALYZE` dan pembangunan indeks butuh waktu.
- **Risiko salah pilih** - indeks yang tidak cocok dengan pola query justru
  menambah overhead tanpa manfaat.

Karena itu indeks dibuat **berdasarkan pola query nyata** (filter aplikasi +
rentang waktu dan jalur JOIN), bukan pada semua kolom.

---

## 2. Pengujian transaksi

Tabel uji `modul14.uji_transaksi` memiliki `CHECK (nilai >= 0)`.

| Skenario | Perlakuan | Hasil | Sifat yang dibuktikan |
|---|---|---|---|
| 1 | `UPDATE -30` (id 1), `UPDATE +30` (id 2), `COMMIT` | 70 / 80 / 0 tersimpan | Atomicity + durability |
| 2 | `UPDATE -20` (id 1) lalu `ROLLBACK` | sementara 50/80/0, kembali 70/80/0 | Atomicity |
| 3 | `UPDATE ... nilai = -1` lalu `ROLLBACK` | ditolak `uji_transaksi_nilai_check`, data tetap 70/80/0 | Consistency |

Verifikasi akhir: `total_saldo = 150`, `nilai_negatif = 0`.

Perbedaan penting: `COMMIT` menyimpan seluruh perubahan secara permanen,
sedangkan `ROLLBACK` membatalkan semua perubahan sejak transaksi dimulai.
Jika satu statement gagal, transaksi menjadi *aborted* dan wajib di-`ROLLBACK`
sebelum query berikutnya.

---

## 3. Evaluasi DBMS tambahan (Neo4j)

Bagian ini merujuk keputusan migrasi selektif Modul 13 kelompok Nexora:
PostgreSQL 18 sebagai sumber resmi, Neo4j 5.26 sebagai DBMS tambahan untuk
analisis hubungan. Delapan tabel (64 baris) disalin menjadi **40 simpul dan
56 hubungan**.

### 3.1 Data yang dimigrasikan

| Data di PostgreSQL | Struktur di Neo4j | Aturan transformasi |
|---|---|---|
| `lab_komputer` | Simpul Lab | 1 baris menjadi 1 simpul |
| `perangkat` | Simpul Perangkat, terhubung ke Lab | Kunci asing menjadi hubungan; atribut bertingkat diratakan |
| `pengguna` + data khusus | Simpul Pengguna, terhubung ke Kelompok Akses | Data khusus digabung sebagai properti |
| `kelompok_akses` | Simpul Kelompok Akses | 1 baris menjadi 1 simpul |
| `aplikasi` | Simpul Aplikasi | 1 baris menjadi 1 simpul |
| `sesi_login` | Simpul Sesi, terhubung ke Pengguna dan Perangkat | Dua kunci asing menjadi dua hubungan |
| `hak_akses_aplikasi` | Hubungan Kelompok Akses ke Aplikasi | Setiap baris menjadi satu hubungan langsung |
| `aktivitas_sesi` | Hubungan Sesi ke Aplikasi | Membawa waktu, tindakan, dan hasil |

`log_aktivitas` **tidak dimigrasikan** dan tetap di PostgreSQL.

### 3.2 Workload yang cocok untuk Neo4j

- Aplikasi apa yang boleh dibuka oleh seorang pengguna (Pengguna -> Kelompok
  Akses -> Aplikasi).
- Utilisasi lab: Lab -> Perangkat -> Sesi -> Aplikasi.
- Penelusuran hubungan berlapis yang di PostgreSQL menuntut tiga sampai empat
  JOIN berantai.

### 3.3 Tabel trade-off (lembar E)

| Aspek | Isi |
|---|---|
| Workload yang ditangani | Penelusuran hubungan: hak akses aplikasi per pengguna dan utilisasi lab |
| Keunggulan DBMS | Hubungan tersimpan langsung, penelusuran tanpa banyak JOIN, bentuk data fleksibel |
| Keterbatasan DBMS | Konsistensi eventual, data ganda, perubahan tidak serentak, belum ada pembatasan akses per baris |
| Data yang tetap di PostgreSQL | `log_aktivitas`, seluruh data utama sebagai sumber resmi, dan transaksi harian |
| Alasan pembagian data | PostgreSQL unggul untuk transaksi/ACID dan integritas relasional; Neo4j unggul untuk traversal hubungan |

### 3.4 Konsekuensi memakai dua DBMS

| Konsekuensi | Penjelasan | Cara menangani |
|---|---|---|
| Dua basis data | Keduanya harus dijalankan dan dipantau | Rencanakan pemantauan dan biaya operasional |
| Konsistensi eventual | Neo4j bisa tertinggal sesaat dari PostgreSQL | Sinkronisasi terjadwal |
| Duplikasi data | Data hubungan tersimpan di dua tempat | Pemeriksaan kesesuaian berkala |
| Perubahan tidak serentak | Perubahan tidak berlaku sekaligus di kedua DBMS | PostgreSQL menjadi sumber, lalu disalin ke Neo4j |
| Akses per baris | Neo4j belum membatasi akses per baris | Diatur di lapisan aplikasi |

---

## 4. Kesimpulan

1. **Optimisasi query** - indeks komposit `(id_aplikasi, waktu_akses)` beserta
   indeks pendukung JOIN menurunkan waktu eksekusi dari 164,498 ms menjadi
   16,348 ms (DBeaver) tanpa mengubah hasil query.
2. **Transaksi** - `COMMIT` menyimpan perubahan secara permanen, `ROLLBACK`
   membatalkannya, dan `CHECK` menjaga konsistensi nilai.
3. **DBMS tambahan** - Neo4j lebih sederhana untuk penelusuran hubungan,
   sedangkan PostgreSQL tetap menjadi sumber resmi untuk transaksi, audit, dan
   integritas data. Pembagian ini adalah inti *polyglot persistence*: setiap
   DBMS menangani workload yang paling sesuai, dengan konsekuensi konsistensi
   dan duplikasi yang harus dikelola.
