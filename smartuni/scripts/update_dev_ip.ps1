# Updates SmartUni devMachineLanHost from the active Wi-Fi IPv4 address.
# Run from project root: .\scripts\update_dev_ip.ps1

$ErrorActionPreference = 'Stop'

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object {
        $_.InterfaceAlias -match 'Wi-?Fi' -and
        $_.IPAddress -notmatch '^169\.254\.' -and
        $_.IPAddress -ne '127.0.0.1'
    } |
    Select-Object -First 1 -ExpandProperty IPAddress)

if (-not $ip) {
    Write-Error 'No active Wi-Fi IPv4 address found. Connect to Wi-Fi and run ipconfig.'
}

$configPath = Join-Path $PSScriptRoot '..\lib\config\api_config.dart'
$content = Get-Content $configPath -Raw
$updated = $content -replace "static const String devMachineLanHost = '[^']*';", "static const String devMachineLanHost = '$ip';"

if ($updated -eq $content) {
    Write-Host "devMachineLanHost already set to $ip"
} else {
    Set-Content -Path $configPath -Value $updated -NoNewline
    Write-Host "Updated devMachineLanHost -> $ip"
}

Write-Host ""
Write-Host "Backend URL for physical device: http://${ip}:3000"
Write-Host "Android emulator: flutter run --dart-define=API_HOST=10.0.2.2"
Write-Host "iOS physical device: flutter run --dart-define=USE_LAN_HOST=true"
