# Claude Code Dev Container

Chạy Claude Code CLI trong Docker container trên VPS, kết nối từ VS Code trên Windows qua SSH.

## Kiến trúc

```
Windows PC (VS Code)  ──SSH──>  VPS  ──>  Docker Container
                                           (Ubuntu 22.04 + Claude Code)
```

## Hỗ trợ VPS

| Hệ điều hành        | Phiên bản         |
|---------------------|-------------------|
| CentOS              | 7, 8, 9           |
| AlmaLinux / Rocky   | 8, 9              |
| Ubuntu              | 20.04, 22.04, 24.04 |
| Debian              | 10, 11, 12        |

## Yêu cầu

- VS Code + extension **Remote - SSH** (Microsoft) trên Windows
- Tài khoản **Claude Pro / Max / Teams / Enterprise** hoặc **Anthropic Console**

---

## Cài đặt

### Bước 1 — Upload project lên VPS

```bash
# Windows PowerShell
scp -r claude-dev-docker/ user@<IP_VPS>:~/

# Hoặc dùng FileZilla / WinSCP
```

### Bước 2 — Cài Docker trên VPS

```bash
cd ~/claude-dev-docker
sudo bash setup-vps.sh
```

Script tự động phát hiện OS và cài Docker + mở port firewall.

### Bước 3 — Tạo file .env

```bash
cp .env.example .env
vim .env
```

**Dùng SSH Key (khuyến nghị):**
```env
AUTH_METHOD=key
DEV_USER=dev
SSH_PUBLIC_KEY_FILE=~/.ssh/id_rsa.pub
SSH_PORT=2222
```

**Dùng Password:**
```env
AUTH_METHOD=password
DEV_USER=dev
DEV_PASSWORD=matkhaucuaban
SSH_PORT=2222
```

> 💡 Tạo SSH key trên VPS nếu chưa có:
> ```bash
> ssh-keygen -t rsa -b 4096
> ```
> Sau đó copy `~/.ssh/id_rsa` (private key) về máy Windows để dùng với VS Code.

### Bước 4 — Build image

```bash
bash build.sh
```

### Bước 5 — Chạy container

```bash
docker compose up -d
docker compose ps   # kiểm tra đang chạy
```

### Bước 6 — Cấu hình VS Code Remote-SSH

Cài extension **Remote - SSH**, mở file SSH config:

| OS      | Đường dẫn                              |
|---------|----------------------------------------|
| Windows | `C:\Users\<tên_user>\.ssh\config`      |
| Linux   | `~/.ssh/config`                        |

Thêm nội dung (xem thêm `vscode-ssh-config.example`):

```
Host claude-vps
    HostName <IP_VPS>
    Port 2222
    User dev
    IdentityFile ~/.ssh/id_rsa
```

Kết nối: `Ctrl+Shift+P` → **Remote-SSH: Connect to Host** → `claude-vps`

### Bước 7 — Đăng nhập Claude Code

Trong terminal VS Code sau khi kết nối vào container:

```bash
claude
```

---

## Build lại sau khi sửa cấu hình

```bash
# Sửa .env xong, build lại và restart
bash build.sh
docker compose up -d
```

## Quản lý container

```bash
docker compose ps           # Xem trạng thái
docker compose logs -f      # Xem logs
docker compose down         # Dừng container
docker compose restart      # Khởi động lại
docker compose exec claude-dev bash   # Vào container trực tiếp
```

---

## Lưu ý

- File `.env` chứa thông tin nhạy cảm — không commit lên git (đã có trong `.gitignore`)
- Thư mục `projects/` được mount từ VPS vào container — code an toàn khi container bị xóa
- Nếu đổi port trong `.env`, cần mở port mới trên firewall và build lại

## Mở port thủ công (nếu cần)

**CentOS / RHEL (firewalld):**
```bash
sudo firewall-cmd --permanent --add-port=2222/tcp
sudo firewall-cmd --reload
```

**Ubuntu / Debian (ufw):**
```bash
sudo ufw allow 2222/tcp
sudo ufw reload
```

## Xử lý lỗi thường gặp

| Lỗi | Giải pháp |
|-----|-----------|
| `Connection refused` port 2222 | Chạy lại `setup-vps.sh` hoặc mở port thủ công |
| `Permission denied (publickey)` | Kiểm tra `SSH_PUBLIC_KEY_FILE` trỏ đúng file chưa |
| `claude: command not found` | Chạy `source ~/.bashrc` trong container |
| `docker: command not found` | Chạy `sudo bash setup-vps.sh` |
