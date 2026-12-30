# W527 手表改造与 Linux 5.10 移植

华强北 W527 手表（展讯 UWS6152 / 实际 SoC UMS312，4GB RAM，410×502 圆屏，原厂 Android 9）的逆向、root、系统定制与 Linux 5.10 移植记录。

两套系统并行：

- **4.14 日常系统**（设备当前运行）：原厂 Android 9 + 自定义 `4.14.98-ywhdzrb` KernelSU 内核。
- **5.10 移植**（暂停中）：AOSP common `android13-5.10` + Android 12 GSI，已真机启动到桌面。

## 当前状态

| 项 | 状态 |
| --- | --- |
| 设备 | BiDeZhi CD_Watch_A（`uws6152_1h10_go`），原厂 Android 9 |
| 日常内核 | `4.14.98-ywhdzrb #105`（fork `ywhdzrb/android_uws6152_4.14.98` `test` `8ba8e40a7`），KernelSU = BakaSU main `177b0144` |
| root / 框架 | KernelSU（`u:r:ksu:s0`）+ Vector 2.2 + Zygisk Next 1.5.3；Magisk 已停用 |
| 机型 / Play 伪装 | 设备端 `w527-prop-spoof`（Pixel 10 Pro XL / `mustang`）+ PlayIntegrityFork v19 |
| 5.10 | 2026-12-20 真机首次启动，12-24 驱动收口（`c3ae69308`，12-30 同步 eta6947 修复 `08129a3a5`），验证暂停 |

完整状态、镜像 sha256 与验证矩阵见 [docs/status.md](docs/status.md)。

内核源码在 fork 仓库里：4.14 为 `ywhdzrb/android_uws6152_4.14.98`（`test`），5.10 为 `ywhdzrb/kernel_common`（`w527-full32`），由 `submodules/` 子模块指向；编译配置在 `configs/`、`realdevice/` 与 `qemu/`。仓库外的内核源码树、原厂镜像与工具链约定见 [docs/guides/environment.md](docs/guides/environment.md)。

## 仓库结构

```text
docs/          全部文档（guides / reference / history）
firmware/      固件逆向工具与刷机/签名脚本（原 fw-re）
configs/       内核编译配置（kernel-4.14.config；5.10 的在 realdevice/ 与 qemu/）
drivers/       驱动源码：gpu-rogue、och-driver、4.14-display
modules/       设备端模块：xposed-*、f9、ksu-tuning、kernel-susfs
tools/         主机侧工具：autodebug、watchface、remote-control、unlock、ask
qemu/          5.10 QEMU virt 验证环境
realdevice/    5.10 真机部署配置（vendor-config、vendor-tools、内核 config）
root/          4.14 root 工具、POC 与本地镜像（镜像/备份不入库）
reverse/       原厂内核/设备树/算法逆向素材（报告见 docs/reference/reverse）
submodules/    git 子模块（含内核 fork：android_uws6152_4.14.98、kernel_common 等）
zdc-kernel/ kernel-5.10/   内核源码克隆目录（不入库，见 docs/guides/environment.md）
```

## 文档入口

- 文档地图：[docs/README.md](docs/README.md)
- 环境与路径约定（内核源码、原厂备份、工具链）：[docs/guides/environment.md](docs/guides/environment.md)
- 配置、构建与编译：[docs/guides/build.md](docs/guides/build.md)
- 故障排查：[docs/guides/troubleshooting.md](docs/guides/troubleshooting.md)
- 当前状态：[docs/status.md](docs/status.md)
- 打包、刷机与恢复：[docs/guides/flashing.md](docs/guides/flashing.md)
- QEMU 验证环境：[docs/guides/qemu-5.10.md](docs/guides/qemu-5.10.md)
- 内核源码（fork/子模块）、配置与构建：[docs/reference/kernel.md](docs/reference/kernel.md)
- 子模块清单与用途：[docs/reference/submodules.md](docs/reference/submodules.md)

## 红线

- 不改 `uboot` / `trustos` / `sml`（DHTB 签名，改一字节即不开机）
- 动 boot 或内核前备份分区与 userdata，并确认 FDL2 恢复链路可用
- 远程控制 token、分区镜像与备份不入库；AVB 签名私钥（`root/tools/keys/`）随仓库公开
