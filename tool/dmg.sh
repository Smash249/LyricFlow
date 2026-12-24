#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app="${1:-build/macos/Build/Products/Release/LyricFlow.app}"
out="${2:-$PWD/LyricFlow.dmg}"
vol="LyricFlow"
stage="$(mktemp -d /tmp/lyricflow-dmg.XXXXXX)"
rw="$(mktemp /tmp/lyricflow-rw.XXXXXX).dmg"
mount="/Volumes/$vol"

cleanup() {
  if [[ -d "$mount" ]]; then
    hdiutil detach "$mount" -quiet || hdiutil detach "$mount" -force -quiet || true
  fi
  rm -rf "$stage" "$rw"
}
trap cleanup EXIT

hide() {
  local path
  for path in "$@"; do
    [[ -e "$path" ]] || continue
    chflags hidden "$path" || true
    SetFile -a V "$path" 2>/dev/null || true
  done
}

if [[ ! -d "$app" ]]; then
  echo "missing app: $app" >&2
  exit 1
fi

mkdir -p "$stage/.background"
swift tool/dmg-background.swift "$stage/.background/background.png"
ditto "$app" "$stage/LyricFlow.app"
ln -s /Applications "$stage/Applications"
hide "$stage/.background"
find "$stage" -name '.DS_Store' -delete

hdiutil create -volname "$vol" -srcfolder "$stage" -ov -format UDRW -fs HFS+ "$rw" >/dev/null
if [[ -d "$mount" ]]; then
  hdiutil detach "$mount" -quiet || hdiutil detach "$mount" -force -quiet
fi
hdiutil attach "$rw" -readwrite -noverify -noautoopen >/dev/null

for _ in {1..20}; do
  [[ -d "$mount/LyricFlow.app" ]] && break
  sleep 0.2
done

hide "$mount/.background" "$mount/.fseventsd" "$mount/.Trashes" "$mount/.DS_Store"

osascript <<EOF
tell application "Finder"
  tell disk "$vol"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {240, 120, 900, 548}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 128
    set text size of viewOptions to 13
    set background picture of viewOptions to file ".background:background.png"
    set position of item "LyricFlow.app" of container window to {160, 200}
    set position of item "Applications" of container window to {500, 200}
    -- Keep helper folders outside the window, matching typical installer DMGs.
    repeat with hiddenName in {".background", ".fseventsd", ".DS_Store", ".Trashes", ".VolumeIcon.icns"}
      try
        set position of item hiddenName of container window to {120, 1200}
      end try
    end repeat
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
EOF

hide "$mount/.background" "$mount/.fseventsd" "$mount/.Trashes" "$mount/.DS_Store"
sync
hdiutil detach "$mount" -quiet
rm -f "$out"
hdiutil convert "$rw" -format UDZO -imagekey zlib-level=9 -o "$out" >/dev/null
echo "$out"
