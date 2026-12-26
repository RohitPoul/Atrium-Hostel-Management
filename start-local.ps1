# Starts the self-hosted Atrium local stack on Windows:
# 1. PostgreSQL 17 (port 54322)
# 2. PostgREST v16.7 (port 54320)
# 3. Local Auth + REST + Storage Gateway (port 54321)
# 4. Vite React Frontend (port 3000)

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

$pgBin = Join-Path $Root ".local-supabase\pgsql\bin"
$pgData = Join-Path $Root ".local-supabase\pgdata"
$pgLog = Join-Path $Root ".local-supabase\postgres.log"
$pgPidFile = Join-Path $pgData "postmaster.pid"
$postgrestExe = Join-Path $Root ".local-supabase\postgrest\postgrest.exe"
$postgrestConf = Join-Path $Root ".local-supabase\postgrest.conf"
$pythonExe = Join-Path $Root ".venv\Scripts\python.exe"

# Pre-flight check so fresh clones get a clear setup instruction
$missing = @()
if (-not (Test-Path (Join-Path $pgBin "pg_ctl.exe"))) { $missing += "PostgreSQL (.local-supabase\pgsql)" }
if (-not (Test-Path $postgrestExe))                  { $missing += "PostgREST (.local-supabase\postgrest)" }
if (-not (Test-Path $postgrestConf))                 { $missing += "PostgREST config (.local-supabase\postgrest.conf)" }
if (-not (Test-Path $pythonExe))                     { $missing += "Python venv (.venv)" }
if (-not (Test-Path (Join-Path $Root "node_modules"))) { $missing += "Node dependencies (node_modules)" }

if ($missing.Count -gt 0) {
    Write-Host "Local environment is not initialized yet. Missing:" -ForegroundColor Yellow
    $missing | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    Write-Host "`nRun .\setup-local.ps1 once to set up everything automatically." -ForegroundColor Cyan
    exit 1
}

$env:PATH = "$pgBin;$env:PATH"

Write-Host "1/4 Starting PostgreSQL 17 on 127.0.0.1:54322..." -ForegroundColor Cyan
$pgListening = Get-NetTCPConnection -LocalPort 54322 -State Listen -ErrorAction SilentlyContinue
if (-not $pgListening) {
    # Clean up stale postmaster.pid if the previous postgres process is no longer alive
    if (Test-Path $pgPidFile) {
        $oldPid = (Get-Content $pgPidFile -First 1 -ErrorAction SilentlyContinue)
        $alive = if ($oldPid -match '^\d+$') { Get-Process -Id ([int]$oldPid) -ErrorAction SilentlyContinue } else { $null }
        if (-not $alive) {
            Remove-Item $pgPidFile -Force -ErrorAction SilentlyContinue
            Write-Host "    Cleared stale postmaster.pid." -ForegroundColor DarkGray
        }
    }

    & "$pgBin\pg_ctl.exe" -D $pgData -l $pgLog -o "-p 54322 -h 127.0.0.1" start
    if ($LASTEXITCODE -ne 0) {
        Write-Host "    ERROR: PostgreSQL failed to start. Check $pgLog" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "    PostgreSQL is already running." -ForegroundColor DarkGray
}

Write-Host "2/4 Starting PostgREST on 127.0.0.1:54320..." -ForegroundColor Cyan
if (-not (Get-NetTCPConnection -LocalPort 54320 -State Listen -ErrorAction SilentlyContinue)) {
    Start-Process -FilePath $postgrestExe -ArgumentList "`"$postgrestConf`"" -WorkingDirectory $Root -WindowStyle Minimized
} else {
    Write-Host "    PostgREST is already listening on 54320." -ForegroundColor DarkGray
}

Write-Host "3/4 Starting Local Auth & REST Gateway on http://localhost:54321..." -ForegroundColor Cyan
if (-not (Get-NetTCPConnection -LocalPort 54321 -State Listen -ErrorAction SilentlyContinue)) {
    Start-Process -FilePath $pythonExe -ArgumentList "-u `"$Root\backend\local_supabase_gateway.py`"" -WorkingDirectory $Root -WindowStyle Minimized
} else {
    Write-Host "    Local Gateway is already listening on 54321." -ForegroundColor DarkGray
}

Write-Host "4/4 Starting Vite Frontend on http://localhost:3000..." -ForegroundColor Cyan
npm run dev
