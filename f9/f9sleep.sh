#!/data/data/com.termux/files/usr/bin/bash
# F9 手势引擎（v11）—— 单击熄屏/亮屏、双击、长按 三者共存
#
# 为什么 v10 的“按下即熄屏”必须改：
#   要判断一次按下是不是双击，必须等一个双击窗口；要判断是不是长按，必须等按住时长。
#   v10 在 DOWN 瞬间就熄屏，双击的第二下和长按都被“已经熄屏”吃掉了，物理上无解。
#   所以 v11 恢复判定窗口，但把“判定完成 -> 熄屏”的这段压到 1 次 write（背光=0），
#   并且用后台 sleep 定时器代替轮询，主循环只在真有事件时才醒。
#
# 手势时序：
#   DOWN ----HOLD_MS(400)----> 长按动作（按住不放，不必松手）
#   UP  +----DOUBLE_MS(200)----> 没等到第二次 DOWN => 单击动作（熄屏/亮屏）
#   UP  +    第二次 DOWN 在 DOUBLE_MS 内   => 双击动作
#
# 失败记录（已实测，勿重走）：
#   - evdev 直写 KEY_POWER(116) -> 本 ROM 从"熄屏"改成"回主页"
#   - evdev 直写 KEY_SLEEP(142) -> 无反应；getevent -i 显示 gpio-keys 只声明 0x43/0x74
#   - input keyevent 26 (POWER) -> 同样回主页
#   - input keyevent 223 (SLEEP) -> 唯一真熄屏路径，代价 app_process 启动 ≈350ms
#
# 【路径已迁出 /data/local/tmp】该目录在本机被系统清空过（文件全丢），
#   所以引擎脚本、FIFO、日志、off 标志全部改放 /data/adb（持久、root 可写）。
export PATH=/data/data/com.termux/files/usr/bin:/system/bin:/system/xbin:/sbin:/vendor/bin
export LC_ALL=C

DEV=${DEV:-/dev/input/event6}
KEYNAME=${KEYNAME:-KEY_F9}
DOUBLE_MS=${DOUBLE_MS:-200}      # 松手后等第二下的窗口
HOLD_MS=${HOLD_MS:-400}          # 按住多久算长按
GUARD_MS=${GUARD_MS:-400}        # 动作后忽略后续按下的时间
INSTANT=${INSTANT:-1}            # 1=熄屏前先把背光写 0，视觉即时全黑
LOG=${LOG:-/data/adb/f9sleep.log}
RAW=${RAW:-/data/adb/f9sleep.raw}
FIFO=${FIFO:-/data/adb/f9gesture.fifo}
BL=${BL:-/sys/class/backlight/sprd_backlight/actual_brightness}
BLB=${BLB:-/sys/class/backlight/sprd_backlight/brightness}
KC_OFF=${KC_OFF:-223}            # KEYCODE_SLEEP
KC_ON=${KC_ON:-224}              # KEYCODE_WAKEUP
CMD_DOUBLE=${CMD_DOUBLE:-}       # 双击要执行的命令，留空=只记日志
CMD_LONG=${CMD_LONG:-}           # 长按要执行的命令，留空=只记日志

