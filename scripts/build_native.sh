#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo "Building native release..."
nimble build -d:release
echo "Done. Run with: ./idle_clicker"
