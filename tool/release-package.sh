#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Re-running a GitHub workflow retains its run number and version.
run="${GITHUB_RUN_NUMBER:?Missing workflow run number}"
[[ "$run" =~ ^[1-9][0-9]*$ ]] || exit 1
base=$(awk '$1 == "version:" {print $2; exit}' pubspec.yaml)
if [[ ! "$base" =~ ^([0-9]+\.[0-9]+)\.([0-9]+)\+([0-9]+)$ ]]; then
  echo "Expected version: major.minor.patch+build in pubspec.yaml" >&2
  exit 1
fi
version="${BASH_REMATCH[1]}.$((BASH_REMATCH[2] + run))"
build=$((BASH_REMATCH[3] + run))
make package BUILD_NAME="$version" BUILD_NUMBER="$build"

info=build/macos/Build/Products/Release/LyricFlow.app/Contents/Info.plist
test "$(plutil -extract CFBundleShortVersionString raw "$info")" = "$version"
test "$(plutil -extract CFBundleVersion raw "$info")" = "$build"
mkdir -p build/release
cp LyricFlow.pkg build/release/
cd build/release
shasum -a 256 LyricFlow.pkg > LyricFlow.pkg.sha256
shasum -a 256 -c LyricFlow.pkg.sha256
echo "version=$version" >> "${GITHUB_OUTPUT:?Missing workflow output path}"
