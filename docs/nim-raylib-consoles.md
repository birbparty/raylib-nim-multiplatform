# Nim + raylib Cross-Compilation: Nintendo 3DS, Sony PSP, and PS Vita

A reference guide for coding agents. All URLs verified live as of May 2026.

---

## How It Works: The Core Model

Nim does not compile directly to machine code. It transpiles to C (or C++), then invokes an external C compiler to produce the final binary. This means cross-compilation is entirely about wiring Nim to the right C cross-compiler for the target platform — the same toolchain you would use for a plain C project.

The configuration lives in a `nim.cfg` file (project-local, placed alongside your `.nim` entry point). Nim resolves cross-compiler binaries using the naming pattern `$cpu.$os.$cc.exe`, for example `arm.linux.gcc.exe`. Platform-specific C flags and linker flags are passed through `--passC` and `--passL`.

The general recipe for all three consoles:

1. Build the platform's raylib port as a static `.a` library using the platform's native C toolchain.
2. Create a project-local `nim.cfg` pointing Nim at that toolchain.
3. Add `--passC` flags for the raylib and SDK include paths.
4. Add `--passL` flags for the raylib static lib and all required SDK stub libraries.
5. Run `nim c --cpu:<arch> --os:linux -d:release mygame.nim`.
6. Run the platform's post-build packaging tools on the resulting ELF.

---

## Nim Raylib Bindings

The recommended Nim binding for raylib is **naylib**. The older `nimraylib_now` is archived and points to naylib as its successor.

- **naylib** — `https://github.com/planetis-m/naylib`
  Install: `nimble install naylib`
  Targets: Windows, Linux, macOS, Web, Android (desktop/standard platforms only out of the box)

Neither naylib nor any other Nim raylib binding officially supports PSP, Vita, or 3DS yet. For console targets you have two options:

- **Raw `{.importc.}` pragmas** — write your own thin Nim bindings against the console raylib port's C header. This is minimal and reliable.
- **Adapt naylib** — naylib uses NimScript for its build system, which is extensible. Fork or patch its `config.nims` to add a console build target, and its existing proc signatures will work without changes because the underlying C API is identical across all raylib ports.

---

## Global `nim.cfg` Settings for All Console Targets

These settings apply to every console target and should always be present:

```ini
gc = "arc"               # or orc — required, no GC on console bare-metal
-d:useMalloc             # use C malloc instead of Nim's default allocator
-d:nimAllocPagesViaMalloc  # avoids mmap, which is unavailable on all three platforms
-d:noSignalHandler       # no POSIX signals on any of these platforms
--opt:size               # keeps binary footprint small
noSignalHandler
```

Never use the default GC (`refc`) on these targets. It relies on `mmap` for page allocation, which is not available on PSP, 3DS, or Vita.

---

## Nintendo 3DS

### Architecture

- CPU: ARM11 MPCore (ARMv6K), single-core used for userland
- Float ABI: hard-float (`-mfloat-abi=hard`)
- Output format: `.3dsx` (homebrew) or `.cia` (installable title)

### Toolchain

devkitARM, provided by devkitPro. This is the only officially supported toolchain for 3DS homebrew. Do not substitute a generic `arm-linux-gnueabihf` or similar — the 3DS linker spec (`3dsx.specs`) and libctru ABI require the exact devkitARM build.

Install via the devkitPro pacman wrapper:

```sh
dkp-pacman -S 3ds-dev
```

This installs devkitARM and libctru into `/opt/devkitpro/`.

The cross-compiler binary is: `/opt/devkitpro/devkitARM/bin/arm-none-eabi-gcc`

### Raylib Port

**Nintendo-Raylib** — `https://github.com/Gota7/Nintendo-Raylib` — branch `3ds`

This is a community fork of raylib targeting Nintendo platforms. Build the library from the `3ds` branch using the devkitARM Makefile. The output is `libraylib.a`, placed in the repo's `lib/` directory.

### `nim.cfg`

```ini
# nintendo3ds.nim.cfg  (place alongside your .nim entry point)

arm.linux.gcc.path      = "/opt/devkitpro/devkitARM/bin"
arm.linux.gcc.exe       = "arm-none-eabi-gcc"
arm.linux.gcc.linkerexe = "arm-none-eabi-gcc"

cpu = "arm"
os  = "linux"
gc  = "arc"
-d:useMalloc
-d:nimAllocPagesViaMalloc
-d:noSignalHandler

# Architecture flags (from devkitPro's 3DS build system)
--passC:"-specs=3dsx.specs"
--passC:"-march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft"
--passC:"-I/opt/devkitpro/libctru/include"
--passC:"-I/path/to/Nintendo-Raylib/src"

# Linker
--passL:"-specs=3dsx.specs"
--passL:"-L/opt/devkitpro/libctru/lib -lctru"
--passL:"-L/path/to/Nintendo-Raylib/lib -lraylib"
--passL:"-lm"
```

