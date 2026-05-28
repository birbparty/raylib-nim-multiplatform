# 02 — Resolution & Input Changes in `run.nim`

Two edits to `src/game/run.nim`. Both use `when defined(...)`. The import
change is separate — see [03-import-switch.md](./03-import-switch.md).

---

## Edit A — Compile-time window resolution

The current constants (lines 6–7) are fixed at 800×600. Each console has a
different native screen size. Make `WindowW`/`WindowH` conditional.

NOTE: the on-screen layout (button rectangles at fixed coords) is tuned for
800×600 and will overflow smaller console screens — that is a known
cosmetic limitation, **out of scope** for this plan. We only set the window
to the correct native size so the framebuffer/init matches the hardware.
Do not rescale the layout.

`WindowW`/`WindowH` are currently the first two members of the big `const`
block (lines 5–7), which then continues with `TitleY`, `ClickButton`, etc.
**`when` is NOT valid directly inside a `const` section** (verified: Nim
errors `identifier expected, but got 'keyword when'`). So we must pull these
two constants OUT into their own `when`-gated `const` blocks placed ABOVE
the existing block. The existing block keeps all its other members.

### BEFORE (exact, lines 5–18 — only the head shown; keep the rest)

```nim
const
  WindowW*: int32 = 800
  WindowH*: int32 = 600

  TitleY:    int32 = 30
  CurrencyY: int32 = 90
  PassiveY:  int32 = 140
```

### AFTER

Remove the `WindowW*`/`WindowH*` lines from the big `const` block, and add
this `when` block immediately before it:

```nim
when defined(ds3):
  const
    WindowW*: int32 = 400
    WindowH*: int32 = 240
elif defined(psp):
  const
    WindowW*: int32 = 480
    WindowH*: int32 = 272
elif defined(vita):
  const
    WindowW*: int32 = 960
    WindowH*: int32 = 544
else:
  const
    WindowW*: int32 = 800
    WindowH*: int32 = 600

const
  TitleY:    int32 = 30
  CurrencyY: int32 = 90
  PassiveY:  int32 = 140
```

i.e. the big `const` block now begins at `TitleY` (the `WindowW`/`WindowH`
pair has moved up into the `when`). Everything from `TitleY` downward
(`ClickCostInit`, `ClickButton`, `CoinFrames`, `CoinDest`, ...) is
unchanged. The two window constants remain exported (`*`) so
`idle_clicker.nim`'s `initWindow(WindowW, WindowH, ...)` still resolves.

---

## Edit B — Console input block in `update`

The current input lives at the end of `proc update` (lines 69–84). It reads
the mouse. We wrap it so console targets read the gamepad instead.

The three game actions are factored to the same effect as the mouse
branches, so the upgrade-affordability checks are preserved.

### BEFORE (exact, lines 69–84)

```nim
  let mouse = getMousePosition()
  if isMouseButtonPressed(MouseButton.Left):
    if checkCollisionPointRec(mouse, ClickButton):
      g.animPlaying = true
      g.animFrame = 0
      g.animTimer = 0.0
    elif checkCollisionPointRec(mouse, ClickUpgrade) and
         g.currency >= int64(g.clickCost):
      g.currency -= int64(g.clickCost)
      g.clickPower += 1
      g.clickCost = nextCost(g.clickCost)
    elif checkCollisionPointRec(mouse, PassiveUpgrade) and
         g.currency >= int64(g.passiveCost):
      g.currency -= int64(g.passiveCost)
      g.passiveRate += 1
      g.passiveCost = nextCost(g.passiveCost)
```

### AFTER

