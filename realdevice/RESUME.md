# W527 5.10 + Android 12 GSI 真机可用状态（2026-12-20）

## 最终状态

- 内核 v38：Image sha256 `da8f3ea4…`，`cache-v38.img` sha256 `e4bd3fad…`，
  `kernel-5.10` 分支 `w527-full32` commit `beb5128b4`（基线 `9536d991b`）。
- 冷启动与 `adb reboot` 均正常：`sys.boot_completed=1`，`ro.crypto.state=encrypted`
  / `ro.crypto.type=file`，VINTF 全部 GOOD，桌面/触摸/传感器/按键/振动/充电可用，
  adb 稳定，无 Oops。`adb reboot` 连续两次验证：reboot notifier 设 RTC normal alarm
  +5s 后立刻 PMIC 断电，约 5s 后 RTC alarm 重新上电完成冷启动（期间主机短暂看到
  `1782:4d00 bcdDevice=24.16`，随后 `18d1:4ee7 bcdDevice=5.10` 枚举、约 20s 后 adb
  上线、约 50s 后 `boot_completed=1`）。
- 引导方式：UEFI boot（`boot-uefi-s16b.img`）+ cache FAT150（`Image.efi` v38 +
  `uws6152.dtb` 原厂运行时 FDT，`startup.nsh` 原厂串）。
- 显示：SwiftShader 软件渲染 412x502/30fps，hwcomposer.qemu 直接写 `/dev/graphics/fb0`，
  `w527usbfix.sh` 在 `sys.boot_completed=1` 后解绑 fbcon；`screen_off_timeout=
  2147483647`、蓝牙已禁用（新 userdata 需重设：`settings put system
  screen_off_timeout 2147483647`、`pm disable-user --user 0 com.android.bluetooth`）。
- 最终 vendor 备份：`/mnt/usb/data/W527-root/backup-20261220/vendor-5.10-booted.img`
  （sha256 `97727baf…`），含 QEMU HAL/SwiftShader/v32+v28 库、精简 manifest（11 HAL +
  kernel level 6 + sepolicy 32.0）、fstab `91651793…`（`/cache nofail`，无
  `formattable`）、`w527usbfix.sh` `483e3665…`（强制 USB 属性重置版）、
  `vdc-wrap.sh` `4f4f77a0…`（755 + `u:object_r:vdc_exec:s0`）、`fsverity-noop` 755。
- 调试用的 `w527logkmsg` 与提前 `start logd` 已从 vendor 移除。

## 关键坑（已解决，勿回退）

- **`vdc-wrap.sh` SELinux label 必须是 `u:object_r:vdc_exec:s0` 且 755**。deploy 曾把它
  改成 `vendor_configs_file`，5.10 init 的 `installkey /data` 调用 `/system/bin/vdc`
  （bind 到 vdc-wrap）失败 → `reboot_into_recovery`，表现出每次启动在 `late-fs` 后
  `reboot recovery`。`ls -i /system/bin/vdc /vendor/etc/vdc-wrap.sh` 应同 inode（501 字节）。
- **4.14 内核的裸块设备写入不持久**：`adb push`/`fsync`/`BLKFLSBUF` 写 boot 等不向 eMMC
  发 FLUSH CACHE，断电后丢；需要静态工具 `mmcflush`（MMC_IOC_CMD CMD6 FLUSH_CACHE）
  或直接用 FDL 写。4.14 系统里改写 boot 后重启会回到 4.14 内核。
- **切换 5.10 用 FDL**：`w boot boot-uefi-s16b.img; w cache cache-v38.img; w misc
  zero1m.img; reset`（不动 userdata）。
- **userdata 首次 FBE**：4.14 下 `make_f2fs -f -t 0 -O encrypt`（不能带 discard，
  5.10 eMMC discard -110 卡死）+ mmcflush 成干净空盘；fstab 不能加 `formattable`
  （5.10 fs_mgr 自动 `make_f2fs -g android` 带 discard 会卡死）。`w527usbfix.sh`
  首启检测 `/data/system` 不存在时只写 kmsg 不写 `/data`。
- **warm reboot**：PMIC watchdog warm reset 后 MUSB 控制器/PHY 残留（UDC 显示
  configured 但主机不枚举，偶尔卡启动）。v38 用 RTC normal alarm（只有 normal
  alarm 能从 power down 上电，aux alarm 只能唤醒深睡）+ reboot notifier 里立即
  `sc27xx_poweroff_do_poweroff()` 断电实现真冷启动；`arch/arm64/kernel/process.c`
  的 `machine_restart` 保留 armed 检查作 fallback，未 armed 时回退 WDT。
- `autodebug deploy` 的权限映射已修（`.sh`/`fsverity-noop` 755，
  `default.prop`/`build.prop` 600），但**不要**对全目录 chcon 成
  `vendor_configs_file`（会破坏 `vdc-wrap.sh` 的 `vdc_exec`）。

## 镜像与工具

- `/mnt/usb/data/W527-root/backup-20261220/`：`boot-uefi-s16b.img`（`3a1fad10…`）、
  `cache-v38.img`（`e4bd3fad…`）、`cache-v37.img`、`cache-v36.img`、`cache-v35.img`、
  `vendor-5.10-booted.img`（`97727baf…`）。
- `/mnt/usb/data/W527-root/backup-20261218/`：`boot-414-66.img`（`72324d47…`）、
  `dtb-414.img`、`vendor-414.img` 等 4.14 原厂备份。
- 工具：`autodebug/w527.py`（wait/info/shot/usb/logs/reboot-test/diag/deploy/
  full-check）；FDL `root/tools/spd_linux_long.py --wait 3600 --cmd "w ...;reset"`；
  host 侧 `mmcflush.c`/`blkflush.c` 曾在 `/tmp/opencode`（tmpfs，重启丢失）。

## 遗留

- 真实面板 DRM/DSI 驱动未启用（SwiftShader 软件渲染到 EFI VGA fb0，412x502）；
  音频路由、蓝牙/WiFi 等 5.10 驱动未启用；`vendor.sprd.hardware.combined` 无硬件
  crash loop（无碍启动，蓝牙包已禁用）。触摸 `hyn_ts`、传感器、按键、振动、充电驱动
  已 probe。
