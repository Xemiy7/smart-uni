# Installs PM2 and starts SmartUni backend as a persistent background service.
# The API keeps running after you close the terminal and restarts if it crashes.
#
# Run once (PowerShell as Administrator recommended for pm2 startup):
#   .\scripts\install_backend_service.ps1

$ErrorActionPreference = 'Stop'
$BackendRoot = Join-Path (Split-Path $PSScriptRoot -Parent) '..\smartuni-backend' | Resolve-Path

Write-Host "Backend folder: $BackendRoot"

if (-not (Test-Path (Join-Path $BackendRoot '.env'))) {
    Write-Error "Create smartuni-backend\.env first (copy from .env.example)."
}

# PM2 global install
$pm2 = Get-Command pm2 -ErrorAction SilentlyContinue
if (-not $pm2) {
    Write-Host 'Installing PM2 globally...'
    npm install -g pm2
}

Push-Location $BackendRoot
try {
    if (-not (Test-Path 'logs')) {
        New-Item -ItemType Directory -Path 'logs' | Out-Null
    }

    npm install --omit=dev

    pm2 describe smartuni-api 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host 'Restarting existing smartuni-api process...'
        pm2 restart ecosystem.config.js
    } else {
        Write-Host 'Starting smartuni-api with PM2...'
        pm2 start ecosystem.config.js
    }

    pm2 save
    Write-Host ''
    Write-Host 'Backend is running in the background.'
    Write-Host '  pm2 status          — check status'
    Write-Host '  pm2 logs smartuni-api — view logs'
    Write-Host '  npm run stop:pm2    — stop'
    Write-Host '  npm run restart:pm2 — restart after code changes'
    Write-Host ''
    Write-Host 'Optional: run "pm2 startup" then the command it prints, then "pm2 save"'
    Write-Host '          so the API starts automatically when Windows boots.'
} finally {
    Pop-Location
}
