#!/usr/bin/env bash
set -euo pipefail

REPO="lo-fin/auto-rok-release"
APP_NAME="RoK Auto Farm Gem"
ARTIFACT_PREFIX="RoK-Auto-Farm-Gem"
INSTALL_DIR="/Applications"
DEST_APP="${INSTALL_DIR}/${APP_NAME}.app"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "Error: This installer is for macOS only."
  exit 1
fi

ARCH="$(uname -m)"
if [ "$ARCH" != "arm64" ]; then
  echo "Error: Currently only Apple Silicon (arm64) Macs are supported (detected: ${ARCH})."
  exit 1
fi

TAG="${VERSION:-}"
if [ -z "$TAG" ]; then
  echo "==> Checking latest release from ${REPO}..."
  TAG="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
    | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
fi

if [ -z "$TAG" ]; then
  echo "Error: Could not determine latest release tag."
  exit 1
fi

DMG_NAME="${ARTIFACT_PREFIX}-${TAG}-macos-arm64.dmg"
BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"
TMP_DIR="$(mktemp -d)"
MOUNT_DIR="${TMP_DIR}/mnt"
DMG_PATH="${TMP_DIR}/${DMG_NAME}"
SUMS_PATH="${TMP_DIR}/SHA256SUMS.txt"

cleanup() {
  if [ -d "$MOUNT_DIR" ] && mount | grep -q "$MOUNT_DIR"; then
    hdiutil detach "$MOUNT_DIR" -quiet >/dev/null 2>&1 || true
  fi
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

install_bluestacks_air() {
  if [ "${SKIP_BLUESTACKS:-0}" = "1" ]; then
    echo "==> Skipping BlueStacks Air check (SKIP_BLUESTACKS=1)."
    return 0
  fi

  if [ -d "/Applications/BlueStacks.app" ] || [ -d "${HOME}/Applications/BlueStacks.app" ]; then
    echo "==> BlueStacks Air is already installed."
    return 0
  fi

  echo "==> BlueStacks Air not found. Installing BlueStacks Air..."
  if command -v brew >/dev/null 2>&1; then
    if brew install --cask bluestacks; then
      echo "==> BlueStacks Air installed via Homebrew."
      return 0
    fi
    echo "Warning: Homebrew install failed, falling back to official installer..."
  fi

  local cask_json pkg_url pkg_sha pkg_path actual_sha
  cask_json="$(curl -fsSL "https://formulae.brew.sh/api/cask/bluestacks.json" 2>/dev/null || true)"
  pkg_url="$(printf '%s' "$cask_json" | grep -oE '"url":"https://[^"]+\.pkg"' | head -n 1 | sed 's/^"url":"//; s/"$//')"
  pkg_sha="$(printf '%s' "$cask_json" | grep -oE '"sha256":"[0-9a-f]{64}"' | head -n 1 | sed 's/^"sha256":"//; s/"$//')"

  if [ -z "$pkg_url" ]; then
    echo "Warning: Could not resolve official BlueStacks Air download URL."
    echo "Please install BlueStacks Air manually from: https://www.bluestacks.com/mac"
    return 0
  fi

  pkg_path="${TMP_DIR}/BlueStacksAir.pkg"
  echo "==> Downloading BlueStacks Air installer..."
  if ! curl -fL --progress-bar "$pkg_url" -o "$pkg_path"; then
    echo "Warning: Failed to download BlueStacks Air. Install manually from https://www.bluestacks.com/mac"
    return 0
  fi

  if [ -n "$pkg_sha" ]; then
    actual_sha="$(shasum -a 256 "$pkg_path" | awk '{ print $1 }')"
    if [ "$pkg_sha" != "$actual_sha" ]; then
      echo "Warning: BlueStacks Air checksum mismatch. Skipping automatic install."
      return 0
    fi
    echo "==> BlueStacks Air SHA-256 verified."
  fi

  echo "==> Running BlueStacks Air installer (enter your Mac password if prompted)..."
  if sudo installer -pkg "$pkg_path" -target /; then
    echo "==> BlueStacks Air installed successfully."
  else
    echo "Warning: BlueStacks Air installation did not complete. Install manually from https://www.bluestacks.com/mac"
  fi
}

install_bluestacks_air

echo "==> Downloading ${DMG_NAME}..."
curl -fL --progress-bar "${BASE_URL}/${DMG_NAME}" -o "$DMG_PATH"

if curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "$SUMS_PATH" 2>/dev/null; then
  EXPECTED="$(awk -v name="$DMG_NAME" '$2 == name { print $1 }' "$SUMS_PATH")"
  if [ -n "$EXPECTED" ]; then
    ACTUAL="$(shasum -a 256 "$DMG_PATH" | awk '{ print $1 }')"
    if [ "$EXPECTED" != "$ACTUAL" ]; then
      echo "Error: SHA-256 checksum mismatch!"
      echo "  Expected: ${EXPECTED}"
      echo "  Actual:   ${ACTUAL}"
      exit 1
    fi
    echo "==> SHA-256 verified."
  fi
fi

echo "==> Mounting disk image..."
mkdir -p "$MOUNT_DIR"
hdiutil attach "$DMG_PATH" -mountpoint "$MOUNT_DIR" -nobrowse -quiet

if [ ! -d "${MOUNT_DIR}/${APP_NAME}.app" ]; then
  echo "Error: ${APP_NAME}.app not found inside disk image."
  exit 1
fi

if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
  echo "==> Closing running ${APP_NAME}..."
  osascript -e "tell application \"${APP_NAME}\" to quit" >/dev/null 2>&1 || true
  sleep 1
fi

echo "==> Installing to ${DEST_APP}..."
if [ -w "$INSTALL_DIR" ]; then
  rm -rf "$DEST_APP"
  cp -R "${MOUNT_DIR}/${APP_NAME}.app" "$DEST_APP"
  xattr -cr "$DEST_APP" 2>/dev/null || true
else
  sudo rm -rf "$DEST_APP"
  sudo cp -R "${MOUNT_DIR}/${APP_NAME}.app" "$DEST_APP"
  sudo xattr -cr "$DEST_APP" 2>/dev/null || true
fi

echo ""
echo "Installed ${APP_NAME} ${TAG} successfully!"
echo "Location: ${DEST_APP}"
echo "Reminder: Enable ADB in BlueStacks Air (1280x720, DPI 240) before running."

if [ "${NO_LAUNCH:-0}" != "1" ]; then
  echo "==> Launching ${APP_NAME}..."
  open "$DEST_APP"
fi
