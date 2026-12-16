#!/bin/bash
# FDL2 恢复 boot 分区：自动重试等待 BROM（1782:4d00）。
# 用法: restore_boot.sh [镜像路径]
set -u
TOOLS="${W527_TOOLS:-$(cd "$(dirname "$0")/../../root/tools" && pwd)}"
IMG="${1:?usage: restore_boot.sh <boot.img>}"
LOG=/tmp/restore_boot.log

cd "$TOOLS" || exit 1
for i in $(seq 1 60); do
  echo "attempt $i $(date)" >> "$LOG"
  : > /tmp/spd_linux.log
  python3 spd_linux_long.py --wait 60 --cmd "w boot $IMG;reset" >> "$LOG" 2>&1
  if grep -aq "Write Part Done: boot" /tmp/spd_linux.log; then
    echo "BOOT WRITE DONE $(date)" >> "$LOG"
    exit 0
  fi
  sleep 5
done
echo "TIMEOUT $(date)" >> "$LOG"
exit 1
