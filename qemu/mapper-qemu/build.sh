#!/usr/bin/env bash
# 编译 dummy mapper@3.0 并替换 vendor 中的 ranchu 版，重建 vendor.img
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
OUT="android.hardware.graphics.mapper@3.0-impl-ranchu.so"

# 用 AOSP 12 的 libcxx 头 + 设备平台 libc++.so 的 std::__1 ABI（NDK 默认 libc++ 是
# std::__ndk1，与平台库符号不兼容，dlopen 会报 cannot locate symbol）
"$CXX" -shared -fPIC -std=c++17 -O2 -Wall -Wextra \
    -fvisibility=hidden -fno-rtti -fno-exceptions -nostdinc++ -isystem include/libcxx \
    -I include -nostdlib++ \
    -L ../stub-libs -L ../vendor-root/lib64 \
    -Wl,--no-as-needed \
    -l:libc++.so -l:libutils.so -l:libhidlbase.so -l:libcutils.so -l:libbase.so -l:liblog.so \
    -l:android.hardware.graphics.mapper@3.0.so \
    -o "$OUT" dummy_mapper.cpp

install -D -m 644 "$OUT" "../vendor-root/lib64/hw/$OUT"

cd ..
rm -f vendor.img
truncate -s 256M vendor.img
mkfs.ext4 -F -q -L vendor -d vendor-root vendor.img
echo "installed dummy mapper and rebuilt vendor.img"
