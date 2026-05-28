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
