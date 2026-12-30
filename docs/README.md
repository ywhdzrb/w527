# 文档地图

当前状态以 [status.md](status.md) 为准；其余文档按「指南（guides）/ 参考（reference）/ 历史归档（history）」分组。

## 指南（guides）

| 文档 | 内容 |
| --- | --- |
| [environment.md](guides/environment.md) | 环境与路径约定：内核源码树、原厂备份目录、Android SDK/NDK、工具链与环境变量 |
| [build.md](guides/build.md) | 配置、构建与编译总览：内核、GPU 模块、QEMU HAL、vendor 工具、APK 与打包工具 |
| [troubleshooting.md](guides/troubleshooting.md) | 常见故障排查：WiFi 卡顿、KSU 空窗、5.10 真机、QEMU 与构建环境 |
| [flashing.md](guides/flashing.md) | 打包 boot/dtb/vendor/system、FDL2/设备内/远程刷机、备份与恢复 |
| [qemu-5.10.md](guides/qemu-5.10.md) | QEMU virt + Android 12 GSI 验证环境操作手册 |
| [realdevice-5.10.md](guides/realdevice-5.10.md) | 5.10 真机部署、UEFI 启动路线与恢复手册 |
| [customization.md](guides/customization.md) | 4.14 系统定制：内核名、开机/关机动画、第一屏 logo、F9 熄屏 |
| [autodebug.md](guides/autodebug.md) | `tools/autodebug/w527.py` 真机自动化调试 |
| [watchface.md](guides/watchface.md) | 自定义表盘「暗夜」生成器与部署 |
| [remote-control.md](guides/remote-control.md) | WatchRemote 远程控制（服务端 + Web 控制台 + 手表 App） |
| [ask-agent.md](guides/ask-agent.md) | 手表 Termux 端 AI Agent（`tools/ask/ask`） |
| [modules/README.md](guides/modules/README.md) | 设备端模块索引（Xposed / KernelSU） |

## 参考（reference）

| 文档 | 内容 |
| --- | --- |
| [firmware.md](reference/firmware.md) | 固件逆向与自建系统 Playbook（总） |
| [partitions.md](reference/partitions.md) | 分区表 |
| [boot-chain.md](reference/boot-chain.md) | 引导链与 Android 用户态 |
| [signing.md](reference/signing.md) | U-Boot DHTB 与 AVB 签名体系 |
| [uboot.md](reference/uboot.md) | U-Boot 逆向分析 |
| [firmware-layout.md](reference/firmware-layout.md) | 自建系统路线与操作步骤 |
| [firmware-drivers.md](reference/firmware-drivers.md) | 原厂驱动与 HAL 参考 |
| [drivers-inventory.md](reference/drivers-inventory.md) | 原厂镜像驱动清单与逆向进度 |
| [kernel.md](reference/kernel.md) | 4.14 / 5.10 内核源码（fork 子模块）、配置与构建打包 |
| [submodules.md](reference/submodules.md) | `submodules/` 外部仓库清单、用途与锁定提交 |
| [gpu-rogue.md](reference/gpu-rogue.md) | PowerVR Rogue GPU 驱动源码与构建 |
| [och-driver.md](reference/och-driver.md) | 指纹/霍尔/传感器驱动源码说明 |
| [4.14-display.md](reference/4.14-display.md) | 4.14 显示驱动（#66）快照与亮屏时序分析 |
| [root-4.14.md](reference/root-4.14.md) | 4.14 root 记录（KernelSU / Vector / 模块） |
| [root-principle.md](reference/root-principle.md) | 原厂 Android 9 root 原理（`/mboot/selinux`） |
| [realdevice-layout.md](reference/realdevice-layout.md) | `realdevice/` 目录说明（vendor-config 与工具） |
| [unlock.md](reference/unlock.md) | SPL/FDL 解锁研究源码 |
| [unlock-research.md](reference/unlock-research.md) | 解锁与 boot 级 root 可行性调研 |
| [reverse/README.md](reference/reverse/README.md) | 原厂内核/算法逆向报告索引 |

## 历史归档（history）

过程记录原文（路径已随重构更新；状态与结论以 `status.md` 为准。历史文档中提到的 `patches/kernel-5.10.patch` 等补丁快照已删除，5.10 源码以 fork `ywhdzrb/kernel_common` 的 `w527-full32` 为准）：

| 文档 | 内容 |
| --- | --- |
| [qemu-log.md](history/qemu-log.md) | QEMU / 5.10 移植 31 轮完整流水（含真机首次启动记录） |
| [boot-5.10-audit.md](history/boot-5.10-audit.md) | full26 启动链对账审计 |
| [drivers-5.10-audit.md](history/drivers-5.10-audit.md) | full28 驱动对账审计 |
| [porting-4.14-to-5.10.md](history/porting-4.14-to-5.10.md) | 4.14 → 5.10 API 适配记录 |
| [journey.md](history/journey.md) | 项目全程时间线 |
| [audit-report.md](history/audit-report.md) | 2026-12-12 原厂镜像审查快照 |
| [5.10-archive/README.md](history/5.10-archive/README.md) | 5.10 早期存档 |
| [port-5.10/README.md](history/port-5.10/README.md) | 5.10 早期驱动草稿 |
