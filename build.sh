#!/bin/bash
# Build "GMKeyboard VNI.app" (chỉ cần Command Line Tools, không cần Xcode).
set -euo pipefail
cd "$(dirname "$0")"

NAME="GMKeyboard VNI"
BUNDLE_ID="local.gmkeyboard.vni"
BUILD_PATH=.build

swift build -c release --product GMKeyboard --build-path "$BUILD_PATH"

APP="build/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BUILD_PATH/release/GMKeyboard" "$APP/Contents/MacOS/GMKeyboard"
# Icon: vẽ lại bằng `swift Tools/make_icon.swift Resources nib && iconutil -c icns Resources/AppIcon.iconset -o Resources/AppIcon.icns`
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$NAME</string>
    <key>CFBundleDisplayName</key><string>$NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>GMKeyboard</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Đã tạo $APP"
