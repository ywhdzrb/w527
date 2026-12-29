#!/usr/bin/env bash
# 编译 dummy HWC2 HAL 并安装进 qemu/vendor-root，重建 vendor.img
set -euo pipefail

cd "$(dirname "$0")"

NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -z "$NDK" ] && [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    NDK=$(ls -d "$ANDROID_SDK_ROOT"/ndk/*/ 2>/dev/null | sort -V | tail -1 || true)
    NDK="${NDK%/}"
fi
[ -d "$NDK" ] || { echo "未找到 Android NDK：设置 ANDROID_NDK_HOME 或 ANDROID_SDK_ROOT" >&2; exit 1; }
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
CC="$BIN/aarch64-linux-android31-clang"
OUT="hwcomposer.qemu.so"

"$CC" -shared -fPIC -O2 -Wall -Wextra -include stdbool.h -I include \
    -o "$OUT" dummy_hwc2.c -llog

cp "$OUT" ../vendor-root/lib64/hw/hwcomposer.qemu.so
sed -i 's/^ro\.hardware\.hwcomposer=.*/ro.hardware.hwcomposer=qemu/' ../vendor-root/build.prop

cd ..
rm -f vendor.img
truncate -s 256M vendor.img
mkfs.ext4 -F -q -L vendor -d vendor-root vendor.img
echo "installed hwcomposer.qemu.so and rebuilt vendor.img"
