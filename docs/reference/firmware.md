# W527 固件逆向与自建系统 Playbook

> 注意：AVB 签名私钥随仓库公开，位于 `root/tools/keys/`（与本项目设备 `vbmeta` 公钥匹配）。给其他设备重签时需自备匹配密钥，或重新生成密钥并同步重签顶层 `vbmeta`。

本文是 W527（BiDeZhi `CD_Watch_A`，Unisoc UWS6152）固件逆向的总纲：
分区表、引导链、签名体系、Android 用户态、驱动/HAL、以及自建系统的可行路线。
结论都来自实测，命令可直接复现。

> 解锁/boot 级 root 可行性（CVE-2022-38691 + big resign）见 [docs/reference/unlock-research.md](unlock-research.md)。
>
> U-Boot 逆向（bootcmd/ramdisk/TEXT_BASE）见 [docs/reference/uboot.md](uboot.md)。
>
> 想看完整的时间线和踩坑过程（含日常化、应用适配、LSPosed 模块开发），
> 见 [docs/history/journey.md](../history/journey.md)。

## 0. 结论摘要

- **U-Boot 不能改**：`uboot` 分区是 DHTB 容器 + RSA-2048 证书，私钥不在手上；
  改一个字节（bootargs）设备就完全不启动，只能 FDL2 写回。
- **boot 可以改**：`boot` 分区是标准 Android boot image（v1，kernel-only，无 ramdisk），
  AVB hash descriptor 用的是 `rsa4096_boot.pem`，**私钥在手**。
  用 `avbtool add_hash_footer` 重签后实测正常启动（2026-11-01）。
- **system 可以换**：system 分区有 AVB hashtree 描述符，但运行时没有 dm-verity
  （cmdline 无 `dm=`，root=/dev/mmcblk0p33 直接挂载），改文件、换内容都能启动。
  换整棵 `/system` 时注意保留或重签尾部 vbmeta（见 3.3）。
- **vendor/product 同理**：链描述符的密钥分别对应 `rsa4096_vendor.pem` /
  `rsa4096_product.pem`，需要时可以重签。
- **当前实际自建系统路线（2026-12-18 full32）**：AOSP common **5.10** 与
  Android 12 GSI（system-as-root，无 ramdisk）、`/firmware/android/fstab` 首阶段挂载、
  p31 dtb 用 SPRD dt_table 容器并 AVB 重签（`make_dtb_p31.sh`）、vendor 镜像替换
  5.10 `pvrsrvkm.ko`/rgx 固件、清理原厂 4.14 ko 的 insmod 行并用 vendor key 重签
  （`make_vendor_510.sh`）；`regulatory.db` 通过 `CONFIG_EXTRA_FIRMWARE` 内嵌内核（`firmware/tools/regulatory.db` 留档）。QEMU 与真机（UEFI boot + cache Image.efi/原厂运行时 FDT 路线，2026-12-20 v38）均已启动到 `sys.boot_completed=1`；2026-12-24 驱动收口与 12-25 状态见 `docs/history/qemu-log.md` 第三十/三十一轮（设备已刷回 4.14 #103，5.10 真机验证暂停）与 `docs/history/drivers-5.10-audit.md` 顶部修复状态。2026-11 的
  4.14 ramdisk/initramfs 方案已归档为历史探索（见第 6 节与 `docs/reference/firmware-layout.md`）。

## 1. 硬件与资产

### 1.1 硬件

| 项 | 型号/参数 |
| --- | --- |
| SoC | Unisoc UWS6152（平台代号 ums312，4×A55 + 4×A75? 内核 4.14.98） |
| 内存 | 512MB（cmdline `mem=512M`） |
| 存储 | eMMC ~32GB（GPT，userdata 23.9GiB） |
| 屏幕 | CO5300 MIPI 408x502（cmdline `lcd_name=lcd_co5300_mipi_410x502_qc_hd`），备选 ST7801 |
| 触摸 | Hynitron CST92xx（dts `hyn,92xx`，i2c3 0x5a，5 点，坐标 410x502） |
| PMIC | SC2730（`sprd,sc2730`） |
| 充电 | ETA6947（i2c4 0x6a，`eta,eta6947_chg`） |
| 加速度计 | DA217（`da,da217`，0x26） |
| 其他 | AS1509（0x19，按键/传感器）、SC2355 WiFi/BT、GNSS、双摄 sensor 节点 |
| 按键/显示 | cmdline：`lcd_id=ID5300`、`lcd_size=502x408`、`pixel_clock=13800000` |

