#!/bin/bash
# 自动刷 boot 测试脚本（尽量免 BROM）
# 用法: auto_test.sh <boot.img> [启动后要执行的 adb shell 命令]
# 逻辑:
#   1) ADB + root  -> push + dd + reboot，等 ADB，跑测试命令
#   2) BROM        -> FDL2 写 boot + reset，等 ADB
#   3) 其它状态    -> 提示，等待/退出
# 注意: 设备卡死且没有 root/ADB 时，BROM 仍需人工按键；这是硬件限制。
set -u
IMG="${1:?usage: auto_test.sh <boot.img> [test-cmd]}"
TEST_CMD="${2:-getprop sys.boot_completed; uname -a}"
if [ -z "${SERIAL:-}" ]; then
  SERIAL=$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')
fi
TOOLS="${W527_TOOLS:-$(cd "$(dirname "$0")/../../root/tools" && pwd)}"
LOG=/tmp/auto_test.log

log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }

wait_adb() {
  local n=${1:-40}
  for _ in $(seq 1 "$n"); do
    [[ "$(adb devices | awk -v s="$SERIAL" '$1==s {print $2}')" == "device" ]] && return 0
    sleep 5
  done
  return 1
}

state() {
  if adb devices | awk -v s="$SERIAL" '$1==s {print $2}' | grep -q device; then echo adb; return; fi
  if lsusb | grep -q "1782:4d00"; then echo brom; return; fi
  if lsusb | grep -q "18d1:4ee0"; then echo fastboot; return; fi
  echo none
}

case "$(state)" in
  adb)
    if adb -s "$SERIAL" shell "su -c id" 2>/dev/null | grep -q "uid=0"; then
      log "ADB+root，直接 dd 刷 boot"
      adb -s "$SERIAL" push "$IMG" /data/local/tmp/auto_boot.img >/dev/null || exit 1
      adb -s "$SERIAL" shell "su -c 'dd if=/data/local/tmp/auto_boot.img of=/dev/block/by-name/boot bs=1048576; sync'" || exit 1
      adb -s "$SERIAL" reboot
    else
      log "ADB 在但没 root（su 不可用）；请先恢复 Magisk 或进 BROM 手动刷"
      exit 2
    fi
    ;;
  brom)
    log "BROM，FDL2 写 boot"
    : > /tmp/spd_linux.log
    ( cd "$TOOLS" && python3 spd_linux_long.py --wait 60 --cmd "w boot $IMG;reset" ) >> "$LOG" 2>&1
    grep -aq "Write Part Done: boot" /tmp/spd_linux.log || { log "FDL2 写入失败"; exit 3; }
    ;;
  fastboot)
    log "fastboot 模式，bootloader 锁定不能写；请进 BROM"
    exit 4
    ;;
  *)
    log "设备未枚举；请进 BROM（长按电源 10 秒 + 按住侧键 + 四点线）"
    for _ in $(seq 1 60); do
      [[ "$(state)" == brom ]] && { log "检测到 BROM，开始写入"; exec "$0" "$IMG" "$TEST_CMD"; }
      sleep 5
    done
    log "等待 BROM 超时"
    exit 5
    ;;
esac

log "等待 ADB..."
if ! wait_adb 60; then
  log "ADB 未起来；设备可能卡死，需要 BROM 恢复"
  exit 6
fi
sleep 8
log "设备已连上，执行测试命令"
adb -s "$SERIAL" shell "$TEST_CMD" 2>&1 | tee -a "$LOG"
log "完成"
