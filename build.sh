#!/bin/zsh
set -eu
cd "$(dirname "$0")"
APP="PDF Desk.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" .build
swift MakeIcon.swift .build/AppIcon.iconset
iconutil -c icns .build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleName</key><string>PDF Desk</string>
<key>CFBundleDisplayName</key><string>PDF Desk</string>
<key>CFBundleIdentifier</key><string>local.pdfdesk.app</string>
<key>CFBundleExecutable</key><string>PDFDesk</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
MACOSX_DEPLOYMENT_TARGET=13.0 swiftc -O -swift-version 5 Core.swift App.swift -o "$APP/Contents/MacOS/PDFDesk"
codesign --force --sign - "$APP"