NOW=0
nowms() {
  local e=${EPOCHREALTIME:-0} s f
  s=${e%%.*}; f=${e#*.}000
  NOW=$(( 10#${s:-0} * 1000 + 10#${f:0:3} ))
}

BLV=0
bl_read() {
  local v=""
  read -r v <"$BL" 2>/dev/null
  v=${v//[^0-9]/}
  if [[ -n $v ]]; then BLV=$(( 10#$v )); else BLV=-1; fi
}

log() {
  local e=${EPOCHREALTIME:-0} s f
  s=${e%%.*}; f=${e#*.}000
  printf '%(%m-%d %H:%M:%S)T.%03d %s\n' "$s" "$(( 10#${f:0:3} ))" "$*" >>"$LOG"
}

state=0          # 0=IDLE 1=PRESSED 2=WAIT2 3=LONG_HELD 9=IGNORE
t_down=0; t_up=0; long_fired=0; guard_until=0
BLSAVE=97

# 常驻 PowerCtl app_process 守护：直接 binder 调 PowerManager wakeUp/goToSleep，
# 免掉每次按 F9 冷启动 /system/bin/input（慢约 400ms）
POWER_FIFO=${POWER_FIFO:-/data/adb/f9power.fifo}
POWER_PID=${POWER_PID:-/data/adb/powerctl.pid}
POWER_DEX=${POWER_DEX:-/data/adb/powerctl.dex}

power_daemon_start() {
  local p
  p=$(cat "$POWER_PID" 2>/dev/null)
  if [[ -n $p ]] && kill -0 "$p" 2>/dev/null; then return 0; fi
  rm -f "$POWER_FIFO"
  mkfifo "$POWER_FIFO" 2>/dev/null
  setsid sh -c "CLASSPATH=$POWER_DEX exec /system/bin/app_process /system/bin PowerCtl daemon $POWER_FIFO" \
    </dev/null >/dev/null 2>&1 &
  echo $! >"$POWER_PID"
  local i=0
  while (( i < 30 )) && ! [[ -p $POWER_FIFO ]]; do sleep 0.1; ((i++)); done
  sleep 0.3
}

power_send() {
  if printf '%s\n' "$1" >&4 2>/dev/null; then return 0; fi
  if [[ $1 == w ]]; then
    ( /system/bin/input keyevent "$KC_ON" >/dev/null 2>&1 ) &
  else
    ( /system/bin/input keyevent "$KC_OFF" >/dev/null 2>&1 ) &
  fi
}

wake_screen() {
  # 先把 CPU 上限恢复，避免灭屏降频守护轮询期间唤醒慢
  printf '1820000\n' >/sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 2>/dev/null
  printf '1820000\n' >/sys/devices/system/cpu/cpufreq/policy3/scaling_max_freq 2>/dev/null
  power_send w
  if (( INSTANT )); then
    ( sleep 0.35; printf '%s\n' "$BLSAVE" >"$BLB" 2>/dev/null ) &
  fi
}

act_single() {
  local lat=$(( NOW - t_down ))
  bl_read
  if (( BLV > 0 )); then
    BLSAVE=$BLV
    if (( INSTANT )); then printf '0\n' >"$BLB" 2>/dev/null; fi
    log "SINGLE -> OFF (hold=${lat}ms bl=$BLSAVE)"
    power_send s
  else
    log "SINGLE -> ON  (hold=${lat}ms)"
    wake_screen
  fi
}

act_double() {
  log "DOUBLE (gap=$1ms)"
  [[ -n $CMD_DOUBLE ]] && ( eval "$CMD_DOUBLE" >/dev/null 2>&1 ) &
}

act_long() {
  log "LONG (held=${HOLD_MS}ms)"
  [[ -n $CMD_LONG ]] && ( eval "$CMD_LONG" >/dev/null 2>&1 ) &
}

on_down() {
  nowms
  local t=$NOW gap
  printf '%s\n' "$line" >>"$RAW"
  if (( t < guard_until )); then
    log "DOWN in guard ($(( guard_until - t ))ms left) -> ignore"
    state=9
    return
  fi
  case $state in
    2)
      gap=$(( t - t_up ))
      state=9
      act_double "$gap"
      guard_until=$(( NOW + GUARD_MS ))
      ;;
    0)
      bl_read
      if (( BLV == 0 )); then
        # 熄屏时按下立即唤醒，不等松手/双击窗口
        log "DOWN while screen off -> wake"
        wake_screen
        state=9
        guard_until=$(( NOW + GUARD_MS ))
        return
      fi
      state=1; t_down=$t; long_fired=0
      ( sleep "$(printf '0.%03d' "$HOLD_MS")"; printf 'LONG\n' >"$FIFO" 2>/dev/null ) &
      ;;
    *) : ;;
  esac
}

on_up() {
  nowms
  printf '%s\n' "$line" >>"$RAW"
  case $state in
    1)
      state=2; t_up=$NOW
      ( sleep "$(printf '0.%03d' "$DOUBLE_MS")"; printf 'DBLEND\n' >"$FIFO" 2>/dev/null ) &
      ;;
    3|9) state=0 ;;
    *) : ;;
  esac
}

on_long_timer() {
  nowms
  (( state == 1 )) || return
  long_fired=1; state=3
  act_long
  guard_until=$(( NOW + GUARD_MS ))
}

on_dblend_timer() {
  nowms
  (( state == 2 )) || return
  state=0
  act_single
  guard_until=$(( NOW + GUARD_MS ))
}

rm -f "$FIFO" 2>/dev/null
mkfifo "$FIFO" 2>/dev/null || { log "=== fatal: mkfifo failed"; exit 1; }
: >"$RAW"
echo $$ > /data/adb/f9sleep.pid
log "=== start pid=$$ dev=$DEV key=$KEYNAME double=${DOUBLE_MS}ms hold=${HOLD_MS}ms guard=${GUARD_MS}ms instant=$INSTANT (v12)"

power_daemon_start
if [[ -p $POWER_FIFO ]]; then
  exec 4>"$POWER_FIFO" 2>/dev/null || log "=== warn: power fifo open failed, will use input fallback"
else
  log "=== warn: $POWER_FIFO missing, will use input fallback"
fi

script -q -f -E never -c "/system/bin/getevent -lt $DEV" /dev/null >"$FIFO" 2>>"$LOG" &
exec 3<"$FIFO"

while :; do
  IFS= read -t 1 -r line <&3 || continue
  case $line in
    LONG)   on_long_timer; continue ;;
    DBLEND) on_dblend_timer; continue ;;
  esac
  case $line in
    *"$KEYNAME"*UP*)   on_up ;;
    *"$KEYNAME"*DOWN*) on_down ;;
  esac
done

rm -f /data/adb/f9sleep.pid
log "=== exit (event stream closed)"
