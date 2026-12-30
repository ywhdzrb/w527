# 故障排查

已知遗留与当前状态以 [status.md](../status.md) 为准；刷机与恢复见 [flashing.md](flashing.md)、[realdevice-5.10.md](realdevice-5.10.md)；QEMU 见 [qemu-5.10.md](qemu-5.10.md)。

## 4.14 日常系统

### 充电慢 / 输入限流卡在 100mA 档

- 症状：插电后净充电电流在 -0.29~+0.15A 抖动、熄屏也只有约 +50mA，电量计数长期不动。
- 排查：`i2cget -y -f 4 0x6a 0x07` 读 eta6947 `REG7`，bit3 是 `EN_ILIM_2`。正常应为 `0x0e`（bit3=1 + 低 3 位 6 = IIN_LIMIT_2 的 3A 档）；若读到 `0x06`（bit3=0，3A 档虽已写入但不生效），且 `REG1=0x00`，芯片回退到 `IIN_LIMIT1` 第 0 档 100mA。
- 原因：芯片复位会清掉 `REG7` bit3；旧的 `eta6947-charger.c` 只在 `hw_init()` 写一次 `EN_ILIM_2`，`set_limit2_current()` 只写低 3 位，`feed_watchdog()` 只写 `REG0`，复位后没有恢复路径。
- 修复：内核 #105 起，`set_limit2_current()` 写 `IIN_LIMIT_2` 时同时置 `EN_ILIM_2=1`，`feed_watchdog()` 每次喂狗（charger-manager 约 5s 轮询）也恢复该位。临时手段：`i2cset -y -f 4 0x6a 0x07 0x0e` 立即恢复；设备端 `chargeboost` 模块的 `set_vindpm.py` 也保留了 5s 轮询兜底。
- 另一层限制：5V/1A 充电头 + 约 0.8Ω 线空载也只能拉 0.55~0.6A，Freehand/WebView 高负载（约 200% CPU）时屏亮净充电约 0.3A 属正常。

### 开 WiFi 后卡顿、发热、logd 刷屏

- 症状：WiFi 打开后整机卡顿，四核跑满 1.82GHz，`logd` 高占用，WiFi 实际 `DISCONNECTED`（流量走 LTE）。
- 原因：`/vendor/etc/init/hw/init.common.rc` 的三个 supplicant service 带 `-dd`；`p2p-dev-wlan0` 接口初始化失败（`nl80211: Could not set interface UP` / `Failed to initialize driver interface` / `rfkill: Cannot get wiphy information`）后 `wpa_supplicant` 死循环。
- 处理：临时 `adb shell su -c 'svc wifi disable'` 恢复（`wpa_supplicant` 退出、load 回落）；根治是在 `wpa_supplicant.conf`（`/vendor/etc/wifi/` 或 `/data/vendor/wifi/wpa/`）加 `p2p_disabled=1`，并去掉 `init.common.rc` 里的 `-dd`。不改的情况下重开 WiFi 会复发。

### 刷完内核首次启动模块/伪装不生效

KernelSU 升级后首次启动有 post-fs-data 空窗（首次替换 `/data/adb/ksud`）。重启一次即可恢复，见 [status.md](../status.md)。

### 关机或 umount 时 oops

`ext4_unregister_sysfs` 不幂等：KernelSU 的 `nuke-ext4-sysfs` 提前删除 `/proc/fs/ext4/<sb>` 后，关机阶段 `ext4_put_super` 再用悬空 `sbi->s_proc` 触发 UAF。内核 #103 起幂等（`sbi->s_proc = NULL`），见 [kernel.md](../reference/kernel.md)。

### 改内核结构体后原厂 vendor 模块崩溃

原厂预编译 vendor 模块硬编码了结构体字段偏移（如 `sprdwl_ng.ko` 读 `current->nsproxy` 偏移 1856）。开启 KVM 等会 select `PREEMPT_NOTIFIERS`/`MMU_NOTIFIER` 并改变 `task_struct`/`mm_struct` 布局，导致 `strlen` oops、`panic_on_oops` 重启。用 `pahole` 核对偏移，把新字段移到结构体末尾，见 [kernel.md](../reference/kernel.md)。

### KernelSU 模块禁用无效

不能用目录名加 `.disabled` 后缀，KernelSU 不认，仍会当作正常模块加载。在模块目录内创建 `disable` 文件，或把整个目录移出 `/data/adb/modules/`（如移到 `/data/adb/modules-disabled/`），见 [root-4.14.md](../reference/root-4.14.md)。

### 日常卡顿

检查是否启用了 `modules/ksu-tuning`（灭屏降频，2026-12-22 已停用，勿再启用）。指纹 HAL（`MICROARRAY`）日志较啰嗦，日志占比高不等于故障。

### 刷机失败或写入不生效

大分区（system 4.9G）必须用 `root/tools/spd_linux_long.py`（deadline 3600s），普通 `spd_linux.py` 会在写完前被 SIGTERM；写入 boot 后读回 `sha256sum` 一致再重启；`adb root` 后等 2–3 秒确认 `adb shell id` 为 uid=0 再操作块设备。细节见 [flashing.md](flashing.md)。

## 5.10 真机

