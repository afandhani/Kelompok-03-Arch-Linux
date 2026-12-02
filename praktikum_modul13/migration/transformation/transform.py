#!/usr/bin/env python3
# =====================================================================
# Modul 13 | Transformasi CSV mentah -> CSV siap muat Neo4j
# Proyek    : Nexora Education
#
# Masukan   : migration/extraction/raw/*.csv
# Keluaran  : migration/transformation/clean/*.csv
#             migration/transformation/clean/_manifest.json
#
# Pekerjaan:
#   1. Meratakan atribut JSONB perangkat dan aplikasi.
#   2. Menggabungkan atribut subtipe pengguna (sudah dilakukan di SQL).
#   3. Mengubah boolean, bilangan, daftar, dan waktu ke bentuk yang
#      dapat dibaca oleh LOAD CSV Neo4j.
#   4. Menghitung durasi_menit dari selisih waktu login dan logout.
#   5. Memeriksa jumlah baris, keunikan id, dan keutuhan titik akhir
#      hubungan sebelum data dimuat.
#
# Skrip ini hanya memakai pustaka standar Python 3.10+.
# =====================================================================

from __future__ import annotations

import csv
import json
import sys
from datetime import datetime
from hashlib import sha256
from pathlib import Path
from typing import Any

BASE_DIR = Path(__file__).resolve().parent
RAW_DIR = BASE_DIR.parent / "extraction" / "raw"
CLEAN_DIR = BASE_DIR / "clean"

# Jumlah baris mentah di PostgreSQL. Subtipe pengguna dihitung terpisah
# karena delapan barisnya digabung menjadi delapan simpul Pengguna.
EXPECTED_RAW = {
    "lab": 4,
    "perangkat": 10,
    "pengguna": 8,
    "kelompok_akses": 5,
    "aplikasi": 6,
    "sesi": 7,
    "berada_di": 10,
    "tergabung": 8,
    "boleh_mengakses": 19,
    "dilakukan_oleh": 7,
    "di_perangkat": 7,
    "membuka": 5,
}

EXPECTED_SUBTYPE_ROWS = {"admin_it": 1, "guru": 2, "siswa": 5}

# Baris proyeksi menghitung baris tabel sumber yang dipilih, bukan jumlah
# berkas keluaran. Empat berkas hubungan (berada_di, tergabung,
# dilakukan_oleh, di_perangkat) berasal dari kolom kunci asing yang sudah
# dihitung pada tabel perangkat, pengguna, dan sesi.
PROJECTED_SOURCE_ROWS = 64
RAW_SOURCE_ROWS = 72

NODE_FILES = ["lab", "perangkat", "pengguna", "kelompok_akses", "aplikasi", "sesi"]
RELATION_FILES = [
    "berada_di",
    "tergabung",
    "boleh_mengakses",
    "dilakukan_oleh",
    "di_perangkat",
    "membuka",
]


class TransformationError(Exception):
    """Kesalahan yang dapat ditampilkan kepada pengguna."""


# ---------------------------------------------------------------------
# Utilitas baca/tulis
# ---------------------------------------------------------------------

def read_raw(name: str, required: list[str]) -> list[dict[str, str]]:
    path = RAW_DIR / f"{name}.csv"
    if not path.exists():
        raise TransformationError(
            f"Berkas '{path}' tidak ditemukan. Jalankan ekstraksi lebih dahulu:\n"
            "  powershell -ExecutionPolicy Bypass -File migration/extraction/run_extract.ps1"
        )

    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if reader.fieldnames is None:
            raise TransformationError(f"Berkas '{path}' tidak memiliki baris judul kolom.")

        missing = [column for column in required if column not in reader.fieldnames]
        if missing:
            raise TransformationError(
                f"Berkas '{path}' tidak memiliki kolom: {', '.join(missing)}. "
                f"Kolom yang ada: {', '.join(reader.fieldnames)}"
            )

        rows = []
        for line_number, row in enumerate(reader, start=2):
            if None in row:
                raise TransformationError(
                    f"Berkas '{path}' baris {line_number} memiliki jumlah kolom yang tidak sesuai."
                )
            rows.append({key: (value or "").strip() for key, value in row.items()})
        return rows


def write_clean(name: str, fieldnames: list[str], rows: list[dict[str, Any]]) -> None:
    CLEAN_DIR.mkdir(parents=True, exist_ok=True)
    path = CLEAN_DIR / f"{name}.csv"
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, extrasaction="raise")
        writer.writeheader()
        for row in rows:
            writer.writerow({key: row.get(key, "") for key in fieldnames})


