# First-time bootstrap for Atrium — Hostel Management on Windows.
# Downloads portable PostgreSQL 17 + PostgREST 16.7 into .local-supabase/,
# initializes the database, runs all SQL migrations, generates a unique local
# JWT secret + .env file, creates the Python .venv, and installs npm packages.
#
# Usage:
#   .\setup-local.ps1
#   .\start-local.ps1

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

$LocalDir      = Join-Path $Root ".local-supabase"
$PgDir         = Join-Path $LocalDir "pgsql"
$PgBin         = Join-Path $PgDir "bin"
$PgData        = Join-Path $LocalDir "pgdata"
$PgLog         = Join-Path $LocalDir "postgres.log"
$PostgrestDir  = Join-Path $LocalDir "postgrest"
$PostgrestExe  = Join-Path $PostgrestDir "postgrest.exe"
$PostgrestConf = Join-Path $LocalDir "postgrest.conf"
$VenvDir       = Join-Path $Root ".venv"
$PythonExe     = Join-Path $VenvDir "Scripts\python.exe"
$EnvFile       = Join-Path $Root ".env"
$DbName        = "atrium"

$PgZipUrl        = "https://get.enterprisedb.com/postgresql/postgresql-17.4-1-windows-x64-binaries.zip"
$PostgrestZipUrl = "https://github.com/PostgREST/postgrest/releases/download/v16.8/postgrest-v16.8-windows-x86-64.zip"

New-Item -ItemType Directory -Force -Path $LocalDir | Out-Null

Write-Host "`n=== Atrium — Local Environment Setup ===" -ForegroundColor Cyan

# 1. Python virtual environment + backend dependencies
Write-Host "`n[1/6] Setting up Python virtual environment (.venv)..." -ForegroundColor Cyan
if (-not (Test-Path $PythonExe)) {
    $sysPython = Get-Command python -ErrorAction SilentlyContinue
    if (-not $sysPython) {
        Write-Host "ERROR: Python 3.11+ is required and must be on PATH." -ForegroundColor Red
        exit 1
    }
    & python -m venv $VenvDir
}
& $PythonExe -m pip install --upgrade pip --quiet
& $PythonExe -m pip install -r (Join-Path $Root "backend\requirements.txt") --quiet
Write-Host "    Backend Python dependencies installed." -ForegroundColor Green

# 2. Portable PostgreSQL 17
Write-Host "`n[2/6] Checking portable PostgreSQL 17..." -ForegroundColor Cyan
if (-not (Test-Path (Join-Path $PgBin "pg_ctl.exe"))) {
    $pgZip = Join-Path $LocalDir "postgresql.zip"
    Write-Host "    Downloading PostgreSQL 17 binaries (this may take a minute)..." -ForegroundColor DarkGray
    Invoke-WebRequest -Uri $PgZipUrl -OutFile $pgZip
    Expand-Archive -Path $pgZip -DestinationPath $LocalDir -Force
    Remove-Item $pgZip -Force -ErrorAction SilentlyContinue
    Write-Host "    PostgreSQL 17 extracted to .local-supabase\pgsql." -ForegroundColor Green
} else {
    Write-Host "    PostgreSQL binaries already present." -ForegroundColor DarkGray
}

# 3. Portable PostgREST
Write-Host "`n[3/6] Checking PostgREST..." -ForegroundColor Cyan
if (-not (Test-Path $PostgrestExe)) {
    New-Item -ItemType Directory -Force -Path $PostgrestDir | Out-Null
    $pgrstZip = Join-Path $LocalDir "postgrest.zip"
    Write-Host "    Downloading PostgREST binary..." -ForegroundColor DarkGray
    Invoke-WebRequest -Uri $PostgrestZipUrl -OutFile $pgrstZip
    Expand-Archive -Path $pgrstZip -DestinationPath $PostgrestDir -Force
    Remove-Item $pgrstZip -Force -ErrorAction SilentlyContinue
    Write-Host "    PostgREST installed to .local-supabase\postgrest." -ForegroundColor Green
} else {
    Write-Host "    PostgREST already present." -ForegroundColor DarkGray
}

# 4. Initialize PostgreSQL data directory & apply migrations
Write-Host "`n[4/6] Initializing database and applying migrations..." -ForegroundColor Cyan
$env:PATH = "$PgBin;$env:PATH"

