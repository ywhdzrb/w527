# W527 内核 5.10 移植

> 历史记录（2026-12 早期）：本文描述的 Image 27.5MB/DTB 12.6KB/真机首次启动失败为早期阶段；当前 full28 状态、产物与未验证项见 `docs/history/qemu-log.md` 第24/25轮与 `docs/history/boot-5.10-audit.md` 顶部修复状态。

从 4.14 移植到 AOSP common kernel 5.10 的工程记录。**当时状态（2026-12 初）**：内核编译成功、QEMU 验证通过、真机首次启动失败（DTB 不匹配）、已安全恢复。

## 当前状态

| 项目 | 状态 |
| --- | --- |
| 5.10 内核树 | `~/ldwj/w527/kernel-5.10`（AOSP common android13-5.10，浅克隆） |
| 编译 | 成功（clang 23.1.5 + LLD，Image 27.5MB） |
| QEMU 验证 | 通过（5.10.272 启动到 SMP/GIC/timer 全初始化） |
| 5.10 DTB | 编译成功（`sp9863a-1h10.dtb`，12.6KB） |
| 真机启动 | 失败（USB 不枚举、无 ADB） |
| 恢复 | 成功（FDL2 写回 4.14 boot，设备正常） |

## 编译

```bash
cd ~/ldwj/w527/kernel-5.10

# 基础配置 + SPRD 平台
make ARCH=arm64 CC=clang defconfig
./scripts/config --enable ARCH_SPRD --enable SERIAL_SPRD \
    --enable MMC_SDHCI_SPRD --enable MMC_SDHCI --enable MMC_BLOCK \
    --enable EXT4_FS --enable DM_VERITY --enable DM \
    --enable ANDROID_BINDER_IPC --enable ANDROID_BINDERFS \
    --enable USB_GADGET --enable USB_CONFIGFS --enable USB_DWC3 \
    --enable USB_DWC3_DUAL_ROLE --enable SELINUX --enable SECURITY_SELINUX
./scripts/config --disable MODULE_SIG --disable SYSTEM_TRUSTED_KEYRING

make ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip \
    -j16 Image WERROR=0
```

已应用的本地修补：

- `scripts/extract-cert.c`：OpenSSL 3 移除了 ENGINE API，PKCS#11 分支改为直接报错（本机 OpenSSL 3.x 无法链接 `ENGINE_ctrl_cmd*`）
- 内核配置禁用 `SYSTEM_TRUSTED_KEYRING`（extract-cert 只在需要证书提取时构建）

## QEMU 验证

```bash
qemu-system-aarch64 -M virt -cpu cortex-a53 -m 512M \
    -kernel arch/arm64/boot/Image \
    -append "console=ttyAMA0 earlycon" -nographic
```

输出确认内核正常（5.10.272，clang 23 编译，PSCI/GIC/timer/SMP 全部初始化）。说明编译链路和内核配置没问题，失败点在展讯平台适配。

## 刷入与恢复

打包 boot（复用 4.14 的原厂头 + AVB 重签）：

```bash
bash ~/ldwj/w527/firmware/tools/make_boot.sh \
    kernel-5.10/arch/arm64/boot/Image \
    kernel-5.10/boot/boot-5.10.img
adb push kernel-5.10/boot/boot-5.10.img /data/local/tmp/
adb shell 'su -c "dd if=/data/local/tmp/boot-5.10.img of=/dev/block/mmcblk0p30 bs=4096; sync"'
adb reboot
```

**恢复（5.10 启动失败时）**：

1. 长按电源键 10 秒强制关机
2. 按住侧键 F9，插 USB 到电脑（进 BROM，`1782:4d00`）
3. 运行：

```bash
cd ~/ldwj/w527/root/tools
python3 spd_linux_long.py --wait 60 --cmd \
    "w boot root/images/boot_backup_414.img;reset"
```

看到 `Write Part Done: boot` 后设备自动重启。

备份镜像：

