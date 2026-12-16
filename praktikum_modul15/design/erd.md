# ERD Basis Data Nexora (PostgreSQL)

Rancangan final proyek Nexora Education. Sumber: `postgresql/01_database.sql`
(12 tabel, skema `nexora`). Gambar siap pakai: [`erd.png`](erd.png). Diagram di
bawah memakai Mermaid sehingga langsung tampil di GitHub; untuk laporan PDF,
screenshot hasil render-nya.

```mermaid
erDiagram
    KELOMPOK_AKSES ||--o{ PENGGUNA : "mengelompokkan"
    PENGGUNA ||--o| ADMIN_IT : "subtipe admin"
    PENGGUNA ||--o| GURU : "subtipe guru"
    PENGGUNA ||--o| SISWA : "subtipe siswa"

    KELOMPOK_AKSES ||--o{ HAK_AKSES_APLIKASI : "memiliki hak"
    APLIKASI ||--o{ HAK_AKSES_APLIKASI : "diberikan kepada"

    LAB_KOMPUTER ||--o{ PERANGKAT : "menampung"

    PENGGUNA ||--o{ SESI_LOGIN : "membuka"
    PERANGKAT ||--o{ SESI_LOGIN : "dipakai pada"

    SESI_LOGIN ||--o{ AKTIVITAS_SESI : "mencatat"
    APLIKASI ||--o{ AKTIVITAS_SESI : "diakses dalam"

    PENGGUNA ||--o{ LOG_AKTIVITAS : "menghasilkan"

    PENGGUNA {
        int id_pengguna PK
        varchar nama
        varchar email UK
        varchar password_hash
        boolean status_aktif
        enum tipe
        int id_kelompok_akses FK
    }

    ADMIN_IT {
        int id_pengguna PK
        enum tipe
        varchar hak_akses_perangkat
    }

    GURU {
        int id_pengguna PK
        enum tipe
        varchar nip UK
        varchar mata_pelajaran
    }

    SISWA {
        int id_pengguna PK
        enum tipe
        varchar nis UK
        varchar kelas
    }

    KELOMPOK_AKSES {
        int id_kelompok_akses PK
        varchar nama_kelompok_akses UK
        varchar deskripsi
    }

    APLIKASI {
        int id_aplikasi PK
        varchar nama_aplikasi UK
        varchar kategori
        jsonb metadata
    }

    HAK_AKSES_APLIKASI {
        int id_kelompok_akses PK
        int id_aplikasi PK
    }

    LAB_KOMPUTER {
        int id_lab PK
        varchar nama_lab UK
        varchar lokasi
    }

    PERANGKAT {
        int id_perangkat PK
        varchar nama_perangkat
        enum sistem_operasi
        enum status
        int id_lab FK
        jsonb spesifikasi
    }

    SESI_LOGIN {
        bigint id_sesi PK
        int id_pengguna FK
        int id_perangkat FK
        timestamp waktu_login
        timestamp waktu_logout
    }

    AKTIVITAS_SESI {
        bigint id_sesi PK
        timestamp waktu_akses PK
        varchar aksi
        enum hasil
        int id_aplikasi FK
    }

    LOG_AKTIVITAS {
        bigint id_log PK
        timestamp waktu
        varchar aksi
        enum hasil
        int id_pengguna FK
    }
```

## Catatan rancangan

- **Subtipe pengguna** memakai tabel terpisah (`admin_it`, `guru`, `siswa`) yang
  berbagi primary key dengan `pengguna`, dijaga foreign key komposit
  `(id_pengguna, tipe)`.
- **Hak akses aplikasi** adalah relasi many-to-many antara `kelompok_akses` dan
  `aplikasi`, dengan primary key gabungan.
- **JSONB** dipakai pada `perangkat.spesifikasi` dan `aplikasi.metadata` untuk
  atribut yang bervariasi; kedua kolom memiliki index GIN.
- **`log_aktivitas` tidak dimigrasikan** ke Neo4j. Tabel ini bersifat
  append-only dan dipakai untuk audit, bukan penelusuran hubungan.
- **Perbedaan dengan Neo4j.** Tabel penghubung `hak_akses_aplikasi` menjadi
  hubungan `BOLEH_MENGAKSES`; subtipe pengguna menjadi properti `tipe` pada
  simpul `Pengguna`; `spesifikasi`/`metadata` JSONB diratakan menjadi properti
  simpul.
