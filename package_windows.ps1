# Automated Packaging Script for Ali POS Windows Desktop
# Bundles all required DLLs, Visual C++ runtimes, and creates a portable distribution package.

$ErrorActionPreference = "Stop"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host " Building Ali POS Windows Release...     " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# 1. Flutter build windows
flutter build windows --release

$releaseDir = "build\windows\x64\runner\Release"

if (!(Test-Path $releaseDir)) {
    Write-Error "Release directory '$releaseDir' not found! Build failed."
    exit 1
}

Write-Host "`n>> Copying Visual C++ Runtime DLLs..." -ForegroundColor Green
$sys32 = "C:\Windows\System32"
$vcDlls = @("msvcp140.dll", "msvcp140_1.dll", "msvcp140_2.dll", "vcruntime140.dll", "vcruntime140_1.dll")

foreach ($dll in $vcDlls) {
    $src = Join-Path $sys32 $dll
    if (Test-Path $src) {
        Copy-Item $src -Destination $releaseDir -Force
        Write-Host "   + Bundled $dll" -ForegroundColor Gray
    }
}

# 2. Download vc_redist.x64.exe if missing
$redistPath = Join-Path $releaseDir "vc_redist.x64.exe"
if (!(Test-Path $redistPath)) {
    Write-Host "`n>> Downloading Visual C++ 2015-2022 Redistributable offline installer..." -ForegroundColor Green
    curl.exe -L "https://aka.ms/vs/17/release/vc_redist.x64.exe" -o $redistPath
}

# 3. Copy helper launch scripts and instructions
$batSrc = "dist\Run_Ali_POS.bat"
if (Test-Path $batSrc) {
    Copy-Item $batSrc -Destination $releaseDir -Force
    Write-Host "   + Bundled Run_Ali_POS.bat" -ForegroundColor Gray
}

$readmeSrc = "dist\INSTRUCTIONS_LEAME.txt"
if (Test-Path $readmeSrc) {
    Copy-Item $readmeSrc -Destination $releaseDir -Force
    Write-Host "   + Bundled INSTRUCTIONS_LEAME.txt" -ForegroundColor Gray
}

# 4. Create dist directory and ZIP package
$distDir = "dist"
if (!(Test-Path $distDir)) {
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
}

$zipPath1 = Join-Path $distDir "AliPOS_Windows_Portable.zip"
$zipPath2 = Join-Path $distDir "Ali_MD_SL_POS_Client_Package.zip"

Write-Host "`n>> Creating distribution ZIP: $zipPath1..." -ForegroundColor Green
Compress-Archive -Path "$releaseDir\*" -DestinationPath $zipPath1 -Force

Write-Host ">> Creating client package ZIP: $zipPath2..." -ForegroundColor Green
Copy-Item $zipPath1 -Destination $zipPath2 -Force

Write-Host "`n============================================================" -ForegroundColor Cyan
Write-Host " SUCCESS: Package created successfully!" -ForegroundColor Cyan
Write-Host " Output file 1: $zipPath1" -ForegroundColor Yellow
Write-Host " Output file 2: $zipPath2" -ForegroundColor Yellow
Write-Host " You can send either ZIP to the client laptop, extract it, and" -ForegroundColor White
Write-Host " run 'ali_pos_app.exe' (or 'Run_Ali_POS.bat') directly!" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
