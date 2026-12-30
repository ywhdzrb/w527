# 配置、构建与编译

环境变量（`TOOLCHAIN`、`ANDROID_SDK_ROOT`、`ANDROID_NDK_HOME`、`KERNEL_5_10`、`W527_BACKUP`）见 [environment.md](environment.md)。以下命令默认在仓库根目录执行；内核源码树 `zdc-kernel/`、`kernel-5.10/` 不入库，克隆方法见 [kernel.md](../reference/kernel.md)。

## 配置速查

| 配置 | 路径 | 说明 |
| --- | --- | --- |
| 4.14 日常内核 | `configs/kernel-4.14.config` | 当前 #105 的 `.config`，构建前拷为 `zdc-kernel/.config` |
| 5.10 真机内核 | `realdevice/kernel-5.10.config` | full32 真机配置 |
| 5.10 QEMU 内核 | `qemu/config-5.10-qemu` | QEMU 回归配置，`qemu/build-kernel.sh` 会同步 |
| 5.10 历史配置 | `docs/history/5.10-archive/config-5.10` | 早期归档，不再维护 |
| 真机 vendor 覆写 | `realdevice/vendor-config/` | 用 `tools/autodebug/w527.py deploy` 推送，见 [realdevice-layout.md](../reference/realdevice-layout.md) |
| QEMU vendor 源 | `qemu/vendor-root/` | `lib64/`、`bin/`、`pvrsrvkm.ko` 等本地文件不入库 |
| AVB 签名私钥 | `root/tools/keys/rsa4096_*.pem` | 随仓库公开，与设备 `vbmeta` 匹配 |

## 4.14 内核

源码与改动清单见 [kernel.md](../reference/kernel.md)。

```bash
git clone --branch test https://github.com/ywhdzrb/android_uws6152_4.14.98.git zdc-kernel
cd zdc-kernel
git submodule update --init --recursive
cp ../configs/kernel-4.14.config .config
export PATH="$TOOLCHAIN/bin:$PATH"
export KBUILD_BUILD_USER=ywhdzrb KBUILD_BUILD_HOST=host
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- -j16 Image
cd ..
bash firmware/tools/make_boot.sh zdc-kernel/arch/arm64/boot/Image root/images/boot-root-414-new.img
```

产物 `zdc-kernel/arch/arm64/boot/Image`；boot 头、AVB 重签与刷入见 [flashing.md](flashing.md)。驱动改动（`drivers/och-driver/`、`drivers/4.14-display/` 等）已合入 fork，随内核一起编译。

## 5.10 内核

```bash
git clone --branch w527-full32 https://github.com/ywhdzrb/kernel_common.git kernel-5.10
cd kernel-5.10
cp ../qemu/config-5.10-qemu .config        # 真机改用 ../realdevice/kernel-5.10.config
make ARCH=arm64 LLVM=1 olddefconfig
make ARCH=arm64 LLVM=1 -j16 Image
make ARCH=arm64 LLVM=1 -j16 sprd/uws6152-1h10-go.dtb
cd ..
```

- QEMU 用镜像：`bash qemu/build-kernel.sh` 会重编并把 Image、`.config` 同步到 `qemu/Image-5.10-qemu`、`qemu/config-5.10-qemu`（改配置后记得提交后者）。
- 真机部署走 UEFI：Image 放进 cache 分区为 `Image.efi`，见 [flashing.md](flashing.md) 与 [realdevice-5.10.md](realdevice-5.10.md)。
- GPU 驱动 `pvrsrvkm.ko`：内核编完后执行

```bash
cp kernel-5.10/vmlinux.symvers kernel-5.10/Module.symvers
(cd drivers/gpu-rogue && bash build-pvrsrvkm.sh)
aarch64-linux-gnu-strip --strip-debug -o drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko \
  drivers/gpu-rogue/driver/binary_sharkl5_android_release/target_aarch64/kbuild/pvrsrvkm.ko
```

详细说明见 [gpu-rogue.md](../reference/gpu-rogue.md)；产物由 `firmware/tools/make_vendor_510.sh` 打进 vendor 镜像。

## QEMU HAL

四个脚本都用 NDK 编译（`ANDROID_NDK_HOME` 或 SDK 下的最新 NDK），装进 `qemu/vendor-root/` 后自动重建 `qemu/vendor.img`（256MiB ext4）：

| 目录与脚本 | 产物 | 安装位置 / 改动 |
| --- | --- | --- |
| `qemu/hwc-qemu/build.sh` | `hwcomposer.qemu.so` | `vendor-root/lib64/hw/`，设 `ro.hardware.hwcomposer=qemu` |
| `qemu/gralloc-qemu/build.sh` | `gralloc.qemu.so` | `vendor-root/lib64/hw/`，设 `ro.hardware.gralloc=qemu` |
| `qemu/mapper-qemu/build.sh` | `android.hardware.graphics.mapper@3.0-impl-ranchu.so` | `vendor-root/lib64/hw/` |
| `qemu/allocator-qemu/build.sh` | `qemu-allocator` | `vendor-root/bin/hw/` |

