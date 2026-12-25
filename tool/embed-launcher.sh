#!/bin/bash
set -euo pipefail
cd "$PROJECT_DIR"
item="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Library/LoginItems/LyricFlowLauncher.app"
bin="$item/Contents/MacOS"
mkdir -p "$bin"
cat > "$item/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$PRODUCT_BUNDLE_IDENTIFIER.MusicLauncher</string>
  <key>CFBundleName</key><string>LyricFlow Music Launcher</string>
  <key>CFBundleExecutable</key><string>LyricFlowLauncher</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>${FLUTTER_BUILD_NUMBER:-1}</string>
  <key>CFBundleShortVersionString</key><string>${FLUTTER_BUILD_NAME:-1.0}</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>$MACOSX_DEPLOYMENT_TARGET</string>
</dict></plist>
PLIST
slices=()
for arch in $ARCHS; do
  slice="$DERIVED_FILE_DIR/launcher-$arch"
  xcrun swiftc -Osize -target "$arch-apple-macosx$MACOSX_DEPLOYMENT_TARGET" \
    -sdk "$SDKROOT" Runner/MusicPlayer.swift MusicLauncher/main.swift -o "$slice"
  slices+=("$slice")
done
xcrun lipo -create "${slices[@]}" -output "$bin/LyricFlowLauncher"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$item"
