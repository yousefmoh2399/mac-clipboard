#!/bin/bash
# Build ClipVault.app on a Mac (requires Xcode command line tools).
# Usage: ./build.sh [--install]
set -euo pipefail
cd "$(dirname "$0")"

echo "==> Building (release)…"
swift build -c release --arch arm64 --arch x86_64

APP="ClipVault.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp ".build/apple/Products/Release/ClipVault" "$APP/Contents/MacOS/ClipVault"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"

# App icon: generate .icns from the bundled PNG using macOS tools.
if [ -f "Resources/AppIcon.png" ]; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for size in 16 32 64 128 256 512; do
    sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z $double $double Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
fi

# Ad-hoc signature so macOS lets it run locally. For public distribution
# you need a Developer ID certificate + notarization (see DISTRIBUTION.md).
codesign --force --deep --sign - "$APP" 2>/dev/null || true

echo "==> Built $APP"
if [ "${1:-}" = "--install" ]; then
  rm -rf "/Applications/$APP"
  cp -R "$APP" /Applications/
  echo "==> Installed to /Applications/$APP — launching…"
  open "/Applications/$APP"
else
  echo "Run it with:  open $APP"
  echo "Or install:   ./build.sh --install"
fi