- 当前 4.14 boot：`~/ldwj/w527/root/images/boot_backup_414.img`
- 4.14 dtb 分区：`~/ldwj/w527/root/images/dtb_backup_414.img`

## 首次启动失败分析

U-Boot 日志分区（p11，4MiB，6 个 256KB 槽位循环）只记录 U-Boot 早期初始化，看不到内核加载/启动阶段。设备无串口，内核启动失败无法直接观测。

DTB 对比（`dtc -I dtb -O dts`）：

| | 4.14 原厂 DTB（p31） | 5.10 新 DTB |
| --- | --- | --- |
| 大小 | 130596 字节 | 12862 字节 |
| 节点数 | 735 | 156 |
| 根 compatible | `sprd,uws6152` | `sprd,sp9863a-1h10`, `sprd,sc9863a` |

5.10 树里的 `sp9863a-1h10.dts` 是**手机板**（1h10），不是 `uws6152` 手表板。手表独有节点（显示、触摸、PMIC 细节、传感器、充电）在 5.10 DTB 里全部缺失。而 4.14 DTB 的绑定与 5.10 驱动不匹配（时钟/中断/PMIC 的 binding 差异）。

**结论：直接用 4.14 DTB 启动 5.10 内核不可行，必须做 DTS 合并。**

## 5.10 DTS 与外设支持现状

5.10 树对该 SoC 的支持只到"能启动到内核"：

| 组件 | 5.10 树 | 4.14 树（需移植） |
| --- | --- | --- |
| CPU/内存/GIC/timer/PSCI | `sc9863a.dtsi` 已有 | - |
| 串口 | `sprd,sc9863a-uart` × 5 | - |
| MMC/SDIO | 驱动有（`sdhci-sprd.c`），DTS 无节点 | `sdio@71100000~71400000` |
| PMIC | 驱动有（`sc27xx` 系列），DTS 无节点 | `sc2730`（SPI，100+ 子节点：rtc/eic/efuse/typec/fchg/vibrator/regulator） |
| USB | **无驱动**（`musb_sprd.c` 在 4.14） | `sprd,sharkl5-musb`（MUSB，不是 dwc3） |
| 显示 | **无驱动** | `sprd drm`（dpu/dsi/dphy/gsp） |
| 触摸 | **无驱动** | `hynitron` |
| 传感器/充电/音频/相机 | 无 | 展讯定制驱动 |

`sp9863a-1h10.dts` 只有 aliases/memory/chosen 三个顶层节点，外设全靠从 4.14 移植。

## DTS 合并对照表

从 4.14 DTB（uws6152，735 节点）提取到 5.10 的节点与 binding 差异：

| 组件 | 4.14 节点 | 4.14 binding | 5.10 驱动/绑定 |
| --- | --- | --- | --- |
| eMMC | `sdio@71400000`（bus-width 8，hs400） | `sprd,sdhc-r11p1`；时钟名 `sdio_clk`/`sdio_clk_source`/`sdio_ahb_enable`；延迟 `sprd,hs400-dly` | `sprd,sdhci-r11`（`sdhci-sprd.c`）；时钟名 `sdio`/`enable`/`2x_enable`；延迟 `sprd,phy-delay-mmc-hs400` |
| PMIC | `pmic@0`（SPI） | `sprd,sc2730`（SPI+中断+100+子节点：rtc/eic/efuse/typec/fchg/vibrator/regulator） | `sprd-sc27xx-spi.c` 有驱动；DTS 节点需按 5.10 binding 重建 |
| USB | `usb@5fff0000` | `sprd,sharkl5-musb`（MUSB，dr-mode peripheral） | **无驱动**，需移植 4.14 的 `musb_sprd.c`+`sprd_musbhsdma.c` |
| 显示 | `dpu@63100000` 等 | `sprd drm`（dpu/dsi/dphy/gsp） | **无驱动**，需移植整个 `drivers/gpu/drm/sprd/` |
| 触摸 | `hynitron@1a`（i2c3 0x5a） | `hynitron,92xx` | **无驱动**，需移植 `drivers/input/touchscreen/hynitron/` |
| SD 卡 | `sdio@71100000`（disabled） | 同上 | 同 eMMC |
| WiFi SDIO | `sdio@71200000` | 同上 | 同 eMMC（WiFi 走 SDIO） |

