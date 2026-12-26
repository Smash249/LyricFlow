#!/bin/bash
set -euo pipefail
cd "$PROJECT_DIR/.."
bash tool/media.sh
dest="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/Media"
mkdir -p "$dest"/{bin,lib/media-control,Frameworks}
# Homebrew ships read-only files. Allow incremental builds to replace the embedded copy.
chmod -R u+w "$dest"
cp tool/Media-LICENSE.txt "$dest/"
cp build/media/bin/media-control "$dest/bin/"
cp build/media/lib/media-control/mediaremote-adapter.pl "$dest/lib/media-control/"
framework=MediaRemoteAdapter.framework
ditto "build/media/Frameworks/$framework" "$dest/Frameworks/$framework"
codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$dest/Frameworks/$framework"
bash tool/embed-launcher.sh
