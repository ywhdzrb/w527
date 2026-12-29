# 内核源码、补丁与构建

两套内核的源码主线都在 fork 仓库，由主仓库的 git 子模块指向：

- 4.14 日常内核：`submodules/android_uws6152_4.14.98` → `https://github.com/ywhdzrb/android_uws6152_4.14.98.git`（`test` 分支）
- 5.10 移植内核：`submodules/kernel_common` → `https://github.com/ywhdzrb/kernel_common.git`（`w527-full32` 分支）

`patches/` 下的 `kernel-4.14.patch` / `kernel-5.10.patch` 只是从这两个 fork 分支导出的快照，方便查看 diff 或不想克隆内核大仓库时用（`git apply` 可应用），不是源码的唯一来源。

## 4.14 日常内核（zdc-kernel）

日常系统 `4.14.98-ywhdzrb`（#104）的改动全部提交在 fork 仓库 `ywhdzrb/android_uws6152_4.14.98` 的 `test` 分支（最新 commit `a02fbd38c`，基于上游 `f2b04c419`）。`kernel-4.14.patch` 是由该分支导出的快照（`git -C zdc-kernel diff f2b04c419 HEAD`，71 个文件，2.4 MB，sha256 `a2225d29…`），已可直接 `git apply`，不含 `.dtbo` 等构建产物；对应 `.config` 为 `config-4.14`：

- ReSukiSU（KernelSU，2026-12 更名 BakaSU）手动 hook 集成（`CONFIG_KSU_MANUAL_HOOK*`）；`KernelSU` 子模块指向原仓库 `Baka-SU/BakaSU` 的 main `177b0144`（2026-12-27，版本串 `v4.2.0-rc3-177b0144@BakaSU`）。此前在 `239e1e88` 上做的 4.14 susfs 适配（`w527` 分支，已随 `ywhdzrb/BakaSU` fork 删除）不再使用，`CONFIG_KSU_SUSFS` 保持关闭
- 内核名 `4.14.98-ywhdzrb`（`EXTRAVERSION` 清空 + `CONFIG_LOCALVERSION`）
- 缺失驱动补回：hyn 新架构触摸驱动（替换原 hynitron）、`as1509` 霍尔、`da217` 加速度/计步重写、`hx3918` 心率血氧、`dw_hyn`、`madev` 指纹 SPI、`map_user`、`bigfill`、`psdump`
- 原厂 vendor 模块 ABI 对齐：`include/misc/wcn_bus.h`（`mchn_ops_t` 字段顺序、`sprdwcn_bus_ops.get_bus_status` 移到末尾）
- `fs/f2fs/super.c`、`fs/ext4/super.c` 接受并忽略 `inlinecrypt` 挂载选项（否则 vold 会把 /data 当损坏格式化）
- `drivers/gpu/drm/sprd/sprd_panel.c` 背光在 bootloader 已点亮面板时也生效；`scripts/dtc/Makefile` 链接修正
- 2026-12-22：`drivers/mmc/core/mmc.c` 禁用 eMMC cache（cache flush CMD6 超时会让 suspend 的 sync_filesystem 卡 ~30 秒，亮屏被 autosuspend_disable 阻塞）
- 2026-12-23：`drivers/misc/sprdwcn/platform/{loopcheck,wcn_boot}.c`——loopcheck 超时先重试 3 次再 assert；`marlin_suspend/resume` 时 stop/start loopcheck（避免休眠期 CP2 睡下去导致 loopcheck 超时→assert→reset→`sprdwl_force_exit` 把 `sprdwl_ng` 永久打死、Wi‑Fi 失效）
- 2026-12-23：`drivers/iio/accel/da217.c` 计步输入改为 `EV_ABS ABS_X`（HAL ScSensor 只解析 ABS_X，原来 EV_REL 报 unknown event、步数恒 0）
- 2026-12-23/24：`drivers/misc/hx3918.c` LED 校准初始化（0x28/0x2e/0x2f/0x1e/0x1f 电流寄存器）与 vendor 频域心率算法（110-bin 滑动 DFT、差分器、相位滞后窗相减、谐波保护，按反汇编 `tyhx_hrs_alg` 复刻）；`drivers/input/touchscreen/hynitron` 手势上报与 `dw_hyn` 配合（`HYN_GESTURE_EN=1`、`gesture_2click`、cst92xx 仅手势模式识别手势帧）；`madev` read 时才做 SPI 传输；`sprd_panel.c` 背光 5.10 同款修复；`sprd_gem_obj_create` 导出
- 2026-12-24/25：启用 KVM（`CONFIG_VIRTUALIZATION=y`、`CONFIG_KVM=y`，#101 真机验证 `/dev/kvm` 可用、`KVM_GET_API_VERSION=12`、`KVM_CREATE_VM` 成功）。KVM select 的 `CONFIG_PREEMPT_NOTIFIERS`/`CONFIG_MMU_NOTIFIER` 会改变 `task_struct`/`mm_struct` 布局，已把 `preempt_notifiers` 挪到 `task_struct` 末尾（`thread_struct` 之后）、`mmu_notifier_mm` 挪到 `mm_struct` 末尾，保持与原厂预编译 vendor 模块的旧布局兼容（否则 `sprdwl_ng.ko` 在 `sprdwl_probe` 读硬编码偏移 1856 的 `current->nsproxy` 错位，`strlen` oops→panic 重启）
- 2026-12-25：`fs/ext4/sysfs.c` 的 `ext4_unregister_sysfs()` 删除 `/proc/fs/ext4/<sb>` 后置 `sbi->s_proc = NULL`（幂等）。KernelSU 的 `nuke-ext4-sysfs`（meta-overlayfs `post-mount.sh` 调用）会提前对它的 ext4 挂载调一次 `ext4_unregister_sysfs`；此前关机/umount 时 `ext4_put_super → ext4_unregister_sysfs` 再用悬空 `sbi->s_proc` 调 `remove_proc_entry` → `pde_subdir_find` oops（#99 关机日志实证）。#103 修复，真机复现（临时 loop ext4 → nuke-ext4-sysfs → umount）不再崩溃
- 2026-12-29：KernelSU 子模块从 `239e1e88` 升级到 BakaSU main `177b0144`（原 ReSukiSU 仓库已改名 `Baka-SU/BakaSU`），重编内核 #104（`Image` sha256 `21d3990b…`，boot 镜像 `root/images/boot-root-414-104.img` sha256 `35d32bd5…`，版本串 `v4.2.0-rc3-177b0144@BakaSU`）；2026-12-29 已通过 WatchRemote 远程刷入 `mmcblk0p30` 并验证启动（uname #104、KSU root 正常）

