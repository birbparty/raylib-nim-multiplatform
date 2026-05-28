# 01 — Copy Sources and Fix Asset Path

## What to do

### Step 1: Create directories

```bash
mkdir -p /Users/punk1290/git/raylib-nim-multiplatform/src/game
mkdir -p /Users/punk1290/git/raylib-nim-multiplatform/assets
mkdir -p /Users/punk1290/git/raylib-nim-multiplatform/scripts
mkdir -p /Users/punk1290/git/raylib-nim-multiplatform/web
```

### Step 2: Copy source files (verbatim)

```bash
SRC=~/git/birbparty/incremental-examples/nim
DEST=~/git/raylib-nim-multiplatform

cp "$SRC/src/idle_clicker.nim"    "$DEST/src/idle_clicker.nim"
cp "$SRC/src/game/ui_helpers.nim" "$DEST/src/game/ui_helpers.nim"
```

### Step 3: Copy run.nim with ONE change

Copy `run.nim` but update the `CoinSheetPath` constant so it works from
the repo root (where the binary runs when invoked via `nimble run` or
`./idle_clicker` from the project root).

The source has:
```nim
CoinSheetPath = "../assets/coin_sheet.png"
```

Change it to:
```nim
CoinSheetPath = "assets/coin_sheet.png"
```

**Why:** In the source project the binary is emitted into the project
root and `../assets/` is one directory up from `src/` — but the CWD
when running is the project root, so the path resolves relative to CWD.
In this repo the layout is the same. The correct runtime-CWD path is
`"assets/coin_sheet.png"` (no leading `../`).

Verification: `grep CoinSheetPath ~/git/raylib-nim-multiplatform/src/game/run.nim`
should output: `CoinSheetPath = "assets/coin_sheet.png"`

### Step 4: Copy asset

```bash
cp ~/git/birbparty/incremental-examples/assets/coin_sheet.png \
   ~/git/raylib-nim-multiplatform/assets/coin_sheet.png
```

Verify it copied: `ls -lh ~/git/raylib-nim-multiplatform/assets/coin_sheet.png`

---

## Success criteria

- `src/idle_clicker.nim`, `src/game/run.nim`, `src/game/ui_helpers.nim` all exist.
- `assets/coin_sheet.png` exists.
- `run.nim` has `CoinSheetPath = "assets/coin_sheet.png"` (not `../assets/`).
- No other source file is modified.
