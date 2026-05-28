#!/usr/bin/env bash
# Requires emscripten (emcc) to be active in PATH.
# Install: https://emscripten.org/docs/getting_started/downloads.html
# Then: source ~/emsdk/emsdk_env.sh
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v emcc &>/dev/null; then
  echo "Error: emcc not found. Activate emscripten first:" >&2
  echo "  source ~/emsdk/emsdk_env.sh" >&2
  exit 1
fi

echo "Building WASM release..."
nimble build -d:emscripten -d:release
echo "Done. Output in web/. Serve with: python3 -m http.server -d web"
