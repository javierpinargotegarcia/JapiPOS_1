<#
.SYNOPSIS
    Run-Migrations.ps1 — Aplica los scripts de seed_data/ pendientes en orden.

.DESCRIPTION
    Lee la tabla Sistema.SchemaVersion y ejecuta solo los scripts que aún
    no han sido aplicados, en orden numérico ascendente.
    Es IDEMPOTENTE: se puede correr muchas veces sin riesgo.

.PARAMETER ConnectionString
    Cadena de conexión SQL Server. Si se omite, la lee de appsettings.json.

.PARAMETER SeedFolder
    Ruta a la carpeta seed_data/. Por defecto: .\src\Pos.Database\seed_data

.PARAMETER DryRun
    Si se indica, muestra qué scripts se ejecutarían SIN ejecutarlos.

.EXAMPLE
    .\Run-Migrations.ps1
    .\Run-Migrations.ps1 -DryRun
    .\Run-Migrations.ps1 -ConnectionString "Server=.;Database=Ventas;Trusted_Connection=True;TrustServerCertificate=True;"
#>

param(
    [string] $ConnectionString = "",
    [string] $SeedFolder       = "",
    [switch] $DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── Rutas por defecto ────────────────────────────────────────────────────────
$ScriptDir  = $PSScriptRoot
$SeedFolder = if ($SeedFolder) { $SeedFolder }
              else { Join-Path $ScriptDir "src\Pos.Database\seed_data" }

# ── Leer connection string de appsettings.json si no fue pasada ──────────────
if (-not $ConnectionString) {
    $AppSettings = Join-Path $ScriptDir "src\Pos.Web\appsettings.json"
    if (Test-Path $AppSettings) {
        $json = Get-Content $AppSettings -Raw | ConvertFrom-Json
        $ConnectionString = $json.ConnectionStrings.PosDatabase
    }
}

if (-not $ConnectionString) {
    Write-Error "No se encontró ConnectionString. Pásela con -ConnectionString o revise appsettings.json."
    exit 1
}

Write-Host ""
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  JAPI POS ERP — Gestor de Migraciones SQL" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  Carpeta: $SeedFolder"
if ($DryRun) { Write-Host "  MODO DRY-RUN: no se ejecutará nada." -ForegroundColor Yellow }
Write-Host ""

# ── Verificar si el módulo SqlServer está disponible ────────────────────────
$hasSqlModule = Get-Module -ListAvailable -Name "SqlServer" -ErrorAction SilentlyContinue
if (-not $hasSqlModule) {
    Write-Host "  Instalando módulo SqlServer..." -ForegroundColor Yellow
    Install-Module SqlServer -Scope CurrentUser -Force -AllowClobber
}
Import-Module SqlServer -ErrorAction Stop

# ── Asegurar que la tabla SchemaVersion existe ───────────────────────────────
$initSql = @"
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Sistema')
    EXEC('CREATE SCHEMA Sistema');

IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES
               WHERE TABLE_SCHEMA = 'Sistema' AND TABLE_NAME = 'SchemaVersion')
BEGIN
    CREATE TABLE Sistema.SchemaVersion (
        Version       VARCHAR(20)    NOT NULL,
        Descripcion   NVARCHAR(500)  NOT NULL,
        FechaAplicado DATETIME       NOT NULL DEFAULT GETDATE(),
        AplicadoPor   VARCHAR(100)   NOT NULL DEFAULT SYSTEM_USER,
        CONSTRAINT PK_SchemaVersion PRIMARY KEY (Version)
    );
END
"@

Invoke-Sqlcmd -ConnectionString $ConnectionString -Query $initSql -ErrorAction Stop | Out-Null

# ── Obtener versiones ya aplicadas ───────────────────────────────────────────
$applied = @{}
$rows = Invoke-Sqlcmd -ConnectionString $ConnectionString `
            -Query "SELECT Version, Descripcion, FechaAplicado FROM Sistema.SchemaVersion" `
            -ErrorAction Stop
