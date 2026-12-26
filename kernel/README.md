# Linux 6.18 for the Arkmicro ARK1668

Patches and settings for the official Linux 6.18.71. `../build_kernel.sh` downloads that release from
kernel.org, checks it, applies the patches and builds it.

| Folder | What it holds |
|---|---|
| `patches/` | Our changes, in order. They belong together; a single one isn't meant to build |
| `config/` | The kernel's settings, one file per area. Joined together they are the whole configuration |

`linux-6.18.71/`, `build/` and `modules/` are made by the script and aren't in git.

## What works

Tried in a car on 25 and 26 December 2026, on a Limcet P305 box:

| Part | State |
|---|---|
| Start from USB, screen, touch, steering wheel and gear input | Works |
| Wi-Fi access point (RTL8811CU, `rtw88`) | Works |
| Bluetooth (RTL8761BTV, `hci_uart`) | Works, also after a restart that keeps the power on (two out of two with the longer reset) |
| Sound | Works |
| H.264 video, with the open Hantro driver | Works |
| Factory reversing camera | Works. The car's microcontroller switches the picture, not Linux |
| Aftermarket camera (`ark_dvr`) | Compiled; not confirmed |
| Internal flash | Read-only unless unlocked at start-up. Writing is untested and can destroy the factory system |
| Graphics processor (Vivante) | Not included; nothing here uses it |

Longer sessions and repeated starts haven't been tested much.

## Changing the kernel

**A setting:** edit the file in `config/` and run `../build_kernel.sh`. Edit there, not in `build/.config`, which
is made from those files.

**The code:** use a copy of the kernel with its history, then export the patches again.

```bash
git clone --depth 1 --branch v6.18.71 \
  https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
cd linux && git switch -c ark1668
git am /path/to/linux-arkmicro/kernel/patches/*.patch
# change, commit, then:
rm /path/to/linux-arkmicro/kernel/patches/*.patch
git format-patch --no-signature --zero-commit -N -o /path/to/linux-arkmicro/kernel/patches v6.18.71..ark1668
```

Then run `../build_kernel.sh --clean`.

**A newer 6.18 release:** change `VERSION` and `SHA256` in `build_kernel.sh` (the checksum is in
[sha256sums.asc](https://cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc)) and run it with `--clean`. If a patch no longer fits, it stops.

## Origin and licence

- Linux, by its many authors: <https://kernel.org>. Licence: GPL-2.0.
- Most ARK1668 drivers come from Arkmicro's Linux 4.19 (authors named there: Sim, Leo, Jack Tang), found through
  [Wh1terat/linux-arkmicro](https://github.com/Wh1terat/linux-arkmicro).
- The touch and `/dev/ark_display` drivers were rebuilt by studying the factory's kernel.
- The Wi-Fi changes, the Bluetooth chip's name and settings, and the check of the video decoder's registers follow
  [OpenP2000](https://github.com/gozmanyoni/OpenP2000).

These files came with Arkmicro's GPL kernel but don't state a licence themselves: `ark1668.dtsi`,
`ark1668-pinctrl.dtsi`, `rn6752.h`, `ark1668_lcdc.h`, `ark_lcdc_common.h`, `ark1668_itu656_regs.h`,
`ark1668_lcdc_regs.h`, `ark1668_sys_resgs.h`.
