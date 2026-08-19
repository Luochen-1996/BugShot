#!/usr/bin/env bash
# Install BugShot into /Applications.
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Luochen-1996/BugShot/main/install.sh | bash
#   ./install.sh            # from a git clone: download release, else build
set -euo pipefail

REPO="${BUGSHOT_REPO:-Luochen-1996/BugShot}"
PREFIX="${PREFIX:-/Applications}"
DEST="$PREFIX/BugShot.app"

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
  local api="https://api.github.com/repos/${REPO}/releases/latest"
  local zip_url
  zip_url="$(curl -fsSL "$api" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(next((a["browser_download_url"] for a in d.get("assets",[]) if a["name"].endswith(".zip")), ""))')"
  if [[ -z "$zip_url" ]]; then
    return 1
  fi
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  echo "downloading $zip_url"
  curl -fL "$zip_url" -o "$tmp/BugShot.zip"
  unzip -q "$tmp/BugShot.zip" -d "$tmp"
  local app
  app="$(find "$tmp" -name 'BugShot.app' -type d | head -n 1)"
  [[ -n "$app" ]] || return 1
  install_app "$app"
}

build_from_source() {
  need xcodebuild
  local root
  root="$(cd "$(dirname "$0")" && pwd)"
  make -C "$root" install PREFIX="$PREFIX"
}

if download_release; then
  exit 0
fi

if [[ -f "${0%/*}/Makefile" ]]; then
  echo "no GitHub release yet, building from source"
  build_from_source
  exit 0
fi

echo "no release at https://github.com/${REPO}/releases and not in a source tree" >&2
exit 1
