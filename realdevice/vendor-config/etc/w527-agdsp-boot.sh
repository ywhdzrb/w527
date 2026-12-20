#!/system/bin/sh
# 通过 audiocp_boot sysfs 从 l_agdsp 分区加载 5MB 固件并启动 AGDSP。
# UEFI 启动链不经过 U-Boot 的 modem_entry()，AGDSP 需由系统侧自行引导。
S=/sys/bus/platform/devices/audiocp_boot
i=0
while [ ! -e "$S/agdsp" ] && [ "$i" -lt 50 ]; do
	sleep 0.2
	i=$((i + 1))
done
[ -e "$S/agdsp" ] || exit 1

# AGCP 上电就绪依赖启动时机，过早唤醒会超时（驱动返回 -EBUSY），失败就重试
i=0
while [ "$i" -lt 8 ]; do
	echo 0 > "$S/stop"
	dd if=/dev/block/by-name/l_agdsp of="$S/agdsp" bs=4096 count=1280 2>/dev/null
	if echo 1 > "$S/start" 2>/dev/null; then
		exit 0
	fi
	sleep 1
	i=$((i + 1))
done
exit 1
