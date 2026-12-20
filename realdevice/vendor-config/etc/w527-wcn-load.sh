#!/system/bin/sh
# 加载 WCN WiFi/BT 驱动模块（UEFI 启动链没有 vendor init 的模块加载步骤）
insmod /vendor/lib/modules/sprdbt_tty.ko 2>/dev/null

# wcn.rc 在 post-fs-data 里 chown 这些节点，那时模块还没加载、节点不存在，这里补上
for f in /sys/class/rfkill/rfkill0/state /sys/class/rfkill/rfkill0/type \
	/sys/devices/platform/sprd-mtty/dumpmem; do
	[ -e "$f" ] && chown bluetooth:3001 "$f" && chmod 660 "$f"
done

insmod /vendor/lib/modules/sprdwl_ng.ko 2>/dev/null
