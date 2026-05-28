# 07 — README and Initial Commit

## Step 1: Create README.md

Write `~/git/raylib-nim-multiplatform/README.md`:

```markdown
# Idle Clicker — Nim + naylib (multiplatform)

A minimal idle clicker built with [naylib](https://github.com/planetis-m/naylib),
the Nim wrapper for [raylib](https://www.raylib.com/). Click the green square
to earn currency; buy upgrades to increase click yield or passive income.

Ported from [birbparty/incremental-examples](https://github.com/birbparty/incremental-examples).

## Prerequisites

- Nim >= 2.0 + nimble (install via `brew install nim` on macOS)
- Xcode Command Line Tools (naylib compiles raylib C source locally)

## Build — macOS (native)

```bash
nimble install -d          # install deps (compiles raylib ~2 min first time)
nimble build -d:release    # build the binary
./idle_clicker             # run
```

Or use the convenience scripts:

```bash
bash scripts/build_native.sh   # build only
bash scripts/run_native.sh     # build and run
```

## Build — WebAssembly (scaffold)

Full WASM support requires emscripten and a main-loop adaptation (see
`config.nims` for the compiler flags scaffold). Not yet active.

## Controls

Left-click. That's all.
```

## Step 2: Commit everything

From the project root:

```bash
cd ~/git/raylib-nim-multiplatform
git add \
  assets/coin_sheet.png \
  src/idle_clicker.nim \
  src/game/run.nim \
  src/game/ui_helpers.nim \
  idle_clicker.nimble \
  config.nims \
  scripts/build_native.sh \
  scripts/build_wasm.sh \
  scripts/run_native.sh \
  web/index.html \
  .gitignore \
  README.md \
  .agents/plans/initial/

git commit -m "Port idle clicker from incremental-examples; add multiplatform build scaffold"
```

## Success criteria

- `git status` is clean after the commit.
- `git log --oneline` shows the new commit on top of the initial commit.
