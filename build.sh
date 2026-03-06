#!/bin/bash
# ================================================
# Script build Docker image
# Chạy: bash build.sh
# ================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log()     { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${RED}[✗]${NC} $1"; exit 1; }
info()    { echo -e "${BLUE}[→]${NC} $1"; }
section() { echo -e "\n${CYAN}==== $1 ====${NC}"; }

# --- Load .env ---
if [ -f ".env" ]; then
    export $(grep -v '^#' .env | xargs)
else
    error "Không tìm thấy file .env\n   Chạy: cp .env.example .env rồi điền thông tin"
fi

# --- Kiểm tra và xử lý theo AUTH_METHOD ---
AUTH_METHOD="${AUTH_METHOD:-key}"
SSH_PUBLIC_KEY=""

echo ""
echo "================================"
echo "   🐳 Claude Dev — Build"
echo "================================"
info "Auth method: ${AUTH_METHOD}"
info "User:        ${DEV_USER:-dev}"
info "SSH Port:    ${SSH_PORT:-2222}"
echo "================================"

if [ "$AUTH_METHOD" = "password" ]; then
    [ -z "$DEV_PASSWORD" ] && error "AUTH_METHOD=password nhưng DEV_PASSWORD đang trống trong .env"
    log "Xác thực bằng Password"

elif [ "$AUTH_METHOD" = "key" ]; then
    [ -z "$SSH_PUBLIC_KEY_FILE" ] && error "AUTH_METHOD=key nhưng SSH_PUBLIC_KEY_FILE đang trống trong .env"

    SSH_KEY_PATH="${SSH_PUBLIC_KEY_FILE/#\~/$HOME}"
    [ ! -f "$SSH_KEY_PATH" ] && error "Không tìm thấy file key: ${SSH_KEY_PATH}\n   Tạo key mới: ssh-keygen -t rsa -b 4096"

    SSH_PUBLIC_KEY=$(cat "$SSH_KEY_PATH")
    log "Xác thực bằng SSH Key: ${SSH_KEY_PATH}"

else
    error "AUTH_METHOD không hợp lệ: '${AUTH_METHOD}'\n   Giá trị hợp lệ: key | password"
fi

# --- Build image ---
section "Build image"

docker build \
    --build-arg AUTH_METHOD="${AUTH_METHOD}" \
    --build-arg DEV_USER="${DEV_USER:-dev}" \
    --build-arg DEV_PASSWORD="${DEV_PASSWORD:-}" \
    --build-arg SSH_PUBLIC_KEY="${SSH_PUBLIC_KEY}" \
    -t claude-dev:latest \
    .

echo ""
echo "================================"
log "Build hoàn tất!"
echo ""
info "Chạy container:"
echo "   docker compose up -d"
echo ""
info "Kiểm tra container:"
echo "   docker compose ps"
echo "================================"
