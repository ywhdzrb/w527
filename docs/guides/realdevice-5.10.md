# W527 5.10 真机移植恢复手册

## 当前状态（2026-12-25）

- 5.10 内核驱动移植已收口：同步 4.14 zdc-kernel 最新驱动改动（hx3918 频域心率/LED 校准、
  da217 EV_ABS 计步、hynitron 手势、dw_hyn、madev 延迟读、WCN loopcheck 重试与
  suspend 停起），补齐 5.10 缺失的 `i2c-sprd-hw`、`sc2703-regulator`/
  `sc2703-lcd-regulator`、`fan54015-charger`，配置启用 `DRM_SPRD_GSP`、`I2C_SPRD_HW`、
  `REGULATOR_SC2703`、`CHARGER_FAN54015`、`HID_KEYTOUCH`、`HID_MULTITOUCH`。
  内核分支 `w527-full32` 最新 commit `c3ae69308`，Image sha256 `eabbde0a…`（未打包
  真机 cache 镜像，以下备份仍为旧版 v38/v65）。QEMU 回归见 `docs/history/qemu-log.md` 第三十一轮。
- 2026-12-25 设备已刷回 4.14 KSU 内核（`boot-root-414-103.img`，#103，含 KVM 与
  `ext4_unregister_sysfs` 幂等修复，见 `docs/reference/kernel.md`）；2026-12-29 升级到
  `boot-root-414-104.img`（#104，KernelSU 升到 BakaSU main 177b0144）并已通过 WatchRemote
  远程刷入，验证 `uname` #104 与 KSU root 正常；5.10 真机验证暂停。设备当前运行原厂
  Android 9 + 4.14 #104。显示真实面板路径的两个 modeset 阻断项（i2c-sprd runtime PM
  中断外部中止、sprd_dsi 首次 enable 跳过）已在代码层修复，待真机 `sprd_drm.bringup=1`
  与 `SETCRTC` 验证。
- 5.10 可启动快照在 `/mnt/usb/data/W527-root/backup-20261220/`：
  `cache-v62-full.img`（内核 `de1f12b33`，音频/WCN/AGDSP 可用，sha256 `590af049…`）、
  `vendor-5.10-wcn-final.img`（WCN 模块、`libw527_builtins.so`、patched
  `wpa_supplicant`、manifest、agdsp/wcn 脚本，sha256 `3539f97a…`；audio HAL 文件另部署）、
  `cache-v65-full.img`（DRM 调试版 `369ba7a2c`）。
- 原厂回滚素材：`/mnt/usb/data/W527-root/partitions/*.bin`（2026-10-30 全分区备份）
  与 `backup-20261218/userdata-mmclk0p42.img`（sha256 `2695b4a3…`）。

## 引导与部署

- UEFI 引导：boot 分区 `boot-uefi-s16b.img`；cache 分区 FAT150 内含 `Image.efi`
  （=`kernel-5.10/arch/arm64/boot/Image`）、`uws6152.dtb`（原厂运行时 FDT）、
  `startup.nsh`、`simpleinit.uefi.cfg`。
- 在线更新内核（需 root）：挂 `/dev/block/by-name/cache` vfat rw，拷成
  `Image.efi`，`sync`、`umount`，再 `adb reboot`。
- cache 整镜像可用 `mcopy -o Image.efi ::/Image.efi` 更新后经 FDL 写入。
- 构建：`cd kernel-5.10 && make ARCH=arm64 LLVM=1 -j16 Image`（模块加 `modules`）。
  最终配置见 `realdevice/kernel-5.10.config`；源码为 fork `ywhdzrb/kernel_common`
  分支 `w527-full32`（`c3ae69308`，基线 `9536d991b`，子模块 `submodules/kernel_common`），
  `patches/kernel-5.10.patch`（1125 文件）是导出快照。
- 设备标识 `uws6152_1h10_go`，cmdline 含
  `lcd_name=lcd_co5300_mipi_410x502_qc_hd lcd_base=9eb0c000 lcd_size=502x408`、
  `oops=panic`。

