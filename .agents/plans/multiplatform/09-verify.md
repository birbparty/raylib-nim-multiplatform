# 09 — Verification

Two verification tiers: (A) what the agent can always check (Nim-level
correctness + macOS), and (B) the full console link/package, which only
succeeds if the user has installed the toolchains ([08](./08-toolchain-prereqs.md)).

---

## A. Always-runnable checks (no console SDK needed)

### A1. macOS native still works (regression gate)

```sh
cd ~/git/raylib-nim-multiplatform
nimble build -d:release
nimble runNative   # opens the window; close it to exit
```

Success: build exits 0, `./idle_clicker` exists, the game runs with mouse
input exactly as before (coin animates on click; upgrades buy when
affordable). This proves the import swap and the input refactor did not
break the desktop path. Do NOT try to verify the window headlessly — a
clean build + binary presence is the automated criterion; the play-test is
the user's.

### A2. Console builds reach the C/link stage (Nim compiles cleanly)

For each console define, confirm Nim symbol resolution and codegen succeed,
i.e. the build only fails (if it fails) at the C compile/link stage due to a
missing toolchain or missing port lib — never a Nim error.

```sh
nimble build3ds   # or buildPsp / buildVita
```

Interpret the result:
- **Toolchain absent** (typical CI/dev machine): the script's guard prints
  `Error: 3dsxtool not found ...` (or pack-pbp / vita-make-fself) and exits
  1 BEFORE invoking Nim. This is a PASS for the agent's scope — wiring is
  correct, prerequisites simply aren't installed.
- **Toolchain present but port lib missing:** Nim transpiles to C, then the
  cross-gcc errors with `cannot find -lraylib` or a missing `raylib.h`.
  This is also acceptable for the agent's scope (port not built) — but it
  proves Nim codegen succeeded.
- **Nim compile error** (undeclared identifier, type mismatch, bad import
  path): this is a FAIL the agent must fix — it means the bindings
  ([01](./01-bindings-file.md)), import swap ([03](./03-import-switch.md)),
  or input/resolution edits ([02](./02-input-and-resolution.md)) are wrong.

To force Nim-only checking without the toolchain guard (useful to isolate
Nim errors from missing tools):

```sh
cp nim_3ds.cfg nim.cfg
nim check -d:ds3 -d:release src/idle_clicker.nim ; rm -f nim.cfg
```

A `nim check` that passes (ignoring C-header/link warnings) confirms the
Nim layer is correct for that target. Repeat with `nim_psp.cfg -d:psp` and
`nim_vita.cfg -d:vita`.

---

## B. Full console build (requires the user's toolchains)

Run only on a machine with the SDK + raylib port installed
([08](./08-toolchain-prereqs.md)). Success = the output artifact exists:

| Target | Command           | Output artifact (project root)   |
|--------|-------------------|----------------------------------|
| 3DS    | `nimble build3ds` | `idle_clicker.3dsx`              |
| PSP    | `nimble buildPsp` | `EBOOT.PBP`                      |
| Vita   | `nimble buildVita`| `idle_clicker.vpk`               |

Check with e.g. `ls -l idle_clicker.3dsx`. Running on real hardware /
emulator (Citra, PPSSPP, Vita3K) is the user's manual step.

---

## C. 3DS button-mapping caveat (must verify on hardware/emulator)

The 3DS A/B assignment is the one value this plan could not verify from
source. The plan encodes the task's spec:

- **B** → `RightFaceRight` → trigger click
- **Y** → `RightFaceLeft` → buy Click Power
- **A** → `RightFaceDown` → buy Passive Income

When testing on Citra or a 3DS: confirm pressing **A** buys *Passive
Income* and **B** triggers the *coin click*. If they are swapped (some 3DS
raylib ports map face buttons by physical position rather than the
PlayStation-derived enum), exchange the `RightFaceDown` and
`RightFaceRight` constants in the `when defined(ds3):` block of
`src/game/run.nim` ([02](./02-input-and-resolution.md), Edit B) and rebuild.
PSP/Vita mappings follow raylib's standard PlayStation enum and do not need
this caveat.

---

## D. Final checklist

- [ ] `nimble build -d:release` (macOS) exits 0; binary present.
- [ ] `src/bindings/raylib_console.nim` exists; `nim check -d:ds3` Nim-clean.
- [ ] All 3 source files have the `when/else` import block.
- [ ] `run.nim` has conditional resolution + the console input block.
- [ ] `config.nims` has the 3 console `elif` branches.
- [ ] `nim_3ds.cfg`, `nim_psp.cfg`, `nim_vita.cfg` exist at root.
- [ ] `nim.cfg` is git-ignored.
- [ ] 3 build scripts exist, executable, `bash -n` clean.
- [ ] `nimble tasks` shows build3ds / buildPsp / buildVita.
- [ ] Each console build either produces its artifact (SDK present) or
      fails only at the toolchain/link stage (SDK absent) — never a Nim
      error.
