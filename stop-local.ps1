# Stops background local services (PostgREST, Auth Gateway, and PostgreSQL)
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$pgBin = Join-Path $Root ".local-supabase\pgsql\bin"
$pgData = Join-Path $Root ".local-supabase\pgdata"

foreach ($port in @(54321, 54320)) {
    $conns = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    foreach ($c in $conns) {
        Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue
        Write-Host "Stopped process on port $port (PID $($c.OwningProcess))"
    }
}

if (Test-Path "$pgData\postmaster.pid") {
    & "$pgBin\pg_ctl.exe" -D $pgData stop -m fast
}