依赖链：eMMC 的 `vmmc-supply` 指向 PMIC 的 LDO → **DTS 合并必须先做 PMIC（sc2730）节点**，否则 eMMC 无法完整初始化。

PMIC 节点的关键子设备（按 4.14 DTS 1126 行起）：

```text
pmic@0 (sprd,sc2730)
├── bltc@...     sprd,sc27xx-bltc
├── rtc@...      sprd,sc27xx-rtc
├── gpio@...     sprd,sc27xx-eic
├── efuse@...    sprd,sc27xx-efuse
├── typec@...    sprd,sc27xx-typec
├── fchg@...     sprd,sc27xx-fchg（充电）
├── vibrator
└── regulators（vddemmccore/vddusb33 等）
```

## 下一步

1. **DTS 合并**：以 5.10 的 `sp9863a-1h10.dts` 为基础，把 4.14 uws6152 DTB 的硬件节点（显示/触摸/PMIC/充电/传感器）按 5.10 binding 移植进去
2. **移植驱动**（从 `zdc-kernel` 4.14 树，均有源码）：
   - `drivers/usb/dwc3/dwc3-sprd.c`（USB glue，让 ADB 能起来验证）
   - `drivers/input/touchscreen/hynitron/`（触摸）
   - `drivers/gpu/drm/sprd/`（显示：dpu/dsi/dphy/gsp）
   - `drivers/staging/android/`（ashmem/ion/lowmemorykiller，Android 9 用户态依赖）
3. **AVB 处理**：p31 dtb 分区有 AVB 结构（AVB0 头 + AVBf footer），替换 DTB 要按 SPRD 容器（FDT@0x800）重新打包并处理签名
4. **Android 9 兼容层**：ashmem/ion/lmk 在 5.10 已移除，需移植或改用 memfd/dma-buf heaps（工作量最大的一环）

## 已完成的本轮合并

- `drivers/spi/spi-sprd-adi.c`：加 `sprd,sharkl5-adi` compatible
- `drivers/mfd/sprd-sc27xx-spi.c`：加 `sprd,sc2730` compatible（复用 sc2731 data）
- 移植 `drivers/regulator/sc2730-regulator.c`（4.14 → 5.10），Kconfig/Makefile 已加
- `sp9863a-1h10.dts` 追加 PMIC 节点（sc2730 + vddemmccore regulator）和 eMMC 节点（sdhci-r11，HS400，GIC_SPI 10，CLK_EMMC_2X/CLK_EMMC_EB）
- DTB 编译通过（14083 字节，PMIC/regulator/eMMC 节点确认存在）

内核与 DTB 编译均通过（`BUILD EXIT=0`），尚未刷入验证。

## AVB 与 dtb 分区

- p31 dtb 分区内部有 AVB0（0x21000）+ AVBf footer（0x7fffc0），另有独立的 p39/p40 vbmeta 分区（1MiB×2）
- vbmeta 是标准 AVB0 结构（avbtool 1.1.0 生成），`root/tools/avbtool.py` 是 Python 2 脚本，本机需换 Python 3 版 avbtool 才能解析/重签
- 替换 p31 的 FDT 后是否能启动取决于 U-Boot 是否校验：若校验 p39 的 vbmeta（含 dtb hash），需要重签 vbmeta；内嵌 AVB0 也需要同步
- 历史记录：直接 `dtc` 重编译 dtb 写回曾失败，原因很可能就在这里

## 真机测试记录（第二轮）

- 2026-12-13 02:50：5.10 内核（含 musb PIO、sdhci-r11p1、sc2730 regulator）+ 4.14 DTB → 启动失败（无 ADB），已 FDL2 恢复
- 2026-12-13 02:53：5.10 内核 + 5.10 合并 DTB（p31 替换：原 SPRD 头 +
  新 FDT + 原空 vbmeta/footer）→ 启动失败（无 ADB），已 FDL2 恢复
  boot+dtb
