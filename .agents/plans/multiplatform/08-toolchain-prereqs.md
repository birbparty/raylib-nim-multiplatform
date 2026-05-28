# 08 — Toolchain Prerequisites (reference only)

**The Sonnet agent does NOT perform these installs.** This file documents
what the *user* must have in place before any console build will link.
Without these, the build scripts in [07](./07-build-scripts.md) exit early
with a clear toolchain-missing message — which is the expected, correct
behavior on a machine that hasn't installed the SDKs.

All details derive from `docs/nim-raylib-consoles.md`.

---

## Common

- **Nim 2.x** and **nimble** (already required for native/WASM).
- The console raylib ports must be built/installed *before* the link step;
  Nim only produces C and invokes the cross-gcc — it does not build the
  port.

---

## Nintendo 3DS

1. Install devkitPro + devkitARM + libctru:
   ```sh
   dkp-pacman -S 3ds-dev
   ```
   Installs into `/opt/devkitpro/` (devkitARM at
   `/opt/devkitpro/devkitARM/bin/arm-none-eabi-gcc`).
2. Add devkitPro tools to PATH (provides `3dsxtool`):
   ```sh
   export DEVKITPRO=/opt/devkitpro
   export PATH=$PATH:$DEVKITPRO/tools/bin:$DEVKITPRO/devkitARM/bin
   ```
3. Build **Nintendo-Raylib** (branch `3ds`) into `libraylib.a`:
   `https://github.com/Gota7/Nintendo-Raylib/tree/3ds` — build with the
   devkitARM Makefile; output `libraylib.a` goes in the repo's `lib/`.
4. Edit the `### EDIT ###` include/lib paths in `nim_3ds.cfg` to point at
   that checkout.
- Caveat: Nintendo-Raylib tracks raylib ~4.x and is not actively
  maintained. The subset this game uses is old/stable enough to be present.

---

## Sony PSP

1. Install **PSPDEV** (`https://pspdev.github.io`):
   ```sh
   export PSPDEV=/usr/local/pspdev
   export PATH=$PATH:$PSPDEV/bin
   ```
   Provides `psp-gcc`, `psp-fixup-imports`, `mksfo`, `pack-pbp`.
2. Install the raylib port (preferred — package manager):
   ```sh
   psp-pacman -S psp-raylib
   ```
   Lands headers at `$PSPDEV/psp/include/raylib.h` and lib at
   `$PSPDEV/psp/lib/libraylib.a` — matching `nim_psp.cfg` defaults (no edit
   needed). Alternative manual port: raylib4Psp
   (`https://github.com/raylib4Consoles/raylib4Psp`).
- Caveat: Nim's default `nim.cfg` ships a `mips.linux.gcc.linkerexe` stub
  pointing at `mips-openwrt-linux-gcc`; `nim_psp.cfg` overrides it to
  `psp-gcc`. That override is already in the cfg.
- Caveat (entry point): PSPSDK provides its own `main`/module-start. If
  the link fails with a duplicate `main`, uncomment `--noMain:on` in
  `nim_psp.cfg` (reference doc, PSP Known Issues). It is left off by
  default because the psp-raylib package may already wrap the entry point.

---

## Sony PS Vita

1. Install **VitaSDK** via vdpm (`https://vitasdk.org`):
   ```sh
   git clone https://github.com/vitasdk/vdpm
   cd vdpm && ./bootstrap-vitasdk.sh
   export VITASDK=/usr/local/vitasdk
   export PATH=$VITASDK/bin:$PATH
   ```
   Provides `arm-vita-eabi-gcc`, `vita-elf-create`, `vita-make-fself`,
   `vita-mksfoex`.
2. Build/install **raylib4Vita** into the sysroot:
   ```sh
   git clone https://github.com/psp2dev/raylib4Vita
   cd raylib4Vita && mkdir build && cd build
   cmake .. -DCMAKE_TOOLCHAIN_FILE=$VITASDK/share/vita.toolchain.cmake
   make && make install
   ```
   Installs `libraylib.a` + `raylib.h` into the vitasdk sysroot — matching
   `nim_vita.cfg` defaults (no edit needed).
- Caveat: raylib4Vita tracks raylib 4.2.0. The stub-lib list in
  `nim_vita.cfg` must match `raylib4Vita/src/CMakeLists.txt`; add any
  missing `-lSce*_stub` if you hit undefined-reference errors.

---

## Summary of required-on-PATH tools per target

| Target | cross-gcc            | packaging tools                                  |
|--------|----------------------|--------------------------------------------------|
| 3DS    | `arm-none-eabi-gcc`  | `3dsxtool`                                        |
| PSP    | `psp-gcc`            | `psp-fixup-imports`, `mksfo`, `pack-pbp`          |
| Vita   | `arm-vita-eabi-gcc`  | `vita-elf-create`, `vita-make-fself`, `vita-mksfoex`, `zip` |