## 5.10 已实现的硬件/功能

- 启动：UEFI + 5.10，`/data` FBE，VINTF 全 GOOD；`adb reboot` 可用（RTC alarm +
  PMIC poweroff 冷重启）。
- 显示：SwiftShader 软件渲染 + HWC qemu 写 `/dev/graphics/fb0`（412x502），物理面板
  由 U-Boot 初始化；真实面板 DRM 见“显示调试”。
- 触摸、传感器（hyn、da217/mir3da、as1509、hx3918）、按键、振动、充电、亮度已在 v38 真机
  上验证 probe。2026-12-24 收口新同步的驱动（含 hx3918 频域心率、手势、计步 EV_ABS 等，
  以及补齐的 `i2c-sprd-hw`、`sc2703` 稳压器、`fan54015` 充电驱动）未打包真机镜像验证。
- 音频：SC2730 ASoC 声卡注册；ASoC DMA 中断 SPI180 被 GIC Group 0 锁定不可用。
  AGDSP 由 `w527-agdsp-boot.sh` 开机自启（从 `l_agdsp` 分区 dd 5MB 到
  `/sys/bus/platform/devices/audiocp_boot/agdsp`，写 stop/start；首次 AGCP 唤醒超时
  后自动重试）。`/dev/audio_pipe_effect`（channel 8）写 PCM 可用。
- Android 12 audio HAL：`vendor-tools/w527_audio_hal/` 构建 64 位
  `audio.primary.uws6152_1h10_go.so` 放 `/vendor/lib64/hw/`；`w527-audio-apply.sh` 在
  `boot_completed=1` 后 `mount --bind` legacy 适配层到
  `android.hardware.audio@6.0-impl.ranchu.so` 并 `setprop ctl.restart vendor.audio-hal`。
  HAL 首次写入前检查 AGDSP status，并用 tinymix 加载 VBC profile/路由
  （89-92=1、94=1006632960、96=134217728、198=1、149=1、179=1、160=0、178=15、177=15）。
  AudioTrack 播放 3 秒 1kHz 正弦时 dmesg 有 `aud_pipe_write channel:8` 与 SIPC cmd0
  回执；实际听感未验证。
- WiFi/蓝牙：`CONFIG_WCN_WLAN=m`、`CONFIG_WCN_BT=m` 生成 `sprdwl_ng.ko`、
  `sprdbt_tty.ko`；`w527-wcn-load.sh` 开机 insmod（先 bt，chown `rfkill0`、
  `sprd-mtty/dumpmem` 为 `bluetooth:3001` 660，再 wlan；固件启动约 20s）。
  `cmd wifi start-scan`/`list-scan-results` 可用；`pm enable com.android.bluetooth`
  后 `svc bluetooth enable` 为 ON。VINTF manifest 需声明
  `bluetooth@1.0::IBluetoothHci/default`、`wifi.supplicant@1.1::ISupplicant/default`。
  `/vendor/bin/hw/wpa_supplicant` 用 patchelf 加 `DT_NEEDED libw527_builtins.so`
  （由 `vendor-tools/w527_builtins/build.sh` 生成，提供 `__subtf3`、
  `__extenddftf2`、`__sfp_handle_exceptions`）。
- WCN 固件版本比驱动新，dmesg 有 `API version not match` 与
  `WIFI_CMD_DOWNLOAD_INI UNKNOWN_ERROR`，不影响扫描。

## 显示调试（代码已修，待真机验证）

- `CONFIG_DRM_SPRD=y` 内建（sprd 目录多个文件各有 module_init，不能直接合成单模块）。
  master 注册挂在 `/sys/module/sprd_drm/parameters/bringup`（默认 0），写 1 触发。
  触发后 `sprd_drm_bind` 成功，出现 `/dev/dri/card0` 与
  `/sys/class/drm/card0-DSI-1`；connector 需 `DRM_IOCTL_MODE_GETCONNECTOR` 触发
  `fill_modes`，得到 `408x502@62Hz`（clock 12800）。