### Compile Command

```sh
nim c --cpu:arm --os:linux -d:release mygame.nim
```

### Post-Build Packaging

The output is a bare ELF. Package it into a `.3dsx` using devkitARM's tooling:

```sh
3dsxtool mygame.elf mygame.3dsx
```

For `.cia` builds (installable titles), use `makerom` and a banner — see the devkitPro 3DS examples repository.

### Key References

| Resource | URL |
|---|---|
| devkitPro — Getting Started | `https://devkitpro.org/wiki/Getting_Started` |
| libctru (3DS userland library) | `https://github.com/devkitPro/libctru` |
| devkitPro 3DS examples | `https://github.com/devkitPro/3ds-examples` |
| Nintendo-Raylib (3ds branch) | `https://github.com/Gota7/Nintendo-Raylib/tree/3ds` |
| Nim cross-compilation docs | `https://nim-lang.org/docs/nimc.html#cross-compilation` |
| Real nim.cfg for 3DS (Pixie issue #189) | `https://github.com/treeform/pixie/issues/189` |

### Known Issues

- The Nintendo-Raylib port is not actively maintained and targets an older raylib version (~4.x). Newer raylib APIs may not be present.
- 3DS userland has a default stack of 256 KB. You may need `--stackSize:65536` or manual stack configuration in your libctru applet init.
- Nim's `int` is 64-bit on the host but 32-bit on ARM. Use `int32`/`uint32` explicitly for any code that touches bit widths, or use the `-d:nimIntSize4` define. This was the source of the bug fixed in the Pixie #189 issue above.

---

## Sony PSP

### Architecture

- CPU: MIPS R4000 (Allegrex), 32-bit MIPS
- Float: hardware FPU with VFPU extension
- Output format: `EBOOT.PBP`

### Toolchain

PSPDEV — `https://github.com/pspdev/pspdev`

An actively maintained open-source PSP SDK. Provides `psp-gcc` (MIPS cross-compiler), `psp-cmake`, the PSPSDK stub libraries, and a pacman-based package manager for ported libraries.

Install on Linux/macOS:

```sh
# See https://pspdev.github.io for current install instructions
export PSPDEV=/usr/local/pspdev
export PATH=$PATH:$PSPDEV/bin
```

The cross-compiler binary is: `/usr/local/pspdev/bin/psp-gcc`

Nim's default `nim.cfg` already has a `mips.linux.gcc.linkerexe = "mips-openwrt-linux-gcc"` stub — you must override this in your project `nim.cfg` to point at `psp-gcc` instead.

### Raylib Port

Two options, in order of preference:

1. **Official PSPDEV package** (preferred) — raylib was added to the PSPDEV package manager. Install with:
   ```sh
   psp-pacman -S psp-raylib
   ```
   This installs headers to `$PSPDEV/psp/include/raylib.h` and the static lib to `$PSPDEV/psp/lib/libraylib.a`.

2. **raylib4Psp** — `https://github.com/raylib4Consoles/raylib4Psp`
   Manual build using the repo's Makefile and PSPDEV toolchain. Use this if you need a specific raylib version or need to patch the port.

### `nim.cfg`

```ini
# psp.nim.cfg  (place alongside your .nim entry point)

mips.linux.gcc.path      = "/usr/local/pspdev/bin"
mips.linux.gcc.exe       = "psp-gcc"
mips.linux.gcc.linkerexe = "psp-gcc"

cpu = "mips"
os  = "linux"
gc  = "arc"
-d:useMalloc
-d:nimAllocPagesViaMalloc
-d:noSignalHandler

--passC:"-I/usr/local/pspdev/psp/include"
--passL:"-L/usr/local/pspdev/psp/lib"
--passL:"-lraylib"
--passL:"-lGL -lglut -lpspgu -lpspge -lpspdisplay"
--passL:"-lpspctrl -lpspaudio -lpsppower -lpsprtc"
--passL:"-lm"
```

### Compile Command

```sh
nim c --cpu:mips --os:linux -d:release mygame.nim
```

### Post-Build Packaging

The output is a MIPS ELF. Package it into `EBOOT.PBP`:

```sh
psp-fixup-imports mygame.elf
mksfo "My Game" PARAM.SFO
pack-pbp EBOOT.PBP PARAM.SFO NULL NULL NULL NULL NULL mygame.elf NULL
```

Alternatively, use `psp-cmake` with `create_pbp_file()` in your `CMakeLists.txt` — this is the canonical PSPDEV CMake workflow and handles the above automatically. You can drive Nim's C output into this pipeline by using `--compileOnly` to emit C sources, then including them in a CMake project.

For official firmware compatibility, add the PRX signing flags:

```sh
psp-cmake -DBUILD_PRX=1 -DENC_PRX=1 ..
```

### Key References

| Resource | URL |
|---|---|
| PSPDEV official site & install | `https://pspdev.github.io` |
| PSPDEV tips & tricks (CMake, PRX) | `https://pspdev.github.io/tips_tricks.html` |
| PSPSDK (stub libs, libGU, libGUM) | `https://github.com/pspdev/pspsdk` |
| raylib4Psp | `https://github.com/raylib4Consoles/raylib4Psp` |
| PSPDEV releases (raylib package added) | `https://github.com/pspdev/pspdev/releases` |
| Nim cross-compilation docs | `https://nim-lang.org/docs/nimc.html#cross-compilation` |
| Nim default nim.cfg (mips stub) | `https://github.com/nim-lang/Nim/blob/devel/config/nim.cfg` |

### Known Issues

- Nim's `mips` target assumes a Linux-like POSIX environment. The PSP is not Linux. You must disable anything that touches POSIX file descriptors, signals, or threads at the Nim stdlib level. Use `--noMain` if your entry point conflicts with PSPSDK's `main`.
- The PSP Allegrex is a MIPS32 R4000 with a non-standard VFPU. The `psp-gcc` compiler knows this; do not pass generic `-mfloat-abi` flags that would override it.
- 32-bit MIPS: same `int` width caveats as 3DS. Use sized integer types.

---

## Sony PS Vita

### Architecture

- CPU: ARM Cortex-A9 (ARMv7-A), quad-core (2 cores available to homebrew)
- Float ABI: hard-float via VFPv3/NEON
- Output format: `.vpk` (homebrew package), installed via VitaShell

### Toolchain

VitaSDK — `https://vitasdk.org`

The standard open-source Vita homebrew toolchain. Provides `arm-vita-eabi-gcc`, a CMake toolchain file, and `vdpm` for installing ported libraries. The compiler ABI (`arm-vita-eabi`) is distinct from standard `arm-linux-gnueabihf` — the Vita OS (Orbis-derived) uses a custom userland.

Install:

```sh
git clone https://github.com/vitasdk/vdpm
cd vdpm && ./bootstrap-vitasdk.sh
export VITASDK=/usr/local/vitasdk
export PATH=$VITASDK/bin:$PATH
```

The cross-compiler binary is: `/usr/local/vitasdk/bin/arm-vita-eabi-gcc`

### Raylib Port

**raylib4Vita** — `https://github.com/psp2dev/raylib4Vita`

Maintained by the psp2dev community. Targets vitasdk and has been updated through raylib 4.2.0. Build with the vitasdk CMake toolchain:

```sh
git clone https://github.com/psp2dev/raylib4Vita
cd raylib4Vita
mkdir build && cd build
cmake .. -DCMAKE_TOOLCHAIN_FILE=$VITASDK/share/vita.toolchain.cmake
make && make install
```

This installs `libraylib.a` and `raylib.h` into the vitasdk sysroot.

### `nim.cfg`

```ini
# vita.nim.cfg  (place alongside your .nim entry point)

arm.linux.gcc.path      = "/usr/local/vitasdk/bin"
arm.linux.gcc.exe       = "arm-vita-eabi-gcc"
arm.linux.gcc.linkerexe = "arm-vita-eabi-gcc"

cpu = "arm"
os  = "linux"
gc  = "arc"
-d:useMalloc
-d:nimAllocPagesViaMalloc
-d:noSignalHandler

--passC:"-I/usr/local/vitasdk/arm-vita-eabi/include"
--passL:"-L/usr/local/vitasdk/arm-vita-eabi/lib"
--passL:"-lraylib"
# Core Vita stub libraries required by raylib4Vita
--passL:"-lSceDisplay_stub -lSceGxm_stub -lSceSysmodule_stub"
--passL:"-lSceCtrl_stub -lSceAudio_stub -lScePower_stub"
--passL:"-lSceCommonDialog_stub -lSceAppMgr_stub"
--passL:"-lm"
```

### Compile Command

```sh
nim c --cpu:arm --os:linux -d:release mygame.nim
```

### Post-Build Packaging

The Vita requires a multi-step packaging pipeline. The raw ELF must be processed through vitasdk tools before it can run:

```sh
# 1. Convert ELF to Vita ELF
vita-elf-create mygame.elf mygame.velf

# 2. Sign as a self-contained executable
vita-make-fself mygame.velf eboot.bin

# 3. Create a SFO metadata file
vita-mksfoex -s TITLE_ID=XXXX00001 "My Game" param.sfo

# 4. Bundle into a .vpk for VitaShell
zip -j mygame.vpk eboot.bin param.sfo
```

In practice, using CMake with the vitasdk toolchain file automates steps 1–4 via the `vita_create_vpk` CMake function. As with PSP, you can drive Nim-generated C sources into this CMake pipeline using `--compileOnly`.

### Key References

| Resource | URL |
|---|---|
| VitaSDK official site & install | `https://vitasdk.org` |
| VitaSDK API docs | `https://docs.vitasdk.org` |
| VitaSDK samples | `https://github.com/vitasdk/samples` |
| raylib4Vita | `https://github.com/psp2dev/raylib4Vita` |
| Nim cross-compilation docs | `https://nim-lang.org/docs/nimc.html#cross-compilation` |

### Known Issues

- The Vita uses `arm-vita-eabi`, not `arm-linux-gnueabihf`. The ABI suffix matters. Nim will resolve `arm.linux.gcc` — the `linux` OS label is a Nim-side approximation; it does not mean the target is Linux.
- vitasdk's GCC is ARMv7-A; do not pass `-march=armv6k` (which is the 3DS flag). Let the toolchain default apply.
- raylib4Vita targets raylib 4.2.0. If you need a newer raylib API, you will need to port the delta yourself or wait for an upstream update.
- The stub library list in `--passL` must exactly match what raylib4Vita links against. Check `raylib4Vita/src/CMakeLists.txt` for the authoritative list if linker errors occur.

---

## Cross-Platform Strategy for a Coding Agent

When generating or modifying code for this setup, apply these rules:

**File layout:**
```
project/
  mygame.nim          # entry point
  mygame.nim.cfg      # or separate per-platform configs selected at build time
  bindings/
    raylib.nim        # manual {.importc.} bindings or adapted naylib
  lib/
    3ds/libraylib.a
    psp/libraylib.a
    vita/libraylib.a
```

**Conditional compilation in Nim source:**
```nim
when defined(nintendoswitch):    # Nim built-in
  discard
elif defined(psp):               # custom -d:psp flag
  discard
elif defined(vita):              # custom -d:vita flag
  discard
elif defined(ds3):               # custom -d:ds3 flag
  discard
```

Pass the custom define at compile time: `nim c -d:vita ...`

**Memory management checklist (agent must verify for every PR):**
- `--gc:arc` or `--gc:orc` is set
- `-d:useMalloc` is set
- `-d:nimAllocPagesViaMalloc` is set
- No `alloc`/`dealloc` wrappers that call `mmap` directly
- No `Thread` or `spawn` (threading model differs per platform; treat as single-threaded unless you have confirmed SDK support)

**Integer width discipline:**
- All three targets are 32-bit address spaces. Nim's `int` on a 64-bit host is 64 bits but will be 32 bits on target. Use `int32`, `uint32`, `cint`, `cuint` for any value crossing the C FFI boundary.

---

## Summary Table

| Platform | CPU | Toolchain | Raylib Port | Nim `cpu` | Nim `os` | Output |
|---|---|---|---|---|---|---|
| Nintendo 3DS | ARMv6K | devkitARM (`arm-none-eabi-gcc`) | Nintendo-Raylib (3ds branch) | `arm` | `linux` | `.3dsx` / `.cia` |
| Sony PSP | MIPS32 R4000 | PSPDEV (`psp-gcc`) | psp-raylib (pspdev pkg) or raylib4Psp | `mips` | `linux` | `EBOOT.PBP` |
| Sony PS Vita | ARMv7-A | VitaSDK (`arm-vita-eabi-gcc`) | raylib4Vita | `arm` | `linux` | `.vpk` |

All three platforms require: `--gc:arc`, `-d:useMalloc`, `-d:nimAllocPagesViaMalloc`, `-d:noSignalHandler`.
