# AutoRok — Bản phát hành

Trang tải chính thức cho **AutoRok** (macOS Apple Silicon & Windows x64).

---

## Cài đặt nhanh & Tự động cập nhật (Khuyên dùng)

### macOS (Apple Silicon)
Mở **Terminal** và dán lệnh sau:
```bash
curl -fsSL https://raw.githubusercontent.com/PLAYTOFU/auto-rok/main/install.sh | bash
```
- Tự động tải file `.dmg` mới nhất, kiểm tra SHA-256, gỡ cờ kiểm duyệt Gatekeeper của macOS và cài vào `/Applications`.

Hoặc cài qua **Homebrew**:
```bash
brew tap playtofu/autorok https://github.com/PLAYTOFU/auto-rok.git
brew install --cask playtofu/autorok/autorok
```

### Windows (x64)
Mở **PowerShell** và dán lệnh sau:
```powershell
irm https://raw.githubusercontent.com/PLAYTOFU/auto-rok/main/install.ps1 | iex
```
- Tự động tải file `.zip` mới nhất, kiểm tra SHA-256, bỏ chặn SmartScreen và tạo shortcut trên Desktop + Start Menu.

> **Cập nhật:** Chạy lại đúng dòng lệnh ở trên để nâng cấp lên phiên bản mới nhất. Toàn bộ cài đặt và tài khoản của bạn đều được giữ nguyên.

---

## Tải thủ công

Truy cập trang [Latest Release](https://github.com/PLAYTOFU/auto-rok/releases/latest) để tải trực tiếp file `.dmg` (macOS) hoặc `.zip` (Windows) và xem đầy đủ ghi chú phát hành.

### Lưu ý khi cài thủ công trên macOS (Gatekeeper)
Nếu bạn tải file `.dmg` bằng trình duyệt và macOS chặn ứng dụng chưa ký ở lần mở đầu tiên:
1. Kéo **AutoRok.app** vào thư mục **Applications**.
2. Chạy một lần trong Terminal:
   ```bash
   xattr -cr "/Applications/AutoRok.app"
   ```
   Hoặc vào **System Settings → Privacy & Security → Open Anyway**.

### Yêu cầu hệ thống
- **BlueStacks** (hoặc BlueStacks Air trên macOS) đã bật **ADB**, độ phân giải `1280x720`, DPI `240`.
