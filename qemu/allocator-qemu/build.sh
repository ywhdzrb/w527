#!/usr/bin/env bash
# 编译 minimum allocator@3.0 服务并装入 vendor-root，重建 vendor.img
set -euo pipefail

cd "$(dirname "$0")"

NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -z "$NDK" ] && [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    NDK=$(ls -d "$ANDROID_SDK_ROOT"/ndk/*/ 2>/dev/null | sort -V | tail -1 || true)
    NDK="${NDK%/}"
fi
[ -d "$NDK" ] || { echo "未找到 Android NDK：设置 ANDROID_NDK_HOME 或 ANDROID_SDK_ROOT" >&2; exit 1; }
BIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
CXX="$BIN/aarch64-linux-android31-clang++"
OUT="qemu-allocator"

"$CXX" -std=c++17 -O2 -Wall -Wextra \
    -fvisibility=hidden -fno-rtti -fno-exceptions -nostdinc++ -isystem include/libcxx \
    -I include -nostdlib++ \
    -L ../stub-libs -L ../vendor-root/lib64 \
    -Wl,--no-as-needed \
    -l:libc++.so -l:libutils.so -l:libhidlbase.so -l:libhwbinder.so -l:libcutils.so \
    -l:libbase.so -l:liblog.so -l:libbinder.so \
    -l:android.hardware.graphics.allocator@3.0.so -l:android.hardware.graphics.mapper@3.0.so \
    -o "$OUT" dummy_allocator.cpp

install -D -m 755 "$OUT" ../vendor-root/bin/hw/qemu-allocator

cd ..
rm -f vendor.img
truncate -s 256M vendor.img
mkfs.ext4 -F -q -L vendor -d vendor-root vendor.img
echo "installed qemu-allocator and rebuilt vendor.img"