- **卡 system_server / 进不了桌面**：VINTF 中同名 HIDL HAL 不能声明两个不同 minor 版本块；用 `tools/autodebug/w527.py diag` 收集日志，见 [autodebug.md](autodebug.md)。
- **改 audio HAL 后 audioserver 卡死**：不要直接覆盖 `/vendor/lib64/hw/android.hardware.audio@6.0-impl.ranchu.so`，必须用 `w527-audio-apply.sh` 在 boot_completed 后 `mount --bind`；也不要用 `init.common.rc` 的 `setenv LD_PRELOAD`。
- **`adb reboot` 后 USB 不枚举**：PMIC watchdog warm reset 会残留 MUSB 状态。v37/v38 起 `adb reboot` 走 RTC alarm + PMIC poweroff 真冷启动，已可用；旧镜像遇到时断电冷启动，或 `w527.py usb` 查 `/data/w527/` 的 usbfix 日志、用 `reboot-test --wait-cold` 定位，见 [autodebug.md](autodebug.md)。
- **每次启动到 late-fs 后进 recovery**：`/system/bin/vdc` 指向的 vdc-wrap 权限或 SELinux 标签不对（必须 755、`u:object_r:vdc_exec:s0`），导致 init 的 installkey 失败触发 `reboot_into_recovery`。
- **panic 栈看不到**：`w527usbfix.sh` 在 `boot_completed=1` 后解绑了 fbcon，可临时 `echo 1 > /sys/class/vtconsole/vtcon1/bind`。真实面板 DRM 默认 `sprd_drm.bringup=0`，写 1 才注册 master，见 [realdevice-5.10.md](realdevice-5.10.md)。
- **写 eMMC 不持久或 discard 卡死**：5.10 下 eMMC discard 会超时（-110），首次格式化 userdata 要禁 discard（`make_f2fs -f -t 0 -O encrypt`），fstab 不要加 `formattable`（fs_mgr 自动格式化会带 discard 卡死）。
- **部署 vendor-config 与 adb root**：在线写 cache 前确认 `adb root` 已生效（等 2–3 秒后 `adb shell id` 为 uid=0）；`w527-audio-apply.sh`、`w527-wcn-load.sh`、`w527-agdsp-boot.sh` 都在 `realdevice/vendor-config/etc/`，由 `w527.py deploy` 推到 `/vendor/etc/` 并设置权限与 SELinux 标签。

## QEMU 验证

- `start.sh` 报缺少内核：先 `bash qemu/build-kernel.sh`（需要 `kernel-5.10/` 或 `KERNEL_5_10`）。
- 报缺少 GSI 镜像：设置 `GSI_IMG`，或把 GSI 放到 `$W527_BACKUP/gsi/aosp12/`，见 [environment.md](environment.md)。
- `console.py` 报缺 `vendor.img` / `userdata.img`：先跑一次 `./start.sh` 生成。
- 启动约 70–80 秒时偶发 SwiftShader SIGABRT 重启 zygote，属已知噪音，等最终 `boot_completed=1`，见 [qemu-5.10.md](qemu-5.10.md)。
- `console.py` 长命令超时：加大 `--timeout`、`--min-wait`、`--hold`、`--settle`（默认 40 / 0 / 0 / 0.6 秒）。

## 构建与环境

- `未设置 ANDROID_SDK_ROOT`：export 到 Android SDK 根目录，见 [environment.md](environment.md)。
- `找不到 platforms/android-34/android.jar` 或 `build-tools`：在 SDK 里装 `platforms/android-34` 与任意版本 `build-tools`（脚本取最新版）。
- `未找到 Android NDK`：设置 `ANDROID_NDK_HOME`（或 `ANDROID_NDK_ROOT`），或把 NDK 放进 `$ANDROID_SDK_ROOT/ndk/`。
- `找不到 5.10 内核源码树`：按 [kernel.md](../reference/kernel.md) 克隆到 `kernel-5.10/`，或设置 `KERNEL_5_10`。
- `找不到原厂 vendor.bin`：传入路径，或把原厂分区镜像放到 `$W527_BACKUP/partitions/vendor.bin`。
- 缺 `fec`：`make_vendor_510.sh` 会退化为 `--do_not_generate_fec`；需要 FEC 时按 [build.md](build.md) 编译 `firmware/tools/fec_tool.c`。
- 缺 `qemu/vendor-root/` 下的本地库或 `qemu/stub-libs/`：这些二进制不入库，需从备份的 vendor 镜像或对应源码补齐。
- 缺 `root/app` 的 `base.apk` / `libpoc_patched.so`：本地输入不入库，见 [root-4.14.md](../reference/root-4.14.md)。

## 恢复入口

- 4.14 无法开机：FDL2 写回 boot（`firmware/tools/restore_boot.sh <boot.img>` 或 `python3 root/tools/spd_linux_long.py --wait 600 --cmd "w boot <img>;reset"`），见 [flashing.md](flashing.md)。
- 5.10 回滚原厂：`$W527_BACKUP/partitions/` 与 `backup-20261218/userdata-mmclk0p42.img` 的 FDL 命令见 [realdevice-5.10.md](realdevice-5.10.md)。
- 原厂分区备份与签名私钥位置见 [environment.md](environment.md)。