foreach ($row in $rows) { $applied[$row.Version] = $row.FechaAplicado }

Write-Host "  Versiones ya aplicadas en BD: $($applied.Count)" -ForegroundColor Gray

# ── Listar scripts ordenados numéricamente ───────────────────────────────────
$scripts = Get-ChildItem -Path $SeedFolder -Filter "*.sql" |
    Sort-Object { 
        # Extraer el número inicial del nombre (ej. "25a" → 25.1, "03" → 3)
        if ($_.BaseName -match '^(\d+)([a-z]?)') {
            [int]$Matches[1] + $(if ($Matches[2]) { [int][char]$Matches[2] / 1000.0 } else { 0 })
        } else { 9999 }
    }

# ── Determinar scripts pendientes ────────────────────────────────────────────
$pendientes = @()
foreach ($script in $scripts) {
    # Intentar extraer el número de versión del contenido del archivo
    $firstLines = Get-Content $script.FullName -TotalCount 5 | Out-String
    $version    = $null

    # Buscar: -- MIGRACIÓN XX o -- SEED XX o MIGRACIÓN 'XX'
    if ($firstLines -match "MIGRACI[OÓ]N\s+(\d+[a-z]?)" -or
        $firstLines -match "SEED\s+(\d+[a-z]?)" -or
        $script.BaseName -match "^(\d+[a-z]?)_") {
        $version = $Matches[1]
    }

    if ($version -and $applied.ContainsKey($version)) {
        Write-Host "  ✔ [$version] $($script.Name)" -ForegroundColor DarkGreen
    } else {
        $pendientes += [PSCustomObject]@{ File = $script; Version = $version }
    }
}

Write-Host ""
if ($pendientes.Count -eq 0) {
    Write-Host "  ✅ Base de datos al día. No hay migraciones pendientes." -ForegroundColor Green
    Write-Host ""
    exit 0
}

Write-Host "  Pendientes ($($pendientes.Count)):" -ForegroundColor Yellow
foreach ($p in $pendientes) {
    Write-Host "  → $($p.File.Name)" -ForegroundColor Yellow
}
Write-Host ""

if ($DryRun) {
    Write-Host "  [DRY-RUN] Fin. Nada fue ejecutado." -ForegroundColor Yellow
    exit 0
}

# ── Ejecutar scripts pendientes ──────────────────────────────────────────────
$ok = 0; $fail = 0

foreach ($p in $pendientes) {
    Write-Host "  Ejecutando: $($p.File.Name) ..." -NoNewline

    try {
        $sql = Get-Content $p.File.FullName -Raw -Encoding UTF8
        Invoke-Sqlcmd -ConnectionString $ConnectionString `
                      -Query $sql `
                      -QueryTimeout 120 `
                      -ErrorAction Stop | Out-Null

        # Registrar en SchemaVersion si tiene versión y aún no está
        if ($p.Version) {
            $desc = $p.File.BaseName -replace '^\d+[a-z]?_', '' -replace '_', ' '
            $ins  = @"
IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '$($p.Version)')
    INSERT INTO Sistema.SchemaVersion (Version, Descripcion)
    VALUES ('$($p.Version)', '$($desc.Replace("'","''"))');
"@
            Invoke-Sqlcmd -ConnectionString $ConnectionString -Query $ins | Out-Null
        }

        Write-Host " ✔" -ForegroundColor Green
        $ok++
    }
    catch {
        Write-Host " ✘ ERROR" -ForegroundColor Red
        Write-Host "    $($_.Exception.Message)" -ForegroundColor Red
        $fail++

        $resp = Read-Host "  ¿Continuar con el siguiente script? (s/n)"
        if ($resp -ne 's') { break }
    }
}

Write-Host ""
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "  Resultado: $ok ejecutados correctamente, $fail fallaron." `
    -ForegroundColor $(if ($fail -gt 0) { "Yellow" } else { "Green" })
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""