### 1.2 分区表（GPT，42 个分区）

完整表见 `docs/reference/partitions.md`。关键分区：

| 分区 | 大小 | 偏移（扇区） | 用途 |
| --- | --- | --- | --- |
| p5/p6 | 6MiB×2 | 108544 / 120832 | trustos / 备份 |
| p9/p10 | 1MiB×2 | 137216 / 139264 | **U-Boot（DHTB）** / 备份 |
| p11 | 4MiB | 141312 | U-Boot 日志（每次启动覆盖） |
| p30 | 35MiB | 339968 | **boot**（ANDROID! v1，AVB） |
| p31 | 8MiB | 411648 | dtb（SPRD 容器，FDT 在 0x800） |
| p32 | 8MiB | 428032 | dtbo（FDT overlay 在 0x40） |
| p33 | 5000MiB | 444416 | **system**（ext4，AVB hashtree，实际是根文件系统） |
| p34 | 150MiB | 10684416 | cache |
| p37 | 400MiB | 11022336 | vendor（HAL/固件/rc） |
| p38 | 100MiB | 11841536 | product |
| p39/p40 | 1MiB×2 | 12046336 / 12048384 | vbmeta / 备份 |
| p41 | 10MiB | 12050432 | sysdumpdb（内核崩溃记录） |
| p42 | ~23.9GiB | 12070912 | userdata（FBE） |

### 1.3 资产位置

| 资产 | 路径 |
| --- | --- |
| 全分区备份（41 个） | `$W527_BACKUP/partitions/` |
| 当前 system 完整镜像 | `$W527_BACKUP/partitions/system_current_20261101.img`（4.9G，sha256 `9b5ff4e2...`） |
| 原厂 boot | `$W527_BACKUP/partitions/boot.bin`（35MiB，sha256 见备份记录） |
| U-Boot | `$W527_BACKUP/partitions/uboot.bin`（1MiB，sha256 `52afcb6b...`） |
| 内核源码（4.14） | fork `ywhdzrb/android_uws6152_4.14.98` `test`（克隆到 `zdc-kernel/`，不入库；构建见 [kernel.md](kernel.md)） |
| 内核源码（5.10） | fork `ywhdzrb/kernel_common` 分支 `w527-full32`（基线 AOSP common `9536d991b`，`c3ae69308` 之后新增 eta6947 修复 `08129a3a5`）；本地 `kernel-5.10` 同步（构建产物已清理，`.config` 保留） |
| 签名私钥 | `root/tools/keys/rsa4096_*.pem`（随仓库公开） |
| 5.10 镜像工具 | `firmware/tools/make_boot.sh`、`firmware/tools/make_dtb_p31.sh`、`firmware/tools/make_vendor_510.sh`、`firmware/tools/fec_tool.c` |
| 恢复/签名/测试工具 | `firmware/tools/restore_boot.sh`、`firmware/tools/restore_system.sh`（FDL2 恢复，自动重试等待 BROM）、`firmware/tools/sign_system.sh`（system AVB 重签）、`firmware/tools/auto_test.sh`（自动刷 boot 测试） |
| ramdisk 实验工具（历史） | `firmware/tools/make_boot_ramdisk.sh`、`firmware/tools/build_initramfs.sh`、`firmware/tools/initwrap/`（initwrap6）、`firmware/tools/initramfs/`（init.c） |
| 5.10 产物（本地） | `root/images/boot-5.10-full32.img`、`5.10-dtb-p31-full32.img`、`vendor-5.10-full32.img` |
| FDL2 工具 | `root/tools/spd_linux.py`、`spd_linux_long.py`、`spd_dump` |
| GSI 实验镜像 | `$W527_BACKUP/gsi/`（AOSP 9 v102） |

## 2. 引导链

```text
BROM (1782:4d00) → SPL → U-Boot (DHTB, RSA-2048) → boot.img (ANDROID! v1)
→ kernel 4.14.98 → 挂载 system 分区为 / → /init (stock, Android 8.1 风格)
```

