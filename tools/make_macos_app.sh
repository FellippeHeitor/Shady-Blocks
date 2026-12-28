#!/bin/sh
# Builds "dist/Cloned Shades.app" (macOS) from shades.bas.
# Usage: tools/make_macos_app.sh [path/to/qb64pe]
#
# QB64 programs start in the executable's own folder (Contents/MacOS), and move
# to Contents/Resources when the window library starts. The assets are in
# Resources, with a link in MacOS, so they are found from both.
set -e
cd "$(dirname "$0")/.."
ROOT="$PWD"
QB64="$(command -v "${1:-qb64pe}")"
VERSION="$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' CHANGELOG.md | head -1)"
APP="$ROOT/dist/Cloned Shades.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Without this the game would only open on the macOS version it was built on
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-11.0}"
(cd "$(dirname "$QB64")" && "$QB64" -x "$ROOT/shades.bas" -o "$WORK/shades") > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }
MINIMUM="$(otool -l "$WORK/shades" | awk '$1 == "minos" { print $2; exit }')"

# Icon: shades.ico -> PNG sizes -> .icns
mkdir "$WORK/shades.iconset"
sips -s format png assets/shades.ico --out "$WORK/icon.png" > /dev/null
for SIZE in 16 32 128 256; do
    sips -z $SIZE $SIZE "$WORK/icon.png" --out "$WORK/shades.iconset/icon_${SIZE}x${SIZE}.png" > /dev/null
done
for SIZE in 16 128; do
    DOUBLE=$((SIZE * 2))
    sips -z $DOUBLE $DOUBLE "$WORK/icon.png" --out "$WORK/shades.iconset/icon_${SIZE}x${SIZE}@2x.png" > /dev/null
done
iconutil -c icns "$WORK/shades.iconset" -o "$WORK/shades.icns"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$WORK/shades" "$APP/Contents/MacOS/shades"
cp -R assets "$APP/Contents/Resources/assets"
ln -s ../Resources/assets "$APP/Contents/MacOS/assets"
cp "$WORK/shades.icns" "$APP/Contents/Resources/shades.icns"
cp LICENSE credits.txt "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Cloned Shades</string>
    <key>CFBundleDisplayName</key><string>Cloned Shades</string>
    <key>CFBundleIdentifier</key><string>org.qb64.clonedshades</string>
    <key>CFBundleExecutable</key><string>shades</string>
    <key>CFBundleIconFile</key><string>shades</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>$MINIMUM</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# An app without a complete signature is reported as damaged once downloaded.
# This one is not tied to a developer account, so macOS still asks before opening.
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
echo "Built $APP (version $VERSION, macOS $MINIMUM or later)"
