#!/bin/sh
# Builds "dist/Shady Blocks.app" (macOS) from shadyblocks.bas.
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
APP="$ROOT/dist/Shady Blocks.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Without this the game would only open on the macOS version it was built on
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-11.0}"
(cd "$(dirname "$QB64")" && "$QB64" -x "$ROOT/shadyblocks.bas" -o "$WORK/shadyblocks") > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }
MINIMUM="$(otool -l "$WORK/shadyblocks" | awk '$1 == "minos" { print $2; exit }')"

# Icon: PNG sizes -> .icns
mkdir "$WORK/shadyblocks.iconset"
for SIZE in 16 32 128 256; do
    sips -z $SIZE $SIZE assets/icon.png --out "$WORK/shadyblocks.iconset/icon_${SIZE}x${SIZE}.png" > /dev/null
done
for SIZE in 16 128 256; do
    DOUBLE=$((SIZE * 2))
    sips -z $DOUBLE $DOUBLE assets/icon.png --out "$WORK/shadyblocks.iconset/icon_${SIZE}x${SIZE}@2x.png" > /dev/null
done
iconutil -c icns "$WORK/shadyblocks.iconset" -o "$WORK/shadyblocks.icns"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$WORK/shadyblocks" "$APP/Contents/MacOS/shadyblocks"
cp -R assets "$APP/Contents/Resources/assets"
ln -s ../Resources/assets "$APP/Contents/MacOS/assets"
cp "$WORK/shadyblocks.icns" "$APP/Contents/Resources/shadyblocks.icns"
cp LICENSE credits.txt "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Shady Blocks</string>
    <key>CFBundleDisplayName</key><string>Shady Blocks</string>
    <key>CFBundleIdentifier</key><string>org.qb64.shadyblocks</string>
    <key>CFBundleExecutable</key><string>shadyblocks</string>
    <key>CFBundleIconFile</key><string>shadyblocks</string>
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
