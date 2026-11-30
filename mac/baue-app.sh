#!/bin/bash
# Baut die Hantelstecker-macOS-App als klickbare .app.
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/Hantelstecker.app"

SRC1="$DIR/Calc.swift"
SRC2="$DIR/HantelsteckerApp.swift"
if [ ! -f "$SRC1" ] && [ -f "$DIR/Hantelstecker/Calc.swift" ]; then
  SRC1="$DIR/Hantelstecker/Calc.swift"
fi
if [ ! -f "$SRC2" ] && [ -f "$DIR/Hantelstecker/HantelsteckerApp.swift" ]; then
  SRC2="$DIR/Hantelstecker/HantelsteckerApp.swift"
fi
if [ ! -f "$SRC1" ] || [ ! -f "$SRC2" ]; then
  echo "Fehler: Calc.swift und HantelsteckerApp.swift wurden nicht gefunden."
  exit 1
fi

if ! command -v swiftc >/dev/null 2>&1; then
  echo "Xcode Command Line Tools fehlen noch. Bitte zuerst ausführen:"
  echo "  xcode-select --install"
  exit 1
fi

mkdir -p "$APP/Contents/MacOS"
echo "Kompiliere … (beim ersten Aufruf kann das 1–2 Minuten dauern)"
swiftc "$SRC1" "$SRC2" -o "$APP/Contents/MacOS/Hantelstecker"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Hantelstecker</string>
    <key>CFBundleDisplayName</key><string>Hantelstecker</string>
    <key>CFBundleIdentifier</key><string>de.nicob74.hantelstecker</string>
    <key>CFBundleVersion</key><string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>Hantelstecker</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>LSMinimumSystemVersion</key><string>12.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

echo ""
echo "Fertig! Die App liegt hier: $APP"
echo "Starten mit:  open \"$APP\""
