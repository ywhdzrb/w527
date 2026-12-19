#!/system/bin/sh
# W527: 开机 USB 兜底与启动日志。
# 冷启动时 UDC 已是 configured，直接记录日志退出；warm reboot 后如果 USB 没枚举
# （/sys/class/udc/*/state 不是 configured），先走属性状态机恢复，再直接操作
# configfs 重新绑定 UDC。所有输出与本次启动的 dmesg 落到 /data/w527/，
# 即使 adb 不在，下次冷启动后仍可读。

LOGDIR=/data/w527
mkdir -p $LOGDIR
chmod 755 $LOGDIR
TS=$(date +%Y%m%d-%H%M%S 2>/dev/null)
[ -z "$TS" ] && TS=$(cut -d' ' -f1 /proc/uptime 2>/dev/null)
LOG="$LOGDIR/usbfix-$TS.log"
exec > "$LOG" 2>&1

echo "=== usbfix start $TS uptime=$(cut -d' ' -f1 /proc/uptime) ==="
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

# 等待 boot_completed=1（最多 180s）
n=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $n -lt 90 ]; do
    sleep 2
    n=$((n + 1))
done
echo "boot_completed=$(getprop sys.boot_completed) waited_iter=$n"
# 系统启动完成后再解绑 fbcon，避免内核日志/光标覆盖 HWC 画面；
# 启动卡在早期时不解绑，屏幕保留最后日志便于拍照定位
if [ "$(getprop sys.boot_completed)" = "1" ] && [ -e /sys/class/vtconsole/vtcon1/bind ]; then
    echo 0 > /sys/class/vtconsole/vtcon1/bind 2>/dev/null
fi
for p in sys.usb.config sys.usb.state sys.usb.configfs sys.usb.ffs.ready sys.usb.controller init.svc.adbd; do
    echo "$p=$(getprop $p)"
done
echo "--- udc ---"
ls -l /sys/class/udc 2>&1
udc_state=""
for u in /sys/class/udc/*; do
    if [ -e "$u" ]; then
        s=$(cat "$u/state" 2>&1)
        echo "$u/state=$s"
        udc_state="$s"
    fi
done
echo "--- configfs ---"
ls -l /config/usb_gadget/g1 2>&1 | head -30
ls -l /config/usb_gadget/g1/configs/b.1 2>&1

if [ "$(getprop sys.usb.state)" = "adb" ] && [ "$udc_state" = "configured" ] && [ -e /config/usb_gadget/g1/configs/b.1/f1 ]; then
    echo "usb already configured, nothing to do"
    exit 0
fi

echo "=== usb not configured (udc_state=$udc_state), recovery ==="
setprop sys.usb.config none
sleep 1
setprop sys.usb.config adb
sleep 2
udc_state=""
for u in /sys/class/udc/*; do [ -e "$u" ] && udc_state=$(cat "$u/state" 2>/dev/null); done
echo "after property flow: state=$(getprop sys.usb.state) udc_state=$udc_state"
if [ "$(getprop sys.usb.state)" = "adb" ] && [ -e /config/usb_gadget/g1/configs/b.1/f1 ]; then
    echo "recovered by property flow"
    exit 0
fi

echo "property flow failed, direct rebind"
ctlr="$(getprop sys.usb.controller)"
[ -z "$ctlr" ] && ctlr="musb-hdrc.1.auto"
echo none > /config/usb_gadget/g1/UDC
echo "udc none rc=$?"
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
echo "udc bind ($ctlr) rc=$?"
setprop sys.usb.state adb
for u in /sys/class/udc/*; do [ -e "$u" ] && echo "final $u/state=$(cat "$u/state" 2>&1)"; done
echo "direct rebind done"