- 已修：
  - `sprd_dsi_find_panel()`：5.10 的 `of_drm_find_panel()` 找不到时返回 `ERR_PTR`
    （不是 NULL），原 `if (panel)` 把错误指针当有效 panel，在
    `sprd_dsi_host_attach` 解引用 panic；改为 `!IS_ERR(panel)` 并继续遍历。
  - `sprd_crtc_atomic_enable` 中调用的 `sprd_mcu_poweron_cammot()` 对
    `devm_regulator_get("vddcammot")` 的 ERR_PTR 未判断；已从显示路径移除并修
    `sprd_sensor_set_voltage` 的 IS_ERR。
  - `sprd_i2c_isr` 外部中止（commit `c3ae69308`）：i2c 控制器 runtime autosuspend
    关闭时钟后，空闲/spurious 中断仍会进 ISR 读 `I2C_STATUS` 触发 synchronous
    external abort。现 ISR/thread 入口在 `is_suspended` 或 `xfer_active=false` 时
    不碰寄存器直接返回 `IRQ_NONE`；runtime_suspend 先置位再清 `I2C_EN|I2C_INT_EN`
    后关时钟，resume 开时钟并 `sprd_i2c_enable` 后清位；传输超时补清 START/IRQ。
  - `sprd_dsi_encoder_enable()` 删除 `static bool is_enabled = true` 的首次跳过，
    首次 modeset 即执行 `sprd_dsi_resume`、panel prepare/enable、`sprd_dpu_run`。
- 待真机验证：`sprd_drm.bringup=1` 后 `DRM_IOCTL_MODE_SETCRTC` 的完整 modeset +
  panel 初始化 + 亮屏；`bringup` 默认仍为 0，不影响当前 SwiftShader/fb0 启动路线。
- 调试提示：`w527usbfix.sh` 在 `boot_completed=1` 后解绑 fbcon，panic 不刷屏；
  可临时 `echo 1 > /sys/class/vtconsole/vtcon1/bind` 让 panic 栈显示在屏幕。

## 关键坑

- VINTF 同名 HIDL HAL 不能声明两个不同 minor 版本块，否则 system_server 卡死。
- 不要直接覆盖 `/vendor/lib64/hw/android.hardware.audio@6.0-impl.ranchu.so`：重启会
  在 audioserver 阶段卡死；应使用 boot_completed 后的 bind mount。也不要用
  `init.common.rc` 的 `setenv LD_PRELOAD`（改用 patchelf）。
- 在线写 cache 前确认 `adb root` 已生效（等 2–3 秒后 `adb shell id` 为 uid=0）。
- FDL：`root/tools/spd_linux_long.py --cmd "w <part> <file>;reset"`，实测约 11MB/s
  （61440B 块），脚本内部 deadline 固定 3600s。`/proc/<pid>/fd` 打开 ptmx 会新建
  另一个 PTY，不是复制原 master；SIGSTOP 原驱动进程会使 spd_dump 的 stdout 阻塞。
- 原厂回滚 FDL 命令：
  `w boot partitions/boot.bin; w dtb partitions/dtb.bin; w dtbo partitions/dtbo.bin;
  w vbmeta partitions/vbmeta.bin; w logo partitions/logo.bin; w fbootlogo partitions/fbootlogo.bin;
  w misc partitions/misc.bin; w cache partitions/cache.bin; w product partitions/product.bin;
  w system partitions/system.bin; w vendor partitions/vendor.bin;
  w userdata backup-20261218/userdata-mmclk0p42.img; reset`。

## 文件清单

- `docs/reference/realdevice-layout.md`：vendor-config、内核配置与镜像说明。
- `patches/kernel-5.10.patch`：fork `ywhdzrb/kernel_common` `w527-full32` 相对基线 `9536d991b` 的导出快照（源码以 fork/子模块为准）。
- `realdevice/vendor-tools/w527_audio_hal/`、`w527_builtins/`：HAL 与 builtins 库
  构建脚本（生成物不入库，见 `.gitignore`）。
