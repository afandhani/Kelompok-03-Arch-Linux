# =====================================================================
# Pembungkus ekstraksi PostgreSQL -> CSV
# Menjalankan migration/extraction/extract.sql dari akar repositori
# agar path keluaran CSV selalu tepat.
#
# Contoh:
#   powershell -ExecutionPolicy Bypass -File migration/extraction/run_extract.ps1 `
#     -User nexora -Database nexora_modul11 -Port 5433
#
# Kata sandi akan diminta oleh psql. Skrip ini tidak menyimpan kata sandi.
# =====================================================================

[CmdletBinding()]
param(
    [string]$User = 'nexora',
    [string]$Database = 'nexora_modul11',
    [string]$HostName = 'localhost',
    [int]$Port = 5432,
    [string]$PsqlPath = 'C:\Program Files\PostgreSQL\18\bin\psql.exe'
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$rawDir   = Join-Path $repoRoot 'migration\extraction\raw'
$sqlFile  = Join-Path $repoRoot 'migration\extraction\extract.sql'

if (-not (Test-Path -LiteralPath $PsqlPath)) {
    throw "psql tidak ditemukan di '$PsqlPath'. Gunakan parameter -PsqlPath untuk menunjuk lokasi psql.exe."
}

if (-not (Test-Path -LiteralPath $sqlFile)) {
    throw "Berkas '$sqlFile' tidak ditemukan."
}

New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

Write-Host "Repositori : $repoRoot"
Write-Host "Sumber     : $Database pada $HostName`:$Port (pengguna $User)"
Write-Host "Keluaran   : $rawDir"
Write-Host ''

Push-Location $repoRoot
try {
    & $PsqlPath `
        --host=$HostName `
        --port=$Port `
        --username=$User `
        --dbname=$Database `
        --set=ON_ERROR_STOP=1 `
        --file='migration/extraction/extract.sql'

    if ($LASTEXITCODE -ne 0) {
        throw "Ekstraksi gagal dengan kode keluar $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}

$files = Get-ChildItem -LiteralPath $rawDir -Filter '*.csv' | Sort-Object Name
if ($files.Count -eq 0) {
    throw 'Tidak ada berkas CSV yang dihasilkan.'
}

Write-Host ''
Write-Host '=== Berkas hasil ekstraksi ==='
$files | Select-Object Name, Length | Format-Table -AutoSize

Write-Host "Selesai: $($files.Count) berkas CSV."
Write-Host 'Langkah berikutnya: python migration/transformation/transform.py'
