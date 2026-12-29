#!/bin/bash
# FDL2 恢复 system 分区（4.9G）：自动重试等待 BROM。
# 用法: restore_system.sh [镜像路径]
set -u
TOOLS="${W527_TOOLS:-$(cd "$(dirname "$0")/../../root/tools" && pwd)}"
IMG="${1:?usage: restore_system.sh <system.img>}"
LOG=/tmp/restore_system.log

cd "$TOOLS" || exit 1
for i in $(seq 1 60); do
  echo "attempt $i $(date)" >> "$LOG"
  : > /tmp/spd_linux.log
  python3 spd_linux_long.py --wait 60 --cmd "w system $IMG;reset" >> "$LOG" 2>&1
  if grep -aq "Write Part Done: system" /tmp/spd_linux.log; then
    echo "SYSTEM WRITE DONE $(date)" >> "$LOG"
    exit 0
  fi
  sleep 5
done
echo "TIMEOUT $(date)" >> "$LOG"
exit 1