- 内核 cmdline（U-Boot 传入）：
  `init=/init root=/dev/mmcblk0p33 rootfstype=ext4 ro rootwait ...`
- **没有 ramdisk**：boot.img `ramdisk_size=0`，内核直接把 system 分区挂到 `/`，
  执行 `/init`。这就是为什么“标准 GSI（依赖 ramdisk）”不能直接刷。
- U-Boot 的 `load_sd_ramdisk` 按**分区大小表**找 ramdisk（FUN_00002528），
  不读 boot.img header 的 ramdisk；boot 级 ramdisk 交接不可靠（见 7.3）。
- `flash.locked=1`，fastboot 不能写分区（`Flashing Lock Flag is locked`）；
  写分区只能 root + dd 或 FDL2。

## 3. 签名体系

### 3.1 U-Boot：DHTB + RSA-2048（无钥匙，不能改）

`uboot.bin` 结构（实测偏移）：

| 偏移 | 内容 |
| --- | --- |
| 0x0 | `DHTB` 头（0x40 字节，0x30 处 payload size = 0x8bf80） |
| 0x40–0x8bf80 | U-Boot 负载（含内嵌 DTB） |
| 0x8c180 | security header：payload size 0x8bf80、sig size 0x200、cert offset 0x8c1e0、cert size 0x254 |
| 0x8c1e0 | cert：`ver=1`、`bits=0x800`（2048）、`exp=0x10001`（大端）、RSA-2048 模数 |
| 0x8c30c | 32 字节 cert key id（U-Boot log 打印的 `7728e30f...`） |
| 0x8c434 起 | 512 字节签名区 |

证书里的 RSA-2048 公钥与 `root/tools/keys/rsa4096_*.pem`（RSA-4096）不是同一套，
**没有 DHTB 私钥**。实测把 bootargs 的 `init=/init` 改成 `init=/iw` 后设备完全不启动，
只能 FDL2 写回。**不要改 U-Boot。**

### 3.2 AVB：RSA-4096（私钥齐全）

`vbmeta` 分区是顶层 vbmeta，chain 描述符指向各分区自己的 vbmeta：

| 分区 | 公钥 sha1 | 对应私钥 |
| --- | --- | --- |
| vbmeta（顶层） | `2597c218...` | `rsa4096_vbmeta.pem` |
| boot | `ea410c1b...` | `rsa4096_boot.pem` |
| system | `e2c66ff8...` | `rsa4096_system.pem` |
| vendor | `9885bf5b...` | `rsa4096_vendor.pem` |
| product | `766a9579...` | `rsa4096_product.pem` |
| recovery | `d9093b9a...` | `rsa4096_recovery.pem` |
| dtbo/dtb | `ea410c1b...` | 同 boot 密钥 |
| l_modem/l_ldsp/l_gdsp/pm_sys/l_agdsp/l_cdsp | `e93e7d91...` | `rsa4096_modem.pem`（部分） |

- boot 分区：**hash descriptor**（整镜像 SHA256），签名密钥就是我们手上的 boot 私钥。
- system 分区：**hashtree descriptor**（dm-verity 根、FEC），签名 system 私钥。
- 实测：`avbtool add_hash_footer --partition_size 36700160 --partition_name boot
  --key rsa4096_boot.pem --algorithm SHA256_RSA4096` 重签后刷回 boot，
  设备正常启动 → **U-Boot 接受我们的 AVB 签名**。
- 运行时没有 dm-verity：cmdline 没有 `dm=`，system 是 `/dev/root` ext4 直接挂载；
  改 system 文件、加 probe 文件都能启动。system 的 hashtree 只在 vbmeta 里，
  没有内核 dm-verity 消费它。

### 3.3 重签命令

boot（已实测）：

```bash
cd root
head -c 17385472 "$W527_BACKUP/partitions/boot.bin" > /tmp/boot_head.img
avbtool add_hash_footer \
  --image /tmp/boot_head.img \
  --partition_size 36700160 \
  --partition_name boot \
  --key root/tools/keys/rsa4096_boot.pem \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"
# 产物 36700160 字节，info_image 公钥 sha1 应为 ea410c1b...
```

system（换整盘时用）：

