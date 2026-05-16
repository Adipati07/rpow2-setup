# ============================================================
#  RPOW2 CLI Miner - Auto Setup Script (Windows RDP)
#  Jalankan di PowerShell sebagai Administrator
# ============================================================

param(
    [string]$InstallDir = "$env:USERPROFILE\rpow_cli_miner"
)

function Log   { Write-Host "[OK] $args" -ForegroundColor Green }
function Info  { Write-Host "[..] $args" -ForegroundColor Cyan }
function Warn  { Write-Host "[!]  $args" -ForegroundColor Yellow }
function Error { Write-Host "[ERR] $args" -ForegroundColor Red; exit 1 }

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "   RPOW2 CLI Miner - Setup Script (Windows)" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# ---------- 1. Cek & Install Node.js ----------
Info "Mengecek Node.js..."
$nodeVer = node -v 2>$null
if (-not $nodeVer) {
    Warn "Node.js tidak ditemukan. Mendownload installer..."
    $nodeMsi = "$env:TEMP\nodejs-installer.msi"
    Invoke-WebRequest "https://nodejs.org/dist/v20.18.0/node-v20.18.0-x64.msi" -OutFile $nodeMsi
    Start-Process msiexec.exe -ArgumentList "/i `"$nodeMsi`" /quiet /norestart" -Wait
    $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH","User")
    Log "Node.js terinstall."
} else {
    Log "Node.js sudah ada: $nodeVer"
}

# ---------- 2. Cek & Install Git ----------
Info "Mengecek Git..."
$gitVer = git --version 2>$null
if (-not $gitVer) {
    Warn "Git tidak ditemukan. Mendownload installer..."
    $gitExe = "$env:TEMP\git-installer.exe"
    Invoke-WebRequest "https://github.com/git-for-windows/git/releases/download/v2.47.1.windows.1/Git-2.47.1-64-bit.exe" -OutFile $gitExe
    Start-Process $gitExe -ArgumentList "/VERYSILENT /NORESTART" -Wait
    $env:PATH += ";C:\Program Files\Git\bin"
    Log "Git terinstall."
} else {
    Log "Git sudah ada: $gitVer"
}

# ---------- 3. Cek GCC (MSYS2) ----------
Info "Mengecek GCC..."
$gccVer = gcc --version 2>$null
if (-not $gccVer) {
    Warn "GCC tidak ditemukan. Coba cari di MSYS2 MinGW path..."
    $msys2Gcc = "C:\msys64\mingw64\bin\gcc.exe"
    if (Test-Path $msys2Gcc) {
        $env:PATH += ";C:\msys64\mingw64\bin"
        Log "GCC ditemukan di MSYS2: $msys2Gcc"
    } else {
        Warn "GCC tidak ditemukan. Menginstall MSYS2..."
        $msys2Installer = "$env:TEMP\msys2-installer.exe"
        Invoke-WebRequest "https://github.com/msys2/msys2-installer/releases/download/2024-01-13/msys2-x86_64-20240113.exe" -OutFile $msys2Installer
        Start-Process $msys2Installer -ArgumentList "install --root C:\msys64 --confirm-command" -Wait
        & "C:\msys64\usr\bin\bash.exe" -lc "pacman -S --needed --noconfirm mingw-w64-x86_64-gcc" 2>$null
        $env:PATH += ";C:\msys64\mingw64\bin"
        Log "GCC terinstall via MSYS2."
    }
}

# ---------- 4. Clone repo ----------
Info "Menyiapkan repository..."
if (Test-Path $InstallDir) {
    Warn "Folder sudah ada. Melakukan git pull..."
    Set-Location $InstallDir
    git pull -q
} else {
    git clone https://github.com/Costimz/rpow_cli_miner.git $InstallDir -q
    Set-Location $InstallDir
}
Log "Repository siap di: $InstallDir"

# ---------- 5. Build native C miner ----------
Info "Membangun native C miner..."
if (Get-Command gcc -ErrorAction SilentlyContinue) {
    try {
        & .\build-native.ps1
        if (Test-Path "rpow-native-miner.exe") {
            Log "Native C miner berhasil dibangun: rpow-native-miner.exe"
        } else {
            Warn "Build mungkin gagal, coba build manual via MSYS2."
        }
    } catch {
        Warn "Error saat build: $_"
    }
} else {
    Warn "GCC tidak tersedia di PATH. Build native miner secara manual:"
    Warn "  Buka MSYS2 MinGW x64, lalu:"
    Warn "  cd /c/Users/$env:USERNAME/rpow_cli_miner"
    Warn "  gcc -O3 -march=native -pthread rpow-native-miner.c -o rpow-native-miner.exe"
}

# ---------- 6. Buat helper bat scripts ----------
Info "Membuat helper scripts..."

@"
@echo off
set /p EMAIL=Masukkan email RPOW2 kamu: 
node rpow-cli.js login --email %EMAIL%
echo.
echo Cek email kamu, lalu jalankan complete-login.bat
pause
"@ | Set-Content "$InstallDir\login.bat" -Encoding UTF8

@"
@echo off
set /p LINK=Paste magic link dari email: 
node rpow-cli.js complete-login --link "%LINK%"
pause
"@ | Set-Content "$InstallDir\complete-login.bat" -Encoding UTF8

@"
@echo off
set COUNT=%1
set WORKERS=%2
if "%COUNT%"=="" set COUNT=10
if "%WORKERS%"=="" set WORKERS=8
echo Mining %COUNT% token(s) dengan %WORKERS% workers...
node rpow-cli.js mine --count %COUNT% --workers %WORKERS% --engine native
pause
"@ | Set-Content "$InstallDir\mine.bat" -Encoding UTF8

@"
@echo off
echo === Akun Saya ===
node rpow-cli.js me
echo.
echo === Aktivitas ===
node rpow-cli.js activity
pause
"@ | Set-Content "$InstallDir\status.bat" -Encoding UTF8

Log "Helper scripts dibuat (.bat files)"

# ---------- 7. Ringkasan ----------
Write-Host ""
Write-Host "===============================================" -ForegroundColor Green
Write-Host "   Setup Selesai!" -ForegroundColor Green
Write-Host "===============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Direktori: $InstallDir" -ForegroundColor Cyan
Write-Host ""
Write-Host "Langkah selanjutnya:"
Write-Host ""
Write-Host "  1. Buka folder:"      -ForegroundColor White
Write-Host "     cd $InstallDir"    -ForegroundColor Yellow
Write-Host ""
Write-Host "  2. Login:"            -ForegroundColor White
Write-Host "     login.bat"         -ForegroundColor Yellow
Write-Host ""
Write-Host "  3. Complete login:"   -ForegroundColor White
Write-Host "     complete-login.bat" -ForegroundColor Yellow
Write-Host ""
Write-Host "  4. Cek status akun:"  -ForegroundColor White
Write-Host "     status.bat"        -ForegroundColor Yellow
Write-Host ""
Write-Host "  5. Mulai mining:"     -ForegroundColor White
Write-Host "     mine.bat 10 8      (10 token, 8 workers)" -ForegroundColor Yellow
Write-Host ""
Write-Host "Mining manual:"         -ForegroundColor White
Write-Host "  node rpow-cli.js mine --count 50 --workers 8 --engine native" -ForegroundColor Yellow
Write-Host ""
