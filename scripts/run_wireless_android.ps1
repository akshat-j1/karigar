param(
    [string]$PairingAddress = '',
    [string]$DeviceAddress = '',
    [switch]$NoRun
)

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $projectRoot

function Resolve-AdbPath {
    $fromPath = Get-Command adb -ErrorAction SilentlyContinue
    if ($fromPath) { return $fromPath.Source }

    $sdkRoots = @(
        $env:ANDROID_SDK_ROOT,
        $env:ANDROID_HOME,
        (Join-Path $env:LOCALAPPDATA 'Android\Sdk')
    ) | Where-Object { $_ -and $_.Trim() -ne '' } | Select-Object -Unique

    foreach ($root in $sdkRoots) {
        $candidate = Join-Path $root 'platform-tools\adb.exe'
        if (Test-Path $candidate) { return $candidate }
    }
    return $null
}

$adb = Resolve-AdbPath
if (-not $adb) {
    throw @'
ADB (Android Platform Tools) was not found.
Install Android SDK Platform-Tools from Android Studio > SDK Manager > SDK Tools,
then reopen PowerShell and run this script again.
'@
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter was not found on PATH. Open a new PowerShell after installing Flutter.'
}

Write-Host ''
Write-Host 'Bol Dukaan - Wireless Android Run' -ForegroundColor Cyan
Write-Host 'No USB cable is needed. This uses Android Wireless Debugging over Wi-Fi.' -ForegroundColor Green
Write-Host ''
Write-Host 'On your Vivo phone:' -ForegroundColor Yellow
Write-Host '  1. Connect the phone and laptop to the same Wi-Fi network (or phone hotspot).' 
Write-Host '  2. Settings > System management > Developer options > Wireless debugging.'
Write-Host '  3. Turn Wireless debugging ON.'
Write-Host '  4. Tap Pair device with pairing code.'
Write-Host ''

& $adb start-server | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Could not start the ADB server.' }

if (-not $PairingAddress) {
    $PairingAddress = Read-Host 'Enter the pairing IP:PORT shown on the phone'
}
if ($PairingAddress -notmatch '^\S+:\d+$') {
    throw "Pairing address '$PairingAddress' is not in IP:PORT format."
}

Write-Host ''
Write-Host 'Pairing... Enter the six-digit code if ADB prompts for it.' -ForegroundColor Cyan
& $adb pair $PairingAddress
if ($LASTEXITCODE -ne 0) {
    throw 'Wireless pairing failed. Reopen Pair device with pairing code on the phone and retry with its current IP:PORT.'
}

Write-Host ''
Write-Host 'Now return to the main Wireless debugging screen on your phone.' -ForegroundColor Yellow
Write-Host 'Use the IP address and PORT shown on that main screen; it is different from the pairing port.' -ForegroundColor Yellow
if (-not $DeviceAddress) {
    $DeviceAddress = Read-Host 'Enter the device IP:PORT shown on the main Wireless debugging screen'
}
if ($DeviceAddress -notmatch '^\S+:\d+$') {
    throw "Device address '$DeviceAddress' is not in IP:PORT format."
}

& $adb connect $DeviceAddress | Out-Host
if ($LASTEXITCODE -ne 0) {
    throw 'Could not connect to the phone. Check that both devices are on the same Wi-Fi and Wireless debugging is still enabled.'
}

Start-Sleep -Seconds 1
$deviceLines = @(& $adb devices -l)
$deviceLines | ForEach-Object { Write-Host $_ }
$connectedIds = @(
    $deviceLines |
        Where-Object { $_ -match '^\S+\s+device(?:\s|$)' } |
        ForEach-Object { ($_ -split '\s+')[0] }
)

if ($connectedIds.Count -eq 0) {
    throw 'ADB paired, but no authorized Android device is connected. Check Wireless debugging and run the script again.'
}

$deviceId = $null
if ($connectedIds.Count -eq 1) {
    $deviceId = $connectedIds[0]
} else {
    Write-Host ''
    Write-Host 'Multiple Android devices are connected:' -ForegroundColor Yellow
    for ($i = 0; $i -lt $connectedIds.Count; $i++) {
        Write-Host "  [$i] $($connectedIds[$i])"
    }
    $selection = Read-Host 'Enter the number of the Vivo phone'
    $index = -1
    if (-not [int]::TryParse($selection, [ref]$index) -or $index -lt 0 -or $index -ge $connectedIds.Count) {
        throw 'Invalid device selection.'
    }
    $deviceId = $connectedIds[$index]
}

Write-Host ''
Write-Host "Wireless device ready: $deviceId" -ForegroundColor Green
Write-Host 'Flutter devices:' -ForegroundColor Cyan
flutter devices

if ($NoRun) {
    Write-Host ''
    Write-Host 'Connection check complete. Run the command below when ready:' -ForegroundColor Green
    Write-Host "flutter run -d `"$deviceId`" --dart-define-from-file=.env.dev.json"
    exit 0
}

$dartDefine = @()
$envFile = Join-Path $projectRoot '.env.dev.json'
if (Test-Path $envFile) {
    $dartDefine = @('--dart-define-from-file=.env.dev.json')
}

Write-Host ''
Write-Host 'Launching Bol Dukaan on your phone. Flutter hot reload is available.' -ForegroundColor Cyan
$flutterArgs = @('run', '-d', $deviceId) + $dartDefine
flutter @flutterArgs
if ($LASTEXITCODE -ne 0) {
    throw 'Flutter run exited with an error. The wireless ADB pairing remains available; check the Flutter output above.'
}
