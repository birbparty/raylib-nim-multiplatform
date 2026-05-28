# 02 — Nimble Configuration

## What to create

Write the file `~/git/raylib-nim-multiplatform/idle_clicker.nimble` with
this exact content:

```nim
# Package
version     = "0.1.0"
author      = "birbparty"
description = "Idle clicker — Nim + naylib, multiplatform build"
license     = "MIT"
srcDir      = "src"
bin         = @["idle_clicker"]

# Dependencies
requires "nim >= 2.0.0"
requires "naylib >= 5.0.0"

# Tasks
task buildNative, "Build native release binary":
  exec "nimble build -d:release"

task buildWasm, "Build WebAssembly release":
  exec "nimble build -d:emscripten -d:release"

task runNative, "Build and run native":
  exec "nimble build -d:release && ./idle_clicker"
```

## Notes

- `srcDir = "src"` tells nimble where to look for `idle_clicker.nim`.
- `bin = @["idle_clicker"]` tells nimble to produce the `idle_clicker`
  binary at the project root.
- **Do NOT name a task `run`** — nimble has a built-in `run` command
  that conflicts. Use `runNative` instead.
- The `buildWasm` task is a scaffold — it will only work once
  emscripten is installed and a `config.nims` is in place (see
  [04-web-shell.md](./04-web-shell.md)). It will fail gracefully on
  machines without emscripten.
- The `exec "nimble build ..."` inside a task spawns a child nimble
  process. This is fragile but acceptable for these helper tasks.
  Prefer running `nimble build -d:release` directly in practice.
- Do not add any other deps. The game uses only `naylib` + stdlib.

## Success criteria

Running `nimble tasks` from the project root should list:
- `buildNative`
- `buildWasm`
- `runNative`

(There may also be built-in nimble tasks in the output — that's fine.)
