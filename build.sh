#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/AgentTouchBar.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"

echo "[1/4] 清理并准备打包目录..."
rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
chmod +x "$PROJECT_DIR/Scripts/"*.sh "$PROJECT_DIR/Scripts/"*.py

echo "[2/4] 编译 DFRBridge (Objective-C)..."
clang -c -fobjc-arc -O2 \
  "$PROJECT_DIR/Sources/DFRBridge.m" \
  -o "$BUILD_DIR/DFRBridge.o"

echo "[3/4] 编译 Swift 主程序..."
swiftc -O -swift-version 5 \
  -import-objc-header "$PROJECT_DIR/Sources/DFRBridge.h" \
  "$PROJECT_DIR/Sources/Models.swift" \
  "$PROJECT_DIR/Sources/PixelSprites.swift" \
  "$PROJECT_DIR/Sources/AgentDataMonitor.swift" \
  "$PROJECT_DIR/Sources/TouchBarCardView.swift" \
  "$PROJECT_DIR/Sources/TouchBarManager.swift" \
  "$PROJECT_DIR/Sources/MenuBarController.swift" \
  "$PROJECT_DIR/Sources/main.swift" \
  "$BUILD_DIR/DFRBridge.o" \
  -framework AppKit \
  -framework Foundation \
  -o "$MACOS_DIR/AgentTouchBar"

echo "[4/4] 写入 Info.plist、图标并签名..."
if [ -f "$PROJECT_DIR/Resources/AppIcon.icns" ]; then
  cp "$PROJECT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi
cat > "$APP_BUNDLE/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>AgentTouchBar</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.agenttouchbar.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>AgentTouchBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null || true

echo "打包完成: $APP_BUNDLE"