- 两轮均无内核日志可看（p11 只记录 U-Boot 早期，无串口硬件）

失败原因怀疑（无串口无法定位）：

1. 内核大小：4.14 Image 17.4MB 可启动，5.10 27MB。U-Boot 的加载缓冲区限制未知
2. ATF/TrustOS 接口：展讯 ATF 是 4.14 时代的，5.10 内核的 sip/smc 调用可能不兼容
3. U-Boot 的 kernel_addr=0x8000 约定与 5.10 Image 的加载/入口

裁剪尝试：禁用 DRM/SOUND/MEDIA/WLAN/BT 后 Image 仍 27.16MB（这些多为
模块，不影响 Image 本体）。内核本体大小是 5.10 的固有增量，难以裁到
20MB 以下而不伤功能。

## 大小假设验证（2026-12-13 03:10）

用 4.14 内核做对照实验：

| 测试 | Image 大小 | 结果 |
| --- | --- | --- |
| 原版 4.14 | 17.4MB | 启动 ✓ |
| 4.14 + BTRFS/XFS/BT/NF_TABLES 等 | 20.2MB | 启动 ✓ |
| 4.14 + 3MB 静态填充 | 23.3MB | 启动 ✓（#17，65s） |
| 4.14 + 8MB 静态填充 | 28.6MB | 启动 ✓（67s） |
| 5.10 裁剪版 | 27.2MB | 失败 ✗ |

**结论：U-Boot 加载大小限制不是 5.10 失败的原因**（28.6MB 的 4.14 内核正常启动，比 5.10 还大）。

失败原因进一步收窄到：ATF/TrustOS 接口（PSCI/sip 调用约定）、或 5.10 内核的早期启动路径与展讯平台的兼容性。

下一步：用极简 5.10 内核（只保留 CPU/内存/GIC/timer/串口，禁用所有其他驱动）再测——如果仍失败，基本可以确定是启动协议/ATF 层面，需要串口才能继续定位。

## 5.10 启动失败矩阵（2026-12-13 03:30 最终）

| # | 内核 | DTB | 结果 |
| --- | --- | --- | --- |
| 1 | 5.10（EFI，PE 头） | 4.14 原厂 | 失败 ✗ |
| 2 | 5.10（EFI，PE 头） | 5.10 合并 | 失败 ✗ |
| 3 | 5.10（noEFI，纯 Image 头） | 5.10 合并 | 失败 ✗ |
| 4 | 5.10（noEFI） | 4.14 原厂 | 失败 ✗ |
| 5 | 5.10（noEFI + text_offset 0x80000，与 4.14 头一致） | 4.14 原厂 | 失败 ✗ |

5 种组合全部失败，每次都需要 FDL2 恢复。4.14 对照实验（17.4MB / 20.2MB / 23.3MB / 28.6MB）全部正常启动，证明：

- boot 流程/AVB/分区写入本身没有问题
- 大小限制不是原因（28.6MB 都能启动）
- EFI/PE 头、text_offset、DTB 组合都不是原因

**失败发生在 5.10 内核与展讯 U-Boot/ATF/TrustOS 的兼容层面，且早于 sysdump 初始化（p41 无 5.10 崩溃记录）。**

## 阻塞点

没有串口日志，无法看到 5.10 内核在 ATF/早期初始化阶段的具体崩溃点。继续排查需要：

1. UART 测试点（U-Boot 的串口 0x70100000，需要拆机飞线接 USB-TTL）
2. 或者展讯的 ATF/TrustOS 源码（确认 PSCI/sip 接口版本）

当前状态下无法继续盲试（每次都需要物理按键恢复，且无信息增量）。

## 2026-12-13 04:xx 关键进展与结论

### 振动信号误判（重要）

- 最初的"振动了"信号是**手表开机自带振动**，不是我们的调试信号（无振动内核对照实验证实）
- 用 FF 测试程序（/tmp/opencode/fftest5.c，静态交叉编译）证明振动器可连续工作（3 次）
- 结论：振动不可作为内核启动信号

