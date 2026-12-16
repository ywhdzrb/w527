#!/usr/bin/env bash
# 启动 QEMU 并等待 Android 12 GSI 完成启动（sys.boot_completed=1）
# 5 个必需 HAL 服务（health/keymaster/audio/allocator/composer）由 qemu-vendor.rc
# 的 on zygote-start 段自动拉起，不再需要手动发启动命令。
# 用法: ./boot-auto.sh [输出日志路径]
set -euo pipefail
cd "$(dirname "$0")"

LOG="${1:-logs/boot-final.out}"

CHECK='sleep 70; echo BOOT_COUNT=$(getprop sys.boot_completed) UPTIME=$(cut -d" " -f1 /proc/uptime); ps -ef | grep -E "system_server|surfaceflinger|systemui" | grep -v grep'

./console.py --min-wait 30 --settle 2 --hold 88 --timeout 122 "$CHECK" > "$LOG" 2>&1
echo "exit=$? log=$LOG"
grep -aE "BOOT_COUNT=|system_server|surfaceflinger|systemui" "$LOG" | tail -6