```bash
avbtool add_hashtree_footer \
  --image system.img \
  --partition_size 5242880000 \
  --partition_name system \
  --key root/tools/keys/rsa4096_system.pem \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"
```

注意：`add_hashtree_footer` 默认生成 FEC；若不需要 dm-verity，可以加
`--do_not_generate_fec` 减少空间，但 U-Boot 的链校验只关心 vbmeta 签名，
hash/hashtree 内容与运行无关（当前没有 dm-verity）。

## 4. Android 用户态启动

### 4.1 stock init 的行为

- `/init` 是 2MB 静态 ELF（Android 8.1 风格，字符串 `INIT_SECOND_STAGE`、
  `execv("/init")`、`init second stage started!`），不是 Android 9 的
  `second_stage` argv 方式。
- 第一阶段：挂载 fstab、设置属性，然后 `setenv INIT_SECOND_STAGE=1` 并
  `execv("/init", argv)` 二次执行自己。
- `/init.rc`（根分区）导入：
  `/init.environ.rc`、`/init.usb.rc`、`/init.${ro.hardware}.rc`、
  `/vendor/etc/init/hw/init.${ro.hardware}.rc`、`/init.usb.configfs.rc`、
  `/init.${ro.zygote}.rc`（zygote 定义）。
- 系统服务来自 `/system/etc/init/*.rc`（Android init 的 LoadBootScripts 扫描），
  根 rc 定义 8 个服务（ueventd、adbd、console、zygote、zygote_secondary、
  customex、fingerprintd、flash_recovery）。
- 实测：SELinux **permissive 也检查服务可执行文件的标签与域转换**
  （`File /system/bin/app_process64(labeled system_file) has incorrect label ...`），
  所以换 /system 时必须 `restorecon -R /system`（用与原厂 vendor 配套的策略）。

### 4.2 SELinux / 属性 / fstab

- 策略：`/system/etc/selinux`（plat）+ `/vendor/etc/selinux`（vendor）。
  本机 `/mboot/selinux=0` 让 init 加载策略后转 permissive（Unisoc 私有 hook）。
- fstab：`/vendor/etc/fstab.*`；data 用 FBE（`fileencryption=aes-256-xts`），
  system 不在 fstab 里（内核直接 root）。
- 属性：`/system/build.prop`、`/vendor/build.prop`、`/product/build.prop`。

### 4.3 Root 与模块框架现状（2026-12 更新）

- **历史（2026-11）**：vendor rc 增加 `magisk_boot`（`seclabel u:r:shell:s0`）+
  `magisk_late`，post-fs-data 启动 `magisk_boot.sh` 拉起 Magisk 26.4；Zygisk 桥接受限，
  LSPosed 只能用 Riru 1.9.2（API 100）。细节见 `docs/reference/root-4.14.md` 历史章节。
- **当前（2026-12-12 起）**：改为内核级 **ReSukiSU（KernelSU，2026-12 更名 BakaSU；2026-12-29 起 main `177b0144`）**
  （4.14.98-ywhdzrb 内核，`CONFIG_KSU=y`），vendor 的 magisk_boot/magisk_late 已删除；
  Xposed 模块用 **Vector 2.2**（JingMatrix LSPosed fork）+ Zygisk Next 1.5.3，
  IMEFix/F9/NoSwipe/WebPFix 等模块均已迁移。详见 `docs/reference/root-4.14.md` 与
  `docs/reference/root-principle.md` 第 11 节。
- **5.10 + Android 12 GSI**：真机 UEFI 启动成功（2026-12-20 v38），2026-12-24 驱动
  收口，未集成 KSU；当前状态与镜像哈希见 `docs/history/qemu-log.md` 第三十/三十一轮与
  `docs/history/boot-5.10-audit.md` 顶部修复状态；设备 12-25 刷回 4.14 #103、12-29 升级 #104（含 KVM）。

## 5. 驱动与 HAL

### 5.1 内核驱动（4.14 源码在 `zdc-kernel/` fork，5.10 源码在 `kernel-5.10/`）

