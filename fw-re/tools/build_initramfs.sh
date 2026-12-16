#!/bin/bash
# 构建最小 initramfs（静态 init + 空目录），输出 gzip 压缩的 cpio。
# 用法: build_initramfs.sh <out-ramdisk.gz>
set -e
OUT="${1:?usage: build_initramfs.sh <out-ramdisk.gz>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CC=$HOME/android-sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android28-clang
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

"$CC" -static -O2 -fno-stack-protector -o "$STAGE/init" "$HERE/initramfs/init.c"
mkdir -p "$STAGE"/dev "$STAGE"/proc "$STAGE"/sys "$STAGE"/newroot
chmod 755 "$STAGE/init"

( cd "$STAGE" && find . -print0 | cpio --null -o -H newc 2>/dev/null | gzip -9 ) > "$OUT"
ls -l "$OUT"
file "$OUT"
