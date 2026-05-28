# 04 — `config.nims` Console Branches

`config.nims` already configures the emscripten target with
`when defined(emscripten):`. We add `elif` branches for `ds3`, `psp`,
`vita`.

## Why the settings go in `config.nims` (not only the cfg files)

Nim auto-loads `config.nims` for the project. It does **not** auto-load a
file named `nim_3ds.cfg` (Nim only auto-reads `nim.cfg`,
`idle_clicker.nim.cfg`, or `config.nims`). So `config.nims` is where the
cpu/os/gc/define switches must live to take effect automatically when a
console define is passed.

The `nim_*.cfg` files ([05-nim-cfg-files.md](./05-nim-cfg-files.md)) hold
the **toolchain paths and passC/passL flags** that depend on where the user
installed each SDK. The build scripts ([07](./07-build-scripts.md)) feed
the right cfg file to Nim explicitly via `nim c ... --config:nim_3ds.cfg`
(actually via the build-script-managed copy described in 05/07). The split
keeps user-specific absolute paths out of `config.nims`.

## Full new `config.nims`

Replace the entire contents of `config.nims` with:

```nim
when defined(emscripten):
  # Emscripten target: wasm32, OpenGL ES2, emcc as the C compiler.
  switch("os", "linux")
  switch("cpu", "wasm32")
  switch("cc", "clang")
  switch("clang.exe", "emcc")
  switch("clang.linkerexe", "emcc")
  switch("define", "GraphicsApiOpenGlEs2")
  # Output goes to web/ next to index.html.
  switch("out", "web/idle_clicker.js")
  # Embed assets at build time for WASM (emscripten preload-file).
  switch("passL", "--preload-file assets")
  switch("passL", "--shell-file web/index.html")

elif defined(ds3):
  # Nintendo 3DS: ARMv6K via devkitARM. Toolchain paths + passC/passL
  # live in nim_3ds.cfg (selected by scripts/build_3ds.sh).
  switch("cpu", "arm")
  switch("os", "linux")
  switch("mm", "arc")
  switch("threads", "off")
  switch("define", "useMalloc")
  switch("define", "nimAllocPagesViaMalloc")
  switch("define", "noSignalHandler")
  switch("opt", "size")

elif defined(psp):
  # Sony PSP: MIPS32 R4000 via PSPDEV. Toolchain paths in nim_psp.cfg.
  switch("cpu", "mips")
  switch("os", "linux")
  switch("mm", "arc")
  switch("threads", "off")
  switch("define", "useMalloc")
  switch("define", "nimAllocPagesViaMalloc")
  switch("define", "noSignalHandler")
  switch("opt", "size")

elif defined(vita):
  # Sony PS Vita: ARMv7-A via VitaSDK. Toolchain paths in nim_vita.cfg.
  switch("cpu", "arm")
  switch("os", "linux")
  switch("mm", "arc")
  switch("threads", "off")
  switch("define", "useMalloc")
  switch("define", "nimAllocPagesViaMalloc")
  switch("define", "noSignalHandler")
  switch("opt", "size")
```

## Notes

- `switch("mm", "arc")` is the current Nim spelling of `--gc:arc` /
  `--mm:arc`. The reference doc writes `gc = "arc"`; in a `config.nims`
  the `switch("mm", "arc")` form is correct and equivalent for ARC.
- `switch("threads", "off")` is REQUIRED. Nim >= 2.0 defaults threads ON;
  these consoles are single-threaded (the reference doc's checklist says
  "No `Thread` or `spawn`"). Leaving threads on pulls pthread symbols the
  SDKs don't provide → link failure.
- Do not put absolute toolchain paths here — they belong in the
  per-platform cfg files so each user can set their own install location.
- The macOS/native build matches none of these branches, so it is
  completely unaffected.
- VERIFIED: `config.nims` IS applied to a direct `nim c -d:ds3
  src/idle_clicker.nim` (not just `nimble build`). Test: a config.nims
  with `switch("cpu","arm")` under `when defined(ds3)` makes a host
  `nim c -d:ds3` fail the C pointer-size static assert (4 vs 8 bytes),
  proving `cpu=arm` took effect. So the build scripts' raw `nim c` calls
  pick up these switches.

## Success criteria

- `config.nims` contains the four branches (emscripten + 3 consoles).
- `nimble build -d:release` (native macOS) still works — none of the new
  branches fire.
- `nim dump -d:ds3 src/idle_clicker.nim 2>&1 | grep -i "cpu\|arm"` (or
  simply attempting a console build) shows cpu=arm is applied.
