# 环境与路径约定

仓库不包含原厂镜像、分区备份、GSI 与内核源码树；AVB 签名私钥（`root/tools/keys/`）随仓库公开。读取文档或运行脚本前先按本页准备环境；各组件构建命令见 [build.md](build.md)，常见故障见 [troubleshooting.md](troubleshooting.md)。

## 路径写法

- 仓库内路径：相对仓库根目录（如 `firmware/tools/make_boot.sh`），命令默认在仓库根执行。
- 设备内路径：手表 Android 里的路径（`/data/local/tmp`、`/dev/block/by-name/...`、`/system` 等），不是主机路径。
- 仓库外依赖：通过环境变量指向，脚本均提供默认值或给出缺失提示。

## 内核源码树

两棵内核源码树克隆到仓库根目录（已在 `.gitignore` 忽略），或在任意位置通过 `KERNEL_5_10` 指定 5.10 树：

```bash
git clone --branch test https://github.com/ywhdzrb/android_uws6152_4.14.98.git zdc-kernel
git clone --branch w527-full32 https://github.com/ywhdzrb/kernel_common.git kernel-5.10
```

也可以用子模块：`git submodule update --init submodules/kernel_common`（5.10）与 `submodules/android_uws6152_4.14.98`（4.14），再设 `KERNEL_5_10=submodules/kernel_common`。详见 [kernel.md](../reference/kernel.md)。

## 外置备份目录（`W527_BACKUP`）

脚本默认使用 `$HOME/W527-root`，通过 `W527_BACKUP` 指向自备目录。内容是从设备备份的原厂镜像、GSI 与历史快照：

| 子路径 | 内容 |
| --- | --- |
| `partitions/` | 原厂全分区 dd 镜像（`vendor.bin`、`boot.bin`、`uboot.bin`、`system_current_20261101.img` 等，自行从设备备份） |
| `gsi/aosp12/system-squeak-arm64-ab-vanilla.img` | Android 12 GSI（arm64 ab vanilla）system 镜像，用于 QEMU |
| `backup-20261220/`、`backup-20261218/`、`backup-20270101/` | 5.10 历史可启动快照、userdata 全量与增量备份（本项目当时的备份名，可选） |

## 工具链与 SDK

| 变量 | 用途 | 说明 |
| --- | --- | --- |
| `TOOLCHAIN` | 4.14 内核交叉编译 | `aarch64-linux-android-4.9` 工具链目录（`$TOOLCHAIN/bin` 加入 `PATH`）；可用 AOSP `android-9.0.0_r*` 的 `prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9` 或同版本独立工具链 |
| `ANDROID_SDK_ROOT` | 编译 APK 与 Xposed 模块 | Android SDK 根目录（Android Studio 或 cmdline-tools 安装），需含 `platforms/android-34` 与任意版本的 `build-tools`（脚本取最新版） |
| `ANDROID_NDK_HOME` | 编译 QEMU HAL、vendor-tools、initramfs | Android NDK 根目录（SDK Manager 的 `ndk;28.*` 或更新版本）；未设时脚本回退 `ANDROID_NDK_ROOT` 或 `$ANDROID_SDK_ROOT/ndk` 下最新版本 |

GSI 镜像使用 AOSP 官方 Android 12 GSI（arm64 ab vanilla，文件名 `system-squeak-arm64-ab-vanilla.img`），放到 `$W527_BACKUP/gsi/aosp12/` 或用 `GSI_IMG` 指向实际路径。原厂分区镜像用 FDL2 从设备导出（见 [flashing.md](flashing.md)）。AVB 签名私钥随仓库提供在 `root/tools/keys/`（与本项目设备 `vbmeta` 公钥匹配，见 [signing.md](../reference/signing.md)）。

## 脚本覆盖变量

| 变量 | 默认值 | 用途 |
| --- | --- | --- |
| `W527_BACKUP` | `$HOME/W527-root` | 外置备份根目录 |
| `GSI_IMG` | `$W527_BACKUP/gsi/aosp12/system-squeak-arm64-ab-vanilla.img` | QEMU 使用的 GSI |
| `QEMU_OVERLAY` | `${TMPDIR:-/tmp}/qemu-system-overlay.qcow2` | QEMU qcow2 overlay |
| `KERNEL_5_10` | `kernel-5.10` | 5.10 内核源码树 |
| `W527_ROOT` | 仓库内 `root/` | 打包脚本的签名目录与镜像输出根 |
| `W527_TOOLS` | 仓库内 `root/tools/` | FDL2 刷写工具目录 |
| `W527_KEY` | `$W527_ROOT/tools/keys/rsa4096_boot.pem` | boot/dtb 的 AVB 签名私钥（随仓库提供） |
| `W527_VENDOR_KEY` | `$W527_ROOT/tools/keys/rsa4096_vendor.pem` | vendor 的 AVB 签名私钥（随仓库提供） |
| `W527_GPU_KO` | `drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko` | 5.10 GPU 内核模块 |
| `W527_GPU_FW` | `drivers/gpu-rogue/firmware` | PowerVR 固件目录（`rgx.fw.*` / `rgx.sh.*`） |

## 不入库的内容

分区镜像与构建产物 `root/images/`、远程控制 token、内核源码树、原厂分区备份与 GSI，完整列表见 `.gitignore`。AVB 签名私钥 `root/tools/keys/rsa4096_*.pem` 随仓库公开，与本项目设备的 `vbmeta` 公钥匹配。
