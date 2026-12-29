# 真机 5.10 + Android 12 GSI 配置

W527 真机（UWS6152）跑 Linux 5.10 + Android 12 GSI 时 `/vendor` 里被修改或新增的关键配置，从真机分区原样拉回，方便对照与重建。完整 vendor 镜像（约 400MB，含 QEMU 图形/音频/健康 HAL 库与 SwiftShader）不入库，备份在 `$W527_BACKUP/backup-20261220/vendor-5.10-booted.img`。

## vendor-config

路径与 `/vendor` 下一致：

- `etc/init/w527-graphics.rc`：SwiftShader 图形栈属性与 HAL 服务定义（health@2.1、audio、composer@2.3、gralloc@3.0），`on early-fs` 解绑 fbcon（`vtconsole/vtcon1/bind 0`），`on boot` 启动 `w527-agdsp-boot` 与 `w527-wcn-load` oneshot 服务，`on property:sys.boot_completed=1` 启动 `w527-audio-apply`。
- `etc/w527-audio-apply.sh`：boot 完成后 `mount --bind` 把 `android.hardware.audio.legacy@6.0-impl.ranchu.so` 临时盖到 `android.hardware.audio@6.0-impl.ranchu.so` 上（走 legacy primary HAL 适配层）并 `setprop ctl.restart vendor.audio-hal`；bind mount 重启自动消失，避免开机早期 audioserver 走 legacy HAL 卡死。
- `vendor-tools/w527_audio_hal/`：64 位 legacy audio HAL 源码（`audio_primary_w527.c`）、AOSP 12 头文件与 `build.sh`；产物 `audio.primary.uws6152_1h10_go.so` 放 `/vendor/lib64/hw/`（不入库）。播放写 `/dev/audio_pipe_effect`，首次写入前用 tinymix 加载 VBC profile/路由并检查 AGDSP status。
- `etc/init/hw/init.uws6152_1h10_go.usb.rc`：on init 建 configfs gadget/ffs.adb、预设 adb/odsign 属性、bind vdc-wrap 与 fsverity-noop、启动 adbd；early-fs 建 `/dev/block/mmcblk0rpmb` 软链；post-fs 提前起 rpmbproxy；`on boot` 启 `w527usbfix`、`on property:sys.usb.config=none` 时切回 `adb`。
- `etc/w527usbfix.sh`：开机后把 dmesg、USB/UDC 状态与 pstore 保存到 `/data/w527/`；若 UDC 未 configured 先走 `sys.usb.config none → adb` 恢复，再直接重绑 configfs UDC（warm reboot 后 USB 未枚举的兜底与取证）。
- `etc/init/init_expand.rc`：原厂 exec 段已注释。
- `etc/init/storageproxyd_androidp.rc`：rpmb 路径改为 `/dev/mmcblk0rpmb`。
- `etc/vintf/manifest.xml`：精简为 13 个 HAL（graphics allocator 3.0 / composer 2.3 / mapper 3.0、keymaster 3.0、audio 6.0 / effect 6.0、health 2.1、drm 1.3、gatekeeper 1.0、media.omx 1.0、power 1.2、bluetooth 1.0、wifi.supplicant 1.1），带 `<kernel target-level="6"/>` 与 sepolicy 32.0，用于通过 VINTF 兼容性检查。同名的 HIDL HAL 只能声明一个版本块（wifi.supplicant 两个 1.0/1.1 块会让 system_server 卡死）。
- `etc/w527-agdsp-boot.sh`：开机从 `l_agdsp` 分区经 sysfs 载入 AGDSP 5MB 固件并启动（首次 AGCP 唤醒超时自动重试）。
- `etc/w527-wcn-load.sh`：开机加载 `sprdbt_tty.ko`/`sprdwl_ng.ko`，并修正 `rfkill0` 与 `sprd-mtty/dumpmem` 属主（`bluetooth:3001` 660）。
- `etc/init/android.hardware.bluetooth@1.0-service.unisoc.rc`：从 `init-disabled` 恢复的蓝牙 HAL 服务（需 manifest bluetooth 条目）。
- `etc/init-disabled/`：禁用的 `vendor.sprd.hardware.combined@1.0-service.rc`（无硬件 crash loop）。
- `/vendor/lib64/libw527_builtins.so` 与 patched `/vendor/bin/hw/wpa_supplicant`（加 `DT_NEEDED libw527_builtins.so`）：源码与构建脚本见 `vendor-tools/w527_builtins/`；生成物在 vendor 备份镜像里，不入库。
- `/vendor/lib/modules/sprdwl_ng.ko`、`sprdbt_tty.ko`：5.10 内核 `CONFIG_WCN_WLAN=m`/`CONFIG_WCN_BT=m` 构建产物，覆盖原厂 4.14 模块，不入库。
- `etc/fstab.uws6152_1h10_go`：真实 FBE（`fileencryption=aes-256-xts`），`/cache` 加 `nofail`。
- `etc/vdc-wrap.sh`：只把 `cryptfs enablefilecrypto`/`cryptfs init_user0` 转发给 `/vendor/etc/vdc-real`。**必须保持 755 且 SELinux label 为 `u:object_r:vdc_exec:s0`**（被改成 vendor_configs_file 会导致 5.10 init 的 vdc 调用失败、`installkey /data` 触发 reboot recovery）。
- `etc/fsverity-noop`：bind 覆盖 `/system/bin/fsverity_init` 的 no-op。
- `default.prop`、`build.prop`、`ueventd.rc`：`ro.vndk.version=32`、`/dev/mmcblk0rpmb` 权限等。

