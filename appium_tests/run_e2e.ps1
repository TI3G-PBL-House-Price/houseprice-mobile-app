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

Write-Host "=== HousePrice Appium E2E Runner ===" -ForegroundColor Cyan

$adbOutput = adb devices
if ($adbOutput -notmatch "\tdevice") {
    Write-Host "ERROR: Tidak ada perangkat Android yang terhubung di 'adb devices'." -ForegroundColor Red
    Write-Host "Sambungkan HP via USB Debugging (atau adb connect) lalu coba lagi."
    exit 1
}

$env:HP_TEST_EMAIL = $Email
$env:HP_TEST_PASSWORD = $Password

Write-Host "Akun uji : $Email" -ForegroundColor Yellow
Write-Host "Menjalankan pytest Appium E2E..." -ForegroundColor Cyan

pytest appium_tests\test_houseprice_e2e.py -v
$pytestExit = $LASTEXITCODE

if (Test-Path "appium_tests\qa_results.json") {
    Write-Host "Membuat Laporan SQA Excel..." -ForegroundColor Cyan
    python appium_tests\export_qa_report.py
}

exit $pytestExit
