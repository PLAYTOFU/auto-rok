# AutoRok — Releases

Official download hub for **AutoRok** (macOS Apple Silicon & Windows x64).

---

## Quick Install & Auto-Update (Recommended)

### macOS (Apple Silicon)
Open **Terminal** and paste:
```bash
curl -fsSL https://raw.githubusercontent.com/lo-fin/auto-rok-release/main/install.sh | bash
```
- Automatically checks for **BlueStacks Air** and installs it if missing (pass `SKIP_BLUESTACKS=1` to skip).
- Downloads the latest `.dmg`, verifies SHA-256, clears macOS Gatekeeper quarantine, and installs to `/Applications`.

Or with **Homebrew**:
```bash
brew tap lo-fin/autorok https://github.com/lo-fin/auto-rok-release.git
brew install --cask lo-fin/autorok/autorok
```

### Windows (x64)
Open **PowerShell** and paste:
```powershell
irm https://raw.githubusercontent.com/lo-fin/auto-rok-release/main/install.ps1 | iex
```
- Automatically checks for **BlueStacks 5** and installs it if missing (set `$env:SKIP_BLUESTACKS = "1"` before running to skip).
- Downloads the latest `.zip`, verifies SHA-256, unblocks SmartScreen, and creates Desktop + Start Menu shortcuts.

> **Updating:** Re-run the exact same command above to upgrade to the latest version. Your settings and accounts are preserved.

---

## Manual Download

Visit the [Latest Release](https://github.com/lo-fin/auto-rok-release/releases/latest) page to download the `.dmg` (macOS) or `.zip` (Windows) directly and view full release notes.

### Manual macOS Note (Gatekeeper)
If you downloaded the `.dmg` via a browser and macOS blocks the unsigned app on first launch:
1. Drag **AutoRok.app** into **Applications**.
2. Either run once in Terminal:
   ```bash
   xattr -cr "/Applications/AutoRok.app"
   ```
   Or go to **System Settings → Privacy & Security → Open Anyway**.

### Requirements
- **BlueStacks** (or BlueStacks Air on macOS) with **ADB enabled**, resolution `1280x720`, DPI `240`.
