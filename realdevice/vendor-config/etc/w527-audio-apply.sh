#!/system/bin/sh
# boot_completed 后把 audio HIDL 库从 goldfish 实现临时切换为 legacy 封装
# （legacy 封装通过 hw_get_module_by_class("audio","primary") 加载
# audio.primary.uws6152_1h10_go.so）。用 bind mount 不写 /vendor 原文件，
# 重启后自动恢复 goldfish，避免 audioserver 开机早期走自定义 HAL 导致卡死。
H=/vendor/lib64/hw
SRC="$H/android.hardware.audio.legacy@6.0-impl.ranchu.so"
DST="$H/android.hardware.audio@6.0-impl.ranchu.so"
mount --bind "$SRC" "$DST" || exit 1
setprop ctl.restart vendor.audio-hal
