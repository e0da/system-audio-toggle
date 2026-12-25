#!/bin/sh
set -eux
cd "$(dirname "$0")"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/SystemAudioToggle.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
APP="$TMP/System Audio Toggle.app"
DEST="build/System Audio Toggle.app"
plutil -lint Info.plist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp SystemAudioToggle/SystemAudioToggle/Icons/*.png "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
xcrun swiftc -target arm64-apple-macos11.0 src/swift/RecordingPolicy.swift src/swift/main.swift -o "$TMP/arm64"
xcrun swiftc -target x86_64-apple-macos11.0 src/swift/RecordingPolicy.swift src/swift/main.swift -o "$TMP/x86_64"
xcrun lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/SystemAudioToggle"
xattr -cr "$APP"
codesign --force --sign - --options runtime --entitlements SystemAudioToggle.entitlements "$APP"
mkdir -p build
rm -rf "$DEST"
ditto "$APP" "$DEST"
codesign --verify "$DEST"
echo "Built $DEST"