| 功能 | 驱动/节点 |
| --- | --- |
| 显示 | `drivers/gpu/drm/sprd`（dpu r2p0/r3p0/r4p0、dsi、gsp）；面板由 dts `lcds/lcd_co5300_mipi_410x502_qc_hd` 描述，`sprd,generic-mipi-panel` |
| 触摸 | `drivers/input/touchscreen/hynitron`（`hyn,92xx`，含移植指南 PDF） |
| 充电 | `drivers/power/supply/eta6947-charger.c` |
| PMIC | `drivers/.../sc27xx`（SC2730：regulator、ADC、FGU、RTC、EIC、TypeC、快充） |
| 加速度计 | `da,da217`（dts） |
| WiFi/BT | `sprd,sc2355-wifi` + WCN 固件（`wcnmodem` 分区） |
| 摄像头 | `sprd,sensor-main` / `sprd,sensor-sub`（i2c），vendor 相机 HAL |
| 存储 | dwmmc/sdhci（eMMC）；`mmcblk0p33` = system（259:25） |

### 5.2 Vendor HAL（lshal 实测）

```text
android.hardware.audio@4.0 / audio.effect@4.0
android.hardware.bluetooth@1.0 / a2dp@1.0（unisoc）
android.hardware.camera.provider@2.4（sprd）
android.hardware.graphics.composer@2.1 / allocator@2.0 / mapper@2.0
android.hardware.health@1.0 / 2.0
android.hardware.keymaster@3.0 / gatekeeper@1.0
android.hardware.light@2.0 / memtrack@1.0 / vibrator@1.0 / sensors@1.0
android.hardware.drm@1.0/1.1（clearkey/widevine）
android.hardware.usb@1.1 / configstore@1.1 / cas@1.0 / soundtrigger@2.0
vendor.sprd.hardware.connmgr@1.0 / cplog_connmgr@1.0 / gnss@2.0 / ifaa@1.0
vendor.sprd.hardware.log@1.0 / network@1.0 / power@3.0 / thermal@1.0
```

HAL 实现位于 `/vendor/lib64/hw/`（composer、allocator、gralloc、dpu、gsp、
camera、sensors、lights、memtrack、audio 等）。system 侧只要 HIDL 接口版本匹配，
就能复用这些 vendor 实现——这是“换 system 不换 vendor”的基础。

## 6. 自建系统路线（2026-11 历史方案；当前路线见 `docs/reference/firmware-layout.md` 顶部）

### 历史方案 A：自定义 boot + 标准 Android ramdisk + GSI

1. 用内核源码构建内核（`w527_defconfig`），建议打开：
   `CONFIG_DEVTMPFS=y`（当前是 n，导致 ramdisk 必须带静态 /dev 节点）、
   `CONFIG_OVERLAY_FS=y`、`CONFIG_SQUASHFS=y`（可选）。
2. 做一个最小 ramdisk（Android init 或自写 init），或把 initramfs 编进内核
   （`CONFIG_INITRAMFS_SOURCE`）。
3. `avbtool add_hash_footer` 用 `rsa4096_boot.pem` 重签 boot，刷回。
4. ramdisk 的 init 负责：挂载 system/vendor/product/data、设置 SELinux、
   启动 Android init（或 switch_root 到 GSI 的 /system）。
5. GSI 替换 system 时用 `e2fsdroid -f file_contexts` 或事后
   `restorecon -R /system` 修标签；保留原厂 vendor（HAL 全在）。

### 历史方案 B：保留 stock init，只换 /system

- 已验证能启动到 adbd + vendor 服务；坑是 SELinux 标签（restorecon 可修）
  和 stock init（Android 8.1 风格）对 GSI（Android 9）rc 的兼容性。
- 第二次启动进 recovery 的原因未定位（无 sysdump），继续需要多次 BROM 恢复。
- 适合“只换 framework/app”的小改动，不适合完整 GSI。

### 历史方案 C：完全自写系统（Linux/Alpine 等）

- 内核源码在手，面板/触摸/充电驱动都是开源的，可以构建一个非 Android 的
  rootfs（busybox + 帧缓冲 UI）。
- 需要自己接：显示（DRM/KMS 或 fbdev）、触摸（evdev）、电源管理、
  WiFi 固件（SC2355，vendor 固件在 wcnmodem 分区）。
- 工作量最大，但完全可控。

## 7. 实验记录（关键教训，2026-11 历史）

### 7.1 AVB 重签（2026-11-01，成功）

- 原厂 boot.img 的 AVB hash 描述符用 `rsa4096_boot.pem`；
- 重签（内容不变）后刷回，设备正常启动 → 自定义 boot 可行。

