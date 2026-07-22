#!/bin/sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BUILD_DIR="$PROJECT_DIR/work/build"
APP_DIR="$PROJECT_DIR/outputs/Virtual Printer.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

SDK_PATH=${SDK_PATH:-$(xcrun --sdk macosx --show-sdk-path)}
SWIFTC_BIN=${SWIFTC_BIN:-$(xcrun --find swiftc)}
CLANG_BIN=${CLANG_BIN:-$(xcrun --find clang)}
TARGET_ARCH=${TARGET_ARCH:-$(uname -m)}
DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-13.0}

case "$TARGET_ARCH" in
    arm64|x86_64) ;;
    *) echo "Unsupported architecture: $TARGET_ARCH" >&2; exit 1 ;;
esac

rm -rf "$APP_DIR"
mkdir -p "$BUILD_DIR/ModuleCache" "$MACOS_DIR" "$RESOURCES_DIR"

"$CLANG_BIN" -O2 -Wall -Wextra -Werror \
    -target "$TARGET_ARCH-apple-macosx$DEPLOYMENT_TARGET" \
    -isysroot "$SDK_PATH" \
    "$PROJECT_DIR/Sources/VirtualPrinterBackend/main.c" \
    -o "$BUILD_DIR/virtual-pdf"

"$SWIFTC_BIN" -O -parse-as-library \
    -target "$TARGET_ARCH-apple-macosx$DEPLOYMENT_TARGET" \
    -sdk "$SDK_PATH" \
    -module-cache-path "$BUILD_DIR/ModuleCache" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/VirtualPrinterApp.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/Localization.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/PDFLongImageConverter.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/Models.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/JobReceiver.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/PrinterInstaller.swift" \
    "$PROJECT_DIR/Sources/VirtualPrinterApp/ContentView.swift" \
    -framework SwiftUI -framework AppKit -framework Network -framework PDFKit -framework ImageIO \
    -o "$MACOS_DIR/VirtualPrinter"

cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$PROJECT_DIR/Resources/Virtual.ppd" "$RESOURCES_DIR/Virtual.ppd"
cp "$PROJECT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
cp "$BUILD_DIR/virtual-pdf" "$RESOURCES_DIR/virtual-pdf"
cp -R "$PROJECT_DIR/Resources/en.lproj" "$RESOURCES_DIR/en.lproj"
cp -R "$PROJECT_DIR/Resources/zh-Hans.lproj" "$RESOURCES_DIR/zh-Hans.lproj"
chmod 755 "$MACOS_DIR/VirtualPrinter" "$RESOURCES_DIR/virtual-pdf"
codesign --force --deep --sign - "$APP_DIR"

echo "$APP_DIR"