### 源码与构建

- 仓库（fork，主线）：`https://github.com/ywhdzrb/android_uws6152_4.14.98.git`，分支 `test`（最新 `a02fbd38c`）
- 上游与基线：`https://github.com/ZeroDreamCat/android_uws6152_4.14.98.git` @ `f2b04c419a479e3ebf6a82bad60ca7bde375c952`
- 子模块 `KernelSU`：`https://github.com/Baka-SU/BakaSU.git`（原 `ReSukiSU/ReSukiSU`，main）@ `177b01445693d697d8d0bfb03b9a07debbdd9053`

```bash
git clone --branch test https://github.com/ywhdzrb/android_uws6152_4.14.98.git zdc-kernel
cd zdc-kernel
git submodule update --init --recursive
cp patches/config-4.14 .config
export PATH=$HOME/ldwj/toolchains/aarch64-linux-android-4.9/bin:$PATH
export KBUILD_BUILD_USER=ywhdzrb KBUILD_BUILD_HOST=arch
make ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- -j16 Image
bash firmware/tools/make_boot.sh arch/arm64/boot/Image root/images/boot-root-414-new.img
```

不克隆 fork 时，也可以在干净上游基线（`f2b04c419`）上应用快照补丁（71 个文件，`git apply --check` 通过）：

```bash
git clone https://github.com/ZeroDreamCat/android_uws6152_4.14.98.git zdc-kernel
cd zdc-kernel && git checkout f2b04c419a479e3ebf6a82bad60ca7bde375c952
git apply patches/kernel-4.14.patch
git submodule update --init --recursive
```

## 5.10 内核移植

5.10 改动的主线是 fork 仓库 `ywhdzrb/kernel_common` 的 `w527-full32` 分支（`https://github.com/ywhdzrb/kernel_common.git`，fork 自 `aosp-mirror/kernel_common` 的 `android13-5.10`，基线 `9536d991b`，最新 `c3ae69308`，共 8 个提交）；主仓库子模块 `submodules/kernel_common` 指向该分支。`patches/kernel-5.10.patch` 是由该分支导出的快照，供不克隆大仓库时使用。

`kernel-5.10.patch` 是相对 AOSP common `android13-5.10` 基线的完整改动补丁（15.99 MB，1125 个文件，第三方 PDF 已排除，二进制 firmware/regulatory.db 以 `GIT binary patch` 形式包含；含 5.10 MUSB 展讯移植、boot-5.10-audit 修复、full28 驱动补齐、full29 PMIC/ADI 等变体修复、full30 剩余驱动/软件缺口补齐、full31 遗留清零、full32 深度审计修复、2026-12-20 真机首次启动修复（GICv3 16 SGI / Trusty IPI 13 映射、ION `attachment->dev` 初始化与 NOMAP carveout 跳过 `dma_sync_sg`、eMMC cache 禁用、MUSB/UDC 修复、`machine_restart()` 优先走平台 restart handler、RTC normal alarm + sc27xx PMIC poweroff 冷重启），以及 2026-12-24 驱动移植收口（同步 4.14 zdc-kernel 截至 12-23 的驱动改动——对应 fork `test` 的 `6da6314a2` 里的驱动提交，不含 KVM/ext4 幂等等 4.14 专属改动；补齐 5.10 缺失的 `i2c-sprd-hw`、`sc2703-regulator`/`sc2703-lcd-regulator`、`fan54015-charger`，修复 `i2c-sprd` runtime PM 中断外部中止与 `sprd_dsi` 首次 enable 跳过，配置启用 `DRM_SPRD_GSP`/`I2C_SPRD_HW`/`REGULATOR_SC2703`/`CHARGER_FAN54015`/`HID_KEYTOUCH`/`HID_MULTITOUCH`），包含新增的展讯 BSP 驱动与 5.10 API 适配。真机最终内核 `.config` 见 `realdevice/kernel-5.10.config`，不包含在补丁内；QEMU 回归配置见 `qemu/config-5.10-qemu`。

