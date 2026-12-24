#!/system/bin/sh
# F9 手势引擎开机自启 v2 —— KernelSU service.d 钩子
#
# v2 修的两个真实故障（12-14 18:39 实测）：
#   1) /data/local/tmp 在本机被系统清空过（16:19 目录变空），
#      引擎脚本/FIFO/日志全丢 => 引擎无法运行。现在所有文件改放 /data/adb。
#   2) 防重复逻辑只看 `[ -d /proc/$old ]`：开机后 PID 被别的进程复用，
#      看护脚本误判"已经在跑"直接 exit（日志里 15:54 / 16:13 两次
#      `already running pid=540 -> exit`），此后没人再拉起引擎。
#      => 现在必须校验该 pid 的 cmdline 真的是 f9-autostart.sh 才算在跑。
#
# 流程：等 boot_completed + 开机动画停止 -> 起引擎 -> 每 20s 看护
#   /data/adb/f9sleep.off 存在则暂停拉起（f9stop.sh 建，f9deploy.sh 删）

SRC=/data/data/com.termux/files/home/f9sleep.sh
DST=/data/adb/f9sleep.sh
BASH=/data/data/com.termux/files/usr/bin/bash
LOG=/data/adb/f9-autostart.log
OFF=/data/adb/f9sleep.off
PIDF=/data/adb/f9-autostart.pid
INTERVAL=20

say() { printf '%s %s\n' "$(date '+%m-%d %H:%M:%S')" "$*" >>"$LOG"; }

# --- 防重复（必须校验 cmdline，光看 /proc/pid 存在会被 PID 复用骗） ---
if [ -f "$PIDF" ]; then
  old=$(cat "$PIDF" 2>/dev/null)
  if [ -n "$old" ] && [ "$old" != "$$" ] && [ -d "/proc/$old" ]; then
    oc=$(tr '\0' ' ' <"/proc/$old/cmdline" 2>/dev/null)
    case "$oc" in
      *f9-autostart.sh*|*f9boot.sh*)
        say "already running pid=$old -> exit"
        exit 0
        ;;
      *)
        say "stale pidfile pid=$old (cmdline: ${oc:-empty}) -> take over"
        ;;
    esac
  fi
fi
echo $$ >"$PIDF"

my_pg=$(awk '{print $5}' /proc/$$/stat 2>/dev/null)

engine_pid() {
  local p
  p=$(cat /data/adb/f9sleep.pid 2>/dev/null)
  [ -n "$p" ] && [ -d "/proc/$p" ] || return 1
  case "$(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null)" in
    *f9sleep.sh*) echo "$p"; return 0 ;;
  esac
  return 1
}

engine_pids() {
  local p
  p=$(engine_pid) && { echo "$p"; return 0; }
  for d in /proc/[0-9]*; do
    c=$(tr '\0' ' ' <"$d/cmdline" 2>/dev/null)
    case "$c" in
      *f9sleep.sh*) echo "${d#/proc/}" ;;
    esac
  done
}

engine_alive() {
  engine_pid >/dev/null && return 0
  local d c
  for d in /proc/[0-9]*; do
    c=$(tr '\0' ' ' <"$d/cmdline" 2>/dev/null)
    case "$c" in
      *f9sleep.sh*) return 0 ;;
    esac
  done
  return 1
}

kill_engine() {
  local p pg
  for p in $(engine_pids); do
    pg=$(awk '{print $5}' "/proc/$p/stat" 2>/dev/null)
    if [ -n "$pg" ] && [ "$pg" != "$my_pg" ]; then
      kill -9 "-$pg" 2>/dev/null || kill -9 "$p" 2>/dev/null
    else
      kill -9 "$p" 2>/dev/null
    fi
  done
  sleep 0.5
}

start_engine() {
  [ -f "$OFF" ] && { say "off flag present -> skip"; return 0; }
  [ -x "$BASH" ] || { say "missing $BASH -> skip"; return 1; }
  # /data/adb/f9sleep.sh 丢了就从 home 补回来
  if [ ! -f "$DST" ]; then
    [ -f "$SRC" ] || { say "missing $SRC -> skip"; return 1; }
    cp -f "$SRC" "$DST" || { say "cp failed -> skip"; return 1; }
    chmod 755 "$DST"
  fi
  kill_engine
  rm -f /data/adb/f9sleep.raw /data/adb/f9gesture.fifo
  : >/data/adb/f9sleep.log
  setsid "$BASH" "$DST" >/dev/null 2>&1 </dev/null &
  say "engine started pid=$! $(grep -o '(v[0-9.]*)' "$DST" | tail -1)"
}

if [ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 65536 ]; then : >"$LOG"; fi

say "=== hook fired (pid=$$)"

i=0
while [ "$(getprop sys.boot_completed)" != "1" ]; do
  i=$((i + 1))
  if [ "$i" -gt 180 ]; then say "timeout waiting boot_completed"; break; fi
  sleep 1
done
say "boot_completed=$(getprop sys.boot_completed) wait=${i}s"

i=0
while [ "$(getprop init.svc.bootanim)" != "stopped" ]; do
  i=$((i + 1))
  if [ "$i" -gt 60 ]; then break; fi
  sleep 1
done
sleep 2
say "bootanim=$(getprop init.svc.bootanim) -> start"

start_engine

while :; do
  sleep $INTERVAL
  [ -f "$OFF" ] && continue
  if ! engine_alive; then
    say "engine gone -> restart"
    start_engine
  fi
done
