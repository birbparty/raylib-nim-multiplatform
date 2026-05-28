# Idle Clicker — raylib-nim-multiplatform: Overview

## Goal

Port the fully working Nim + naylib idle-clicker from
`~/git/birbparty/incremental-examples/nim/` into this repository
(`raylib-nim-multiplatform/`) and add cross-platform build infrastructure
so the same source tree produces native macOS binaries **and** a
WebAssembly build (via emscripten) from one `nimble` project.

The game logic does not change. The source is already correct and tested.
The work is:
1. Wire the files into this repo with the right directory layout.
2. Adjust asset paths to match the new layout.
3. Add a `.nimble` file that supports both native and WASM targets.
4. Add build scripts for native and WASM.
5. Verify native macOS build runs.
6. Verify (or scaffold) the WASM build pipeline.

---

## Source of truth

All game source lives in:

```
~/git/birbparty/incremental-examples/nim/
  src/
    idle_clicker.nim        ← entry point (imports raylib + ./game/run)
    game/
      run.nim               ← game loop, state, update, draw
      ui_helpers.nim        ← drawCenteredText, drawUpgradeButton
  assets/                   ← coin_sheet.png (at ../../assets/ from nimble root)
  idle_clicker.nimble
  scripts/
    build_and_run.sh
    build_timed.sh
```

The asset path in `run.nim` is currently `../assets/coin_sheet.png`.
In the source repo the `assets/` directory lives at
`incremental-examples/assets/` — one level *above* the `nim/` nimble
root — which is why the path starts with `../`. In this new repo the
asset lives inside the project root (`raylib-nim-multiplatform/assets/`),
so the path changes to `assets/coin_sheet.png` (no leading `../`).
The binary's CWD at runtime is the project root in both cases.

---

## Target layout in this repo

```
raylib-nim-multiplatform/
  assets/
    coin_sheet.png          ← copy from source
  src/
    idle_clicker.nim        ← copy verbatim
    game/
      run.nim               ← copy, update CoinSheetPath constant
      ui_helpers.nim        ← copy verbatim
  idle_clicker.nimble       ← new, based on source but with task additions
  scripts/
    build_native.sh         ← nimble build -d:release
    build_wasm.sh           ← nimble build -d:emscripten -d:release
  web/
    index.html              ← minimal shell for WASM output
  .gitignore
```

---

## Platform targets

| Platform | Toolchain | Nim flag | Output |
|----------|-----------|----------|--------|
| macOS (ARM/Intel) | Nim + naylib (native) | `-d:release` | `./idle_clicker` binary |
| Web/WASM | emscripten (`emcc`) + naylib | `-d:emscripten -d:release` | `idle_clicker.js` + `.wasm` |

Linux and Windows are **not** in scope for this plan — scaffold room is
left in `scripts/` for them.

---

## What a Sonnet agent needs to do (sequenced)

See the numbered plan files:

- [01-copy-sources.md](./01-copy-sources.md) — file copy + path fix
- [02-nimble-config.md](./02-nimble-config.md) — `.nimble` file
- [03-build-scripts.md](./03-build-scripts.md) — shell build scripts
- [04-web-shell.md](./04-web-shell.md) — `web/index.html` + `config.nims` scaffold
- [05-verify-native.md](./05-verify-native.md) — build + smoke test
- [06-gitignore.md](./06-gitignore.md) — `.gitignore`
- [07-readme-and-commit.md](./07-readme-and-commit.md) — README + git commit

Execute them in order. Each file is self-contained: it says what to
create/run and what success looks like.

---

## Hard constraints

- Do **not** modify the game logic (no new features, no refactors).
- Preserve `import raylib` — naylib's module is still named `raylib`.
- The only change to any source file is the `CoinSheetPath` constant in
  `run.nim` — see [01-copy-sources.md](./01-copy-sources.md).
- Use `nimble build` not raw `nim c` — nimble resolves naylib.
- Asset path must work when the binary runs from the repo root.
