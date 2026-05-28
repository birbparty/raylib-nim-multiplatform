# Multiplatform Console Port — Overview

## Goal

Extend the existing Nim + raylib idle-clicker so the **same source tree**
compiles and runs on four targets:

1. **macOS** (native) — already works via naylib; this plan formalizes it.
2. **Nintendo 3DS** — `.3dsx` via devkitARM + Nintendo-Raylib.
3. **Sony PSP** — `EBOOT.PBP` via PSPDEV + psp-raylib.
4. **Sony PS Vita** — `.vpk` via VitaSDK + raylib4Vita.

The game logic is unchanged except for: (a) compile-time window
resolution, (b) a console gamepad input block that replaces the mouse
input block, and (c) a compile-time asset path for console filesystems
(`romfs:/` on 3DS, `app0:` on Vita; unchanged on PSP and desktop).
Desktop behavior is byte-for-byte identical.

## Authoritative reference

`docs/nim-raylib-consoles.md` is the source of truth for toolchains,
nim.cfg contents, compile commands, and packaging steps. Every console
detail in this plan derives from it.

## Strategy (the two key decisions)

**Bindings:** naylib does NOT support PSP/3DS/Vita. We do NOT fork
naylib. Instead we add a thin hand-written bindings module
`src/bindings/raylib_console.nim` that uses raw `{.importc.}` against the
console raylib port's `raylib.h`. Its public Nim names and signatures
**exactly match naylib's**, so the rest of the codebase swaps
`import raylib` ↔ `import ./bindings/raylib_console` transparently via
`when defined(...)`. See [01-bindings-file.md](./01-bindings-file.md).

**Input:** NO abstract input layer. Inside `run.nim`'s `update` proc we
add `when defined(ds3): ... elif defined(psp) or defined(vita): ...
else: <existing mouse code>`. See [02-input-and-resolution.md](./02-input-and-resolution.md).

## Platform table

| Platform | define | CPU | OS  | Toolchain (`*-gcc`)        | Raylib port        | Resolution | Output       |
|----------|--------|-----|-----|----------------------------|--------------------|------------|--------------|
| macOS    | (none) | host| host| naylib via nimble          | naylib             | 800×600    | `./idle_clicker` |
| 3DS      | `ds3`  | arm | linux | `arm-none-eabi-gcc`      | Nintendo-Raylib    | 400×240    | `.3dsx`      |
| PSP      | `psp`  | mips| linux | `psp-gcc`               | psp-raylib         | 480×272    | `EBOOT.PBP`  |
| Vita     | `vita` | arm | linux | `arm-vita-eabi-gcc`     | raylib4Vita        | 960×544    | `.vpk`       |

All three console targets require: `gc:arc`, `-d:useMalloc`,
`-d:nimAllocPagesViaMalloc`, `-d:noSignalHandler`, `--opt:size`.

## Button mappings (final, authoritative)

raylib gamepad enum (PlayStation naming, used by all ports). IMPORTANT:
always reference these by SYMBOLIC NAME, never by integer literal. The real
raylib C ordinals are `RightFaceUp=5 (Triangle/Y)`,
`RightFaceRight=6 (Circle/B)`, `RightFaceDown=7 (Cross/A)`,
`RightFaceLeft=8 (Square/X)` — verified against raylib's header and naylib's
enum. (The original task brief listed 1/2/3/4; those numbers are WRONG for
raylib. The code is correct because it uses names, so do NOT "fix" the code
to use raw integers.)

| Action            | 3DS button → enum          | PSP/Vita button → enum          |
|-------------------|----------------------------|---------------------------------|
| Trigger coin click| **B** → `RightFaceDown`    | **Cross (X)** → `RightFaceDown` |
| Buy Click Power   | **Y** → `RightFaceLeft`    | **Square** → `RightFaceLeft`    |
| Buy Passive Income| **A** → `RightFaceRight`   | **Circle** → `RightFaceRight`   |

Nintendo physical layout: A=right face, B=bottom face, Y=left face.
raylib's PlayStation-style enum maps position to name: right=`RightFaceRight`,
bottom=`RightFaceDown`, left=`RightFaceLeft`. Gamepad index is `0` on all
targets. See the hardware-verify note in [09-verify.md](./09-verify.md).

## Files this plan creates or edits

Created:
- `src/bindings/raylib_console.nim` (new) — [01](./01-bindings-file.md)
- `nim_3ds.cfg`, `nim_psp.cfg`, `nim_vita.cfg` (new, project root) — [05](./05-nim-cfg-files.md)
- `scripts/build_3ds.sh`, `scripts/build_psp.sh`, `scripts/build_vita.sh` (new) — [07](./07-build-scripts.md)

Edited:
- `src/game/run.nim` — resolution + asset path + input — [02](./02-input-and-resolution.md), import — [03](./03-import-switch.md)
- `src/idle_clicker.nim` — import — [03](./03-import-switch.md)
- `src/game/ui_helpers.nim` — import — [03](./03-import-switch.md)
- `config.nims` — console branches — [04](./04-config-nims.md)
- `idle_clicker.nimble` — build tasks — [06](./06-nimble-tasks.md)
- `.gitignore` — add `nim.cfg` and console build artifacts — [05](./05-nim-cfg-files.md)

Reference-only (no agent action, document for the user):
- Toolchain prerequisites — [08](./08-toolchain-prereqs.md)

## Sequencing (execute in this order)

1. [01-bindings-file.md](./01-bindings-file.md) — create the bindings module.
2. [03-import-switch.md](./03-import-switch.md) — conditional imports in the 3 source files.
3. [02-input-and-resolution.md](./02-input-and-resolution.md) — resolution + input blocks in `run.nim`.
4. [04-config-nims.md](./04-config-nims.md) — `config.nims` console branches.
5. [05-nim-cfg-files.md](./05-nim-cfg-files.md) — the three `nim_*.cfg` files.
6. [06-nimble-tasks.md](./06-nimble-tasks.md) — nimble tasks.
7. [07-build-scripts.md](./07-build-scripts.md) — build scripts.
8. [09-verify.md](./09-verify.md) — verify each target.

Steps 1–3 are coupled (the import swap and bindings must agree); do them
together and confirm the macOS build still compiles before touching
config. Steps 4–7 are console wiring and don't affect the macOS build.

## Hard constraints

- **Do not change game logic.** The currency/upgrade math, animation,
  and draw layout are untouched. Only resolution constants and the input
  block change in `run.nim`.
- **Bindings names MUST equal naylib names.** If a name or signature
  drifts, the `else:` (desktop) branch and the console branch will not
  both compile against the same call sites. See [01](./01-bindings-file.md).
- The Sonnet agent **does not install toolchains** and **does not build
  the raylib ports**. Those are user prerequisites ([08](./08-toolchain-prereqs.md)).
  The agent's console "build" success criterion is that `nimble build3ds`
  etc. either compiles (if the toolchain is present) or fails *only* with
  a missing-toolchain/missing-lib error — never a Nim compile error.
- macOS must keep working exactly as before (`nimble runNative`).
