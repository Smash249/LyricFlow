#!/bin/bash
set -euo pipefail

app="${1:?Expected a path to LyricFlow.app}"
out="${2:?Expected a path to LyricFlow.pkg}"
info="$app/Contents/Info.plist"
identifier=$(plutil -extract CFBundleIdentifier raw "$info")
version=$(plutil -extract CFBundleShortVersionString raw "$info")
build=$(plutil -extract CFBundleVersion raw "$info")

# Stage only the app. Publish atomically after checking the final payload.
work=$(mktemp -d "$(dirname "$out")/.lyricflow-pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/root"
ditto "$app" "$work/root/LyricFlow.app"

# Never upgrade a matching bundle in the Flutter build directory.
components="$work/components.plist"
pkgbuild --analyze --root "$work/root" "$components"
plutil -replace 0.BundleIsRelocatable -bool false "$components"
plutil -replace 0.BundleOverwriteAction -string upgrade "$components"
pkgbuild --root "$work/root" --component-plist "$components" \
  --identifier "$identifier.pkg" --version "$version.$build" \
  --install-location /Applications "$work/LyricFlow.pkg"
tool_dir=$(cd "$(dirname "$0")" && pwd)
swift "$tool_dir/installer/resources.swift" "$work/Resources" "$tool_dir/../docs/logo.png" "$version"
# Keep productbuild's inferred architectures, choices and package metadata.
productbuild --synthesize --package "$work/LyricFlow.pkg" "$work/base.xml"
sed "/<installer-gui-script /r $tool_dir/installer/branding.xml" "$work/base.xml" > "$work/Distribution.xml"
productbuild --distribution "$work/Distribution.xml" --resources "$work/Resources" \
  --package-path "$work" "$work/Installer.pkg"

pkgutil --expand-full "$work/Installer.pkg" "$work/expanded"
grep -q '<title>LyricFlow</title>' "$work/expanded/Distribution"
for resource in "$work/Resources/"*.png "$work/Resources/"*.lproj/*.rtf; do
  test -s "$work/expanded/Resources/${resource#"$work/Resources/"}"
done
component="$work/expanded/LyricFlow.pkg"
grep -q 'install-location="/Applications"' "$component/PackageInfo"
grep -q 'relocatable="false"' "$component/PackageInfo"
launcher="$component/Payload/LyricFlow.app/Contents/Library/LoginItems/LyricFlowLauncher.app"
test -x "$launcher/Contents/MacOS/LyricFlowLauncher"
test "$(plutil -extract CFBundleIdentifier raw "$launcher/Contents/Info.plist")" = "$identifier.MusicLauncher"
codesign --verify --deep --strict "$component/Payload/LyricFlow.app"
mv -f "$work/Installer.pkg" "$out"
