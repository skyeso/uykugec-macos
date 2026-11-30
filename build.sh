#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="/Applications/Uykugeç.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Uykugec "$APP/Contents/MacOS/Uykugec"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"
codesign --force --deep --sign - "$APP"
echo "Kuruldu: $APP"