if (-not (Test-Path (Join-Path $PgData "PG_VERSION"))) {
    $ErrorActionPreference = "Continue"
    & "$PgBin\initdb.exe" -D $PgData -U postgres --auth=trust --encoding=UTF8 --no-locale
    $ErrorActionPreference = "Stop"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: initdb failed." -ForegroundColor Red
        exit 1
    }
}

$startedHere = $false
$pgListening = Get-NetTCPConnection -LocalPort 54322 -State Listen -ErrorAction SilentlyContinue
if (-not $pgListening) {
    $ErrorActionPreference = "Continue"
    & "$PgBin\pg_ctl.exe" -D $PgData -l $PgLog -o "-p 54322 -h 127.0.0.1" start
    $ErrorActionPreference = "Stop"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: PostgreSQL failed to start. Check $PgLog" -ForegroundColor Red
        exit 1
    }
    $startedHere = $true
}

$ErrorActionPreference = "Continue"
$dbExists = & "$PgBin\psql.exe" -h 127.0.0.1 -p 54322 -U postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$DbName'"
if ($dbExists.Trim() -ne "1") {
    & "$PgBin\createdb.exe" -h 127.0.0.1 -p 54322 -U postgres $DbName
    Write-Host "    Created database '$DbName'." -ForegroundColor Green
}

$migrations = Get-ChildItem -Path (Join-Path $Root "supabase\migrations") -Filter "*.sql" | Sort-Object Name
foreach ($migration in $migrations) {
    Write-Host "    Applying $($migration.Name)..." -ForegroundColor DarkGray
    & "$PgBin\psql.exe" -h 127.0.0.1 -p 54322 -U postgres -d $DbName -v ON_ERROR_STOP=1 -f $migration.FullName | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed applying $($migration.Name)." -ForegroundColor Red
        exit 1
    }
}
$ErrorActionPreference = "Stop"

if ($startedHere) {
    & "$PgBin\pg_ctl.exe" -D $PgData stop -m fast | Out-Null
}
Write-Host "    All migrations applied cleanly." -ForegroundColor Green

# 5. Generate unique local JWT secret, postgrest.conf, and .env
Write-Host "`n[5/6] Configuring local PostgREST and .env..." -ForegroundColor Cyan
if (-not (Test-Path $PostgrestConf)) {
    $jwtSecret = & $PythonExe -c "import secrets; print(secrets.token_hex(32))"
    $confContent = @"
db-uri = "postgres://postgres@127.0.0.1:54322/$DbName"
db-schemas = "public"
db-anon-role = "anon"
jwt-secret = "$jwtSecret"
server-host = "127.0.0.1"
server-port = 54320
"@
    Set-Content -Path $PostgrestConf -Value $confContent -Encoding UTF8
    Write-Host "    Created .local-supabase\postgrest.conf with a fresh random JWT secret." -ForegroundColor Green
} else {
    Write-Host "    .local-supabase\postgrest.conf already exists (kept)." -ForegroundColor DarkGray
}

if (-not (Test-Path $EnvFile)) {
    $pySignAnon = @'
import re, sys, time, jwt
from pathlib import Path
text = Path(sys.argv[1]).read_text(encoding="utf-8")
secret = re.search(r'^\s*jwt-secret\s*=\s*"([^"]+)"', text, re.M).group(1)
now = int(time.time())
print(jwt.encode({"role": "anon", "iss": "atrium-local", "iat": now, "exp": now + 10*365*24*3600}, secret, algorithm="HS256"))
'@
    $anonJwt = & $PythonExe -c $pySignAnon $PostgrestConf
    $envContent = @"
VITE_GATEWAY_URL=http://localhost:54321
VITE_SUPABASE_ANON_KEY=$anonJwt
"@
    Set-Content -Path $EnvFile -Value $envContent -Encoding UTF8
    Write-Host "    Generated local .env file." -ForegroundColor Green
} else {
    Write-Host "    .env already exists (kept)." -ForegroundColor DarkGray
}

# 6. Frontend npm dependencies
Write-Host "`n[6/6] Installing Node.js dependencies..." -ForegroundColor Cyan
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: Node.js 18+ and npm are required and must be on PATH." -ForegroundColor Red
    exit 1
}
npm install

Write-Host "`nSetup complete!" -ForegroundColor Green
Write-Host "Start Atrium anytime with: .\start-local.ps1" -ForegroundColor Cyan
Write-Host "Default local login:       admin / admin123" -ForegroundColor Yellow
