#!/usr/bin/env bash
# 重新编译 5.10 内核并同步到 QEMU 目录
# 当前 kernel-5.10/.config = W527 真机 + QEMU virt 通用配置
set -euo pipefail

QDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KDIR="$QDIR/../kernel-5.10"

cd "$KDIR"
if [ ! -f .config ]; then
    cp "$QDIR/config-5.10-qemu" .config
    make ARCH=arm64 LLVM=1 olddefconfig
fi

make ARCH=arm64 LLVM=1 -j"$(nproc)" Image
cp arch/arm64/boot/Image "$QDIR/Image-5.10-qemu"
cp .config "$QDIR/config-5.10-qemu"
cp arch/arm64/boot/Image "$QDIR/../kernel-5.10/arch/arm64/boot/Image"
echo "[OK] Image -> $QDIR/Image-5.10-qemu ($(stat -c%s "$QDIR/Image-5.10-qemu") bytes)"
sha256sum "$QDIR/Image-5.10-qemu"
