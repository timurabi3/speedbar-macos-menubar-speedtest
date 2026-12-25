#!/usr/bin/env bash
set -euo pipefail

# Preserve local source-build behavior when executed inside a git checkout.
if [[ -n "${BASH_SOURCE[0]:-}" && -f "$(dirname "${BASH_SOURCE[0]}")/SpeedtestMenuBarApp/Scripts/install.sh" ]]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  exec "$ROOT/SpeedtestMenuBarApp/Scripts/install.sh" "$@"
fi

APP_NAME="SpeedBar"
REPO="timurabi3/speedbar-macos-menubar-speedtest"
ASSET="SpeedBar.dmg"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: ${APP_NAME} is a macOS application." >&2
  exit 1
fi

TMP="$(mktemp -d)"
MNT="$TMP/mnt"
cleanup() {
  if mount | grep -Fq "$MNT"; then
    hdiutil detach "$MNT" -quiet 2>/dev/null || hdiutil detach "$MNT" -force -quiet 2>/dev/null || true
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT

URL="https://github.com/${REPO}/releases/latest/download/${ASSET}"
echo "Downloading ${APP_NAME}..."
curl -fsSL "$URL" -o "$TMP/app.dmg"

mkdir -p "$MNT" "$INSTALL_DIR"
hdiutil attach "$TMP/app.dmg" -nobrowse -quiet -mountpoint "$MNT"

APP_SRC="$(find "$MNT" -maxdepth 2 -name '*.app' -print -quit)"
if [[ -z "$APP_SRC" ]]; then
  echo "Error: no .app bundle found in ${ASSET}." >&2
  exit 1
fi

APP_BASE="$(basename "$APP_SRC")"
DEST="${INSTALL_DIR}/${APP_BASE}"

rm -rf "$DEST"
ditto "$APP_SRC" "$DEST"
xattr -cr "$DEST" 2>/dev/null || true

echo "Installed ${APP_BASE} -> ${DEST}"
if [[ "${NO_OPEN:-0}" != "1" ]]; then
  open "$DEST" || true
fi