### kexec 路径验证（结论：本机 kexec 不可用）

- 4.14 内核启用 KEXEC + PROC_KCORE（编译 #21/#22），交叉编译静态 kexec-tools（aarch64-linux-gnu-gcc）
- kptr_restrict=2 导致 kallsyms 符号清零 → kexec -l 失败；
  `echo 0 > /proc/sys/kernel/kptr_restrict` 后加载成功（kexec_loaded=1）
- **4.14 对照实验**：kexec -e 加载 4.14 自身 → 设备消失后 29 秒
  ADB 回来，uptime=58 秒（完整 U-Boot 启动时间）
- 结论：**kexec -e 实际变成了普通重启**（kexec 切换机制在展讯平台不工作，即使加载同版本内核）
- 因此无法用 kexec 绕过 U-Boot 验证 5.10

### 5.10 启动验证的最终状态

- 5.10 内核在 U-Boot 加载后不启动（5 种组合 + 简化 DTB + 跳过多设备注册均无效）
- 之前的 USB 枚举（18d1:4ee8）是 4.14 的 adbd，不是 5.10
- 无串口 + kexec 不可用 + p41 sysdump 不记录 5.10 崩溃 → **无法定位 5.10 的早期启动失败点**

### 已完成的移植资产（可复用）

| 资产 | 状态 |
| --- | --- |
| 5.10 内核树 + 编译链路 | ✅（clang 23 + extract-cert OpenSSL3 补丁） |
| QEMU 验证 | ✅（5.10.272 正常启动） |
| 驱动移植 | musb/phy/sdhci/sc2730/ashmem/ion/g_serial |
| DTS 合并 | PMIC(sc2730/vddemmccore) + eMMC 节点 |
| 真机验证工具 | fftest5（FF 振动测试）、kexec-static（交叉编译）、振动信号框架 |

### 下一步（需要硬件或新思路）

1. **UART 飞线**（U-Boot 串口 0x70100000）——唯一能直接看 5.10 启动日志的方法
2. 或调试 kexec 的段布局（ARM64 kexec-tools 的 mem 范围/页偏移）
3. 或接受当前边界：5.10 在展讯 U-Boot 加载后的启动兼容性无法在没有串口的条件下解决

## 2026-12-13 05:xx 黑匣子实验与暂停状态

### 这轮做了什么

- 5.10 不再启用 pstore/ramoops。DTS 的 `pstore@9efc0000` 改成普通
  `reserved-memory` 节点（无 compatible），`.config` 关闭
  `PSTORE`/`PSTORE_RAM`。
- `init/main.c` 增加 `sprd_pslog_*`：在 `setup_log_buf` 后注册自己的
  `kmsg_dumper`，按 4.14 ramoops 的持久区格式直接写明文（基址
  `0x9efc0000`，6 个 0x8000 区，头 `sig=0x43474244`，`start=0`，
  `size=len`）。检查点：`log_buf`、`mm_init`、`console_init`、每个
  initcall 级别、`sc27xx` probe 前后。
- `arch/arm64/kernel/head.S` 的 `primary_entry` 增加裸机魔数：MMU 未开时
  把 `0xdeadbeef` 写到 `0x9efc0010`、`0x9efc8010`、`0x9efe0010`、
  `0x9efe8010`、`0x9eff0010`、`0x9eff8010`，用于判断 U-Boot 是否真的
  跳进了 5.10。
- 4.14 取证内核 `drivers/misc/psdump.c`：`early_initcall` 把
  `0x9efc0000` 起的 256KB 原样拷到内存，rootfs 起来后通过
  `/proc/psdump` 读出；同时保留原有 pstore，方便双通道读取。

### 实验结果

- 5.10 运行 60 秒后，FDL2 恢复 4.14 取证内核（#24），读取 `/proc/psdump`：
  - 6 个 dmesg zone 头全为 `sig=0`、`size=0`；
  - 6 个入口魔数全为 0；
  - 全 256KB 没有 `SPRDPSLOG`，也没有 `Linux version 5.10`；
  - `/sys/fs/pstore/` 为空。
