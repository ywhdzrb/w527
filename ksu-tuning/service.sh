#!/system/bin/sh
# 已废弃（2026-12-22）：灭屏降频守护导致待机/后台卡顿，设备端已 touch disable，勿再部署
# W527 性能/省电调优（KSU 模块 service.sh）
#
# 三部分：
# 1. schedutil 升频快、降频慢（触摸/滑动响应更跟手）
# 2. eMMC IO 调度器 noop（单队列低开销）
# 3. 灭屏时 CPU 最高频限制到 962MHz，亮屏恢复 1.82GHz

sleep 15

# —— schedutil ——
for p in 0 3; do
    d=/sys/devices/system/cpu/cpufreq/policy$p/schedutil
    [ -f "$d/up_rate_limit_us" ] && echo 100 > "$d/up_rate_limit_us"
    [ -f "$d/down_rate_limit_us" ] && echo 2000 > "$d/down_rate_limit_us"
done

# —— IO 调度器 ——
echo noop > /sys/block/mmcblk0/queue/scheduler 2>/dev/null

# —— vm ——
echo 100 > /proc/sys/vm/swappiness

# —— 灭屏降频守护（setsid 防挂断） ——
setsid sh -c '
while true; do
    bp=$(cat /sys/class/backlight/sprd_backlight/bl_power 2>/dev/null)
    if [ "$bp" = "4" ]; then
        echo 962000 > /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 2>/dev/null
        echo 962000 > /sys/devices/system/cpu/cpufreq/policy3/scaling_max_freq 2>/dev/null
    else
        echo 1820000 > /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 2>/dev/null
        echo 1820000 > /sys/devices/system/cpu/cpufreq/policy3/scaling_max_freq 2>/dev/null
    fi
    sleep 0.3
done
' &