其余 vendor 内容（SwiftShader 三库、`hwcomposer.qemu.so`、`gralloc.qemu.so`、mapper@3.0、`qemu-allocator`、`composer@2.3-service`、`audio.service`、`health@2.1-service`、v32/v28 vndk 库与旧的 4.14 HAL 库）来自构建产物，不逐文件入库。

## 内核与镜像

- `kernel-5.10.config`：5.10 内核最终配置（含 full32 BSP 选项、Android 12 FCM 6 要求的 GKI 配置、`CONFIG_SND_SOC_SPRD*`、`CONFIG_WCN_WLAN=m`/`CONFIG_WCN_BT=m`；DRM 调试版额外 `CONFIG_DRM_SPRD=y`，master 由 `/sys/module/sprd_drm/parameters/bringup` 触发，见 [realdevice-5.10.md](../guides/realdevice-5.10.md)）。
- 真机引导：UEFI boot `boot-uefi-s16b.img` + cache 分区 FAT150（`Image.efi` = `kernel-5.10/arch/arm64/boot/Image`、`uws6152.dtb` = 原厂运行时 FDT、`startup.nsh`、`simpleinit.uefi.cfg`）。
- cache 镜像重建：对备份的 cache 镜像用 `mcopy -o Image.efi ::/Image.efi` 替换（`mtools`），或 `mkfs.vfat -n W527BOOT -F 32` 新建后拷入四个文件；FAT150 有 124MB 余量。在线更新（已 root）：挂 `/dev/block/by-name/cache` 为 vfat rw，拷成 `Image.efi`，`sync`、`umount`，再 `adb reboot`（v38 起 RTC+PMIC 冷重启可用）。
- 镜像备份目录 `$W527_BACKUP/backup-20261220/`：`boot-uefi-s16b.img`、`cache-v62-full.img`（v62 内核 `de1f12b33`，WCN+AGDSP+音频 HAL；sha256 `590af049…`）、`vendor-5.10-wcn-final.img`（sha256 `3539f97a…`，含 WCN 模块、libw527_builtins、patched wpa_supplicant、manifest、agdsp/wcn 脚本；audio 相关文件随后追加）、`cache-v65-full.img`（DRM 调试版 v65 `369ba7a2c`）；原厂回滚用 `$W527_BACKUP/partitions/*.bin` + `backup-20261218/userdata-mmclk0p42.img`。
- **当前状态（2026-12-25）**：5.10 驱动移植已收口（内核 `c3ae69308`，同步 4.14 zdc-kernel 驱动并补齐 `i2c-sprd-hw`、`sc2703` 稳压器、`fan54015` 充电驱动，修复显示路径 `i2c-sprd`/`sprd_dsi` 两处 modeset 阻断，待真机验证）。真机已刷回 4.14 KSU 内核 #103（`boot-root-414-103.img`，含 KVM 与 `ext4_unregister_sysfs` 幂等修复），2026-12-29 升级刷入 #104（`boot-root-414-104.img`，BakaSU main 177b0144），5.10 真机验证暂停（见 [realdevice-5.10.md](../guides/realdevice-5.10.md)）；5.10 可启动快照保留在 `$W527_BACKUP/backup-20261220/` 与内核分支 `w527-full32`。
