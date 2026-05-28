# 01 — Console Bindings Module

Create a new file: `src/bindings/raylib_console.nim`.

## Why this exists

naylib (the `raylib` module) does not support PSP/3DS/Vita. This module
hand-binds the **small subset** of raylib the game actually uses, with
raw `{.importc.}` against the console raylib port's `raylib.h`. On console
targets the game imports this instead of naylib (see
[03-import-switch.md](./03-import-switch.md)).

## The non-negotiable rule

**Every public name and signature here MUST match naylib exactly**, because
the same call sites in `run.nim` / `ui_helpers.nim` compile against both
this module (console) and naylib (desktop). The naylib names were verified
against the installed naylib source. Key facts that drive the file:

- naylib's `setTargetFps` is the Nim name; the C symbol is `SetTargetFPS`.
- These naylib procs take a Nim `string` and convert to `cstring`
  internally, so we must do the same (wrapper proc + `Impl` importc):
  `initWindow`, `loadTexture`, `drawText`, `measureText`.
- `drawRectangleLines(rec, lineThick, color)` → C `DrawRectangleLinesEx`.
- `drawTexture(tex, source, dest, origin, rotation, tint)` → C `DrawTexturePro`.
- All other procs map by uppercasing to the obvious C name.
- Structs use `{.importc, header.}` so raylib.h supplies the real ABI
  layout (these are passed/returned by value across FFI).
- raylib colors (`RAYWHITE`, etc.) are **C macros, not linkable symbols** —
  they cannot be `importc`'d. Define them as Nim `Color` consts with the
  exact RGBA values from raylib.h.
- Enum values: naylib's `GamepadButton`/`MouseButton` use the real raylib
  ordinals (`Unknown=0`, `LeftFaceUp=1` .. `LeftFaceLeft=4`,
  `RightFaceUp=5`, `RightFaceRight=6`, `RightFaceDown=7`, `RightFaceLeft=8`;
  `MouseButton.Left=0`). We mirror them by declaration order (no holes).

## Full file content

Create `src/bindings/raylib_console.nim` with EXACTLY this content:

