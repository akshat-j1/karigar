param(
    [int]$WebPort = 8080,
    [int]$QrPort = 4040,
    [switch]$SkipApkBuild
)

$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $projectRoot

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter was not found on PATH. Open a new PowerShell after installing Flutter.'
}
$pythonCommand = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCommand) {
    throw 'Python was not found on PATH. Install Python 3 and retry.'
}

# Pick the active adapter with a default gateway, so the phone can reach this PC.
$lanIp = $null
try {
    $adapter = Get-NetIPConfiguration |
        Where-Object { $_.NetAdapter.Status -eq 'Up' -and $_.IPv4DefaultGateway } |
        Select-Object -First 1
    if ($adapter -and $adapter.IPv4Address) {
        $lanIp = $adapter.IPv4Address.IPAddress
    }
} catch {
    # The Python helper can still run, but an explicit LAN address is required here.
}
if (-not $lanIp) {
    throw 'Could not detect your LAN IPv4 address. Connect to Wi-Fi and retry.'
}

$envFile = Join-Path $projectRoot '.env.dev.json'
$dartDefine = @()
if (Test-Path $envFile) {
    $dartDefine = @('--dart-define-from-file=.env.dev.json')
    Write-Host 'Using the included local development configuration.' -ForegroundColor Green
} else {
    Write-Host 'No .env.dev.json found; the app will use local demo mode.' -ForegroundColor Yellow
}

Write-Host 'Resolving Flutter packages...' -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }

if (-not $SkipApkBuild) {
    Write-Host 'Building Android debug APK for native phone and microphone testing...' -ForegroundColor Cyan
    $apkArgs = @('build', 'apk', '--debug') + $dartDefine
    flutter @apkArgs
    if ($LASTEXITCODE -ne 0) {
        throw 'Android APK build failed. Check flutter doctor -v and Android SDK licenses.'
    }
}

Write-Host 'Checking QR generator dependency...' -ForegroundColor Cyan
& $pythonCommand.Source -c 'import qrcode' 2>$null
if ($LASTEXITCODE -ne 0) {
    & $pythonCommand.Source -m pip install qrcode
    if ($LASTEXITCODE -ne 0) { throw 'Could not install the qrcode Python package.' }
}

$appUrl = "http://${lanIp}:$WebPort"
$qrBaseUrl = "http://${lanIp}:$QrPort"
$qrScript = Join-Path $PSScriptRoot 'mobile_preview_server.py'
$apkPath = Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-debug.apk'
$qrArgs = @('"' + $qrScript + '"', '--app-url', $appUrl, '--public-base-url', $qrBaseUrl, '--host', '0.0.0.0', '--port', "$QrPort")
if (Test-Path $apkPath) {
    $qrArgs += @('--apk', ('"' + $apkPath + '"'))
}

$qrProcess = Start-Process -FilePath $pythonCommand.Source -ArgumentList $qrArgs -PassThru -WindowStyle Hidden
try {
    Start-Sleep -Seconds 2
    Write-Host ''
    Write-Host '===============================================' -ForegroundColor DarkYellow
    Write-Host " QR endpoint : $qrBaseUrl/qr" -ForegroundColor Green
    Write-Host " Web preview : $appUrl" -ForegroundColor Green
    if (Test-Path $apkPath) {
        Write-Host " Android APK : $qrBaseUrl/app-debug.apk" -ForegroundColor Green
    }
    Write-Host ' Scan the QR page from your phone on the same Wi-Fi.' -ForegroundColor Yellow
    Write-Host '===============================================' -ForegroundColor DarkYellow
    Write-Host ''
    Start-Process "$qrBaseUrl/qr"

    Write-Host 'Starting Flutter web preview. Press q to stop Flutter; the QR endpoint will also stop.' -ForegroundColor Cyan
    $webArgs = @('run', '-d', 'web-server', '--web-hostname', '0.0.0.0', '--web-port', "$WebPort") + $dartDefine
    flutter @webArgs
    if ($LASTEXITCODE -ne 0) {
        throw 'Flutter web preview exited with an error.'
    }
}
finally {
    if ($qrProcess -and -not $qrProcess.HasExited) {
        Stop-Process -Id $qrProcess.Id -Force -ErrorAction SilentlyContinue
    }
}
