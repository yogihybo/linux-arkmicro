#!/bin/bash
# build_kernel.sh: build Linux for the ARK1668 from the official source.
#
# It downloads the release named below from kernel.org, checks it, applies
# kernel/patches/ and builds with the settings in kernel/config/.
#
#   ./build_kernel.sh             build; only what changed since last time
#   ./build_kernel.sh --clean     start again from the official source
#   ./build_kernel.sh -j N        use N processors (default: all)
#
# Results: kernel/build/arch/arm/boot/zImage, the device tree next to it in
# dts/arkmicro/, and the modules in kernel/modules/lib/modules/.
set -euo pipefail

VERSION=6.18.71
SHA256=d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536   # from kernel.org's sha256sums.asc
TOOLCHAIN=armv7-eabihf--glibc--stable-2024.02-1                             # GCC 12.3
CONFIGS="startup screen usb sound video"

TOP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$TOP/kernel/linux-$VERSION"
OUT="$TOP/kernel/build"
MODULES="$TOP/kernel/modules"
TARBALL="$TOP/kernel/linux-$VERSION.tar.xz"
JOBS="$(nproc)"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clean)   rm -rf "${SRC:?}" "${OUT:?}" "${MODULES:?}"; shift ;;
        -j)        JOBS="$2"; shift 2 ;;
        --help|-h) sed -n '2,/^set /{/^set /d;s/^# \?//;p}' "$0"; exit 0 ;;
        *)         echo "Unknown option: $1 (see --help)" >&2; exit 1 ;;
    esac
done

export ARCH=arm CROSS_COMPILE="${KERNEL_CROSS_COMPILE:-$TOP/buildroot-external/toolchain/$TOOLCHAIN/bin/arm-linux-}"
command -v "${CROSS_COMPILE}gcc" >/dev/null || { echo "Compiler not found: ${CROSS_COMPILE}gcc
Run 'make setup' in the main repository, or set KERNEL_CROSS_COMPILE." >&2; exit 1; }
command -v lzop >/dev/null || { echo "lzop is missing: sudo apt install lzop" >&2; exit 1; }

# The source, unpacked elsewhere first so that an interrupted run leaves nothing half done.
patches="$(cat "$TOP"/kernel/patches/*.patch | sha256sum | cut -d' ' -f1)"
if [[ ! -d "$SRC" ]]; then
    if [[ ! -f "$TARBALL" ]]; then
        echo "Downloading Linux $VERSION"
        curl -fL --retry 3 -o "$TARBALL.part" "https://cdn.kernel.org/pub/linux/kernel/v${VERSION%%.*}.x/linux-$VERSION.tar.xz"
        mv "$TARBALL.part" "$TARBALL"
    fi
    echo "$SHA256  $TARBALL" | sha256sum --quiet -c -
    rm -rf "${SRC:?}.new"; mkdir "$SRC.new"
    tar -xJf "$TARBALL" -C "$SRC.new" --strip-components=1
    for p in "$TOP"/kernel/patches/*.patch; do
        echo "Applying ${p##*/}"
        patch -d "$SRC.new" -p1 --quiet --no-backup-if-mismatch --fuzz=0 < "$p"
    done
    echo "$patches" > "$SRC.new/.patches-applied"
    mv "$SRC.new" "$SRC"
elif [[ "$(cat "$SRC/.patches-applied")" != "$patches" ]]; then
    echo "kernel/patches/ has changed since $SRC was made. Run with --clean to use the new ones." >&2
    exit 1
fi

mkdir -p "$OUT"
for c in $CONFIGS; do cat "$TOP/kernel/config/$c.config"; done > "$OUT/.config.wanted"
if ! cmp -s "$OUT/.config.wanted" "$OUT/.config.used"; then
    cp "$OUT/.config.wanted" "$OUT/.config"
    make -s -C "$SRC" O="$OUT" LOCALVERSION=-ark1668 olddefconfig
    cp "$OUT/.config.wanted" "$OUT/.config.used"
fi
make -C "$SRC" O="$OUT" LOCALVERSION=-ark1668 -j"$JOBS" zImage modules arkmicro/ark1668_limcet_p305.dtb
rm -rf "${MODULES:?}"
make -s -C "$SRC" O="$OUT" LOCALVERSION=-ark1668 INSTALL_MOD_PATH="$MODULES" INSTALL_MOD_STRIP=1 modules_install
echo "Built Linux $(ls "$MODULES/lib/modules")"
