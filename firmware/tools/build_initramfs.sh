#!/bin/bash
# 构建最小 initramfs（静态 init + 空目录），输出 gzip 压缩的 cpio。
# 用法: build_initramfs.sh <out-ramdisk.gz>
set -e
OUT="${1:?usage: build_initramfs.sh <out-ramdisk.gz>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CC="${CC:-}"
if [ -z "$CC" ]; then
    NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
    if [ -z "$NDK" ] && [ -n "${ANDROID_SDK_ROOT:-}" ]; then
        NDK=$(ls -d "$ANDROID_SDK_ROOT"/ndk/*/ 2>/dev/null | sort -V | tail -1 || true)
        NDK="${NDK%/}"
    fi
    [ -d "$NDK" ] || { echo "未找到 Android NDK：设置 ANDROID_NDK_HOME 或 ANDROID_SDK_ROOT（或用 CC 指定编译器）" >&2; exit 1; }
    CC="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android28-clang"
fi
[ -x "$CC" ] || { echo "找不到编译器 $CC" >&2; exit 1; }
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

"$CC" -static -O2 -fno-stack-protector -o "$STAGE/init" "$HERE/initramfs/init.c"
mkdir -p "$STAGE"/dev "$STAGE"/proc "$STAGE"/sys "$STAGE"/newroot
chmod 755 "$STAGE/init"

( cd "$STAGE" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9 ) > "$OUT"
ls -l "$OUT"
file "$OUT"