### 7.2 GSI 尝试（2026-11-01，到 adbd，框架未起）

- AOSP 9.0 v102 arm64-aonly（phhusson）是 `/system` 布局、无 `/init`，
  依赖设备 ramdisk；本机无 ramdisk → 合并方案：保留原厂 root 引导文件，
  替换 `/system` 树。
- 第一次启动：adbd + vendor 服务正常，系统服务全拒启，根因是
  `busybox cp` 不保留 SELinux xattr（全是 `system_file`，init 拒绝域转换）。
- `adb root`（userdebug）后 `restorecon -R /system` 修好标签；
- 第二次启动进 recovery（无 sysdump）——推测与 stock init 对 GSI rc 的兼容性
  或 Magisk 的挂载有关，未定位。
- 结论：GSI 路线要配 **自定义 ramdisk/init**（方案 A），不要硬套 stock init。

### 7.3 NetHunter/KernelSU 内核测试（2026-11-01，未启动）

- 早期本地 4.14 参考树（kaliroko/w527-universal-kernel，未入库）里已有一套自编译内核：`w527_defconfig` + NetHunter +
  KernelSU（ReSukiSU）+ `CONFIG_DEVTMPFS=y`，工具链在
  `$TOOLCHAIN`（见 [environment.md](../guides/environment.md)），产物 `arch/arm64/boot/Image`
  （17.8MB，10-31 构建）。
- 用 `firmware/tools/make_boot.sh` 装进 boot 并 AVB 重签后刷入，设备无 ADB（内核没起来）。
- 已用 FDL2 写回原厂 boot（35MB，脚本 `restore_boot.sh`）。
- 结论：**AVB 签名没问题**（重签原厂 boot 能启动），问题在内核配置/补丁本身；
  下一步用原版 `w527_defconfig` 编译纯净内核，再逐项加 DEVTMPFS/NetHunter/KSU。

事故与恢复：这次失败后设备进了 recovery，误操作恢复出厂设置清空了 `/data`
（个人数据无备份，无法恢复）。系统/vendor 未受影响；用 Magisk APK 里的 busybox
恢复 `/data/adb/magisk/busybox`，重新安装官方 Magisk 26.4 Manager 并授权 shell，
从 `work/lsposed_riru_modules.tar.gz` 恢复 Riru/LSPosed 模块后，root 和
LSPosed 1.9.2 均正常。教训：**动 boot/内核前先备份 userdata**（至少导出
`/data/app` 列表和自己关心的数据）。

### 7.4 boot 级 Magisk 失败记录（2026-11-01）

- boot.img 加最小 ramdisk：bootloop（当时未重签 AVB；现在重签后可重试）。
- `/init` 换 magiskinit：bootloop（`/.backup/init` legacy SAR 布局也不认）。
- `/init` 换 shell/静态 ELF wrapper：bootloop；shell 那次 sysdump 显示
  init 退出码 127（exec /init.real 失败）。
- U-Boot bootargs 改一个字节：完全不启动（DHTB 签名）。
- **教训**：先确认校验层，再改内容；boot 分区重签是钥匙。

## 8. 恢复与安全

### 8.1 恢复优先级

1. root + dd（boot/vendor/product 等小分区，最快）；
2. FDL2（BROM 1782:4d00，断电 + 侧键 + 四点线）；
3. fastboot 只读，不能写（locked）。

### 8.2 备份清单（必须保留）

- `$W527_BACKUP/partitions/` 全量 41 个分区；
- `system_current_20261101.img`（4.9G，当前系统）；
- `boot.bin`、`uboot.bin`、`vbmeta.bin`；
- `root/tools/keys/` 全部 pem（AVB 签名根）；
- 本文档 + `docs/`。

### 8.3 禁止

- 不要改 `uboot`/`trustos`/`sml`（DHTB/TrustOS 签名，无钥匙）；
- 不要在未备份时写 `system`（4.9G 恢复要 BROM）；
- 不要依赖 fastboot 写分区（locked）；
- 不要用 `dtc` 重新编译 dtb 写回（之前的失败记录）。

## 8.4 5.10 移植镜像打包（full32）

