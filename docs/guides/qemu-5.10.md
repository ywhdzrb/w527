# QEMU 5.10 验证环境

在 QEMU `virt` 上跑 `kernel-5.10`（fork `ywhdzrb/kernel_common` 分支 `w527-full32`：AOSP common `android13-5.10` + 展讯驱动移植）与 Android 12 GSI，用来回归内核改动和 Android 启动链。W527 真机离线时先用它验证通用部分。

环境文件都在 `qemu/`，完整 31 轮历史记录见 [qemu-log.md](../history/qemu-log.md)。

## 能验证与不能验证

- 能验证：binder/ashmem、ION、SELinux、cgroup、bpf、Android 12 启动流程（first-stage init、DT fstab、second-stage init、console shell）、与架构无关的内核改动。
- 不能验证：展讯专有驱动（SharkL5 时钟、DPU/DSI、WCN、IOMMU、snd_soc/sprd、传感器）——QEMU virt 没有对应硬件节点。

## 环境组成（`qemu/`）

| 文件 / 目录 | 作用 |
| --- | --- |
| `Image-5.10-qemu` | 5.10 内核 Image（`kernel-5.10` `w527-full32` `c3ae69308` 编译，sha256 `b1aec3df…`） |
| `config-5.10-qemu` | 对应配置副本（sha256 `da1891fd…`） |
| `virt-qemu.dts` / `virt-qemu.dtb` | QEMU virt 设备树 + 注入的 DT fstab（dtb 缺失时 `start.sh` 自动生成） |
| `vendor-root/` / `vendor.img` | 256MiB vendor 分区源；`vendor.img` 首次运行由 `start.sh` 从 `vendor-root/` 重建 |
| `userdata.img` | 1GB ext4 数据分区（vdb）；首次运行由 `start.sh` 自动创建 |
| `hwc-qemu/`、`mapper-qemu/`、`allocator-qemu/`、`gralloc-qemu/`、`stub-libs/` | 自建 QEMU HAL 源码与编译产物 |
| `start.sh` | 前台启动 QEMU（串口到终端；`--graphic` 开窗口，`--timeout N` 限时，`--log f` 写日志） |
| `console.py` | pty 驱动串口 shell 自动执行命令并收集日志 |
| `boot-auto.sh` | 启动并等待 `sys.boot_completed=1` 的自动回归脚本（结果写 `logs/`） |
| `build-kernel.sh` | 重编 `kernel-5.10` 并同步 `Image-5.10-qemu` 与 `config-5.10-qemu` |

system 分区默认使用 `$GSI_IMG`（即 `$W527_BACKUP/gsi/aosp12/system-squeak-arm64-ab-vanilla.img`，AOSP Android 12 GSI arm64 ab vanilla），通过 `$QEMU_OVERLAY`（默认 `${TMPDIR:-/tmp}/qemu-system-overlay.qcow2`）qcow2 overlay 只读挂载，不改原镜像。环境变量约定见 [environment.md](environment.md)。

## 快速开始

```bash
cd qemu
./boot-auto.sh              # 自动回归：启动 → 等 boot_completed → 打印状态
./console.py "uname -a"     # 串口 shell 执行单条命令（默认存在 logs/console-*.log）
./start.sh                  # 前台交互（Ctrl-C 退出）
./start.sh --graphic        # GTK 窗口（需要本地图形会话）
./build-kernel.sh           # 重编内核并同步 Image/config/ID
```

首次运行如缺 `vendor.img` / `userdata.img` / `virt-qemu.dtb`，`start.sh` 会自动重建（需要 `vendor-root/` 完整，注意其中 `lib64/`、`bin/`、`pvrsrvkm.ko` 为本地文件，不入库）。

## 启动参数

- 机器：`-M virt,gic-version=3 -cpu cortex-a72 -smp 4 -m 4096 -no-reboot`
- 分区：vda=system（overlay）、vdb=userdata.img、vdc=vendor.img
- cmdline：`console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=6 ignore_loglevel log_buf_len=8M audit=0 root=/dev/vda ro init=/init androidboot.selinux=permissive androidboot.hardware=qemu`
- 5 个必需 HAL 服务（health/keymaster/audio/allocator/composer）由 `vendor-root/etc/init/qemu-vendor.rc` 的 `on zygote-start` 自动拉起

## 当前回归状态

- 最新一轮（第三十一轮，2026-12-24）：`boot-auto.sh` 回归 `BOOT_COUNT=1 UPTIME=101.58`，surfaceflinger/system_server/systemui 存活，`pvrsrvkm.ko` 正常加载，无 Oops/panic。
- 近期已知噪音：SwiftShader 软件渲染在约 70–80 秒时偶发 SIGABRT 触发 zygote 重启一次，不影响最终 `boot_completed=1`。
- 真机状态与验证矩阵见 [status.md](../status.md)。
