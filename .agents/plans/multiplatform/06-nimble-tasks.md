# 06 — Nimble Tasks

Add three console build tasks to `idle_clicker.nimble`. They delegate to
the build scripts ([07-build-scripts.md](./07-build-scripts.md)) so the
`nim.cfg` copy/cleanup wiring lives in one place.

## Current `idle_clicker.nimble` (tasks section)

```nim
# Tasks
task buildNative, "Build native release binary":
  exec "nimble build -d:release"

task buildWasm, "Build WebAssembly release":
  exec "nimble build -d:emscripten -d:release"

task runNative, "Build and run native":
  exec "nimble build -d:release && ./idle_clicker"
```

## After — append these three tasks

Add the following immediately after the existing `runNative` task (keep
everything above unchanged):

```nim
task build3ds, "Build Nintendo 3DS (.3dsx) release":
  exec "bash scripts/build_3ds.sh"

task buildPsp, "Build Sony PSP (EBOOT.PBP) release":
  exec "bash scripts/build_psp.sh"

task buildVita, "Build Sony PS Vita (.vpk) release":
  exec "bash scripts/build_vita.sh"
```

## Underlying Nim compile commands (for reference)

The scripts each copy the right cfg to `nim.cfg`, then run the compile.
The core compile commands they wrap are exactly:

```sh
nim c -d:ds3  -d:release src/idle_clicker.nim   # 3DS
nim c -d:psp  -d:release src/idle_clicker.nim   # PSP
nim c -d:vita -d:release src/idle_clicker.nim   # Vita
```

(`config.nims` supplies `--cpu`/`--os`/`--mm:arc`/the `-d:useMalloc` etc.
for each define, so they are not repeated on the command line. The cfg file
copied to `nim.cfg` supplies toolchain paths and link flags.)

## Why delegate to scripts instead of inlining `nim c`

The cfg-copy step (`cp nim_3ds.cfg nim.cfg` ... `rm -f nim.cfg`) and the
post-build packaging (`3dsxtool`, `pack-pbp`, `vita-make-fself`, ...) are
multi-step and need cleanup on failure. Keeping them in the shell scripts
avoids duplicating that logic in nimble's NimScript. The nimble tasks are
thin entry points so `nimble build3ds` works as the documented interface.

## Success criteria

- `idle_clicker.nimble` has `build3ds`, `buildPsp`, `buildVita` tasks.
- `nimble tasks` lists all six tasks (3 existing + 3 new).
- The existing `nim >= 2.0.0` / `naylib >= 5.0.0` requires lines are
  unchanged. (naylib stays a dependency: it is still used for the native +
  WASM builds. Console builds never import it.)
