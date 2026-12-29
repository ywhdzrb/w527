#!/usr/bin/env bash
# 编译 legacy gralloc HAL（SwiftShader 用）并装入 vendor-root，重建 vendor.img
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
OUT="gralloc.qemu.so"

"$CC" -shared -fPIC -O2 -Wall -Wextra -I ../hwc-qemu/include \
    -L ../stub-libs -Wl,--no-as-needed -l:libcutils.so \
    -o "$OUT" gralloc_qemu.c

install -D -m 644 "$OUT" ../vendor-root/lib64/hw/gralloc.qemu.so
sed -i 's/^ro\.hardware\.gralloc=.*/ro.hardware.gralloc=qemu/' ../vendor-root/build.prop

cd ..
rm -f vendor.img
truncate -s 256M vendor.img
mkfs.ext4 -F -q -L vendor -d vendor-root vendor.img
echo "installed gralloc.qemu.so and rebuilt vendor.img"
