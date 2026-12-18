# W527 手表改造与 Linux 5.10 移植

> **警告：项目尚未完工（WIP）**
>
> - Linux 5.10 + Android 12 GSI 移植目前只在 QEMU 虚拟机上验证过启动，**尚未在真机刷机验证**，设备当前离线，大量驱动仅有编译链接与主机侧审计。
> - 真机刷入本项目的 boot / DTB / GSI / 内核模块存在变砖、无法开机、数据丢失或失去原有功能的风险，操作前必须完整备份分区并确认能通过 FDL2 恢复。
> - 仓库是个人学习与研究记录，不提供任何明示或暗示的担保；因使用本仓库内容造成的任何损失由使用者自行承担。
> - 仓库不包含签名私钥、设备序列号、远程控制 token、原厂固件镜像和个人账号信息；构建/刷机前请自行准备密钥并核对设备分区。

BiDeZhi `CD_Watch_A`（Unisoc UWS6152，Android 9）从固件逆向、系统定制到 Linux 5.10 + Android 12 GSI 移植的项目记录。

## 当前状态

已完成（Android 9 / 4.14 原系统）：

- KSU 永久 root（ReSukiSU v4.2.0-rc3）+ Vector 2.2，Magisk 停用
- GMS / Play Store 修复，CMFA 代理，暗色模式模块
- 内核驱动补齐（触摸、传感器、心率/血氧、指纹 SPI、霍尔）、输入法全屏提取编辑、F9 短按熄屏
- 自定义表盘「暗夜」、远程控制（WatchRemote）、网易云封面修复等 Xposed 模块

进行中（主机侧已补齐，真机待验证）：

- Linux 5.10 + Android 12 GSI 移植：5.10 内核已集成展讯 BSP 驱动（含 4.14 展讯 MUSB + USB offload、SIPC/SETH/SIPX、cproc、thermal、charger-manager、PMIC/ADI 变体数据、devfreq APSYS/scene/auto DFS、DMC/Modem DVFS/IQ、IMS bridge、WCN miracast/defrag、FM 回调、USB gadget MTP/PTP/vserial/gser、debug_log/autotest/sysdump 等），QEMU virt 可启动到 `sys.boot_completed=1`（full32：含 FTRACE/EVENT_TRACING、PVR_DVFS GPU devfreq+`sprd_gpu_devfreq` tracepoint、FM_DUMP_DATA、完整 DVFS DTS 节点与深度审计修复（pinctrl 重复驱动与依赖修复、内嵌 regulatory.db、ZRAM/策略路由/SW_SYNC/原厂配置补齐、-Os 对齐原厂），QEMU 回归见 `qemu/README.md` 第二十九轮）。
- `boot-5.10-audit.md` 对 full26 列出的启动链 P0 项及后续缺口已在 full27/full28 修复；`drivers-5.10-audit.md` 对 full28 列出的 PMIC/ADI 变体、PWM、CPP/FD 版本、WCN trusty 等缺陷已在 full29 修复，剩余 WCN/FM 缺失函数、mmdvfs、devfreq/APSYS、DMC/Modem DVFS/IQ、USB offload、IMS bridge、debug_log/autotest/sysdump 与配置差异已在 full30 全部移植或确认原厂未启用，full31 又补齐 pvrsrvkm PVR_DVFS/tracing/parm 对齐、FM_DUMP_DATA、DPU/VSP/mmdvfs DTS 节点与 sysfrt/syst-timer 节点，full32 完成深度审计修复（pinctrl 重复驱动与依赖、内嵌 regulatory.db、ZRAM/策略路由/SW_SYNC/原厂配置补齐、-Os 对齐原厂），两份报告顶部均有逐项状态。
- 真机待办：刷入 full32 的 `boot-5.10-full32.img`、p31 dtb 容器 `5.10-dtb-p31-full32.img`、vendor 镜像 `vendor-5.10-full32.img`、重签 GSI，验证启动、PMIC/充电、PWM 背光/振动/LED、相机/CPP/FD/flash、GPU、VSP/JPG、USB（含 MTP/PTP/vserial/offload）、显示/触摸/传感器、音频、蓝牙/WiFi/FM、IMS/DVFS、cpufreq/hotplug/cooling。
- 以上镜像均为本地构建产物（不入库，构建脚本见 `fw-re/tools/`）。详细进展、已适配项与已知问题见 [qemu/README.md](qemu/README.md)（最新一节为第二十九轮）、[PORTING-4.14-to-5.10.md](PORTING-4.14-to-5.10.md) 与 [drivers-inventory.md](drivers-inventory.md)。

## 工作区整理（2026-12-18）

