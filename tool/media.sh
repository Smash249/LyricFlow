#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Homebrew media-control (Apple Silicon, macOS 15+), BSD-3-Clause.
sha=6d4157ae2d89e89e2e911a215b672b46d17e28ff38ee443f86c1def353af8e52
mkdir -p build/media
cd build/media
if ! echo "$sha  bottle.tar.gz" | shasum -a 256 -c - >/dev/null 2>&1; then
  curl --max-time 60 -fsSL --retry 2 -H 'Authorization: Bearer QQ==' \
    "https://ghcr.io/v2/homebrew/core/media-control/blobs/sha256:$sha" -o bottle.tar.gz
fi
echo "$sha  bottle.tar.gz" | shasum -a 256 -c -
tar -xzf bottle.tar.gz --strip-components 2
