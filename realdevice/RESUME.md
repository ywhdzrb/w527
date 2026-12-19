# W527 5.10 调试续接（2026-12-20 暂停）

## 当前状态

- 通过 FDL 刷回 4.14 后设备运行 4.14 内核 + Android 12 GSI，adb 在线（root）。
- 在 4.14 系统里用 `adb push` 写好的 `boot-uefi-s16b.img` / `cache-v36.img`（`sync + drop_caches` 后直接读回 sha 均正确），在 `reboot` 或 `sysrq b` 后都会变回 `boot-414-66.img`（sha `72324d47…`）与 cache sha `b605fb2b…`，启动的仍是 4.14 内核，原因未定位（疑似 4.14 系统服务或 U-Boot 回滚）。因此不要再用 4.14 adb 写 boot/cache 切换系统，改用 FDL 直接写。
- 最后一次 FDL 刷写（04:17:19）执行了 `w cache cache-v36.img; w boot boot-uefi-s16b.img; reset`，之后设备被关机，状态待明天确认。

## 已修复并持久在 vendor 分区

- `/vendor/etc/fsverity-noop` 权限恢复 755（之前 `autodebug deploy` 把所有非 `.sh` 文件设成 644，导致冷启动卡在 fs 阶段；工具已修复权限映射）。
- `w527-graphics.rc` 去掉 early-fs 的 fbcon 解绑；改由 `w527usbfix.sh` 在 `sys.boot_completed=1` 后解绑，启动卡住时屏幕保留最后内核/init 日志。
- `w527usbfix.sh`（sha `838e6d6c…`）：on boot 启动，把 dmesg、USB/UDC 状态、pstore 写 `/data/w527/`；UDC 未 configured 时先 `sys.usb.config none → adb` 恢复，再直接重绑 configfs UDC。
- `init.uws6152_1h10_go.usb.rc`：on boot start w527usbfix；`on property:sys.usb.config=none` 时切回 `adb`。
- 4.14 下 `/vendor` 已 remount rw 修改过，重启后修改保留。

## 未解决问题

1. warm reboot（PMIC watchdog 复位）后：可能卡在启动早期（屏幕停在早期日志），或到桌面但 USB 不枚举、无 adb；断电冷启动正常。可能是 warm reset 后硬件/驱动状态未完全复位（MUSB/UDC 或早期挂载）。
2. 4.14 系统/引导链为何把 boot/cache 回滚成 4.14 镜像未定位。
3. 待验证 5.10 冷启动 + 新 vendor rc（fbcon 延后解绑、fsverity 权限修复）是否正常；若 5.10 冷启动后 adb 在线，先读 `/data/w527/` 看 warm boot 是否留下日志。

## 关键文件

- `/mnt/usb/data/W527-root/backup-20261220/`：`boot-uefi-s16b.img`（sha `3a1fad10…`）、`cache-v36.img`（sha `7c0603cb…`，Image v36 sha `37df29b1…`）、`cache-fat150-t55.img`、`vendor-5.10-booted.img`（旧版）、`fdl-boot-uefi.sh`、`fdl-restore-414.sh`。
- `/mnt/usb/data/W527-root/backup-20261218/`：`boot-414-66.img`（sha `72324d47…`）、`dtb-414.img`（sha `75bcdb92…`）、`vendor-414.img`、`cache-orig.img`。
- `/tmp/opencode/`：临时文件（tmpfs，主机重启会丢）；`zero1m.img`、`cache-v36.img`。
- `autodebug/w527.py`：主机工具（`wait/info/shot/usb/logs/reboot-test/diag/deploy/full-check`）。
- `realdevice/vendor-config/`：真机 vendor 配置；`realdevice/kernel-5.10.config`：内核配置。

## 明天第一步

1. 通电开机看屏幕：进 5.10 桌面则看 adb 是否在线（用 `./autodebug/w527.py wait/info/shot/usb`）；卡在内核日志则拍照看最后一行。
2. 若需 FDL：长按电源 10 秒断电 → 等 2 秒 → 按住侧键 → 插 USB 四点线，然后运行 `root/tools/spd_linux_long.py --wait 3600 --cmd "w cache .../cache-v36.img;w boot .../boot-uefi-s16b.img;reset"`。
3. 需回 4.14 且要 adb 时：FDL `w boot boot-414-66.img;w dtb dtb-414.img;w userdata /tmp/opencode/zero1m.img;w misc /tmp/opencode/zero1m.img;reset`（清 userdata 才会进 4.14 adb）。
