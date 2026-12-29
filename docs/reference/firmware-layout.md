# 自建系统路线与操作步骤

> **状态说明（2026-12-29）**：本文以下 2026-11 的方案 A/B/C 是 4.14 时代的探索记录
> （当时 U-Boot ramdisk/内核 initramfs/pivot_root 均被验证走不通）。2026-12 的实际路线
> 改为 **AOSP common 5.10 + Android 12 GSI（system-as-root，无 ramdisk）**，见下一节；
> 5.10 已于 2026-12-20 真机启动、2026-12-24 驱动收口，验证暂停（设备运行 4.14 #104），
> 原内容保留为历史背景。

## 5.10 路线：AOSP common + Android 12 GSI

- 内核：fork `ywhdzrb/kernel_common` 分支 `w527-full32`（AOSP common android13-5.10 +
  展讯驱动移植 + 启动链修复，基线 `9536d991b`；快照 `patches/kernel-5.10.patch`，配置
  `qemu/config-5.10-qemu`）。
  关键配置：`CONFIG_MODVERSIONS=y`、`F2FS_FS`/`FS_ENCRYPTION`+`INLINE_CRYPT`、
  `BLK_INLINE_ENCRYPTION`、`CRYPTO_XTS`、`NR_CPUS=4`、展讯 MUSB/SETH/SIPX/CPROC、
  sprd_hotplug/cooling/charger-manager 等。
- 启动链：U-Boot → boot 分区镜像（无 ramdisk，cmdline 由 `/chosen/bootargs` 原厂串
  提供，U-Boot 改写 `root=` 为 system 分区）→ 5.10 内核 → system-as-root 的 Android 12
  GSI `/init`。首阶段挂载依赖 DTB 里的 `/firmware/android/{vbmeta,fstab}`：
  system/vendor/product `wait,first_stage_mount`，data f2fs + data_ext4 回退，块设备路径为
  `/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/...`。
- p31 DTB：`firmware/tools/make_dtb_p31.sh` 生成 SPRD dt_table 容器（FDT@0x800、0x20000 区）
  并做 AVB hash footer（`partition_name=dtb`、8MiB、boot key）；DTBO 的 gpio-keys/背光/
  flash-lcd/pinmux/wb-memory/sml/tos 已并入 base DTS，不再依赖 overlay 成功。
- vendor：`firmware/tools/make_vendor_510.sh` 生成 5.10 可用 vendor 镜像：替换
  `/lib/modules/pvrsrvkm.ko`（MODVERSIONS 重编）、部署
  `/firmware/rgx.{fw,sh}.22.102.54.38`，保留 `u:object_r:vendor_file:s0`，vendor key
  重签 hashtree+FEC（roots=2）。
- 构建/打包命令：

```bash
cd ~/ldwj/w527/kernel-5.10
make ARCH=arm64 LLVM=1 -j16 Image
make ARCH=arm64 LLVM=1 -j16 sprd/sp9863a-1h10.dtb
cd ..
bash firmware/tools/make_boot.sh kernel-5.10/arch/arm64/boot/Image root/images/boot-5.10-full32.img
bash firmware/tools/make_dtb_p31.sh kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb root/images/5.10-dtb-p31-full32.img
PATH=/path/to/fec:$PATH bash firmware/tools/make_vendor_510.sh
```

- full28 起在 QEMU virt 启动到 `sys.boot_completed=1`；2026-12-20 真机也走 UEFI 路线
  （`boot-uefi-s16b.img` + cache `Image.efi`/原厂运行时 FDT）启动到桌面，2026-12-24 驱动
  收口。Root/KSU 暂未集成到 5.10 内核。细节与产物哈希见 `docs/history/qemu-log.md` 第三十/三十一轮
  及 `docs/history/boot-5.10-audit.md` 顶部修复状态；设备 12-25 刷回 4.14 #103、12-29 升级 #104（含 KVM）。

## 历史方案 A（2026-11，4.14 阶段）：自定义 boot + 标准 Android ramdisk/initramfs + GSI

### A1. 构建内核

源码有两个树：

- `~/ldwj/w527/kernel`（kaliroko/w527-universal-kernel）：带 NetHunter/KSU 补丁，
  但**缺原厂关键驱动**（`sprd_systimer`、`eta6947` 充电、`sprd_power` 等），
  用它编出的内核 2026-11-01 实测起不来；
- `~/ldwj/zdc-kernel`（ZeroDreamCat/android_uws6152_4.14.98）：README 明确
  “适用于 w527”，带 `timer-sprd.c`、`eta6947-charger.c`、hynitron、完整 DRM，
  配置符号是 `CONFIG_SPRD_TIMER` / `CONFIG_CHARGER_ETA6947`（与原厂
  `CONFIG_SPRD_SYSTIMER` / `CONFIG_DW_CHARGER_TYPE_ETA6947` 不同名）。

**结论：自建内核用 zdc 树**。原厂 `/proc/config.gz` 的符号名对 w527 树不适用，
对 zdc 树要做一次 `make olddefconfig` 并按 zdc 的 Kconfig 名检查关键驱动。

源码：`~/ldwj/zdc-kernel`（4.14.98，ums312 平台，W527）。
工具链：`~/ldwj/toolchains/aarch64-linux-android-4.9/bin/aarch64-linux-android-`。

```bash
cd ~/ldwj/w527/kernel
export ARCH=arm64
export CROSS_COMPILE=$HOME/ldwj/toolchains/aarch64-linux-android-4.9/bin/aarch64-linux-android-
cp -f .config /tmp/config.bak 2>/dev/null
make w527_defconfig
# 按需改配置（menuconfig 或直接编辑 .config）
make -j8
ls -l arch/arm64/boot/Image
```

