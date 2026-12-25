# linux-arkmicro: kernel, U-Boot and base system for Limcet P305/P306 boxes

This is the Linux system underneath
[Open firmware for Limcet P305/P306 Android Auto boxes](https://github.com/yogihybo/Limcet-P305-Box-Android-Auto-Carplay).

> **Want to install it or build an image?** Start in
> [the main repository](https://github.com/yogihybo/Limcet-P305-Box-Android-Auto-Carplay). It downloads the
> right version of this one, builds it and puts the image together. You only need to work here to change the
> kernel, a driver, U-Boot or the base system.

## How the two fit together

| | Main repository | This repository |
|---|---|---|
| **Contains** | The interface and Android Auto, startup scripts, settings, the image builder | Patches for Linux 6.18, U-Boot 2018.07, Buildroot |
| **Produces** | The finished SD card or USB image | The parts below, which the image builder picks up |

Keep both in the same folder, with these names:

```
your-folder/
├── prado-firmware-reconstruction/    <- the main repository
└── linux-arkmicro/                   <- this one
```

The names matter: three Buildroot packages here (`bluetoothd-test`, `rtk-hciattach-test`, `dmesg-tool`)
take their files from `../prado-firmware-reconstruction/tools/`.

| Part | Built by, here | Or from the main repository | Used by the image |
|---|---|---|---|
| Kernel and modules | `./build_kernel.sh` | `make kernel` | `kernel/build/` and `kernel/modules/` |
| U-Boot | `./build_uboot.sh` | `make uboot` | `u-boot/u-boot.bin`; the image builder adds the ARK header |
| Base system | `cd buildroot && make BR2_EXTERNAL=../buildroot-external` | `make rootfs` | `buildroot/output/images/rootfs.tar` |

**After committing a change here,** record it in the main repository, because each version of that one is tied
to an exact commit of this one:

```bash
git -C ../linux-arkmicro rev-parse HEAD > image/linux-arkmicro.rev    # run in the main repository
```

It's based on ArkMicro's own SDK, found through
[Wh1terat/linux-arkmicro](https://github.com/Wh1terat/linux-arkmicro). The processor is a plain **ARK1668**
(Cortex-A5) and the board target is `ark1668_limcet_p305`. The ARK1668E is a different chip, used by other
boards in this tree.

More background is in the main repository's docs:
technical reference (`docs/TECHNICAL.md`),
kernel reference (`docs/reference/KERNEL_REFERENCE.md`) and
U-Boot guide (`docs/guide/UBOOT_BUILD_GUIDE.md`).

## Quick start — automated build scripts

`build_uboot.sh` and `build_kernel.sh` (this repo's root) wrap all the
manual steps below into one command each, including U-Boot's mandatory
ARK-header patch routine:

```bash
./build_uboot.sh    # -> u-boot/UBOOT.BIN (ARK header already injected)
./build_kernel.sh   # -> kernel/build/, kernel/modules/
```

Both build only what changed. `--clean` starts again, `-j N` sets the number of processors, and `--help` lists
the options.

## Source tree layout

```
linux-arkmicro/
├── kernel/                     ← patches and settings for Linux 6.18, see its README
├── u-boot/                     ← bootloader source (2018.07)
├── buildroot/, buildroot-2021.02.2/, buildroot-external/
│   └── toolchain/              ← cross-compiler lives here
└── env.source                  ← sets up the U-Boot compiler, see below
```

## Dependencies

These aren't in git. **`make setup` in the main repository downloads all of them,** checks the ones marked ✔
against a fixed SHA-256. Its `tools/fetch_sources.sh` has the exact addresses and checksums.

**Compilers,** in `buildroot-external/toolchain/`:

| Download | Used for | From |
|---|---|---|
| Bootlin `armv7-eabihf--glibc--stable-2024.02-1` (GCC 12.3.0) ✔ | Kernel | [toolchains.bootlin.com](https://toolchains.bootlin.com/) |
| Linaro GCC 7.3.1-2018.05 ✔ | U-Boot | [This repository's `toolchain` release](https://github.com/yogihybo/linux-arkmicro/releases/tag/toolchain), because Linaro no longer offers it |
| Bootlin `armv7-eabihf--glibc--stable-2020.02-1` (GCC 8.4.0) | Base system, `custom_ui` and Android Auto | [toolchains.bootlin.com](https://toolchains.bootlin.com/) |

**Source packages,** in `buildroot-external/local-src/`. They replace the older versions that come with
Buildroot. The build stops with "does not exist" if one is missing:

| Package | Version | Used for | Licence |
|---|---|---|---|
| D-Bus ✔ | 1.12.20 | Bluetooth | AFL-2.1 or GPL-2.0+ |
| fakeroot ✔ | 1.31 | Building only, not in the image | GPL-3.0+ |

**Updated in `buildroot/package/`,** so Buildroot downloads and checks them itself:

| Package | Version | Used for | Licence |
|---|---|---|---|
| hostapd | 2.12.2 | The box's Wi-Fi network | BSD-3-Clause |
| OpenSSH | 10.6p2 | SSH. Built without OpenSSL, so it accepts only Ed25519 keys and passwords | BSD |
| zlib | 1.4 | Compression, for SSH and GLib | Zlib |

**BusyBox 1.38.0** (GPL-2.0) is ready-built in `board/arkmicro/ark1668-ft-dyn/busybox_overlay/`, inside
`buildroot-external/`. To rebuild it, run `tools/build-busybox.sh` in the main repository.

The base system has no OpenSSL. The Android Auto program brings its own, from the main repository.

**Everything else in the base system** (ALSA, GLib and so on) is downloaded by Buildroot itself during
the build, at the versions in `buildroot/package/`. For a full list with licences, run
`make BR2_EXTERNAL=../buildroot-external legal-info` in `buildroot/`.

**From the main repository:** `bluetoothd-test`, `rtk-hciattach-test` and `dmesg-tool` take their files from
its `tools/` folder, so it has to be next to this one, with the name shown above.

**Programs on your computer** are listed under [Toolchain](#toolchain).

## Toolchain

Each part has its own compiler, because each needs a different age of one. They don't have to match: the
kernel and U-Boot use no C library.

| | Compiler | Why |
|---|---|---|
| Kernel | Bootlin 2024.02-1, GCC 12.3.0 | Linux 6.18 needs GCC 8 or newer |
| U-Boot | Linaro 7.3.1-2018.05 | U-Boot 2018.07 is from that time. `source env.source` selects it |
| Base system | Bootlin 2020.02-1, GCC 8.4.0, glibc 2.30 | The newest this Buildroot version accepts |

Host packages needed:

```bash
sudo apt install gcc make bc bison flex libssl-dev libelf-dev \
  python3 rsync u-boot-tools device-tree-compiler lzop \
  gcc-arm-linux-gnueabihf binutils-arm-linux-gnueabihf
```

(`libssl-dev` deprecation warnings about `ENGINE_ctrl_cmd` from
`scripts/extract-cert` on OpenSSL 3.x are warnings only, not build
failures.)

## Kernel

See [`kernel/README.md`](kernel/README.md): what works, how to change a setting or a driver, how to move to a newer
release, and where the code comes from.

## U-Boot

Board target is `ark1668_limcet_p305_defconfig` (no-SPL flat binary,
`CONFIG_SYS_TEXT_BASE=0x30000`).

```bash
source env.source
cd u-boot

make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- mrproper
make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- ark1668_limcet_p305_defconfig

# Sanity-check the config landed correctly:
grep -E "^CONFIG_SPL\b|CONFIG_SKIP|CONFIG_SYS_TEXT_BASE" .config
#   # CONFIG_SPL is not set
#   CONFIG_SYS_TEXT_BASE=0x30000

make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- -j$(nproc)
```

Outputs: `u-boot` (ELF, needed by the header-injection script below for
entry point + BSS addresses), `u-boot.bin` (flat binary, ~370KB, no ARK
header yet), `u-boot.map`.

**`u-boot.bin` is not directly bootable on this hardware** — the
board's Stepldr expects an ARK-format header (magic, entry point, load
address, checksum) at fixed offsets that a stock U-Boot build doesn't
produce. `inject_ark_header.py` (this repo's root — canonical copy is
`prado-firmware-reconstruction/build_tools/inject_ark_header.py`, keep
both in sync) adds it, run from the `u-boot/` build directory:

```bash
python3 ../inject_ark_header.py u-boot.bin UBOOT.BIN
```

The main repository's `make image` adds the header itself. Doing it by hand is covered in its
U-Boot guide (`docs/guide/UBOOT_BUILD_GUIDE.md`).

## U-Boot boot commands

`board/arkmicro/ark1668_limcet_p305/ark1668_boot_cmds.c` implements
these boot paths, each runnable by hand at the serial console:

| Command | Kernel/DTB from | Rootfs from | Notes |
|---|---|---|---|
| `bootnand` | NAND | NAND | 100% stock, untouched by this repo |
| `bootusb` | USB p1 | USB p2 | tried first at startup |
| `bootmmc` | SD p1 | SD p2 | tried if there's no usable USB stick |
| `bootstock` / `boothybrid` | — | — | chainloads the real stock U-Boot binary; manual only |
| `bootcheck` | — | — | counts unconfirmed starts, in memory that survives a restart but not a power-off |

**At startup** U-Boot loads `uEnv.txt` from the SD card, then tries `bootusb`, then `bootmmc`, then the stock
firmware (`run nandboot`). After three unconfirmed starts in a row, `bootcheck` sends it straight to stock. A
`uenvcmd=` line in `uEnv.txt` replaces this order.

## Filesystem images

This repo builds one rootfs: a modern, dynamically-linked,
general-purpose Buildroot rootfs for the device, booting on top of the
kernel and U-Boot above.
`custom_ui`/`androidauto-sidecar` are its current primary workload,
not its defining scope — nothing about the rootfs precludes running
other things.

It's dynamically linked on purpose. The box has 173 MB of usable memory and no swap, and earlier statically
linked builds on the stock root filesystem ran out of it during Android Auto. Its glibc (2.30) matches its own
compiler, not the kernel's; see "Toolchain" above. The stock-based root filesystem is built in the main
repository, not here.

| | |
|---|---|
| Config | `buildroot-external/configs/ark1668_ft_dyn_defconfig` (forked from `ark1668_ft_defconfig`) |
| Overlay | `image/rootfs/` in the main repository, added by its image builder |
| Toolchain | Bootlin `armv7-eabihf--glibc--stable-2020.02-1`, GCC 8.4.0 — see "Toolchain" above for why this differs from the kernel/U-Boot toolchain |
| glibc | 2.30 (matches this rootfs's own toolchain, not the kernel/U-Boot one) |
| Binaries | Base rootfs is dynamically linked throughout. `custom_ui`/`androidauto-sidecar` (its current workload) are dynamic ELF; BlueZ/`rtk_hciattach`/select `tools/*` stay static, carried in via the overlay rather than rebuilt as Buildroot packages — see each tool's own `tools/*/README.md` |
| Build | `cd buildroot && make BR2_EXTERNAL=../buildroot-external` |
| Deploy | `make image` in the main repository, then write the image to a card or stick |
| Boot | `bootusb`, then `bootmmc` |

## Board-code logging convention

Everything U-Boot prints from `board/arkmicro/ark1668_limcet_p305/*.c`
(i.e. everything after the stock startup banner —
`U-Boot 2018.07-linux4ark_1.0 (...)` / `DRAM:` / `NAND:` / `MMC:` / `In:`
/ `Out:` / `Err:` / `Hit space to stop autoboot:`) is tagged
`[item-name] message`, one tag per subsystem or command (`[arkdata.ini]`,
`[bootnand]`, `[bootmmc]`, `[bootusb]`, `[bootstock]`, `[gpiotest]`,
`[jpeghw]`, `[nandoobcheck]`, `[bootlogo]`, `[regr]`/`[regw]`/`[pmem]`,
etc.) so a boot log can be grepped down to one subsystem's output.