- `kernel-5.10`：移植源码提交到本地分支 `w527-full32`（`bf0ce1d35`，基线 `9536d991b`）；`make clean` 清理构建产物（3.9G→1.4G，仅保留 `.config`），`patches/kernel-5.10.patch` 与 commit 同步重导。
- `kernel/`（4.14 参考树）：`make clean` 清理目标文件与生成物（2.9G→1.2G，`.config` 保留，源码未改动）。
- `root/images/`：只保留 full32 四件套与 4.14 原厂/当前内核备份（4.0G→651M）；旧 `full2..31`、实验 dtb、旧 `boot-drv*.img`/`new-boot-*.img` 已删。
- `qemu/`：删除 `dl/` 下载缓存、`vendor.img`、`userdata.img`、`logs/*`（`start.sh` 首次运行自动重建分区镜像；`vendor-root/`、`Image-5.10-qemu`、`config-5.10-qemu` 保留）。
- `gpu-rogue/driver/binary_sharkl5_android_release`（构建中间目录）、`watchface/work` 大体积反编译缓存、`remote-control` 重复 APK 与全仓 `__pycache__` 已清；保留 `gpu-rogue/out` 最终 ko、固件与 `fw-re/tools/regulatory.db`。总占用 8.1G→3.7G。
- 重新编译 5.10 内核：`cp qemu/config-5.10-qemu kernel-5.10/.config && make -C kernel-5.10 ARCH=arm64 LLVM=1 olddefconfig Image`（或 `qemu/build-kernel.sh`），产物生成后按 `patches/README.md` 打包镜像。

## 从哪开始读

| 想看什么 | 看哪里 |
| --- | --- |
| 5.10 移植进展、QEMU 验证、已知问题 | [qemu/README.md](qemu/README.md) |
| 原厂 4.14 与 5.10 boot 的启动/驱动对账 | [boot-5.10-audit.md](boot-5.10-audit.md) |
| 4.14 → 5.10 API 适配与驱动清单 | [PORTING-4.14-to-5.10.md](PORTING-4.14-to-5.10.md)、[drivers-inventory.md](drivers-inventory.md) |
| 原厂 4.14 驱动/ vendor 模块与 5.10 驱动对账 | [drivers-5.10-audit.md](drivers-5.10-audit.md) |
| 5.10 内核改动补丁 | [patches/README.md](patches/README.md) |
| GPU 驱动源码与构建 | [gpu-rogue/README.md](gpu-rogue/README.md) |
| 完整经历、踩坑、教训 | [fw-re/docs/journey.md](fw-re/docs/journey.md) |
| 系统定制（内核名/开机/关机/第一屏/F9） | [CUSTOMIZATION.md](CUSTOMIZATION.md) |
| 固件结构、分区、签名、引导链 | [fw-re/README.md](fw-re/README.md) |
| 当前 root 是怎么做的 | [root/PRINCIPLE.md](root/PRINCIPLE.md) |
| 自定义表盘 | [watchface/README.md](watchface/README.md) |
| 远程控制 | [remote-control/README.md](remote-control/README.md) |
| 网易云封面修复模块 | [xposed-webpfix/README.md](xposed-webpfix/README.md) |

## 仓库结构

```text
fw-re/            固件逆向文档与构建/恢复脚本
  docs/           分区表、签名、引导链、驱动、自建系统、全程记录
  tools/          make_boot / make_dtb_p31 / make_vendor_510 / sign_system / restore_* 等
patches/          5.10 内核改动补丁与说明
gpu-rogue/        PowerVR Rogue DDK 1.11@5471373 源码与 5.10 构建脚本
qemu/             QEMU virt + Android 12 GSI 验证环境、HAL 源码、配置与 README
5.10-archive/     5.10 移植过程存档与调试记录
reverse/          4.14 原厂内核/设备树静反分析文本输出
root/             4.14 root 记录、工具脚本与 POC 源码
watchface/        自定义表盘「暗夜」生成器与部署脚本
remote-control/   手表远程控制服务端 + Web 控制台 + 手表端 App 源码
xposed-*/         Xposed 模块源码（IMEFix / NoSwipe / WebPFix / F9Sleep 等）
och-driver/       指纹/霍尔/传感器驱动源码
unlock/           SPL/FDL 解锁研究源码
kernel-susfs/     SUSFS 4.14 补丁与模块脚本
ksu-tuning/       KSU 调优配置
```

## 5.10 移植补丁与构建

完整 5.10 内核源码树体积较大，未放入仓库；本项目的改动以补丁形式保存在 `patches/kernel-5.10.patch`（16 MB，1101 个文件，含二进制 `firmware/regulatory.db`），基于 AOSP common `android13-5.10` 提交 `9536d991bb596a507f46aafe6b5f64fe9e599e78`。本地 `kernel-5.10` 工作树已在分支 `w527-full32`（commit `bf0ce1d35`）提交全部移植源码，与补丁一致；构建产物已清理（仅保留 `.config`）。应用与构建命令见 [patches/README.md](patches/README.md)，打包 boot/p31 dtb/vendor 镜像见 `fw-re/tools/{make_boot,make_dtb_p31,make_vendor_510}.sh`，QEMU 回归见 [qemu/README.md](qemu/README.md)。

GPU 驱动源码位于 `gpu-rogue/driver/`，固件与预编译产物不入库，来源与构建方法见 [gpu-rogue/README.md](gpu-rogue/README.md)。

## 不包含在仓库中的内容

- 签名私钥：`root/tools/keys/*.pem`（AVB 重签前请自行准备与设备 `vbmeta` 匹配的密钥）
- 本地凭据：`remote-control/token.txt`、`.opencode/` 笔记
- 大体积二进制：内核完整源码树、boot/DTB/GSI 镜像、分区备份、APK/固件二进制、原厂提取物
- 第三方文档：海栎创触摸芯片移植手册（已在补丁中排除）

## 红线

- 不改 `uboot` / `trustos` / `sml`（DHTB 签名，没有私钥，改一字节就不开机）
- 动 boot 或内核前先备份 userdata 和原厂分区；真机操作先确认 FDL2 恢复链路可用
