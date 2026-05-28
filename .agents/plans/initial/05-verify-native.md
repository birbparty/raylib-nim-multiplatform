# 05 — Verify Native Build

## What to run

From the project root (`~/git/raylib-nim-multiplatform/`):

```bash
cd ~/git/raylib-nim-multiplatform
nimble install -d          # fetch naylib (first time only; compiles raylib C src — ~2 min)
nimble build -d:release    # build the binary
```

## Success criteria

1. `nimble install -d` exits 0.
2. `nimble build -d:release` exits 0.
3. The binary `./idle_clicker` exists at the project root.
4. `file ./idle_clicker` shows: Mach-O 64-bit executable arm64 (or x86_64 on Intel Mac).

## If the build fails

**Missing naylib:** `nimble install -d` should fetch it. If nimble
can't resolve it, run `nimble refresh` first.

**Wrong asset path:** If the game window opens but shows a blank/black
click button (no coin sprite), the `CoinSheetPath` in `run.nim` is
wrong. Open `src/game/run.nim`, verify line containing `CoinSheetPath`
reads exactly `"assets/coin_sheet.png"`, and rebuild.

**Compilation errors in `run.nim` or `ui_helpers.nim`:** These files
are copied verbatim from a working project. If there are errors, check
that:
- `import raylib` is at the top of each file.
- No stray characters were introduced during copy.

## DO NOT run the binary in the agent

The game opens a window — it cannot be verified headlessly. After
`nimble build -d:release` exits 0 and `./idle_clicker` exists, the
build step is complete. Record in the task/bead that the binary was
produced and the build exited 0.
