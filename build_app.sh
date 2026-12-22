#!/bin/bash
# Arpège — construit Arpège.app (SwiftUI natif) avec les seuls Command Line Tools.
#   bash build_app.sh            → build/Arpège.app
#   bash build_app.sh --install  → copie aussi dans ~/Applications
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$HERE/build"
APP="$BUILD/Arpège.app"
VERSION="1.11.0"

echo "▸ compilation release (arm64 + x86_64)"
# Deux compilations puis lipo : pour viser macOS 12, Swift lie une bibliothèque
# de compatibilité (libswiftCompatibility56) que les Command Line Tools récents
# ne livrent plus qu'en arm64. La part Intel s'en passe : Arpège n'utilise ni
# async/await ni la concurrence Swift, que cette bibliothèque rétro-porte surtout.
ARMFLAGS=(--arch arm64 --scratch-path "$HERE/.build/arm64")
ARM="$(swift build -c release --package-path "$HERE" "${ARMFLAGS[@]}" --show-bin-path)/Arpege"
X86FLAGS=(--arch x86_64 --scratch-path "$HERE/.build/x86_64" -Xswiftc -runtime-compatibility-version -Xswiftc none)
# Chacune a son dossier : elles tournent en même temps.
swift build -c release --package-path "$HERE" "${ARMFLAGS[@]}" --product Arpege & ARMPID=$!
swift build -c release --package-path "$HERE" "${X86FLAGS[@]}" --product Arpege
wait $ARMPID
X86="$(swift build -c release --package-path "$HERE" "${X86FLAGS[@]}" --show-bin-path)/Arpege"
BIN="$BUILD/Arpege-universel"
mkdir -p "$BUILD"
lipo -create "$ARM" "$X86" -output "$BIN"

echo "▸ bundle"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Arpege"

echo "▸ icône"
ICONSET="$BUILD/AppIcon.iconset"
rm -rf "$ICONSET" && mkdir -p "$ICONSET"
swiftc -O "$HERE/scripts/make_icon.swift" -o "$BUILD/make_icon" 2>/dev/null
"$BUILD/make_icon" "$BUILD/icon_1024.png" >/dev/null
for s in 16 32 128 256 512; do
    sips -z $s $s "$BUILD/icon_1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    d=$((s * 2))
    sips -z $d $d "$BUILD/icon_1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Arpège</string>
    <key>CFBundleDisplayName</key><string>Arpège</string>
    <key>CFBundleExecutable</key><string>Arpege</string>
    <key>CFBundleIdentifier</key><string>com.robotariis.arpege</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>LSMinimumSystemVersion</key><string>12.3</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>Robōtariis</string>
</dict>
</plist>
PLIST

echo "▸ signature ad-hoc"
codesign --force --deep --sign - "$APP" >/dev/null

if [[ "${1:-}" == "--install" ]]; then
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/Arpège.app"
    cp -R "$APP" "$HOME/Applications/"
    echo "✓ installé : ~/Applications/Arpège.app"
fi
echo "✓ $APP"
