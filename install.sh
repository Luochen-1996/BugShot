#!/usr/bin/env bash
# Install BugShot into /Applications from GitHub Releases.
# No Xcode. Usage:
#   curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
#   ./install.sh
set -euo pipefail

REPO="${BUGSHOT_REPO:-Luochen-1996/BugShot}"
PREFIX="${PREFIX:-/Applications}"
DEST="$PREFIX/BugShot.app"
ZIP_URL="${BUGSHOT_ZIP_URL:-https://github.com/${REPO}/releases/latest/download/BugShot.zip}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "need $1" >&2; exit 1; }; }

install_app() {
  local src="$1"
  rm -rf "$DEST"
  mkdir -p "$PREFIX"
  cp -R "$src" "$DEST"
  xattr -cr "$DEST" 2>/dev/null || true
  echo "installed $DEST"
  open "$DEST"
}

download_release() {
  need curl
  need unzip
  local tmp
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  echo "downloading $ZIP_URL"
  curl -fL --retry 3 "$ZIP_URL" -o "$tmp/BugShot.zip"
  unzip -q "$tmp/BugShot.zip" -d "$tmp"
  local app
  app="$(find "$tmp" -name 'BugShot.app' -type d | head -n 1)"
  [[ -n "$app" ]] || return 1
  install_app "$app"
}

if download_release; then
  exit 0
fi

echo "Couldn't download $ZIP_URL" >&2
echo "Open https://github.com/${REPO}/releases/latest and download BugShot.zip — you don't need Xcode." >&2
exit 1
