#!/bin/bash
# ============================================================
#  RPOW2 CLI Miner - Auto Setup Script (Linux/Ubuntu RDP)
#  Tested on Ubuntu 20.04 / 22.04 / 24.04
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()    { echo -e "${GREEN}[✔]${NC} $1"; }
warn()   { echo -e "${YELLOW}[!]${NC} $1"; }
info()   { echo -e "${CYAN}[i]${NC} $1"; }
error()  { echo -e "${RED}[✘]${NC} $1"; exit 1; }

echo -e "${CYAN}"
echo "=============================================="
echo "   RPOW2 CLI Miner - Setup Script (Linux)"
echo "=============================================="
echo -e "${NC}"

# ---------- 1. Install dependencies ----------
info "Menginstall dependencies (nodejs, gcc, git)..."
sudo apt-get update -qq
sudo apt-get install -y git build-essential nodejs npm curl > /dev/null 2>&1
log "Dependencies terinstall."

# Cek versi Node.js
NODE_VER=$(node -v 2>/dev/null || echo "none")
info "Node.js version: $NODE_VER"
if [[ "$NODE_VER" == "none" ]]; then
    warn "Node.js tidak ditemukan. Menginstall via NodeSource..."
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - > /dev/null 2>&1
    sudo apt-get install -y nodejs > /dev/null 2>&1
    log "Node.js $(node -v) terinstall."
fi

# ---------- 2. Clone repo ----------
INSTALL_DIR="$HOME/rpow_cli_miner"

if [ -d "$INSTALL_DIR" ]; then
    warn "Folder $INSTALL_DIR sudah ada. Melakukan git pull..."
    cd "$INSTALL_DIR"
    git pull -q
else
    info "Cloning repository..."
    git clone https://github.com/Costimz/rpow_cli_miner.git "$INSTALL_DIR" -q
    cd "$INSTALL_DIR"
fi
log "Repository siap di: $INSTALL_DIR"

# ---------- 3. Build native C miner ----------
info "Membangun native C miner..."
chmod +x build-native.sh
./build-native.sh

if [ -f "rpow-native-miner" ]; then
    log "Native C miner berhasil dibangun: rpow-native-miner"
else
    error "Build gagal! Pastikan gcc/build-essential terinstall."
fi

# ---------- 4. Buat helper scripts ----------
info "Membuat helper scripts..."

# Script: login
cat > "$INSTALL_DIR/login.sh" << 'EOF'
#!/bin/bash
read -p "Masukkan email RPOW2 kamu: " EMAIL
node rpow-cli.js login --email "$EMAIL"
echo ""
echo "Cek email kamu, lalu jalankan:"
echo "  ./complete-login.sh"
EOF
chmod +x "$INSTALL_DIR/login.sh"

# Script: complete-login
cat > "$INSTALL_DIR/complete-login.sh" << 'EOF'
#!/bin/bash
read -p "Paste magic link dari email: " LINK
node rpow-cli.js complete-login --link "$LINK"
EOF
chmod +x "$INSTALL_DIR/complete-login.sh"

# Script: mine
cat > "$INSTALL_DIR/mine.sh" << 'EOF'
#!/bin/bash
COUNT=${1:-10}
WORKERS=${2:-$(nproc)}
echo "Mining $COUNT token(s) dengan $WORKERS workers..."
node rpow-cli.js mine --count "$COUNT" --workers "$WORKERS" --engine native
EOF
chmod +x "$INSTALL_DIR/mine.sh"

# Script: status
cat > "$INSTALL_DIR/status.sh" << 'EOF'
#!/bin/bash
echo "=== Akun Saya ==="
node rpow-cli.js me
echo ""
echo "=== Aktivitas ==="
node rpow-cli.js activity
EOF
chmod +x "$INSTALL_DIR/status.sh"

log "Helper scripts dibuat."

# ---------- 5. Ringkasan ----------
echo ""
echo -e "${GREEN}=============================================="
echo "   Setup Selesai!"
echo -e "==============================================${NC}"
echo ""
echo -e "Direktori: ${CYAN}$INSTALL_DIR${NC}"
echo ""
echo "Langkah selanjutnya:"
echo ""
echo -e "  1. Masuk ke folder:  ${YELLOW}cd ~/rpow_cli_miner${NC}"
echo -e "  2. Login:            ${YELLOW}./login.sh${NC}"
echo -e "  3. Complete login:   ${YELLOW}./complete-login.sh${NC}"
echo -e "  4. Cek akun:         ${YELLOW}./status.sh${NC}"
echo -e "  5. Mulai mining:     ${YELLOW}./mine.sh 10 8${NC}"
echo "     (argumen: jumlah_token workers)"
echo ""
echo -e "Mining manual contoh:"
echo -e "  ${YELLOW}node rpow-cli.js mine --count 50 --workers 8 --engine native${NC}"
echo ""
