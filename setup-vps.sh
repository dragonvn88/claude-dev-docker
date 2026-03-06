#!/bin/bash
# ================================================
# Script cài đặt Docker trên VPS
# Hỗ trợ: CentOS 7/8/9, Ubuntu 20.04/22.04/24.04
#         AlmaLinux, Rocky Linux, Debian 10/11/12
# Chạy: sudo bash setup-vps.sh
# ================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()   { echo -e "${GREEN}[✓]${NC} $1"; }
warn()  { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; exit 1; }
info()  { echo -e "${BLUE}[→]${NC} $1"; }

echo "================================"
echo "   Docker Setup — VPS"
echo "================================"
echo ""

# Kiểm tra quyền root
[ "$EUID" -ne 0 ] && error "Vui lòng chạy với sudo: sudo bash setup-vps.sh"

# --- Phát hiện OS ---
[ ! -f /etc/os-release ] && error "Không xác định được hệ điều hành"
. /etc/os-release
info "Hệ điều hành: ${PRETTY_NAME}"

# --- Kiểm tra Docker đã cài chưa ---
if command -v docker &>/dev/null; then
    warn "Docker đã được cài: $(docker --version)"
    read -p "Bỏ qua và tiếp tục cấu hình firewall? (y/N): " SKIP
    [[ ! "$SKIP" =~ ^[Yy]$ ]] && exit 0
else
    # --- Cài Docker theo OS ---
    case "$ID" in
        ubuntu|debian)
            info "Cài Docker trên ${ID}..."
            apt-get update -y
            apt-get install -y ca-certificates curl gnupg lsb-release
            install -m 0755 -d /etc/apt/keyrings
            curl -fsSL https://download.docker.com/linux/${ID}/gpg \
                | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
            chmod a+r /etc/apt/keyrings/docker.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
                https://download.docker.com/linux/${ID} \
                $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
                | tee /etc/apt/sources.list.d/docker.list > /dev/null
            apt-get update -y
            apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        centos)
            info "Cài Docker trên CentOS ${VERSION_ID}..."
            if [[ "$VERSION_ID" == "7" ]]; then
                yum install -y yum-utils
            else
                dnf install -y yum-utils
            fi
            yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
            if [[ "$VERSION_ID" == "7" ]]; then
                yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            else
                dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            fi
            ;;
        rhel|almalinux|rocky)
            info "Cài Docker trên ${PRETTY_NAME}..."
            dnf install -y yum-utils
            yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
            dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        *)
            error "Hệ điều hành không được hỗ trợ: ${PRETTY_NAME}"
            ;;
    esac
    log "Đã cài Docker"
fi

# --- Khởi động Docker ---
systemctl enable docker --now
log "Docker service đã khởi động"

# --- Thêm user vào group docker ---
CURRENT_USER="${SUDO_USER:-$USER}"
if [ "$CURRENT_USER" != "root" ]; then
    usermod -aG docker "$CURRENT_USER"
    log "Đã thêm '$CURRENT_USER' vào group docker"
    warn "Logout và login lại để áp dụng thay đổi"
fi

# --- Cấu hình Firewall ---
SSH_PORT=2222
[ -f ".env" ] && _P=$(grep '^SSH_PORT=' .env | cut -d'=' -f2) && [ -n "$_P" ] && SSH_PORT=$_P
info "Mở port ${SSH_PORT} trên firewall..."

if command -v firewall-cmd &>/dev/null; then
    systemctl enable firewalld --now || true
    firewall-cmd --permanent --add-port=${SSH_PORT}/tcp
    firewall-cmd --reload
    log "firewalld: đã mở port ${SSH_PORT}"
elif command -v ufw &>/dev/null; then
    ufw allow ${SSH_PORT}/tcp
    ufw --force enable
    log "ufw: đã mở port ${SSH_PORT}"
else
    iptables -I INPUT -p tcp --dport ${SSH_PORT} -j ACCEPT
    warn "Đã mở port ${SSH_PORT} qua iptables (mất sau reboot)"
fi

echo ""
echo "================================"
log "Cài đặt hoàn tất!"
echo ""
info "Bước tiếp theo:"
echo "   1. cp .env.example .env"
echo "   2. vim .env"
echo "   3. bash build.sh"
echo "   4. docker compose up -d"
echo "================================"
