# 07 — Console Build Scripts

Create three scripts in `scripts/`. Each: (1) checks the toolchain is on
PATH, (2) copies the platform cfg to `nim.cfg`, (3) runs the Nim compile,
(4) runs the platform's packaging tools, (5) removes the transient
`nim.cfg`. Step 5 runs even on failure via `trap`.

All three follow the existing `scripts/build_native.sh` style (`set -euo
pipefail`, `cd "$(dirname "$0")/.."`).

Make each executable after creating: `chmod +x scripts/build_*.sh`.

---

## `scripts/build_3ds.sh`

```bash
#!/usr/bin/env bash
# Nintendo 3DS build: nim compile -> .elf -> 3dsxtool -> .3dsx
# Requires devkitARM + libctru on PATH (dkp-pacman -S 3ds-dev) and a built
# Nintendo-Raylib libraylib.a. See .agents/plans/multiplatform/08-toolchain-prereqs.md
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v 3dsxtool &>/dev/null; then
  echo "Error: 3dsxtool not found. Install devkitPro 3ds-dev and add" >&2
  echo "  /opt/devkitpro/tools/bin to PATH. See 08-toolchain-prereqs.md" >&2
  exit 1
fi

cleanup() { rm -f nim.cfg; }
trap cleanup EXIT

echo "Selecting 3DS toolchain config..."
cp nim_3ds.cfg nim.cfg

echo "Compiling for Nintendo 3DS..."
nim c -d:ds3 -d:release src/idle_clicker.nim

echo "Packaging .3dsx with RomFS assets..."
mkdir -p build_3ds_romfs/assets
cp assets/coin_sheet.png build_3ds_romfs/assets/
3dsxtool src/idle_clicker idle_clicker.3dsx --romfs build_3ds_romfs
rm -rf build_3ds_romfs

echo "Done. Output: idle_clicker.3dsx"
```

Notes:
- Nim's binary output for `src/idle_clicker.nim` lands at `src/idle_clicker`
  (an ELF, no extension). `3dsxtool <elf> <out.3dsx>` packages it.
- `--romfs build_3ds_romfs` bundles the assets directory into the 3dsx as
  a RomFS, accessible at `romfs:/` at runtime. The `CoinSheetPath` constant
  in `run.nim` is set to `"romfs:/assets/coin_sheet.png"` when `-d:ds3` is
  defined (see [02-input-and-resolution.md](./02-input-and-resolution.md),
  Edit C).

---

## `scripts/build_psp.sh`

```bash
#!/usr/bin/env bash
# Sony PSP build: nim compile -> .elf -> fixup/sfo/pbp -> EBOOT.PBP
# Requires PSPDEV (psp-gcc, pack-pbp, mksfo) on PATH and psp-raylib
# installed (psp-pacman -S psp-raylib). See 08-toolchain-prereqs.md
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v pack-pbp &>/dev/null; then
  echo "Error: pack-pbp not found. Install PSPDEV and set" >&2
  echo "  export PSPDEV=/usr/local/pspdev; export PATH=\$PATH:\$PSPDEV/bin" >&2
  echo "See 08-toolchain-prereqs.md" >&2
  exit 1
fi

cleanup() { rm -f nim.cfg; }
trap cleanup EXIT

echo "Selecting PSP toolchain config..."
cp nim_psp.cfg nim.cfg

echo "Compiling for Sony PSP..."
nim c -d:psp -d:release src/idle_clicker.nim

echo "Packaging EBOOT.PBP..."
psp-fixup-imports src/idle_clicker
mksfo "Idle Clicker" PARAM.SFO
pack-pbp EBOOT.PBP PARAM.SFO NULL NULL NULL NULL NULL src/idle_clicker NULL

echo "Creating PSP distribution folder (dist_psp/)..."
rm -rf dist_psp
mkdir -p dist_psp/assets
cp EBOOT.PBP dist_psp/
cp assets/coin_sheet.png dist_psp/assets/

echo "Done. Copy dist_psp/ contents to ms0:/PSP/GAME/IdleClicker/ on your PSP."
```

