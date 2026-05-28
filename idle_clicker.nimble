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