# ---------------------------------------------------------------------
# Konversi nilai
# ---------------------------------------------------------------------

def text(value: Any) -> str:
    if value is None:
        return ""
    if isinstance(value, bool):
        return "true" if value else "false"
    return str(value).strip()


def as_int(value: Any, context: str = "") -> str:
    raw = text(value)
    if raw == "":
        return ""
    try:
        return str(int(raw))
    except ValueError as error:
        raise TransformationError(f"Nilai '{raw}' pada {context} bukan bilangan bulat.") from error


def as_bool(value: Any, context: str = "") -> str:
    raw = text(value).lower()
    if raw == "":
        return ""
    if raw in {"t", "true", "1", "ya", "y"}:
        return "true"
    if raw in {"f", "false", "0", "tidak", "n"}:
        return "false"
    raise TransformationError(f"Nilai '{raw}' pada {context} bukan boolean yang dikenal.")


def as_json_object(value: Any, context: str) -> dict[str, Any]:
    raw = text(value)
    if raw == "":
        return {}
    try:
        parsed = json.loads(raw)
    except json.JSONDecodeError as error:
        raise TransformationError(f"JSON pada {context} tidak valid: {error}") from error
    if not isinstance(parsed, dict):
        raise TransformationError(f"JSON pada {context} harus berupa objek.")
    return parsed


def nested(obj: dict[str, Any], *keys: str) -> Any:
    current: Any = obj
    for key in keys:
        if not isinstance(current, dict):
            return None
        current = current.get(key)
    return current


def as_list(value: Any) -> str:
    if value is None:
        return ""
    if isinstance(value, list):
        return ";".join(text(item) for item in value if text(item) != "")
    return text(value)


def iso_datetime(value: Any, context: str) -> str:
    raw = text(value)
    if raw == "":
        return ""
    candidate = raw.replace(" ", "T")
    try:
        parsed = datetime.fromisoformat(candidate)
    except ValueError as error:
        raise TransformationError(f"Waktu '{raw}' pada {context} tidak dapat diubah ke ISO 8601.") from error

    if parsed.microsecond:
        return parsed.isoformat(timespec="microseconds")
    return parsed.isoformat(timespec="seconds")


