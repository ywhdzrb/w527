#!/usr/bin/env bash
# 暗夜表盘部署脚本
#
# 用法：
#   bash deploy.sh            只更新资源（改图后用）
#   bash deploy.sh --rescan   清空 DB 触发重扫（改 XML 布局/开关后用）
#
# 依赖：adb 已连接手表（多设备时用 ANDROID_SERIAL 指定）

set -e
cd "$(dirname "$0")"

RESCAN=0
[ "$1" = "--rescan" ] && RESCAN=1

python3 gen.py
python3 preview.py
python3 make_dial.py

tar cf out/dial99001.tar -C out/dial .
adb push out/dial99001.tar /data/local/tmp/dial99001.tar >/dev/null

adb shell 'su -c "
mount -o rw,remount /
rm -rf /system/dw_config/dial/99001
mkdir -p /system/dw_config/dial/99001
tar xf /data/local/tmp/dial99001.tar -C /system/dw_config/dial/99001
chown -R root:root /system/dw_config/dial/99001
find /system/dw_config/dial/99001 -type d -exec chmod 755 {} +
find /system/dw_config/dial/99001 -type f -exec chmod 644 {} +
restorecon -R /system/dw_config/dial/99001
"'

if [ "$RESCAN" = "1" ]; then
    echo "清空 DB 触发重扫（设备重启后生效，约 80 秒）..."
    adb shell 'su -c "
cp /data/data/com.dw.launcher/databases/launcher.db /data/local/tmp/launcher.db.bak
"'
    adb shell 'am force-stop com.dw.launcher' || true
    # 用本地 sqlite 生成空表数据库再推回
    adb shell 'su -c "cp /data/data/com.dw.launcher/databases/launcher.db /sdcard/l.db; chown shell:shell /sdcard/l.db"'
    adb pull /sdcard/l.db work/l.db >/dev/null
    sqlite3 work/l.db "DELETE FROM t_clock_config;"
    adb push work/l.db /data/local/tmp/l_empty.db >/dev/null
    adb shell 'su -c "
cat /data/local/tmp/l_empty.db > /data/data/com.dw.launcher/databases/launcher.db
rm -f /data/data/com.dw.launcher/databases/launcher.db-wal
rm -f /data/data/com.dw.launcher/databases/launcher.db-shm
sync
reboot
"'
    sleep 2
    for i in $(seq 1 240); do
        b=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
        [ "$b" = "1" ] && { echo "BOOT OK (${i}s)"; break; }
        sleep 1
    done
else
    adb shell 'su -c "am force-stop com.dw.launcher"'
    sleep 6
fi

adb shell 'input keyevent 224; input keyevent 3'
sleep 2
adb exec-out screencap -p > out/onwatch.png
echo "完成，当前表盘截图: out/onwatch.png"
