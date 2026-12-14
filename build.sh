#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
TMP_DIR="$BUILD_DIR/tmp"
APP_BUNDLE="$BUILD_DIR/AgentTouchBar.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"

MACOS_MIN_VERSION="13.0"
VERSION="${VERSION:-1.0.0}"
VERSION="${VERSION#v}"
BUILD_MODE="universal"
CREATE_ZIP=0

for arg in "$@"; do
  case "$arg" in
    --native)
      BUILD_MODE="native"
      ;;
    --universal)
      BUILD_MODE="universal"
      ;;
    --zip)
      CREATE_ZIP=1
      ;;
    -h|--help)
      echo "Usage: bash build.sh [--universal | --native] [--zip]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

SDK_PATH="$(xcrun --show-sdk-path)"
if [ "$BUILD_MODE" = "universal" ]; then
  ARCHS=("x86_64" "arm64")
  ARCH_LABEL="universal"
else
  HOST_ARCH="$(uname -m)"
  ARCHS=("$HOST_ARCH")
  ARCH_LABEL="$HOST_ARCH"
fi

SWIFT_SOURCES=(
  "$PROJECT_DIR/Sources/Models.swift"
  "$PROJECT_DIR/Sources/PixelSprites.swift"
  "$PROJECT_DIR/Sources/AgentDataMonitor.swift"
  "$PROJECT_DIR/Sources/TouchBarCardView.swift"
  "$PROJECT_DIR/Sources/TouchBarManager.swift"
  "$PROJECT_DIR/Sources/MenuBarController.swift"
  "$PROJECT_DIR/Sources/main.swift"
)

echo "[1/4] Preparing build directory (${ARCH_LABEL}, v${VERSION})..."
rm -rf "$BUILD_DIR"
mkdir -p "$TMP_DIR" "$MACOS_DIR" "$RESOURCES_DIR/Scripts"
chmod +x "$PROJECT_DIR/Scripts/"*.sh "$PROJECT_DIR/Scripts/"*.py

BINARIES=()
for arch in "${ARCHS[@]}"; do
  TARGET="${arch}-apple-macos${MACOS_MIN_VERSION}"
  echo "[2/4] Compiling DFRBridge (Objective-C, ${arch})..."
  clang -c -fobjc-arc -O2 \
    -target "$TARGET" \
    -isysroot "$SDK_PATH" \
    "$PROJECT_DIR/Sources/DFRBridge.m" \
    -o "$TMP_DIR/DFRBridge_${arch}.o"

  echo "[3/4] Compiling Swift sources (${arch})..."
  swiftc -O -swift-version 5 \
    -target "$TARGET" \
    -sdk "$SDK_PATH" \
    -import-objc-header "$PROJECT_DIR/Sources/DFRBridge.h" \
    "${SWIFT_SOURCES[@]}" \
    "$TMP_DIR/DFRBridge_${arch}.o" \
    -framework AppKit \
    -framework Foundation \
    -o "$TMP_DIR/AgentTouchBar_${arch}"

  BINARIES+=("$TMP_DIR/AgentTouchBar_${arch}")
done

if [ "${#BINARIES[@]}" -gt 1 ]; then
  lipo -create "${BINARIES[@]}" -output "$MACOS_DIR/AgentTouchBar"
else
  cp "${BINARIES[0]}" "$MACOS_DIR/AgentTouchBar"
fi
chmod +x "$MACOS_DIR/AgentTouchBar"
rm -rf "$TMP_DIR"

echo "[4/4] Writing Info.plist, resources, and signing bundle..."
if [ -f "$PROJECT_DIR/Resources/AppIcon.icns" ]; then
  cp "$PROJECT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi
cp "$PROJECT_DIR/Scripts/"*.sh "$PROJECT_DIR/Scripts/"*.py "$RESOURCES_DIR/Scripts/"
chmod +x "$RESOURCES_DIR/Scripts/"*.sh "$RESOURCES_DIR/Scripts/"*.py

cat > "$APP_BUNDLE/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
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
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>${MACOS_MIN_VERSION}</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null || true

echo "Build complete: $APP_BUNDLE"
lipo -info "$MACOS_DIR/AgentTouchBar"

if [ "$CREATE_ZIP" -eq 1 ]; then
  ZIP_NAME="AgentTouchBar-v${VERSION}-macos-${ARCH_LABEL}.zip"
  ZIP_PATH="$BUILD_DIR/$ZIP_NAME"
  ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"
  (cd "$BUILD_DIR" && shasum -a 256 "$ZIP_NAME" > "${ZIP_NAME}.sha256")
  echo "Archive created: $ZIP_PATH"
  cat "${ZIP_PATH}.sha256"
fi
