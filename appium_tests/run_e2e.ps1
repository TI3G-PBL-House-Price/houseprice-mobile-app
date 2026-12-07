param(
    [string]$Email = $env:HP_TEST_EMAIL,
    [string]$Password = $env:HP_TEST_PASSWORD
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($Email)) {
    $Email = "qa.demo@houseprice.me"
}
if ([string]::IsNullOrWhiteSpace($Password)) {
    $Password = "DemoSqa123!"
}

function Test-AppiumPort {
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $iar = $client.BeginConnect("127.0.0.1", 4723, $null, $null)
        $connected = $iar.AsyncWaitHandle.WaitOne(400, $false)
        if ($connected) {
            $client.EndConnect($iar)
            return $true
        }
        return $false
    } catch {
        return $false
    } finally {
        if ($client) { $client.Dispose() }
    }
}

Write-Host "=== HousePrice Appium E2E Runner ===" -ForegroundColor Cyan

$adbOutput = (adb devices) | Out-String
if ($adbOutput -notmatch "(?m)\s+device\r?$") {
    Write-Host "ERROR: Tidak ada perangkat Android yang terhubung di 'adb devices'." -ForegroundColor Red
    Write-Host "Sambungkan HP via USB Debugging (atau adb connect) lalu coba lagi."
    exit 1
}

$startedAppium = $null
if (-not (Test-AppiumPort)) {
    if ([string]::IsNullOrWhiteSpace($env:ANDROID_HOME)) {
        $userSdk = [Environment]::GetEnvironmentVariable("ANDROID_HOME", "User")
        if ([string]::IsNullOrWhiteSpace($userSdk)) {
            $userSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
        }
        $env:ANDROID_HOME = $userSdk
        $env:ANDROID_SDK_ROOT = $userSdk
    }
    Write-Host "Appium Server belum berjalan di port 4723. Menyalakan Appium otomatis..." -ForegroundColor Yellow
    $cmdLine = "/c `"set ANDROID_HOME=$($env:ANDROID_HOME)&& set ANDROID_SDK_ROOT=$($env:ANDROID_SDK_ROOT)&& appium`""
    $startedAppium = Start-Process -FilePath "cmd.exe" -ArgumentList $cmdLine -PassThru -WindowStyle Minimized
    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 500
        if (Test-AppiumPort) {
            $ready = $true
            break
        }
    }
    if (-not $ready) {
        if ($startedAppium -and -not $startedAppium.HasExited) {
            taskkill /PID $startedAppium.Id /T /F 2>$null | Out-Null
        }
        Write-Host "ERROR: Appium Server gagal menyala di port 4723." -ForegroundColor Red
        exit 1
    }
    Write-Host "Appium Server siap di http://127.0.0.1:4723" -ForegroundColor Green
}

$env:HP_TEST_EMAIL = $Email
$env:HP_TEST_PASSWORD = $Password

Write-Host "Akun uji : $Email" -ForegroundColor Yellow
Write-Host "Menjalankan pytest Appium E2E..." -ForegroundColor Cyan

try {
    pytest appium_tests\test_houseprice_e2e.py -v
    $pytestExit = $LASTEXITCODE

    if (Test-Path "appium_tests\qa_results.json") {
        Write-Host "Membuat Laporan SQA Excel..." -ForegroundColor Cyan
        python appium_tests\export_qa_report.py
    }
} finally {
    if ($startedAppium -and -not $startedAppium.HasExited) {
        Write-Host "Menghentikan Appium Server otomatis..." -ForegroundColor Yellow
        taskkill /PID $startedAppium.Id /T /F 2>$null | Out-Null
    }
}

exit $pytestExit
