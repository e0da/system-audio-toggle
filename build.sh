#!/bin/sh
set -eux
cd "$(dirname "$0")"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/SystemAudioToggle.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
APP="$TMP/System Audio Toggle.app"
DEST="build/System Audio Toggle.app"
plutil -lint Info.plist
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
xcrun swiftc main.swift -o "$APP/Contents/MacOS/SystemAudioToggle"
xattr -cr "$APP"
codesign --force --sign - "$APP"
mkdir -p build
rm -rf "$DEST"
ditto "$APP" "$DEST"
codesign --verify "$DEST"
echo "Built $DEST"
