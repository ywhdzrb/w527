# 真机 5.10 + Android 12 GSI 配置

W527 真机（UWS6152）跑 Linux 5.10 + Android 12 GSI 时 `/vendor` 里被修改或新增的关键配置，从真机分区原样拉回，方便对照与重建。完整 vendor 镜像（约 400MB，含 QEMU 图形/音频/健康 HAL 库与 SwiftShader）不入库，备份在 `/mnt/usb/data/W527-root/backup-20261220/vendor-5.10-booted.img`。

## vendor-config

路径与 `/vendor` 下一致：

- `etc/init/w527-graphics.rc`：SwiftShader 图形栈属性与 HAL 服务定义（health@2.1、audio、composer@2.3、gralloc@3.0），`on early-fs` 解绑 fbcon（`vtconsole/vtcon1/bind 0`）。
- `etc/init/hw/init.uws6152_1h10_go.usb.rc`：on init 建 configfs gadget/ffs.adb、预设 adb/odsign 属性、bind vdc-wrap 与 fsverity-noop、启动 adbd；early-fs 建 `/dev/block/mmcblk0rpmb` 软链；post-fs 提前起 rpmbproxy；`on boot` 启 `w527usbfix`、`on property:sys.usb.config=none` 时切回 `adb`。
- `etc/w527usbfix.sh`：开机后把 dmesg、USB/UDC 状态与 pstore 保存到 `/data/w527/`；若 UDC 未 configured 先走 `sys.usb.config none → adb` 恢复，再直接重绑 configfs UDC（warm reboot 后 USB 未枚举的兜底与取证）。
- `etc/init/init_expand.rc`：原厂 exec 段已注释。
- `etc/init/storageproxyd_androidp.rc`：rpmb 路径改为 `/dev/mmcblk0rpmb`。
- `etc/vintf/manifest.xml`：精简为 11 个 HAL（graphics allocator 3.0 / composer 2.3 / mapper 3.0、keymaster 3.0、audio 6.0 / effect 6.0、health 2.1、drm 1.3、gatekeeper 1.0、media.omx 1.0、power 1.2），带 `<kernel target-level="6"/>` 与 sepolicy 32.0，用于通过 VINTF 兼容性检查。
- `etc/fstab.uws6152_1h10_go`：真实 FBE（`fileencryption=aes-256-xts`），`/cache` 加 `nofail`。
- `etc/vdc-wrap.sh`：只把 `cryptfs enablefilecrypto`/`cryptfs init_user0` 转发给 `/vendor/etc/vdc-real`。**必须保持 755 且 SELinux label 为 `u:object_r:vdc_exec:s0`**（被改成 vendor_configs_file 会导致 5.10 init 的 vdc 调用失败、`installkey /data` 触发 reboot recovery）。
- `etc/fsverity-noop`：bind 覆盖 `/system/bin/fsverity_init` 的 no-op。
- `default.prop`、`build.prop`、`ueventd.rc`：`ro.vndk.version=32`、`/dev/mmcblk0rpmb` 权限等。

其余 vendor 内容（SwiftShader 三库、`hwcomposer.qemu.so`、`gralloc.qemu.so`、mapper@3.0、`qemu-allocator`、`composer@2.3-service`、`audio.service`、`health@2.1-service`、v32/v28 vndk 库与旧的 4.14 HAL 库）来自构建产物，不逐文件入库。

## 内核与镜像

- `kernel-5.10.config`：5.10 内核最终配置（含 full32 BSP 选项与 Android 12 FCM 6 要求的 GKI 配置；`make olddefconfig` 后全部满足 compatibility_matrix.6 的内核配置要求）。
- 真机引导：UEFI boot `boot-uefi-s16b.img` + cache 分区 FAT150（`Image.efi` = `kernel-5.10/arch/arm64/boot/Image`、`uws6152.dtb` = 原厂运行时 FDT、`startup.nsh`、`simpleinit.uefi.cfg`）。
- cache 镜像重建：对备份的 cache 镜像用 `mcopy -o Image.efi ::/Image.efi` 替换（`mtools`），或 `mkfs.vfat -n W527BOOT -F 32` 新建后拷入四个文件；FAT150 有 124MB 余量。
- 镜像备份目录 `/mnt/usb/data/W527-root/backup-20261220/`：`boot-uefi-s16b.img`（sha256 `3a1fad10…`）、`cache-fat150-t55.img`（v34，sha256 `222e6c45…`）、`vendor-5.10-booted.img`（sha256 `c8f12eca…`）。
- 5.10 软件 `reboot` 会卡在 kernel restart，改完 cache/boot/vendor 后需手动长按电源 10 秒断电，等 2 秒后按电源开机。
