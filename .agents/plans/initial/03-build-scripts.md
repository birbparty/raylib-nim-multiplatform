# 03 — Build Scripts

## Scripts to create

All scripts live in `scripts/` at the project root.

---

### `scripts/build_native.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
echo "Building native release..."
nimble build -d:release
echo "Done. Run with: ./idle_clicker"
```

Make executable: `chmod +x scripts/build_native.sh`

---

### `scripts/build_wasm.sh`

```bash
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
```

Make executable: `chmod +x scripts/build_wasm.sh`

---

### `scripts/run_native.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
nimble build -d:release
./idle_clicker
```

Make executable: `chmod +x scripts/run_native.sh`

---

## Success criteria

All three scripts exist, are executable (`ls -l scripts/`), and contain
no syntax errors (`bash -n scripts/build_native.sh` exits 0).