Notes:
- The `NULL` args to `pack-pbp` are literal placeholders for unused
  resource slots (icon, background, music). This matches the doc's recipe.
- `src/idle_clicker` is the MIPS ELF emitted by Nim.
- PSP's crt0 sets the working directory to the game folder on the memory
  stick, so `"assets/coin_sheet.png"` resolves correctly. The `dist_psp/`
  folder groups `EBOOT.PBP` and `assets/` so they can be transferred
  together. No source path change is needed for PSP.

---

## `scripts/build_vita.sh`

```bash
#!/usr/bin/env bash
# Sony PS Vita build: nim compile -> .elf -> velf -> fself -> sfo -> .vpk
# Requires VitaSDK (arm-vita-eabi-gcc + vita-* tools) on PATH and
# raylib4Vita installed into the sysroot. See 08-toolchain-prereqs.md
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v vita-make-fself &>/dev/null; then
  echo "Error: vita-make-fself not found. Install VitaSDK and set" >&2
  echo "  export VITASDK=/usr/local/vitasdk; export PATH=\$VITASDK/bin:\$PATH" >&2
  echo "See 08-toolchain-prereqs.md" >&2
  exit 1
fi

cleanup() { rm -f nim.cfg; }
trap cleanup EXIT

echo "Selecting Vita toolchain config..."
cp nim_vita.cfg nim.cfg

echo "Compiling for Sony PS Vita..."
nim c -d:vita -d:release src/idle_clicker.nim

echo "Packaging .vpk..."
vita-elf-create src/idle_clicker idle_clicker.velf
vita-make-fself idle_clicker.velf eboot.bin
vita-mksfoex -s TITLE_ID=IDLE00001 "Idle Clicker" param.sfo

echo "Bundling assets into .vpk..."
mkdir -p vpk_stage/assets
cp assets/coin_sheet.png vpk_stage/assets/
cp eboot.bin vpk_stage/
cp param.sfo vpk_stage/
cd vpk_stage && zip -r ../idle_clicker.vpk . && cd ..
rm -rf vpk_stage

echo "Done. Output: idle_clicker.vpk"
```

Notes:
- `TITLE_ID` must be 9 chars: 4 letters + 5 digits (`IDLE00001`).
- `vita-elf-create <elf> <velf>` consumes the ARM ELF at
  `src/idle_clicker`.
- VPK contents are accessible at `app0:` after installation. Assets land
  at `app0:assets/coin_sheet.png`. The `CoinSheetPath` constant in
  `run.nim` is set to `"app0:assets/coin_sheet.png"` when `-d:vita` is
  defined (see [02-input-and-resolution.md](./02-input-and-resolution.md),
  Edit C).

---

## Success criteria

- Three scripts exist in `scripts/`, are executable, and pass
  `bash -n scripts/build_3ds.sh` (and psp/vita) with exit 0.
- Each script's toolchain-missing guard fires with a clear message and
  exit 1 when the tool is absent (this is the expected outcome on a machine
  without the SDK installed — see [09-verify.md](./09-verify.md)).
- Each script removes `nim.cfg` on exit (the `trap cleanup EXIT`).
- Asset bundling per platform:
  - 3DS: `build_3ds_romfs/` staging dir created and cleaned; `3dsxtool`
    called with `--romfs` so `idle_clicker.3dsx` contains the coin asset.
  - PSP: `dist_psp/` directory created containing `EBOOT.PBP` and
    `assets/coin_sheet.png` — ready for transfer to memory stick.
  - Vita: `vpk_stage/` staging dir created and cleaned; `idle_clicker.vpk`
    contains `eboot.bin`, `param.sfo`, and `assets/coin_sheet.png`.
