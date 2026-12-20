#!/system/bin/sh
# W527: 开机 USB 兜底与启动日志。
# 冷启动时 UDC 已是 configured，直接记录日志退出；warm reboot 后如果 USB 没枚举
# （/sys/class/udc/*/state 不是 configured），先走属性状态机恢复，再直接操作
# configfs 重新绑定 UDC。
# 首次启动 /data 尚未完成 FBE 初始化（没有 /data/system 或 /data/misc）时不写 /data，
# 只在 /dev/kmsg 输出，避免在未加密的 /data 根目录创建目录影响 vold 初始化。

LOGDIR=/data/w527
if [ ! -d /data/system ] || [ ! -d /data/misc ]; then
    LOGDIR=""
else
    mkdir -p "$LOGDIR" 2>/dev/null
    chmod 755 "$LOGDIR" 2>/dev/null
fi
TS=$(date +%Y%m%d-%H%M%S 2>/dev/null)
[ -z "$TS" ] && TS=$(cut -d' ' -f1 /proc/uptime 2>/dev/null)
LOG=""
[ -n "$LOGDIR" ] && LOG="$LOGDIR/usbfix-$TS.log"

out() {
    if [ -n "$LOG" ]; then echo "$*" >> "$LOG"; fi
    echo "<0>W527USBFIX $*" > /dev/kmsg 2>/dev/null
}

out "start $TS uptime=$(cut -d' ' -f1 /proc/uptime) logdir=${LOGDIR:-none}"
if [ -n "$LOGDIR" ]; then
    dmesg > "$LOGDIR/dmesg-$TS.log" 2>/dev/null
    dmesg | grep -iE 'musb|udc|usb|gadget|W527|phy' > "$LOGDIR/usb-$TS.log" 2>/dev/null
    # 保存 ramoops/pstore 里上一次启动的日志（冷启动后可能保留）
    if [ -d /sys/fs/pstore ]; then
        ls -l /sys/fs/pstore > "$LOGDIR/pstore-list-$TS.log" 2>&1
        for f in /sys/fs/pstore/*; do
            [ -f "$f" ] || continue
            cat "$f" > "$LOGDIR/pstore-$(basename "$f")-$TS.log" 2>/dev/null
        done
    fi
fi

# 等待 boot_completed=1（最多 180s）
n=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $n -lt 90 ]; do
    sleep 2
    n=$((n + 1))
done
out "boot_completed=$(getprop sys.boot_completed) waited_iter=$n"
# 系统启动完成后再解绑 fbcon，避免内核日志/光标覆盖 HWC 画面；
# 启动卡在早期时不解绑，屏幕保留最后日志便于拍照定位
if [ "$(getprop sys.boot_completed)" = "1" ] && [ -e /sys/class/vtconsole/vtcon1/bind ]; then
    echo 0 > /sys/class/vtconsole/vtcon1/bind 2>/dev/null
fi
for p in sys.usb.config sys.usb.state sys.usb.configfs sys.usb.ffs.ready sys.usb.controller init.svc.adbd; do
    out "$p=$(getprop $p)"
done
udc_state=""
for u in /sys/class/udc/*; do
    if [ -e "$u" ]; then
        s=$(cat "$u/state" 2>&1)
        out "udc $u/state=$s"
        udc_state="$s"
    fi
done

# 无条件重置一次 USB 属性状态机（解绑再重绑 UDC / 重启 adbd）：
# warm reset 后 UDC 常残留 configured 状态但主机没有枚举，重绑可重新触发
# MUSB 的 pullup/SOFTCONN；冷启动时只造成一次 1~2s 的 USB 重枚举。
# 注意：logkmsg/w527usbfix 的 kmsg 用 <0> 级别；这里走属性流由 system 规则重绑。
out "force usb property reset (udc_state=$udc_state)"
setprop sys.usb.config none
sleep 1
setprop sys.usb.config adb
sleep 2
udc_state=""
for u in /sys/class/udc/*; do [ -e "$u" ] && udc_state=$(cat "$u/state" 2>/dev/null); done
out "after property flow: state=$(getprop sys.usb.state) udc_state=$udc_state"
if [ "$(getprop sys.usb.state)" = "adb" ] && [ -e /config/usb_gadget/g1/configs/b.1/f1 ]; then
    out "recovered by property flow"
    exit 0
fi

out "property flow failed, direct rebind"
ctlr="$(getprop sys.usb.controller)"
[ -z "$ctlr" ] && ctlr="musb-hdrc.1.auto"
echo none > /config/usb_gadget/g1/UDC
out "udc none rc=$?"
setprop sys.usb.ffs.ready 0
stop adbd
rm -f /config/usb_gadget/g1/configs/b.1/f1
echo "adb" > /config/usb_gadget/g1/configs/b.1/strings/0x409/configuration
ln -sf /config/usb_gadget/g1/functions/ffs.adb /config/usb_gadget/g1/configs/b.1/f1
setprop sys.usb.configfs 1
setprop sys.usb.config adb
start adbd
sleep 1
echo "$ctlr" > /config/usb_gadget/g1/UDC
out "udc bind ($ctlr) rc=$?"
setprop sys.usb.state adb
for u in /sys/class/udc/*; do [ -e "$u" ] && out "final $u/state=$(cat "$u/state" 2>&1)"; done
out "direct rebind done"