```nim
## Thin raylib bindings for console targets (3DS / PSP / Vita).
##
## Public names and signatures intentionally mirror naylib so that the
## game source can `import` either this module or naylib unchanged.
## Only the subset of raylib used by the idle clicker is bound here.
##
## Do NOT use on desktop — desktop uses naylib (the `raylib` module).

# ---------------------------------------------------------------------------
# Types — imported from raylib.h so the C struct layout is authoritative.
# ---------------------------------------------------------------------------

type
  Vector2* {.importc: "Vector2", header: "raylib.h", bycopy.} = object
    x*: float32
    y*: float32

  Color* {.importc: "Color", header: "raylib.h", bycopy.} = object
    r*: uint8
    g*: uint8
    b*: uint8
    a*: uint8

  Rectangle* {.importc: "Rectangle", header: "raylib.h", bycopy.} = object
    x*: float32
    y*: float32
    width*: float32
    height*: float32

  Texture* {.importc: "Texture2D", header: "raylib.h", bycopy.} = object
    id*: uint32
    width*: int32
    height*: int32
    mipmaps*: int32
    format*: int32

  Texture2D* = Texture

  MouseButton* {.size: sizeof(int32).} = enum
    Left        ## 0
    Right       ## 1
    Middle      ## 2
    Side        ## 3
    Extra       ## 4
    Forward     ## 5
    Back        ## 6

  GamepadButton* {.size: sizeof(int32).} = enum
    Unknown        ## 0
    LeftFaceUp     ## 1
    LeftFaceRight  ## 2
    LeftFaceDown   ## 3
    LeftFaceLeft   ## 4
    RightFaceUp    ## 5  (Triangle / Y)  -- NOTE ordinal below
    RightFaceRight ## 6  (Circle / B)
    RightFaceDown  ## 7  (Cross / A)
    RightFaceLeft  ## 8  (Square / X)

# IMPORTANT: raylib's C GamepadButton enum is:
#   GAMEPAD_BUTTON_UNKNOWN=0, LEFT_FACE_UP=1, LEFT_FACE_RIGHT=2,
#   LEFT_FACE_DOWN=3, LEFT_FACE_LEFT=4, RIGHT_FACE_UP=5,
#   RIGHT_FACE_RIGHT=6, RIGHT_FACE_DOWN=7, RIGHT_FACE_LEFT=8.
# The Nim enum above lines up 0..8 by declaration order (no holes), so the
# ordinals equal the C values and {.size: sizeof(int32).} makes the ABI
# match. This is the SAME ordering naylib uses (verified against the
# installed naylib source), so the desktop and console enums are
# value-identical — the input code in run.nim is binding-agnostic.

# ---------------------------------------------------------------------------
# Color constants (raylib.h macros — must be Nim consts, cannot be importc'd)
# Values copied verbatim from raylib.h.
# ---------------------------------------------------------------------------

const
  LightGray* = Color(r: 200, g: 200, b: 200, a: 255)
  DarkGray*  = Color(r: 80,  g: 80,  b: 80,  a: 255)
  Green*     = Color(r: 0,   g: 228, b: 48,  a: 255)
  DarkGreen* = Color(r: 0,   g: 117, b: 44,  a: 255)
  SkyBlue*   = Color(r: 102, g: 191, b: 255, a: 255)
  Red*       = Color(r: 230, g: 41,  b: 55,  a: 255)
  White*     = Color(r: 255, g: 255, b: 255, a: 255)
  Black*     = Color(r: 0,   g: 0,   b: 0,   a: 255)
  RayWhite*  = Color(r: 245, g: 245, b: 245, a: 255)

# ---------------------------------------------------------------------------
# Window / lifecycle
# ---------------------------------------------------------------------------

proc initWindowImpl(width, height: int32, title: cstring)
  {.importc: "InitWindow", header: "raylib.h".}
proc initWindow*(width: int32, height: int32, title: string) =
  initWindowImpl(width, height, title.cstring)

proc closeWindow*() {.importc: "CloseWindow", header: "raylib.h".}
proc windowShouldClose*(): bool {.importc: "WindowShouldClose", header: "raylib.h".}
proc setTargetFps*(fps: int32) {.importc: "SetTargetFPS", header: "raylib.h".}

# ---------------------------------------------------------------------------
# Frame / drawing
# ---------------------------------------------------------------------------

proc beginDrawing*() {.importc: "BeginDrawing", header: "raylib.h".}
proc endDrawing*() {.importc: "EndDrawing", header: "raylib.h".}
proc clearBackground*(color: Color) {.importc: "ClearBackground", header: "raylib.h".}
proc getFrameTime*(): float32 {.importc: "GetFrameTime", header: "raylib.h".}

# ---------------------------------------------------------------------------
# Shapes
# ---------------------------------------------------------------------------

proc drawRectangle*(posX, posY, width, height: int32, color: Color)
  {.importc: "DrawRectangle", header: "raylib.h".}

proc drawRectangleLines*(rec: Rectangle, lineThick: float32, color: Color)
  {.importc: "DrawRectangleLinesEx", header: "raylib.h".}

proc checkCollisionPointRec*(point: Vector2, rec: Rectangle): bool
  {.importc: "CheckCollisionPointRec", header: "raylib.h".}

# ---------------------------------------------------------------------------
# Text (string -> cstring wrappers, mirroring naylib)
# ---------------------------------------------------------------------------

proc drawTextImpl(text: cstring, posX, posY, fontSize: int32, color: Color)
  {.importc: "DrawText", header: "raylib.h".}
proc drawText*(text: string, posX, posY, fontSize: int32, color: Color) =
  drawTextImpl(text.cstring, posX, posY, fontSize, color)

proc measureTextImpl(text: cstring, fontSize: int32): int32
  {.importc: "MeasureText", header: "raylib.h".}
proc measureText*(text: string, fontSize: int32): int32 =
  measureTextImpl(text.cstring, fontSize)

# ---------------------------------------------------------------------------
# Textures
# ---------------------------------------------------------------------------

proc loadTextureImpl(fileName: cstring): Texture2D
  {.importc: "LoadTexture", header: "raylib.h".}
proc loadTexture*(fileName: string): Texture2D =
  loadTextureImpl(fileName.cstring)

proc drawTexture*(texture: Texture2D, source: Rectangle, dest: Rectangle,
                  origin: Vector2, rotation: float32, tint: Color)
  {.importc: "DrawTexturePro", header: "raylib.h".}

# ---------------------------------------------------------------------------
# Input — mouse (declared for desktop-parity; unused on console, harmless)
# ---------------------------------------------------------------------------

proc getMousePosition*(): Vector2 {.importc: "GetMousePosition", header: "raylib.h".}
proc isMouseButtonPressed*(button: MouseButton): bool
  {.importc: "IsMouseButtonPressed", header: "raylib.h".}

# ---------------------------------------------------------------------------
# Input — gamepad (used by console targets)
# ---------------------------------------------------------------------------

proc isGamepadButtonPressed*(gamepad: int32, button: GamepadButton): bool
  {.importc: "IsGamepadButtonPressed", header: "raylib.h".}
```

## Notes for the agent

- The directory `src/bindings/` does not exist yet — create it.
- Do not add procs the game does not call; the subset above is complete
  for `run.nim` + `ui_helpers.nim` + `idle_clicker.nim`.
- `getMousePosition` / `isMouseButtonPressed` are bound but only
  referenced in the desktop `else:` branch. On console they are
  declared-but-unused — harmless, and keeps the API surface identical so
  the import swap is transparent.
- Do NOT add `{.passC: "-DPLATFORM_DESKTOP".}` (or any `PLATFORM_*`
  define) to this file. The plain importc declarations need no platform
  macro, and defining `PLATFORM_DESKTOP` on a console port can actively
  misconfigure `raylib.h` (it would select desktop GL paths). Each console
  port's Makefile/CMake already sets the correct platform macro when it
  built `libraylib.a`; the Nim side must not override it.

## Success criteria

- File exists at `src/bindings/raylib_console.nim`.
- `nim check --define:ds3 src/bindings/raylib_console.nim` parses with no
  Nim *syntax/type* errors (it cannot link without the port, and may warn
  about the missing header at the C stage — that is expected and out of
  scope; we only need Nim-level correctness here). If `nim check` insists
  on the header, that is fine to defer to the full build in
  [09-verify.md](./09-verify.md).