## 源码与基线

- fork（主线）：`https://github.com/ywhdzrb/kernel_common.git`，分支 `w527-full32`（最新 `c3ae69308`）
- 上游：`aosp-mirror/kernel_common`（`android13-5.10` 分支）@ `9536d991bb596a507f46aafe6b5f64fe9e599e78`
- 提交历史：`d93a26be5` → `2e2df130f` → `cd8a38da5` → `beb5128b4` → `de1f12b33` → `d7bc55020` → `369ba7a2c` → `c3ae69308`（8 个提交）
- 未包含：`.orig` 备份文件、供应商 PDF 文档（`hynitron/docs/*.pdf`）、编译产物与镜像
- 本地 `kernel-5.10/` 同一分支 `w527-full32` 指向同一提交；重新导出补丁：

```bash
git -C kernel-5.10 diff --binary 9536d991b w527-full32 -- . \
  ':(exclude)drivers/input/touchscreen/hynitron/docs/*.pdf' > patches/kernel-5.10.patch
```

  当前补丁 sha256 `89c0c3e8…`（1125 文件 / 15,992,881 字节，`git apply --check` 通过）。真机 `.config` 与 `qemu/config-5.10-qemu` 保留。

## 应用

直接克隆 fork：

```bash
git clone --branch w527-full32 https://github.com/ywhdzrb/kernel_common.git kernel-5.10
cd kernel-5.10
```

或从上游基线应用快照补丁：

```bash
git clone --branch android13-5.10 https://github.com/aosp-mirror/kernel_common.git kernel-5.10
cd kernel-5.10
git checkout 9536d991bb596a507f46aafe6b5f64fe9e599e78
git apply ../patches/kernel-5.10.patch
```

配置文件使用 `qemu/config-5.10-qemu`（唯一维护配置，历史 `config-5.10-w527-full*` 快照已清理）：

```bash
cp qemu/config-5.10-qemu .config
make ARCH=arm64 LLVM=1 olddefconfig
make ARCH=arm64 LLVM=1 -j16 Image
make ARCH=arm64 LLVM=1 -j16 sprd/uws6152-1h10-go.dtb
```

真机配置 `realdevice/kernel-5.10.config` 与 QEMU 配置的差异是前者启用 `/dev/graphics/fb0`/SwiftShader
所需的 vendor 选项，两者都包含上述展讯驱动；`sprd/uws6152-1h10-go.dtb` 为真机运行时 DTB，
`sp9863a-1h10.dtb`/p31 dtb 容器路线仅作旧产物保留。

## 打包与镜像

```bash
# boot：原厂 boot 头 + Image + AVB（boot key）
bash firmware/tools/make_boot.sh kernel-5.10/arch/arm64/boot/Image root/images/boot-5.10-full32.img
# p31 dtb：SPRD dt_table(FDT@0x800, 0x20000 区) + AVB hash footer（boot key，partition_name=dtb）
bash firmware/tools/make_dtb_p31.sh kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb root/images/5.10-dtb-p31-full32.img
# GPU ko：内核开启 CONFIG_MODVERSIONS 后需重新生成 Module.symvers 并重编 pvrsrvkm.ko
cp kernel-5.10/vmlinux.symvers kernel-5.10/Module.symvers
(cd drivers/gpu-rogue && bash build-pvrsrvkm.sh)
# pvrsrvkm.ko 去除调试段（完整未剥离产物在 out/...-unstripped.ko）
aarch64-linux-gnu-strip --strip-debug -o drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko \
  drivers/gpu-rogue/driver/binary_sharkl5_android_release/target_aarch64/kbuild/pvrsrvkm.ko
# vendor：替换 pvrsrvkm.ko + rgx 固件、清理原厂 4.14 ko 的 insmod 行，保留 SELinux xattr，vendor key 重签 hashtree+FEC
PATH=/path/to/fec:$PATH bash firmware/tools/make_vendor_510.sh
```

- 现有 full32 产物哈希见 `docs/history/qemu-log.md` 第二十九轮；真机 5.10 实际启动用 UEFI boot（`boot-uefi-s16b.img`）+ cache FAT150（`Image.efi` + 原厂运行时 FDT），可启动的 boot/cache/vendor 已备份到 `/mnt/usb/data/W527-root/backup-20261220/`，细节见第三十轮（镜像均为本地生成，不入库）。
- `fec` 工具可用 AOSP `external/fec` + `firmware/tools/fec_tool.c` 构建（脚本注释有命令），
  编码结果已验证与 stock FEC 数据逐字节一致；宿主无 `fec` 时脚本会退化为
  `--do_not_generate_fec`。
- QEMU 回归见 `docs/history/qemu-log.md`（`./boot-auto.sh`）。