5.10 启动链的三个镜像都由脚本生成，签名密钥随仓库公开（`root/tools/keys/`）：

```bash
# boot（35MiB 分区，boot key；原厂 boot 头 + 自定义 Image）
bash firmware/tools/make_boot.sh kernel-5.10/arch/arm64/boot/Image root/images/boot-5.10-full32.img
# p31 dtb（8MiB 分区，SPRD dt_table 容器 + FDT@0x800 + AVB hash footer，partition_name=dtb，boot key）
bash firmware/tools/make_dtb_p31.sh kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb root/images/5.10-dtb-p31-full32.img
# vendor（400MiB 分区，替换 5.10 pvrsrvkm.ko 与 rgx.fw/rgx.sh，vendor key 重签 hashtree+FEC）
PATH=/path/to/fec:$PATH bash firmware/tools/make_vendor_510.sh
```

- p31 容器头字段：magic `0x44525053`、version 1、entry `platform_id=0x1808 variant_id=1 soc_rev=0x20000 offset=0x800 size=0x20000`；`avbtool add_hash_footer --partition_name dtb --partition_size 8388608 --key rsa4096_boot.pem`，Original image size 133120，AVB0@0x21000、AVBf@0x7fffc0。
- vendor：`debugfs` 写入后用 `e2fsck -fy` 修位图，保留 `u:object_r:vendor_file:s0` xattr 与 root:root 0644；`/etc/init` 下 7 个 rc 文件删除除 `pvrsrvkm.ko` 外的原厂 4.14 ko `insmod` 行（保留 `vendor_configs_file` xattr 与 0644 属主）；再用 `rsa4096_vendor.pem` 重做 dm-verity hashtree + FEC（roots=2，`--hash_algorithm sha1`）；链公钥未变，顶层 vbmeta 不用改。
- FEC：宿主无 `fec` 时脚本用 `--do_not_generate_fec`；装好 `fec`（可用 AOSP `external/fec` + `firmware/tools/fec_tool.c`）即可生成 FEC roots=2。编码细节与 full32 哈希见 `docs/history/qemu-log.md` 第二十九轮。

## 9. 历史下一步（2026-11 时段，已由 5.10 路线取代）

> 以下为 2026-11 拟定的 4.14 ramdisk/initramfs 计划，保留作历史记录；当前下一步见 9.1。

1. 用 `w527-kernel` 构建内核（先确认工具链，见 [kernel.md](kernel.md)）。
2. 做最小 ramdisk + AVB 重签，验证 U-Boot 是否加载 boot.img 的 ramdisk
   （这次签名正确，结果才有意义）。
3. 如果 ramdisk 可用：搭标准 Android 9 启动链（ramdisk init + GSI /system）。
4. 如果 ramdisk 不可用：把 initramfs 编进内核（`CONFIG_INITRAMFS_SOURCE`），
   绕过 U-Boot 的 ramdisk 交接。

## 9.1 5.10 真机验证（2026-12-18 的 full32 计划，已被 UEFI 路线取代）

2026-12-20 起真机实际走 UEFI 路线（`boot-uefi-s16b.img` + cache `Image.efi`/原厂运行时
FDT）完成首次启动，12-24 驱动收口，12-25 设备刷回 4.14 #103（KVM）；以下 full32 刷机计划
保留作参考。

1. 设备上线后备份分区，刷入 `root/images/boot-5.10-full32.img`、
   `root/images/5.10-dtb-p31-full32.img`（p31）、`root/images/vendor-5.10-full32.img`
   与重签后的 Android 12 GSI system 镜像。
2. 真机验收：U-Boot 读 p31 容器+AVB 启动、`/firmware/android/fstab` 首阶段挂载
   system/vendor/product/data（f2fs/fileencryption + inlinecrypt）、ADB/USB（展讯 MUSB +
   MTP/PTP/vserial/offload）、显示/触摸、传感器/PMIC RTC/振动/LED、GPU 固件加载、
   相机/音频/蓝牙/WiFi/FM、IMS/VoLTE（ims_bridge + ESP）、devfreq/DMC/Modem DVFS、
   dm-verity/dm-crypt 等。
3. 适配 5.10 内核的 root 方案（当前 5.10 未集成 ReSukiSU/KSU，SELinux 仍用
   `androidboot.selinux=permissive` 调试）。
