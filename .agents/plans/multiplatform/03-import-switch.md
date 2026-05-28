# 03 — Conditional Import Switch

Three source files currently start with `import raylib` (naylib). On
console targets they must instead import the bindings module from
[01-bindings-file.md](./01-bindings-file.md). We gate the import with
`when defined(ds3) or defined(psp) or defined(vita)`.

The bindings module exposes the same names/types/consts as naylib, so
**no other line in these files changes** for the import swap (the input and
resolution edits in `run.nim` are separate — [02](./02-input-and-resolution.md)).

Import path note: `idle_clicker.nim` lives in `src/`, so the bindings path
is `./bindings/raylib_console`. The files in `src/game/` are one directory
deeper, so their path is `../bindings/raylib_console`.

---

## File 1 — `src/idle_clicker.nim`

### BEFORE (line 1)

```nim
import raylib
```

### AFTER

```nim
when defined(ds3) or defined(psp) or defined(vita):
  import ./bindings/raylib_console
else:
  import raylib
```

---

## File 2 — `src/game/run.nim`

### BEFORE (line 1)

```nim
import raylib
```

### AFTER

```nim
when defined(ds3) or defined(psp) or defined(vita):
  import ../bindings/raylib_console
else:
  import raylib
```

Leave lines 2–3 (`import std/strformat`, `import ./ui_helpers`) unchanged.

---

## File 3 — `src/game/ui_helpers.nim`

### BEFORE (line 1)

```nim
import raylib
```

### AFTER

```nim
when defined(ds3) or defined(psp) or defined(vita):
  import ../bindings/raylib_console
else:
  import raylib
```

---

## Why exported symbols still flow through

`ui_helpers.nim` uses `Color`, `Rectangle`, `drawText`, `measureText`,
`drawRectangle`, `drawRectangleLines`, and color consts. All are exported
(`*`) from both naylib and the console bindings, so `run.nim`'s
`import ./ui_helpers` resolves them regardless of which raylib backend is
active. The bindings module re-exports nothing special; each file imports
its own raylib backend directly.

---

## Success criteria

- All three files have the `when/else` import block as line 1 (replacing
  the single `import raylib`).
- Desktop build is unaffected: `nimble build -d:release` still compiles
  (the `else:` branch is taken, identical to before).
- With a console define set, Nim resolves `raylib_console` instead of
  naylib. Verify Nim-level resolution with:
  `nim check -d:ds3 --path:src src/idle_clicker.nim`
  — it should get past import resolution (a later C-stage error about the
  missing console `raylib.h`/toolchain is expected and handled in
  [09-verify.md](./09-verify.md); we only need Nim symbol resolution here).
