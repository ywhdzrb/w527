# 当前状态

> 最后更新：2027-01-01。本文是项目唯一的状态事实源；其它文档中的状态段落若与此冲突，以本文为准。

## 设备

- 型号：BiDeZhi CD_Watch_A（华强北 W527），展讯 UWS6152（SoC 为 UMS312，3×A55 + 1×A75），4GB RAM，410×502 圆屏，原厂 Android 9
- root：4.14 自编内核内建 KernelSU（`u:r:ksu:s0`）；Magisk 已停用
- 当前运行：`4.14.98-ywhdzrb #105`（2026-12-30 通过 WatchRemote 远程刷入，boot 分区 `/dev/block/mmcblk0p30`）

## 4.14 日常系统

- 内核源码：fork `ywhdzrb/android_uws6152_4.14.98` 分支 `test`（最新 `8ba8e40a7`；上游 `ZeroDreamCat/android_uws6152_4.14.98` 基线 `f2b04c419`）
- KernelSU：BakaSU（原 ReSukiSU）main `177b0144`，版本串 `v4.2.0-rc3-177b0144@BakaSU`
- 编译配置：`configs/kernel-4.14.config`
- 已启用：KVM（#101，`/dev/kvm` 可用，API v12；为兼容原厂 vendor 模块把 `preempt_notifiers`/`mmu_notifier_mm` 移到结构体末尾）、`ext4_unregister_sysfs` 幂等（#103，修关机 UAF oops）、eta6947 输入限流保持 EN_ILIM_2（#105，修芯片复位后回退 100mA 档）、eMMC cache 禁用、WCN loopcheck 重试、da217 EV_ABS 计步、hx3918 频域心率、hynitron 手势、madev/map_user/as1509/dw_hyn 等驱动
- 模块框架：Vector 2.2（LSPosed fork）+ Zygisk Next 1.5.3
- 设备端模块：`w527-prop-spoof`（全局伪装 Pixel 10 Pro XL / mustang 指纹）、PlayIntegrityFork v19（PIF 指纹 Pixel Tablet Canary）、`w527-dark-mode`、`w527-bgboost`、`w527-ksu-su-fix`、`chargeboost`（固定输入/恒流限流 3A/3.05A + VINDPM 动态调节，脚本里保留 EN_ILIM_2 轮询兜底）等；`w527-tuning` 已停用（灭屏降频导致卡顿）
- 注意：升级内核后首次启动若发现模块/伪装未生效（KernelSU 首次替换 `/data/adb/ksud` 的空窗），重启一次即可恢复
- 增量备份：`$W527_BACKUP/backup-20270101/`（基于 `backup-20261218`，2027-01-01 在线备份：`/data` 变更 tar、system 增量、当前内核 `boot-root-414-105.img`，说明见目录内 `README.md`）

### 本地镜像（`root/images/`，不入库）

| 文件 | 说明 | sha256 |
| --- | --- | --- |
| `boot-root-414-105.img` | **当前运行** #105（eta6947 EN_ILIM_2 修复） | `878ee1a3…` |
| `boot-root-414-104.img` | 上一版 #104（KernelSU = BakaSU 177b0144） | `35d32bd5…` |
| `boot-root-414-103.img` | #103（KVM + ext4 幂等） | `0f7412e2…` |
| `boot-root-414-101.img` | KVM 首次验证 | `5c918a90…` |
| `boot-ywhdzrb.img` | 12-12 首个自编内核 | — |
| `boot.img` | 原厂 boot 备份 | — |
| `boot_backup_414.img` / `dtb_backup_414.img` | 4.14 原厂备份 | — |
| `boot-5.10-full32.img` / `5.10-dtb-p31-full32.img` / `5.10-sp9863a-1h10-full32.dtb` / `vendor-5.10-full32.img` | 5.10 full32 四件套 | 见 `docs/reference/kernel.md` |
| `logo.orig.bin`、`logo-mihoyo.bmp`、`logo-w527*.bin/.bmp` | 第一屏 logo 原版与定制 | — |
| `tailscale.apk` | 本地留存 | — |

## 5.10 移植（暂停）

- 内核源码：fork `ywhdzrb/kernel_common` 分支 `w527-full32`（最新 `08129a3a5`，`c3ae69308` 之上同步了 eta6947 修复；上游 `aosp-mirror/kernel_common` `android13-5.10` 基线 `9536d991b`）；本地 `kernel-5.10/` 与主仓库子模块 `submodules/kernel_common` 均指向该分支
- 配置：`realdevice/kernel-5.10.config`（真机）、`qemu/config-5.10-qemu`（QEMU）
- 2026-12-20 首次真机启动（UEFI 路线：`boot-uefi-s16b.img` + cache FAT150 的 `Image.efi` 与原厂运行时 FDT `uws6152.dtb`）到桌面；12-24 驱动移植收口；12-25 设备刷回 4.14；验证暂停
- 真机已验证：启动到桌面（`sys.boot_completed=1`）、`/data` f2fs FBE、VINTF GOOD、SwiftShader 412×502 输出 `/dev/graphics/fb0`、adb 与 `adb reboot` 冷重启（RTC alarm + PMIC poweroff）、触摸/传感器/按键/振动/充电、AGDSP 自启与音频 PCM 通路（听感未确认）、WiFi 扫描、蓝牙 ON
- 代码就绪待真机验证：真实面板 DRM/DSI（`sprd_drm.bringup=1` + `SETCRTC`）、`hx3918` 频域心率、`hynitron` 手势、`i2c-sprd-hw`/`sc2703`/`fan54015`、WCN loopcheck 重试、音频听感
- 未移植/未验证：相机（CPP/FD/flash）、GPU `pvrsrvkm` 真机 probe、VSP/JPG、USB gadget（MTP/PTP/vserial/offload）、FM、IMS/DVFS、cpufreq/hotplug/cooling 真机行为
- 备份：`$W527_BACKUP/backup-20261220/`（可启动快照）

## 已知遗留

- 5.10 未集成 KSU
- 真机面板 DRM 的 `SETCRTC` 路径之前因 `sprd_i2c_isr` external abort 阻塞，已在 12-24 代码层修复待验证
- `/metadata` 只读导致新版 ksud 的 preinit 生成报 warning；Android 9 不走 preinit（内核日志 `preinit: selinux_setup not seen, dropping runner`），无功能影响