def duration_minutes(start: str, end: str, context: str) -> str:
    if end == "":
        return ""
    start_dt = datetime.fromisoformat(start)
    end_dt = datetime.fromisoformat(end)
    seconds = (end_dt - start_dt).total_seconds()
    if seconds < 0:
        raise TransformationError(f"{context}: waktu selesai lebih awal daripada waktu mulai.")
    return str(int(seconds // 60))


# ---------------------------------------------------------------------
# Transformasi simpul
# ---------------------------------------------------------------------

def transform_lab(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    return [
        {
            "id": as_int(row["id"], "lab.id"),
            "nama": text(row["nama"]),
            "lokasi": text(row["lokasi"]),
        }
        for row in rows
    ]


def transform_perangkat(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    result = []
    for row in rows:
        context = f"perangkat id={row.get('id', '?')}"
        spec = as_json_object(row["spesifikasi"], f"{context}.spesifikasi")
        result.append(
            {
                "id": as_int(row["id"], f"{context}.id"),
                "nama": text(row["nama"]),
                "os": text(row["os"]),
                "status": text(row["status"]),
                "cpu": text(spec.get("cpu")),
                "ram_gb": as_int(spec.get("ram_gb"), f"{context}.spesifikasi.ram_gb"),
                "gpu": text(spec.get("gpu")),
                "storage_tipe": text(nested(spec, "storage", "tipe")),
                "storage_gb": as_int(
                    nested(spec, "storage", "kapasitas_gb"),
                    f"{context}.spesifikasi.storage.kapasitas_gb",
                ),
                "monitor_resolusi": text(nested(spec, "monitor", "resolusi")),
                "monitor_inch": as_int(
                    nested(spec, "monitor", "ukuran_inch"),
                    f"{context}.spesifikasi.monitor.ukuran_inch",
                ),
                "kalibrasi_warna": as_bool(
                    nested(spec, "monitor", "kalibrasi_warna"),
                    f"{context}.spesifikasi.monitor.kalibrasi_warna",
                ),
                "periferal": as_list(spec.get("periferal")),
                "virtualisasi": as_bool(spec.get("virtualisasi"), f"{context}.spesifikasi.virtualisasi"),
                "docker_terpasang": as_bool(
                    spec.get("docker_terpasang"), f"{context}.spesifikasi.docker_terpasang"
                ),
                "jaringan_kecepatan_mbps": as_int(
                    nested(spec, "jaringan", "kecepatan_mbps"),
                    f"{context}.spesifikasi.jaringan.kecepatan_mbps",
                ),
                "ip_statis": as_bool(nested(spec, "jaringan", "ip_statis"), f"{context}.spesifikasi.jaringan.ip_statis"),
                "mode_kiosk": as_bool(spec.get("mode_kiosk"), f"{context}.spesifikasi.mode_kiosk"),
                "terhubung_katalog": as_bool(
                    spec.get("terhubung_katalog_perpustakaan"),
                    f"{context}.spesifikasi.terhubung_katalog_perpustakaan",
                ),
            }
        )
    return result


def transform_pengguna(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    return [
        {
            "id": as_int(row["id"], "pengguna.id"),
            "nama": text(row["nama"]),
            "email": text(row["email"]),
            "tipe": text(row["tipe"]),
            "status_aktif": as_bool(row["status_aktif"], f"pengguna id={row.get('id')}.status_aktif"),
            "hak_akses_perangkat": text(row["hak_akses_perangkat"]),
            "nip": text(row["nip"]),
            "mata_pelajaran": text(row["mata_pelajaran"]),
            "nis": text(row["nis"]),
            "kelas": text(row["kelas"]),
        }
        for row in rows
    ]


def transform_kelompok(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    return [
        {
            "id": as_int(row["id"], "kelompok_akses.id"),
            "nama": text(row["nama"]),
            "deskripsi": text(row["deskripsi"]),
        }
        for row in rows
    ]


def transform_aplikasi(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    result = []
    for row in rows:
        context = f"aplikasi id={row.get('id', '?')}"
        meta = as_json_object(row["metadata"], f"{context}.metadata")
        result.append(
            {
                "id": as_int(row["id"], f"{context}.id"),
                "nama": text(row["nama"]),
                "kategori": text(row["kategori"]),
                "model_lisensi": text(meta.get("model_lisensi")),
                "butuh_gpu": as_bool(meta.get("butuh_gpu"), f"{context}.metadata.butuh_gpu"),
                "os_didukung": as_list(meta.get("os_didukung")),
                "min_ram_gb": as_int(meta.get("min_ram_gb"), f"{context}.metadata.min_ram_gb"),
                "ekstensi_rekomendasi": as_list(meta.get("ekstensi_rekomendasi")),
                "driver": as_list(meta.get("driver")),
            }
        )
    return result


def transform_sesi(rows: list[dict[str, str]]) -> list[dict[str, str]]:
    result = []
    for row in rows:
        context = f"sesi id={row.get('id', '?')}"
        start = iso_datetime(row["mulai"], f"{context}.mulai")
        end = iso_datetime(row["selesai"], f"{context}.selesai")
        result.append(
            {
                "id": as_int(row["id"], f"{context}.id"),
                "mulai": start,
                "selesai": end,
                "durasi_menit": duration_minutes(start, end, context),
            }
        )
    return result


# ---------------------------------------------------------------------
# Transformasi hubungan
# ---------------------------------------------------------------------

def transform_pair(
    rows: list[dict[str, str]],
    left: str,
    right: str,
    file_name: str,
) -> list[dict[str, str]]:
    return [
        {
            left: as_int(row[left], f"{file_name}.{left}"),
            right: as_int(row[right], f"{file_name}.{right}"),
        }
        for row in rows
    ]


def transform_membuka(rows: list[dict[str, str]]) -> tuple[list[dict[str, str]], list[dict[str, str]]]:
    result: list[dict[str, str]] = []
    quarantine: list[dict[str, str]] = []

    for row in rows:
        context = f"membuka id_sesi={row.get('id_sesi', '?')}"
        if text(row.get("id_aplikasi")) == "":
            quarantine.append(row)
            continue

        session_id = as_int(row["id_sesi"], f"{context}.id_sesi")
        application_id = as_int(row["id_aplikasi"], f"{context}.id_aplikasi")
        access_time = iso_datetime(row["waktu_akses"], f"{context}.waktu_akses")
        activity_id = text(row.get("id_aktivitas")) or f"{session_id}|{access_time}"

        result.append(
            {
                "id_sesi": session_id,
                "id_aplikasi": application_id,
                "waktu_akses": access_time,
                "aksi": text(row["aksi"]),
                "hasil": text(row["hasil"]),
                "id_aktivitas": activity_id,
            }
        )

    return result, quarantine


# ---------------------------------------------------------------------
# Pemeriksaan
# ---------------------------------------------------------------------

def check_count(name: str, actual: int, expected: int) -> None:
    if actual != expected:
        raise TransformationError(
            f"Jumlah baris {name} tidak sesuai: ditemukan {actual}, seharusnya {expected}. "
            "Periksa kembali hasil ekstraksi."
        )


def check_unique(name: str, rows: list[dict[str, str]], key: str = "id") -> None:
    seen: set[str] = set()
    duplicates: list[str] = []
    for row in rows:
        value = row[key]
        if value in seen:
            duplicates.append(value)
        seen.add(value)
    if duplicates:
        raise TransformationError(f"Ada {key} ganda pada {name}: {', '.join(sorted(set(duplicates)))}")


def check_endpoints(
    relation_name: str,
    rows: list[dict[str, str]],
    left_key: str,
    left_ids: set[str],
    right_key: str,
    right_ids: set[str],
) -> None:
    missing_left = sorted({row[left_key] for row in rows if row[left_key] not in left_ids})
    missing_right = sorted({row[right_key] for row in rows if row[right_key] not in right_ids})

    problems = []
    if missing_left:
        problems.append(f"{left_key} tidak ditemukan: {', '.join(missing_left)}")
    if missing_right:
        problems.append(f"{right_key} tidak ditemukan: {', '.join(missing_right)}")
    if problems:
        raise TransformationError(
            f"Hubungan {relation_name} memiliki titik akhir yatim -> " + "; ".join(problems)
        )


def check_required_relationships(
    nodes: dict[str, list[dict[str, str]]],
    relations: dict[str, list[dict[str, str]]],
) -> None:
    checks = [
        ("perangkat", "berada_di", "id_perangkat", "Perangkat tanpa hubungan BERADA_DI"),
        ("pengguna", "tergabung", "id_pengguna", "Pengguna tanpa hubungan TERGABUNG"),
        ("sesi", "dilakukan_oleh", "id_sesi", "Sesi tanpa hubungan DILAKUKAN_OLEH"),
        ("sesi", "di_perangkat", "id_sesi", "Sesi tanpa hubungan DI_PERANGKAT"),
    ]

    for node_name, relation_name, key, message in checks:
        connected = {row[key] for row in relations[relation_name]}
        orphans = [row["id"] for row in nodes[node_name] if row["id"] not in connected]
        if orphans:
            raise TransformationError(f"{message}: {', '.join(orphans)}")


# ---------------------------------------------------------------------
# Manifest
# ---------------------------------------------------------------------

def file_digest(path: Path) -> str:
    digest = sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def write_manifest(
    raw_counts: dict[str, int],
    clean_counts: dict[str, int],
    node_total: int,
    relationship_total: int,
) -> None:
    manifest = {
        "dibuat_pada": datetime.now().astimezone().isoformat(timespec="seconds"),
        "source": "PostgreSQL 18 / nexora_modul11 / skema nexora",
        "raw_rows": raw_counts,
        "clean_rows": clean_counts,
        "raw_total_rows": RAW_SOURCE_ROWS,
        "projected_rows": PROJECTED_SOURCE_ROWS,
        "nodes": node_total,
        "relationships": relationship_total,
        "checksums": {
            f"{path.name}": file_digest(path)
            for path in sorted(CLEAN_DIR.glob("*.csv"))
        },
    }
    path = CLEAN_DIR / "_manifest.json"
    path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


# ---------------------------------------------------------------------
# Program utama
# ---------------------------------------------------------------------

def main() -> int:
    print("Transformasi Modul 13 — PostgreSQL ke Neo4j")
    print(f"Masukan : {RAW_DIR}")
    print(f"Keluaran: {CLEAN_DIR}")
    print()

    try:
        raw_lab = read_raw("lab", ["id", "nama", "lokasi"])
        raw_perangkat = read_raw(
            "perangkat", ["id", "nama", "os", "status", "id_lab", "spesifikasi"]
        )
        raw_pengguna = read_raw(
            "pengguna",
            [
                "id",
                "nama",
                "email",
                "tipe",
                "status_aktif",
                "hak_akses_perangkat",
                "nip",
                "mata_pelajaran",
                "nis",
                "kelas",
                "id_kelompok_akses",
            ],
        )
        raw_kelompok = read_raw("kelompok_akses", ["id", "nama", "deskripsi"])
        raw_aplikasi = read_raw("aplikasi", ["id", "nama", "kategori", "metadata"])
        raw_sesi = read_raw(
            "sesi", ["id", "id_pengguna", "id_perangkat", "mulai", "selesai"]
        )

        raw_berada_di = read_raw("berada_di", ["id_perangkat", "id_lab"])
        raw_tergabung = read_raw("tergabung", ["id_pengguna", "id_kelompok_akses"])
        raw_boleh = read_raw("boleh_mengakses", ["id_kelompok", "id_aplikasi"])
        raw_dilakukan = read_raw("dilakukan_oleh", ["id_sesi", "id_pengguna"])
        raw_di_perangkat = read_raw("di_perangkat", ["id_sesi", "id_perangkat"])
        raw_membuka = read_raw(
            "membuka",
            ["id_sesi", "id_aplikasi", "waktu_akses", "aksi", "hasil", "id_aktivitas"],
        )

        raw_counts = {
            "lab": len(raw_lab),
            "perangkat": len(raw_perangkat),
            "pengguna": len(raw_pengguna),
            "kelompok_akses": len(raw_kelompok),
            "aplikasi": len(raw_aplikasi),
            "sesi": len(raw_sesi),
            "berada_di": len(raw_berada_di),
            "tergabung": len(raw_tergabung),
            "boleh_mengakses": len(raw_boleh),
            "dilakukan_oleh": len(raw_dilakukan),
            "di_perangkat": len(raw_di_perangkat),
            "membuka": len(raw_membuka),
        }

        for name, expected in EXPECTED_RAW.items():
            check_count(name, raw_counts[name], expected)

        # Simpul
        lab = transform_lab(raw_lab)
        perangkat = transform_perangkat(raw_perangkat)
        pengguna = transform_pengguna(raw_pengguna)
        kelompok = transform_kelompok(raw_kelompok)
        aplikasi = transform_aplikasi(raw_aplikasi)
        sesi = transform_sesi(raw_sesi)

        # Hubungan
        berada_di = transform_pair(raw_berada_di, "id_perangkat", "id_lab", "berada_di")
        tergabung = [
            {
                "id_pengguna": row["id_pengguna"],
                "id_kelompok": row["id_kelompok_akses"],
            }
            for row in transform_pair(
                raw_tergabung, "id_pengguna", "id_kelompok_akses", "tergabung"
            )
        ]
        boleh = transform_pair(raw_boleh, "id_kelompok", "id_aplikasi", "boleh_mengakses")
        dilakukan = transform_pair(raw_dilakukan, "id_sesi", "id_pengguna", "dilakukan_oleh")
        di_perangkat = transform_pair(
            raw_di_perangkat, "id_sesi", "id_perangkat", "di_perangkat"
        )
        membuka, quarantine = transform_membuka(raw_membuka)

        # Keunikan id simpul
        check_unique("Lab", lab)
        check_unique("Perangkat", perangkat)
        check_unique("Pengguna", pengguna)
        check_unique("KelompokAkses", kelompok)
        check_unique("Aplikasi", aplikasi)
        check_unique("Sesi", sesi)
        check_unique("Membuka", membuka, key="id_aktivitas")

        nodes = {
            "lab": lab,
            "perangkat": perangkat,
            "pengguna": pengguna,
            "kelompok_akses": kelompok,
            "aplikasi": aplikasi,
            "sesi": sesi,
        }
        relations = {
            "berada_di": berada_di,
            "tergabung": tergabung,
            "boleh_mengakses": boleh,
            "dilakukan_oleh": dilakukan,
            "di_perangkat": di_perangkat,
            "membuka": membuka,
        }

        lab_ids = {row["id"] for row in lab}
        perangkat_ids = {row["id"] for row in perangkat}
        pengguna_ids = {row["id"] for row in pengguna}
        kelompok_ids = {row["id"] for row in kelompok}
        aplikasi_ids = {row["id"] for row in aplikasi}
        sesi_ids = {row["id"] for row in sesi}

        check_endpoints("BERADA_DI", berada_di, "id_perangkat", perangkat_ids, "id_lab", lab_ids)
        check_endpoints(
            "TERGABUNG", tergabung, "id_pengguna", pengguna_ids, "id_kelompok", kelompok_ids
        )
        check_endpoints(
            "BOLEH_MENGAKSES", boleh, "id_kelompok", kelompok_ids, "id_aplikasi", aplikasi_ids
        )
        check_endpoints(
            "DILAKUKAN_OLEH", dilakukan, "id_sesi", sesi_ids, "id_pengguna", pengguna_ids
        )
        check_endpoints(
            "DI_PERANGKAT", di_perangkat, "id_sesi", sesi_ids, "id_perangkat", perangkat_ids
        )
        check_endpoints(
            "MEMBUKA", membuka, "id_sesi", sesi_ids, "id_aplikasi", aplikasi_ids
        )
        check_required_relationships(nodes, relations)

        # Tulis berkas bersih
        write_clean("lab", ["id", "nama", "lokasi"], lab)
        write_clean(
            "perangkat",
            [
                "id",
                "nama",
                "os",
                "status",
                "cpu",
                "ram_gb",
                "gpu",
                "storage_tipe",
                "storage_gb",
                "monitor_resolusi",
                "monitor_inch",
                "kalibrasi_warna",
                "periferal",
                "virtualisasi",
                "docker_terpasang",
                "jaringan_kecepatan_mbps",
                "ip_statis",
                "mode_kiosk",
                "terhubung_katalog",
            ],
            perangkat,
        )
        write_clean(
            "pengguna",
            [
                "id",
                "nama",
                "email",
                "tipe",
                "status_aktif",
                "hak_akses_perangkat",
                "nip",
                "mata_pelajaran",
                "nis",
                "kelas",
            ],
            pengguna,
        )
        write_clean("kelompok_akses", ["id", "nama", "deskripsi"], kelompok)
        write_clean(
            "aplikasi",
            [
                "id",
                "nama",
                "kategori",
                "model_lisensi",
                "butuh_gpu",
                "os_didukung",
                "min_ram_gb",
                "ekstensi_rekomendasi",
                "driver",
            ],
            aplikasi,
        )
        write_clean("sesi", ["id", "mulai", "selesai", "durasi_menit"], sesi)
        write_clean("berada_di", ["id_perangkat", "id_lab"], berada_di)
        write_clean("tergabung", ["id_pengguna", "id_kelompok"], tergabung)
        write_clean("boleh_mengakses", ["id_kelompok", "id_aplikasi"], boleh)
        write_clean("dilakukan_oleh", ["id_sesi", "id_pengguna"], dilakukan)
        write_clean("di_perangkat", ["id_sesi", "id_perangkat"], di_perangkat)
        write_clean(
            "membuka",
            ["id_sesi", "id_aplikasi", "waktu_akses", "aksi", "hasil", "id_aktivitas"],
            membuka,
        )

        quarantine_path = CLEAN_DIR / "_quarantine_membuka.csv"
        if quarantine:
            with quarantine_path.open("w", encoding="utf-8", newline="") as handle:
                writer = csv.DictWriter(handle, fieldnames=list(quarantine[0].keys()))
                writer.writeheader()
                writer.writerows(quarantine)
        elif quarantine_path.exists():
            quarantine_path.unlink()

        clean_counts = {**{name: len(rows) for name, rows in nodes.items()}, **{name: len(rows) for name, rows in relations.items()}}
        node_total = sum(len(rows) for rows in nodes.values())
        relationship_total = sum(len(rows) for rows in relations.values())

        if node_total != 40 or relationship_total != 56:
            raise TransformationError(
                f"Total graf tidak sesuai acuan: {node_total} simpul dan "
                f"{relationship_total} hubungan (seharusnya 40 dan 56)."
            )

        write_manifest(raw_counts, clean_counts, node_total, relationship_total)

        print("Berkas bersih:")
        for name in NODE_FILES + RELATION_FILES:
            kind = "simpul" if name in NODE_FILES else "hubungan"
            print(f"  [OK] {name + '.csv':<24} {clean_counts[name]:>3} baris ({kind})")

        print()
        print(f"Total simpul     : {node_total}")
        print(f"Total hubungan   : {relationship_total}")
        print(f"Baris proyeksi   : {PROJECTED_SOURCE_ROWS}")
        print(f"Baris mentah     : {RAW_SOURCE_ROWS} (termasuk 8 baris subtipe pengguna)")
        if quarantine:
            print(f"Karantina        : {len(quarantine)} baris -> {quarantine_path.name}")
        else:
            print("Karantina        : 0 baris")
        print()
        print("Transformasi selesai. Lanjutkan dengan pemuatan Neo4j:")
        print("  docker compose up -d")
        print("  docker exec -i neo4j-modul13 cypher-shell -u neo4j -p <sandi> \\")
        print("    -f /scripts/loading/01_constraints.cypher")
        return 0

    except TransformationError as error:
        print(f"\n[GAGAL] {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
