# 04 — Web Shell and WASM Config Scaffold

## What to create

Two files scaffold the WebAssembly build path. Neither affects the
native build. Neither requires emscripten to be installed.

---

### `web/index.html`

The minimal HTML shell for the WASM build. Create it at
`~/git/raylib-nim-multiplatform/web/index.html`:

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Idle Clicker</title>
  <style>
    body {
      margin: 0;
      background: #1a1a1a;
      display: flex;
      justify-content: center;
      align-items: center;
      height: 100vh;
    }
    canvas { display: block; }
  </style>
</head>
<body>
  <canvas id="canvas"></canvas>
  <!-- emscripten-generated loader; path matches nimble WASM output -->
  <script src="idle_clicker.js"></script>
</body>
</html>
```

---

### `config.nims` (WASM build config scaffold)

Create `~/git/raylib-nim-multiplatform/config.nims`. This file is a
NimScript config that nimble picks up automatically. It provides the
emscripten compiler flags required by naylib for a WASM build.

**IMPORTANT:** This file uses a `when defined(emscripten):` guard so it
has zero effect on native builds — it only activates when
`-d:emscripten` is passed.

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
```

---

## WASM limitations (do not implement, just be aware)

The native game loop in `run.nim` uses `while not windowShouldClose()`.
This **blocks** in a browser and hangs the tab. A correct emscripten
build requires replacing the loop body with `emscriptenSetMainLoop` from
naylib. **This is out of scope for this plan** — the WASM scaffold is
infrastructure-ready, but activating it requires modifying the game loop,
which is explicitly out of scope.

The `config.nims` above is the correct starting point. A future task
can add the `when defined(emscripten)` main-loop branch to `run.nim`.

---

## Success criteria

- `web/index.html` exists.
- `config.nims` exists at the project root.
- `nimble build -d:release` (native) still exits 0 — `config.nims`
  must not break the native build.
- Verify: `grep "emscripten" config.nims` shows the `when` guard.