- 结论：**5.10 是否执行到 `primary_entry` 仍无法确认**。标记和日志可能被以下任意一方清掉：
  - 5.10 自己（若 pslog 保留区未生效，内存分配/页表/DTB 可能复用并清零该区域）；
  - FDL2 写 35MB boot 时的接收缓冲区；
  - 4.14 取证内核启动前 U-Boot 的其他操作。

### 待验证与下一步

1. **FDL2 是否覆盖 0x9efc0000**：先写已知标记到该区域（4.14 侧用取证
   内核/模块），再执行一次 `w boot`，然后用取证内核读回。若标记消失，
   所有依赖这块 DRAM 的黑匣子方案都要换存储介质。
2. **U-Boot 头部混搭实验**：用“5.10 Image 头 + 4.14 内核”和
   “4.14 Image 头 + 5.10 内核”分别刷入，判断 U-Boot 是否读取
   `text_offset`、实际加载地址是多少。5.10 原生 `text_offset=0`
   （2MB 对齐），当前改成 `0x80000`，若 U-Boot 据此加载到
   `0x80080000`，可能不满足 5.10 的 2MB 对齐要求。
3. **换持久标记介质**：SoC 片内 SRAM，或 PMIC RTC 的 always-on SPG
   寄存器（4.14 可用 `/sys/kernel/debug/regmap/spi4.0` 读取）。这些
   不经过 DRAM，能避开 FDL2/内核清零。
4. U-Boot 二进制里 `0x80080000` 的 4 处命中位于数据表（反汇编看是寄存器/参数表），不能证明内核加载地址，先不作为证据。

### 保存位置

- `debug/psdump3b.bin`：本次 256KB 原始快照。
- `debug/psdump2.bin`：上一轮（pstore 空记录）快照。
- `debug/boot-5.10-marker.img`：入口魔数版 5.10 boot。
- `debug/boot-414-psdump2.img`：4.14 取证内核 boot（#24）。
- `debug/p31_510_pslog.img`：5.10 pslog DTB 的 p31 镜像。
- `debug/psdump.c`：4.14 取证驱动源码。
- `debug/5.10-debug.patch`、`debug/4.14-debug.patch`：两棵树的调试改动。
- 4.14 树当前把 `drivers/misc/Makefile` 的 `bigfill.o` 换成了 `psdump.o`；下次做 bigfill 实验时记得改回。
- 设备已恢复到 `boot_backup_414.img`（#13），p31 为原厂 dtb，root/KSU 正常。

## 2026-12-13 15:xx 决定暂停 5.10 移植

- 5.10 移植暂停，后续只在 4.14 内核上继续修改。
- 5.10 的源码、设备树、驱动改动、U-Boot 源码、完整 W527 DTS 资料均保留在
  `~/ldwj/w527/kernel-5.10` 和 `debug/`。
- 设备已恢复 `boot_backup_414.img`（#13），p31 原厂 dtb
  （sha256 `75bcdb92...`），p32 原厂 dtbo。
- 4.14 树 `drivers/misc/Makefile` 目前编译 `psdump.o`（取证用），
  正常构建时可移除。
- 这轮确认的现成资料：`copslock/sprd_bsp_bootloader_u-boot15` 是 W527 的
  U-Boot 源码（`sp9863a_1h10`，`KERNEL_ADR=0x80080000`）；
  `THOULINE/UWS6152_CD20MAX_dts_2025.10` 是完整设备树；
  `ZeroDreamCat/sprd_ak3` 是 AnyKernel3 刷机模板。

## 风险与边界

- 每次刷入失败都需要物理操作进 BROM 恢复（侧键 + USB）
- p31 替换比 boot 风险高（dtb 不对会同时挂掉 4.14）
- Android 9 用户态与 5.10 内核的兼容层（ashmem/ion/lmk）是完整启动的硬门槛
