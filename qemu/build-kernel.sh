#!/usr/bin/env bash
# 重新编译 5.10 内核并同步到 QEMU 目录
# 当前 kernel-5.10/.config = W527 真机 + QEMU virt 通用配置
set -euo pipefail

QDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KDIR="${KERNEL_5_10:-$QDIR/../kernel-5.10}"
[ -d "$KDIR" ] || {
    echo "找不到 5.10 内核源码树：$KDIR" >&2
    echo "克隆 https://github.com/ywhdzrb/kernel_common.git（--branch w527-full32）到 kernel-5.10/，或设置 KERNEL_5_10" >&2
    exit 1
}

cd "$KDIR"
if [ ! -f .config ]; then
    cp "$QDIR/config-5.10-qemu" .config
    make ARCH=arm64 LLVM=1 olddefconfig
fi

make ARCH=arm64 LLVM=1 -j"$(nproc)" Image
cp arch/arm64/boot/Image "$QDIR/Image-5.10-qemu"
cp .config "$QDIR/config-5.10-qemu"
echo "[OK] Image -> $QDIR/Image-5.10-qemu ($(stat -c%s "$QDIR/Image-5.10-qemu") bytes)"
sha256sum "$QDIR/Image-5.10-qemu"