```nim
  # --- Input: gamepad on consoles, mouse on desktop ---
  var doClick = false      # trigger the coin click animation
  var doClickUp = false    # buy "Click Power"
  var doPassiveUp = false  # buy "Passive Income"

  # Use SYMBOLIC enum names only (raylib's real ordinals are 5/6/7/8, not
  # the 1/2/3/4 some docs list — names keep this correct regardless).
  when defined(ds3):
    # Nintendo 3DS (physical layout: A=right, B=bottom, Y=left):
    #   B (RightFaceDown)  -> click
    #   Y (RightFaceLeft)  -> Click Power
    #   A (RightFaceRight) -> Passive Income
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceDown):  doClick = true
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceLeft):  doClickUp = true
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceRight): doPassiveUp = true
  elif defined(psp) or defined(vita):
    # PSP / PS Vita:
    #   Cross  (RightFaceDown)  -> click
    #   Square (RightFaceLeft)  -> Click Power
    #   Circle (RightFaceRight) -> Passive Income
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceDown):  doClick = true
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceLeft):  doClickUp = true
    if isGamepadButtonPressed(0'i32, GamepadButton.RightFaceRight): doPassiveUp = true
  else:
    # Desktop: mouse hit-testing (original behavior).
    let mouse = getMousePosition()
    if isMouseButtonPressed(MouseButton.Left):
      if checkCollisionPointRec(mouse, ClickButton):
        doClick = true
      elif checkCollisionPointRec(mouse, ClickUpgrade):
        doClickUp = true
      elif checkCollisionPointRec(mouse, PassiveUpgrade):
        doPassiveUp = true

  if doClick:
    g.animPlaying = true
    g.animFrame = 0
    g.animTimer = 0.0
  if doClickUp and g.currency >= int64(g.clickCost):
    g.currency -= int64(g.clickCost)
    g.clickPower += 1
    g.clickCost = nextCost(g.clickCost)
  if doPassiveUp and g.currency >= int64(g.passiveCost):
    g.currency -= int64(g.passiveCost)
    g.passiveRate += 1
    g.passiveCost = nextCost(g.passiveCost)
```

### Behavioral equivalence check (desktop)

Original mouse code used `if/elif/elif` so at most one action per frame.
The refactor preserves this on desktop because the `else:` branch sets at
most one flag (the mouse branches are still `elif`-chained inside it). The
affordability guards (`g.currency >= ...`) moved into the final `if`
blocks, identical to before. On console, multiple physical buttons could
in principle be pressed in one frame and set multiple flags — that is
acceptable and the natural console behavior; each action independently
checks affordability.

---

---

## Edit C — Compile-time asset path

`run.nim` loads `"assets/coin_sheet.png"` (the `CoinSheetPath` constant,
line 24). On macOS/WASM a relative path resolves from the working directory
(the repo root). On consoles:
- **3DS**: assets must live in a RomFS bundle; the C runtime exposes them
  at `romfs:/`. The `3dsxtool --romfs` flag packages a local directory as
  RomFS (see [07-build-scripts.md](./07-build-scripts.md)).
- **PS Vita**: VPK contents are accessible at `app0:` after installation.
- **PSP**: PSPSDK's crt0 sets the working directory to the game folder on
  the memory stick, so `"assets/coin_sheet.png"` resolves correctly AS LONG
  AS the `assets/` directory is distributed alongside `EBOOT.PBP` (the
  build script handles this — see [07](./07-build-scripts.md)).

### BEFORE (line 24, exact)

```nim
  CoinSheetPath          = "assets/coin_sheet.png"
```

### AFTER

The `CoinSheetPath` constant is inside the big `const` block, which does
not allow `when` inline. Pull it out into its own `when`-gated block
placed immediately BEFORE the existing big `const` block (just like Edit A
did for `WindowW`/`WindowH`):

```nim
when defined(ds3):
  const CoinSheetPath = "romfs:/assets/coin_sheet.png"
elif defined(vita):
  const CoinSheetPath = "app0:assets/coin_sheet.png"
else:
  const CoinSheetPath = "assets/coin_sheet.png"
```

Remove the `CoinSheetPath` line from the big `const` block after adding
the `when` block above it.

---

## Success criteria

- `src/game/run.nim` contains the conditional `const` resolution block
  (Edit A), the `CoinSheetPath` conditional (Edit C), and the new input
  block (Edit B).
- On desktop (no console define) the game compiles and plays identically:
  clicking the coin animates, clicking each upgrade buys when affordable.
  The asset path remains `"assets/coin_sheet.png"` for desktop.
- 3DS input mapping: B (`RightFaceDown`) = click, Y (`RightFaceLeft`) =
  Click Power, A (`RightFaceRight`) = Passive Income.
- PSP/Vita input mapping: Cross (`RightFaceDown`) = click, Square
  (`RightFaceLeft`) = Click Power, Circle (`RightFaceRight`) = Passive
  Income.
- `GamepadButton.RightFaceRight` / `RightFaceLeft` / `RightFaceDown` and
  `MouseButton.Left` all resolve — they exist in both naylib and the
  console bindings ([01-bindings-file.md](./01-bindings-file.md)).
- `isGamepadButtonPressed` takes `(int32, GamepadButton)` in both modules,
  so `0'i32` is the correct first argument.
