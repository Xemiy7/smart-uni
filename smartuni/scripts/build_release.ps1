# Builds installable SmartUni app packages (no flutter run needed).
# 1. Copy config\production.env.example -> config\production.env
# 2. Set API_BASE_URL to your public backend URL
# 3. Run: .\scripts\build_release.ps1

param(
    [ValidateSet('apk', 'appbundle', 'windows', 'all')]
    [string]$Target = 'apk'
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path $PSScriptRoot -Parent
$EnvFile = Join-Path $Root 'config\production.env'

if (-not (Test-Path $EnvFile)) {
    Write-Error @"
Missing config\production.env

Copy the example and set your public API URL:
  copy config\production.env.example config\production.env
  notepad config\production.env

Set API_BASE_URL=https://your-public-server.com
"@
}

$apiUrl = ''
Get-Content $EnvFile | ForEach-Object {
    if ($_ -match '^\s*API_BASE_URL\s*=\s*(.+)\s*$') {
        $apiUrl = $matches[1].Trim().Trim('"').Trim("'")
    }
}

if (-not $apiUrl -or $apiUrl -match 'YOUR-PUBLIC-API-URL') {
    Write-Error 'Set a real API_BASE_URL in config\production.env before building.'
}

Write-Host "Building with API_BASE_URL=$apiUrl"
Write-Host ''

$defines = @(
    "--dart-define=APP_ENV=production",
    "--dart-define=API_BASE_URL=$apiUrl"
)

Push-Location $Root
try {
    switch ($Target) {
        'apk' {
            flutter build apk --release @defines
            Write-Host ''
            Write-Host 'APK: build\app\outputs\flutter-apk\app-release.apk'
            Write-Host 'Install on phone: copy APK to device and open it, or adb install build\app\outputs\flutter-apk\app-release.apk'
        }
        'appbundle' {
            flutter build appbundle --release @defines
            Write-Host ''
            Write-Host 'AAB (Play Store): build\app\outputs\bundle\release\app-release.aab'
        }
        'windows' {
            flutter build windows --release @defines
            Write-Host ''
            Write-Host 'Windows app: build\windows\x64\runner\Release\smartuni.exe'
        }
        'all' {
            flutter build apk --release @defines
            flutter build appbundle --release @defines
            flutter build windows --release @defines
        }
    }
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'Done. Users install the APK/exe — no flutter run required.'
