#!/usr/bin/env bash
# 编译 legacy gralloc HAL（SwiftShader 用）并装入 vendor-root，重建 vendor.img
set -euo pipefail

cd "$(dirname "$0")"

CC="$HOME/android-sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android31-clang"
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
