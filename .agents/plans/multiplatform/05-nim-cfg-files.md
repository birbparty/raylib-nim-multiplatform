# 05 — Per-Platform `nim_*.cfg` Files

Create three files at the **project root**: `nim_3ds.cfg`, `nim_psp.cfg`,
`nim_vita.cfg`. They hold the toolchain binary paths and the
`--passC`/`--passL` flags for each console's raylib port + SDK.

## How these get loaded (important)

Nim does NOT auto-load a file called `nim_3ds.cfg`. Nim only auto-reads
`nim.cfg`, `idle_clicker.nim.cfg`, or `config.nims`. So the build scripts
([07-build-scripts.md](./07-build-scripts.md)) **copy** the chosen file to
`nim.cfg` immediately before invoking Nim, and remove it afterward:

```sh
cp nim_3ds.cfg nim.cfg
nim c -d:ds3 -d:release src/idle_clicker.nim
rm -f nim.cfg
```

This keeps the cpu/os/gc switches in `config.nims` (auto-loaded, see
[04](./04-config-nims.md)) and the user-path-dependent flags in the cfg
file that the script wires in. `config.nims` runs in addition to `nim.cfg`,
so both apply. **`nim.cfg` must be git-ignored** — add `nim.cfg` to
`.gitignore` (it is a transient build artifact).

## PLACEHOLDER PATHS — the user must edit these

Each cfg below contains absolute paths to SDKs and raylib ports. The
**default install locations** from the reference doc are used. Two paths
cannot have a sane default because they point at where the user cloned/
built a raylib port — these are marked `### EDIT ###`. If the user used the
package-manager raylib (PSP's `psp-pacman -S psp-raylib`, Vita's `vdpm`
install), the include/lib are already inside the SDK sysroot and no edit is
needed; the `### EDIT ###` lines are only for manual port builds.

---

## `nim_3ds.cfg`

Source: `docs/nim-raylib-consoles.md` "Nintendo 3DS → nim.cfg".

```ini
# nim_3ds.cfg — Nintendo 3DS (devkitARM + Nintendo-Raylib)
# Copied to nim.cfg by scripts/build_3ds.sh.

arm.linux.gcc.path      = "/opt/devkitpro/devkitARM/bin"
arm.linux.gcc.exe       = "arm-none-eabi-gcc"
arm.linux.gcc.linkerexe = "arm-none-eabi-gcc"

# Architecture flags (from devkitPro's 3DS build system)
--passC:"-specs=3dsx.specs"
--passC:"-march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft"
--passC:"-I/opt/devkitpro/libctru/include"
### EDIT ### path to your Nintendo-Raylib checkout's src dir:
--passC:"-I/opt/devkitpro/portlibs/3ds/Nintendo-Raylib/src"

# Linker
--passL:"-specs=3dsx.specs"
--passL:"-L/opt/devkitpro/libctru/lib -lctru"
### EDIT ### path to your Nintendo-Raylib checkout's lib dir:
--passL:"-L/opt/devkitpro/portlibs/3ds/Nintendo-Raylib/lib -lraylib"
--passL:"-lm"
```

Note: cpu/os/gc/defines/opt come from `config.nims` `elif defined(ds3)`.

---

## `nim_psp.cfg`

Source: `docs/nim-raylib-consoles.md` "Sony PSP → nim.cfg". This overrides
Nim's built-in `mips.linux.gcc.linkerexe` stub (which points at
`mips-openwrt-linux-gcc`) to use `psp-gcc`.

```ini
# nim_psp.cfg — Sony PSP (PSPDEV + psp-raylib)
# Copied to nim.cfg by scripts/build_psp.sh.

mips.linux.gcc.path      = "/usr/local/pspdev/bin"
mips.linux.gcc.exe       = "psp-gcc"
mips.linux.gcc.linkerexe = "psp-gcc"

# psp-raylib installed via `psp-pacman -S psp-raylib` lands here:
--passC:"-I/usr/local/pspdev/psp/include"
--passL:"-L/usr/local/pspdev/psp/lib"
--passL:"-lraylib"
--passL:"-lGL -lglut -lpspgu -lpspge -lpspdisplay"
--passL:"-lpspctrl -lpspaudio -lpsppower -lpsprtc"
--passL:"-lm"

# If you hit a "multiple definition of `main'" or duplicate-entry-point
# link error, PSPSDK already provides a `main`/module-start. Uncomment to
# stop Nim from emitting its own C main (reference doc, PSP Known Issues):
# --noMain:on
```

Note: cpu/os/gc/defines/opt come from `config.nims` `elif defined(psp)`.

---

## `nim_vita.cfg`

Source: `docs/nim-raylib-consoles.md` "Sony PS Vita → nim.cfg".

```ini
# nim_vita.cfg — Sony PS Vita (VitaSDK + raylib4Vita)
# Copied to nim.cfg by scripts/build_vita.sh.

arm.linux.gcc.path      = "/usr/local/vitasdk/bin"
arm.linux.gcc.exe       = "arm-vita-eabi-gcc"
arm.linux.gcc.linkerexe = "arm-vita-eabi-gcc"

# raylib4Vita installed into the vitasdk sysroot:
--passC:"-I/usr/local/vitasdk/arm-vita-eabi/include"
--passL:"-L/usr/local/vitasdk/arm-vita-eabi/lib"
--passL:"-lraylib"
# Core Vita stub libraries required by raylib4Vita.
# If you get undefined-reference linker errors, the authoritative list is
# in raylib4Vita/src/CMakeLists.txt — add the missing -lSce*_stub here.
--passL:"-lSceDisplay_stub -lSceGxm_stub -lSceSysmodule_stub"
--passL:"-lSceCtrl_stub -lSceAudio_stub -lScePower_stub"
--passL:"-lSceCommonDialog_stub -lSceAppMgr_stub"
--passL:"-lm"
```

Note: cpu/os/gc/defines/opt come from `config.nims` `elif defined(vita)`.

---

## `.gitignore` update

`nim.cfg` is a transient build artifact (written by the build scripts, removed on exit). It must not be committed. `.gitignore` at the project root already exists — `nim.cfg` is added there as part of the `.gitignore` edit in this repo (see the actual `.gitignore` file for the current state). If you are following this plan step-by-step and `nim.cfg` is not yet in `.gitignore`, append this line:

```
nim.cfg
```

Verify: `grep nim.cfg .gitignore` should print `nim.cfg`.

## Success criteria

- Three files exist at project root: `nim_3ds.cfg`, `nim_psp.cfg`,
  `nim_vita.cfg`, with the contents above.
- `nim.cfg` appears in `.gitignore`.
- The `### EDIT ###` lines are clearly marked so the user knows which
  paths to localize.
