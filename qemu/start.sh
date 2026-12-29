#!/usr/bin/env bash
# QEMU virt 启动 5.10 内核 + Android 12 GSI
# 用法:
#   ./start.sh                 串口到终端（Ctrl-A X 退出 QEMU monitor 未启用，直接 Ctrl-C）
#   ./start.sh --graphic       带 virtio-gpu 窗口（需要桌面 DISPLAY/WAYLAND_DISPLAY）
#   ./start.sh --timeout 30    30 秒后自动结束
#   ./start.sh --log out.log   同时把串口输出写到文件
#   其余参数原样传给 qemu-system-aarch64（放在最后）
set -euo pipefail

QDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GSI="${GSI_IMG:-${W527_BACKUP:-$HOME/W527-root}/gsi/aosp12/system-squeak-arm64-ab-vanilla.img}"
OVERLAY="${QEMU_OVERLAY:-${TMPDIR:-/tmp}/qemu-system-overlay.qcow2}"
KERNEL="$QDIR/Image-5.10-qemu"
DTB="$QDIR/virt-qemu.dtb"
USERDATA="$QDIR/userdata.img"
VENDOR="$QDIR/vendor.img"
MEM="${QEMU_MEM:-4096}"
SMP="${QEMU_SMP:-4}"
APPEND="console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=6 ignore_loglevel log_buf_len=8M audit=0 root=/dev/vda ro init=/init androidboot.selinux=permissive androidboot.hardware=qemu"

GRAPHIC=0
TIMEOUT=""
LOGFILE=""
while [ $# -gt 0 ]; do
    case "$1" in
        --graphic|-g) GRAPHIC=1; shift ;;
        --timeout) TIMEOUT="$2"; shift 2 ;;
        --log) LOGFILE="$2"; shift 2 ;;
        *) break ;;
    esac
done

[ -f "$KERNEL" ] || { echo "缺少 $KERNEL，先运行 ./build-kernel.sh" >&2; exit 1; }
[ -f "$DTB" ] || dtc -I dts -O dtb -o "$DTB" "$QDIR/virt-qemu.dts" 2>/dev/null
[ -f "$GSI" ] || { echo "缺少 GSI 镜像 $GSI（设置 GSI_IMG，或把 GSI 放到 \$W527_BACKUP/gsi/aosp12/）" >&2; exit 1; }
[ -f "$OVERLAY" ] || qemu-img create -f qcow2 -b "$GSI" -F raw "$OVERLAY" >/dev/null
if [ ! -f "$USERDATA" ]; then
    truncate -s 1G "$USERDATA"
    mkfs.ext4 -F -q -L data "$USERDATA"
fi
if [ ! -f "$VENDOR" ]; then
    mkdir -p "$QDIR/vendor-root/etc/selinux"
    printf '32.0\n' > "$QDIR/vendor-root/etc/selinux/plat_sepolicy_vers.txt"
    [ -f "$QDIR/vendor-root/etc/selinux/vendor_sepolicy.cil" ] || \
        printf ';; minimal vendor sepolicy for QEMU GSI test\n' > "$QDIR/vendor-root/etc/selinux/vendor_sepolicy.cil"
    [ -f "$QDIR/vendor-root/etc/selinux/plat_pub_versioned.cil" ] || \
        printf ';; minimal plat_pub_versioned.cil placeholder\n' > "$QDIR/vendor-root/etc/selinux/plat_pub_versioned.cil"
    [ -f "$QDIR/vendor-root/etc/selinux/nonplat_sepolicy.cil" ] || \
        printf ';; minimal nonplat_sepolicy.cil placeholder\n' > "$QDIR/vendor-root/etc/selinux/nonplat_sepolicy.cil"
    truncate -s 256M "$VENDOR"
    mkfs.ext4 -F -q -L vendor -d "$QDIR/vendor-root" "$VENDOR"
fi

QEMU_ARGS=(
    -M virt,gic-version=3 -cpu cortex-a72 -smp "$SMP" -m "$MEM" -no-reboot
    -kernel "$KERNEL" -dtb "$DTB" -append "$APPEND"
    -drive "if=none,id=sys,file=$OVERLAY,format=qcow2,readonly=on"
    -device virtio-blk-pci,drive=sys
    -drive "if=none,id=data,file=$USERDATA,format=raw"
    -device virtio-blk-pci,drive=data
    -drive "if=none,id=vnd,file=$VENDOR,format=raw,readonly=on"
    -device virtio-blk-pci,drive=vnd
    -device virtio-rng-pci
    -monitor none
)
if [ "$GRAPHIC" = 1 ]; then
    QEMU_ARGS+=(-device virtio-gpu-pci -device virtio-tablet-pci -device virtio-keyboard-pci -serial stdio)
else
    QEMU_ARGS+=(-display none -serial stdio -device virtio-gpu-pci -device virtio-tablet-pci -device virtio-keyboard-pci)
fi

CMD=(qemu-system-aarch64 "${QEMU_ARGS[@]}" "$@")
if [ -n "$TIMEOUT" ]; then
    CMD=(timeout "$TIMEOUT" "${CMD[@]}")
fi

if [ -n "$LOGFILE" ]; then
    "${CMD[@]}" 2>&1 | tee "$LOGFILE"
else
    "${CMD[@]}"
fi