注意（2026-11-01 实测）：

- 源码树里有旧的 in-tree 构建产物，`O=` 外部构建会被
  “source tree is not clean” 挡住；要么树内构建，要么先 `make mrproper`。
- **不要用树里的 `w527_defconfig` 当基准**：它和原厂内核配置有差异，
  缺 `CONFIG_SPRD_POWER`、`CONFIG_SPRD_SYSTIMER`、`CONFIG_DW_CHARGER_TYPE_ETA6947`、
  `CONFIG_FS_ENCRYPTION_INLINE_CRYPT` 等启动关键项。正确做法是从设备拉
  `/proc/config.gz` 作为基准：

  ```bash
  adb shell su -c 'cp /proc/config.gz /data/local/tmp/config.gz; chmod 644 /data/local/tmp/config.gz'
  adb pull /data/local/tmp/config.gz /tmp/device_config.gz
  gunzip -c /tmp/device_config.gz > /tmp/device_config
  cp /tmp/device_config .config
  ```

- KSU 的 Kconfig 默认是 `y`，`make olddefconfig` 会自动打开它；
  不想要 KSU 时必须显式禁用，且不要在之后再跑 olddefconfig：

  ```bash
  scripts/config --disable KSU --disable KSU_TRACEPOINT_HOOK \
    --disable KSU_MULTI_MANAGER_SUPPORT --disable KSU_DEBUG --disable KSU_MANUAL_HOOK
  ```

- 原厂内核的 `LOCALVERSION` 为空；要区分测试内核可以加
  `CONFIG_LOCALVERSION="-w527test"`。

建议的配置改动（分步验证，一次只加一项）：

1. `CONFIG_DEVTMPFS=y`、`CONFIG_DEVTMPFS_MOUNT=y`（当前是 n；ramdisk 需要）；
2. `CONFIG_INITRAMFS_SOURCE="<目录>"`（内置 initramfs，绕过 U-Boot ramdisk）；
3. `CONFIG_OVERLAY_FS=y`（Magisk/容器）；
4. `CONFIG_SQUASHFS=y`（squashfs 根/模块）；
5. KernelSU（`CONFIG_KSU=y`）最后再加，先保证纯净内核能启动。

### A2. 打包并签名 boot

```bash
~/ldwj/w527/firmware/tools/make_boot.sh \
  ~/ldwj/w527/kernel/arch/arm64/boot/Image \
  /tmp/boot_test.img
```

脚本做的事：取原厂 boot 头（2048 字节），写入 kernel_size，追加 Image
并补齐页，然后 `avbtool add_hash_footer` 用 `rsa4096_boot.pem` 重签。

### A3. 刷入并验证

```bash
adb push /tmp/boot_test.img /data/local/tmp/
adb shell su -c 'dd if=/data/local/tmp/boot_test.img of=/dev/block/by-name/boot bs=1048576; sync'
adb reboot
# 起来后
adb shell uname -a          # 看构建时间/版本
```

失败恢复：FDL2 写回 `partitions/boot.bin`（35MiB，1 分钟内），
脚本 `tools/restore_boot.sh`（BROM 自动重试）。

### A4. ramdisk vs 内置 initramfs

- **先验证 U-Boot 是否加载 boot.img 的 ramdisk**：做一个带
  `ramdisk_size>0`、内容为最小 init 的 boot，重签后刷入；
  如果内核拿到 ramdisk（能打印/挂载/写标记），说明可用。
- 如果 U-Boot 不加载（它按分区大小表找 ramdisk，不读 boot.img header），
  改用 `CONFIG_INITRAMFS_SOURCE` 把 initramfs 编进 Image，完全不依赖
  bootloader 的 ramdisk 交接。

最小 initramfs 需要：

- 静态 busybox（Magisk 的 `lib/arm64-v8a/libbusybox.so` 就是静态 busybox）；
- 如果内核没开 DEVTMPFS，需要静态 `/dev` 节点：
  `console`、`null`、`zero`、`mmcblk0p33`（259:25）、`mmcblk0p37`（vendor）、
  `mmcblk0p42`（userdata）；
- init 脚本：挂载 proc/sys/dev、`mount /dev/mmcblk0p33 /system`、
  `switch_root` 或 `exec /system/bin/init`。

## 历史方案 B（2026-11）：保留 stock init，只换 /system

- 保留根分区的 `init`、`init.rc`、`sbin` 等，替换 `/system` 树；
- 必须修 SELinux 标签（`restorecon -R /system`，用原厂策略）；
- stock init 是 8.1 风格，GSI 的 9.0 rc 兼容性有风险；
- 2026-11-01 实测到 adbd/vendor 服务，框架未起，第二次启动进 recovery。

适合小改（只换 framework/app），不适合完整 GSI。

## 历史方案 C：完全自写系统（Linux/Alpine 等）

- 内核源码在手，面板/触摸/充电驱动开源；
- 自己写 init + 帧缓冲 UI（或 DRM/KMS），触摸走 evdev；
- WiFi/BT 需要 SC2355 固件（`wcnmodem` 分区）和厂商协议；
- 工作量最大，但完全可控，不受 Android 版本/AVB 限制（boot 仍要重签）。

## 通用原则

1. **单变量**：每次只改一个配置/一个文件，失败才能定位；
2. **先小后大**：boot 只有 35MiB，恢复快；system 4.9G，恢复慢；
3. **签名先过**：任何 boot 改动都要重签 AVB，否则会把“签名失败”误判成“内核坏”；
4. **userdata 先备份**：恢复出厂/换系统前，至少导出 `/data/app` 列表、
   个人数据；userdata 没有全盘备份（23.9GiB）；
5. **保留退路**：FDL2 脚本 + 全分区镜像 + 本文档。
