#!/bin/sh
set -eu

PROJECT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_DIR="$PROJECT_DIR/outputs/Virtual Printer.app"

if [ ! -d "$APP_DIR" ]; then
    "$PROJECT_DIR/Scripts/build.sh"
fi

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_DIR/Contents/Info.plist")
ARCH=$(uname -m)
ARCHIVE="$PROJECT_DIR/outputs/Virtual-Printer-$VERSION-$ARCH.zip"

rm -f "$ARCHIVE"
ditto -c -k --keepParent "$APP_DIR" "$ARCHIVE"
shasum -a 256 "$ARCHIVE"
echo "$ARCHIVE"

