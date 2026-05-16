# rpow2-setup
Auto setup script for RPOW2 CLI Miner

# RPOW2 CLI Miner - Auto Setup

Auto setup script untuk [rpow_cli_miner](https://github.com/rpow_cli_miner).

## Windows 
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\setup-rpow-windows.ps1
```

## Linux 
```bash
chmod +x setup-rpow-linux.sh
./setup-rpow-linux.sh
```

## Alur Penggunaan
1. Jalankan setup script
2. `login.bat` / `./login.sh`
3. `complete-login.bat` / `./complete-login.sh`
4. `mine.bat 10 8` / `./mine.sh 10 8`