`qemu/vendor-root/` 里的二进制和 `qemu/stub-libs/` 不入库，新克隆的仓库要先从备份的 vendor 镜像补回这些本地文件，再跑上面的脚本。QEMU 启动、回归与调试参数见 [qemu-5.10.md](qemu-5.10.md)。

## 5.10 真机 vendor 工具

需要 Android NDK：

```bash
bash realdevice/vendor-tools/w527_audio_hal/build.sh   # audio.primary.uws6152_1h10_go.so
bash realdevice/vendor-tools/w527_builtins/build.sh    # libw527_builtins.so
```

生成物不入库，部署与用途见 [realdevice-5.10.md](realdevice-5.10.md)。

## 设备端模块与 APK

Xposed 模块（Vector 2.2 加载，编译需要 `ANDROID_SDK_ROOT` 下的 `platforms/android-34`、`build-tools` 与 JDK 11+）：

| 模块 | 目录 | 构建脚本 | 产物 |
| --- | --- | --- | --- |
| IMEFix | `modules/xposed-imefix/` | `./build.sh` | `imefix.apk` |
| NoSwipe | `modules/xposed-noswipe/` | `./build.sh` | `noswipe.apk` |
| WebPFix | `modules/xposed-webpfix/` | `./build.sh` | `webpfix.apk` |
| IntegritySpoof | `modules/xposed-integrity-spoof/` | `./build.sh` | `integrityspoof.apk` |
| F9Sleep（已废弃） | `modules/xposed-f9sleep/` | `./build.sh` | `f9sleep.apk` |

其他设备端构建：

- WatchRemote App：`bash tools/remote-control/watch-app/build.sh` → `watchremote.apk`（需要 `ANDROID_SDK_ROOT`），见 [remote-control.md](remote-control.md)。
- 临时 root POC App：`bash root/app/build.sh` → `app-signed.apk`，需要本地 `base.apk`、`libpoc_patched.so`、`debug.keystore`（不入库），见 [root-4.14.md](../reference/root-4.14.md)。
- F9 手势引擎：`modules/f9/f9sleep.sh` 为纯 shell 无需构建；`modules/f9/PowerCtl.java` 改动后用 `d8 PowerCtl.java --output out/` 生成 `classes.dex`，推送为 `/data/adb/powerctl.dex`，见 [f9-engine.md](modules/f9-engine.md)。

## 打包与签名工具

`firmware/tools/` 下脚本的用法与刷机步骤见 [flashing.md](flashing.md)。补充两点：

- `firmware/tools/fec_tool.c` 的可执行文件 `fec` 供 `make_vendor_510.sh` 生成 FEC 数据，构建命令（同文件头注释）：

```bash
git clone --depth 1 https://android.googlesource.com/platform/external/fec /tmp/fec-src
(cd /tmp/fec-src && ./configure --quiet && make libfec.a)
gcc -O2 -I/tmp/fec-src firmware/tools/fec_tool.c /tmp/fec-src/libfec.a -lcrypto -o /tmp/fec
PATH=/tmp:$PATH bash firmware/tools/make_vendor_510.sh
```

  宿主没有 `fec` 时脚本退化为 `--do_not_generate_fec`。

- ramdisk 实验工具（历史，真机实际走 UEFI cache 里的 `Image.efi`，不用 ramdisk）：

```bash
bash firmware/tools/build_initramfs.sh /tmp/ramdisk.gz
bash firmware/tools/make_boot_ramdisk.sh zdc-kernel/arch/arm64/boot/Image /tmp/ramdisk.gz /tmp/boot-ramdisk.img
```

  `build_initramfs.sh` 需要 `CC` 或 `ANDROID_NDK_HOME`；背景见 [boot-chain.md](../reference/boot-chain.md)。

## 主机侧工具

| 工具 | 依赖 | 说明 |
| --- | --- | --- |
| `tools/autodebug/w527.py` | python3、adb、Pillow、numpy | 真机自动化调试，见 [autodebug.md](autodebug.md) |
| `tools/remote-control/server.py` | python3、`websockets` | 远程控制服务端，token 自行生成，见 [remote-control.md](remote-control.md) |
| `tools/watchface/` | python3、Pillow | `gen.py` → `preview.py` → `make_dial.py` → `deploy.sh`，见 [watchface.md](watchface.md) |
| `tools/ask/ask` | 设备端 shell | 推送到手表 Termux 直接运行，见 [ask-agent.md](ask-agent.md) |
| `tools/unlock/` | C 研究代码 | 解锁/SPL 研究，见 [unlock.md](../reference/unlock.md) |

## 产物与清理

以下产物已被 `.gitignore` 忽略：`root/images/`、`qemu/Image-5.10-qemu`、`qemu/*.img`、`qemu/vendor-root/{bin,lib64}`、`qemu/stub-libs/`、`drivers/gpu-rogue/{out,firmware}/`、`modules/xposed-*/` 的中间文件与 `*.apk`、`modules/f9/powerctl.dex`、`tools/watchface/out/`、`tools/remote-control/watch-app/watchremote.apk`、`tools/autodebug/reports/`。清理前确认 `root/images/` 与 `$W527_BACKUP/` 下镜像已备份。
