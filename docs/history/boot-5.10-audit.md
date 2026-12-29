# 原厂 4.14 boot 与 5.10 移植 boot 启动对账

> **最新状态（2026-12-29）**：本文正文是 2026-12-17 对 **full26** 的审计记录，保留原貌。
> full27–full32 逐轮修复后，5.10 已于 2026-12-20 走 UEFI 路线在真机启动到桌面
> （`sys.boot_completed=1`、FBE/VINTF 正常、SwiftShader 输出 fb0），2026-12-24 驱动移植
> 收口（内核 `w527-full32` commit `c3ae69308`，`patches/kernel-5.10.patch` 1125 文件 /
> 15.99 MB，sha256 `89c0c3e8…`）；2026-12-25 设备已刷回 4.14 #103（KVM），12-29 升级 #104，
> 5.10 真机验证暂停。详见 `docs/history/qemu-log.md` 第三十/三十一轮与 `docs/guides/realdevice-5.10.md`。

日期：2026-12-17

对象：

- 原厂 boot：`root/images/boot.img`（sha256 `1a44cdee…`），内核 `root/notes/kernel.img`（sha256 `b4a393dd…`），DTB `root/notes/dtb_real.dtb`（sha256 `495079ca…`，即 p31 `dtb.bin` 去掉 0x800 SPRD 头）
- 5.10 boot：`root/images/boot-5.10-full26.img`（sha256 `5c14e197…`），内核 `kernel-5.10/arch/arm64/boot/Image`（sha256 `40da85e6…`），DTB `root/images/5.10-sp9863a-1h10-full26.dtb`（sha256 `7f13e3c2…`）
- 原厂配置：`root/notes/kernel.img` 内嵌 config（`kernel/scripts/extract-ikconfig`，下称 stock config；`kernel/.config` 是本地 4.14 构建配置，有 14 处不同）
- 5.10 配置：`qemu/config-5.10-w527-full26 == kernel-5.10/.config`

结论：**没有对上。** boot 镜像头、AVB 签名、ARM64 Image 头是一致的，但当前 full26 的 DTB、内核配置、驱动/固件部署在真机启动链上有多处阻断级缺口；QEMU 能启动到 Android 12 只验证了通用内核子系统，没有覆盖下面任何一条。真机仍是唯一有效判据，而设备尚未刷入验证。

## 后续修复状态（2026-12-17，full28）

> 说明：本文正文记录的是 2026-12-17 早上对 **full26** 快照的审计证据与命令，保留原貌以便追溯；
> 以下 P0/P1 项已在 full27/full28 修复并在 QEMU 回归，详细改动见
> `docs/history/qemu-log.md` 第二十四、二十五轮。

| 审计项 | full26 问题 | 当前状态（full27/full28） |
| --- | --- | --- |
| 2.1 bootargs | 只有 `earlycon`，U-Boot 不补 root= | 已恢复原厂完整 bootargs（追加 `androidboot.selinux=permissive`）与 `stdout-path` |
| 2.2 p31 DTB | 裸 FDT，无 SPRD 容器/AVB | 新增 `firmware/tools/make_dtb_p31.sh`，`5.10-dtb-p31-full28.img` 8MiB/AVB 校验通过（FDT@0x800、AVB0@0x21000、Original 133120） |
| 2.3 firmware/android | 缺 vbmeta/fstab | 已补；system/vendor/product `wait,first_stage_mount`，data f2fs + data_ext4 回退，dev 走 `soc:ap-apb/71400000.sdio` 路径 |
| 2.4 /data 配置 | 缺 F2FS/fscrypt/inlinecrypt/XTS | 已开启 `F2FS_FS`、`FS_ENCRYPTION`+`INLINE_CRYPT`、`BLK_INLINE_ENCRYPTION`(+FALLBACK)、`CRYPTO_XTS`、`CRYPTO_AES_ARM64_NEON_BLK`、`QFMT_V2` 等 |
| 2.5 reserved-memory | 缺 7 个保留区、writeback 在外 | 已补 warm-boot/ddrbist/sipc/cp-modem/sml/tos(0xbe0000)/iq/writeback(移入)/pstore(ramoops) |
| 2.6 块设备路径 | eMMC 节点改名 `/soc/mmc@71400000` | 重建 `/soc/ap-apb/sdio@71400000`，vendor fstab/固件路径恢复 |
| 2.7 CPU 拓扑 | 8×A55 两簇 4+4、NR_CPUS=256 | 改为真机 4 核 3×A55+1×A75（3+1 cpu-map、capacity 544/1024、NR_CPUS=4、pmu 4 IRQ），cpufreq CPU0-2→clus0、CPU3→clus1 |
| 2.8 显示/DTBO | 缺 display-subsystem/lcds/panel，DTBO 叠不上 | 已补 display-subsystem/gsp/lcds(原厂 lcd 节点)/panel force-attached，并把 DTBO 的 gpio-keys/sprd_backlight/flash-lcd/pinmux/wb-memory/sml/tos 并入 base DTS（U-Boot overlay 失败也不丢内容） |
| 2.9 USB/驱动节点 | 无 USB，缺传感器/PMIC/外设节点 | 4.14 展讯 MUSB backport 进 5.10 并接入 `usb@5fff0000`；补 i2c2 传感器(hx3918/as1509/da217)、RTC/vibrator/LED/7sreset、PWM/watchdog/mailbox、SIPC/SPIPE/SPOOL/SIPX/SETH、timer(cmdline 两节点) 等 |
| 3.1/3.4 驱动配置 | SETH/SIPX/CPROC/MODVERSIONS/7sreset/PSTORE 等缺失 | full28 已修 SETH/SIPX 5.10 API、移植 SPRD_CPROC、开启 `CONFIG_MODVERSIONS=y` 并重编 pvrsrvkm、启用 7SRESET/PSTORE_PMSG 等；vendor 镜像 `vendor-5.10-full28.img` 部署 5.10 pvrsrvkm+rgx 固件、FEC roots=2、vendor key 重签 |
| 剩余 | — | SPRD sysfrt/syst timer 无 5.10 驱动节点；vendor init 仍尝试 insmod 原厂 4.14 模块（会失败但已有 5.10 内建替代）；真机尚未刷入验证（设备离线） |

full28 产物哈希与验证记录见 `docs/history/qemu-log.md` 第二十五轮；`docs/history/boot-5.10-audit.md` 附录命令中的
`full26` 文件名对应历史快照。

## 一、一致项

| 项目 | 原厂 | 5.10 full26 | 结论 |
| --- | --- | --- | --- |
| boot header 版本 | v1 | v1 | 一致 |
| page size | 2048 | 2048 | 一致 |
| kernel_size | 17,381,384 | 31,064,072 | 已改；装得下 35MiB 分区 |
| ramdisk_size / second / dtb_size | 0 / 0 / 0 | 0 / 0 / 0 | 一致 |
| boot 头 cmdline | `console=ttyS1,115200n8 buildvariant=user` | 同左 | 一致 |
| os_version | 0x1200014b | 0x1200014b | 一致 |
| boot 头字节差异 | — | 仅偏移 0x8..0xb（kernel_size）2 字节不同 | 其余头字节完全一致 |
| AVB | boot key sha1 `ea410c1b…`，与 vbmeta 链描述符一致 | 同 key 重签；footer/vbmeta 签名校验通过，hash descriptor digest 与镜像手工核对一致 | 一致（`avbtool verify_image` 会按 partition_name=boot 去找同目录 boot.img，报 digest 不符是工具行为） |
| ARM64 Image 头 | text_offset 0x80000，flags 0xa，magic `ARMd` | 同左 | 一致；U-Boot `KERNEL_ADR=0x80080000` |
| 内核 release / GPU 模块 | — | `5.10.245-g9536d991bb59-dirty` | 与 `drivers/gpu-rogue/out/pvrsrvkm-…ko` vermagic 一致 |
| /trusty 节点 | trusty/irq/virtio/log | 同左 | 一致 |
| 内存节点 | `/memory`（2GiB），U-Boot 按 DDR 实测改写 | `/memory@80000000`（2GiB） | 一致；libfdt 的 `/memory` 查找可匹配带 unit address 的节点，见第四节 |

## 二、阻断级问题（P0）

### 2.1 /chosen/bootargs 只剩 `earlycon`，U-Boot 不会补 root=

原厂 DTB：

```text
earlycon=sprd_serial,0x70100000,115200n8 console=ttyS1,115200n8 loop.max_part=7 loglevel=1  swiotlb=1 init=/init root=/dev/mmcblk0p30 rootfstype=ext4 ro rootwait androidboot.hardware=uws6152_1h10_go androidboot.dtbo_idx=0 printk.devkmsg=on
```

5.10 DTB：`earlycon`。

项目内 U-Boot 源码（`/tmp/opencode/uboot15`，5.10-archive 记录为 W527 的 `sprd_bsp_bootloader_u-boot15`）的行为：

- `fdt_fixup_all()` 以 DT 现有 `/chosen/bootargs` 为基底，用 `fdt_chosen_bootargs_append()` 追加参数；
- `fdt_fixup_system_mount_part_num()` 只把已有 `root=/dev/mmcblk0pN` 的 N 替换成实际 system 分区号，不会添加 `root=`；
- `fdt_fixup_board_kernel_cmdline()` 只把 boot.img 头 cmdline 中“缺失的键”追加进去，而 boot.img 头只有 `console=` 和 `buildvariant=user`；
- sp9863a_1h10 没有覆盖 `fdt_fixup_chosen_bootargs_board()`，即没有额外的板级 root 参数。

旁证：原厂 DT 里写 `root=/dev/mmcblk0p30`，真机 `/proc/cmdline` 是 `p33`（boot-chain.md），说明 U-Boot 是在原厂 DT 的 bootargs 上改写，而不是自己生成整串 cmdline。

后果：当前 5.10 DTB 真机启动时内核拿不到 `root= / init= / rootfstype= / androidboot.hardware=`，第一层就挂不了根文件系统；`ro.hardware` 也为空，后续 fstab 选择同样失败。5.10-archive 里真机几次“无 ADB”的失败没有日志，不能单独归因；但仅这一项就足以让当前 DTB 在真机挂根前失败。

修复：把原厂 `/chosen/bootargs` 原样搬回 5.10 DTS（`p30` 不用改，U-Boot 会按分区表改成 `p33`）；顺手补回 `stdout-path`。

### 2.2 full26.dtb 是裸 FDT，不能直接写 p31

原厂 p31 `dtb.bin`：

- `0x0`：`SPRD` 容器头（magic 0x44525053，version 1，num_entries 1）；
- `0x800`：FDT（130,596 字节）；
- `0x21000`：AVB0（vbmeta，hash descriptor，Partition Name `dtb`）；
- `0x7fffc0`：AVBf footer。

U-Boot `load_fixup_dt_img()` 先读 `struct dt_table` 并校验 `magic == DEV_TREE_MAGIC`、`version == DEV_TREE_VERSION`；不满足直接 `load dt error!`。

当前 `5.10-sp9863a-1h10-full26.dtb` 只是 88,239 字节的 FDT，没有 SPRD 头、没有 AVB。直接写 p31 会导致 U-Boot 加载不到 DTB，内核无法启动。5.10-archive 里 2026-12-13 的 p31 替换尝试也失败过（当时还叠加了 DTB 不匹配问题）。

修复：以原厂 p31 头为模板，把 FDT 放到 0x800，重新做 `avbtool add_hash_footer --partition_name dtb --partition_size 8388608 --key rsa4096_boot.pem`，确认 AVB0 位于 0x21000 附近、AVBf 在分区尾。原厂 hash 描述符的 `Original image size = 133120`。

### 2.3 缺 `/firmware/android`（vbmeta + fstab），Android 12 首阶段挂载失败

- 原厂 DTB：`/firmware/android/vbmeta`（parts = `vbmeta,boot,recovery,system,vendor,product`）、`/firmware/android/fstab`（vendor、product）。
- 5.10 DTB：整个 `/firmware` 节点都不存在。
- boot 分区 `ramdisk_size=0`（原厂 boot 本来就没有 ramdisk）。
- `docs/history/qemu-log.md` 第 72-92 行已验证：GSI 是 system-as-root、没有设备 fstab，Android 12 first-stage init 读 `/proc/device-tree/firmware/android/fstab`，缺它直接 `InitFatalReboot`；QEMU 是靠注入 `firmware/android/fstab` 才启动到 console 的。

修复：把该节点加回 5.10 DTS。注意原厂节点只有 Android 9 格式的 vendor/product 两项（`fsmgr_flags = "wait"`），直接照抄不够：Android 12 GSI 参考 QEMU 注入的写法补 system/vendor/data 三行（`wait,first_stage_mount` 等），且 `dev` 路径不能用旧块设备路径（见 2.6）。

### 2.4 /data 挂载与 FBE：内核缺 F2FS 与 fscrypt

原厂 `/vendor/etc/fstab.uws6152_1h10_go`：

```text
/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/userdata /data f2fs noatime,nosuid,nodev,discard,inline_xattr,inline_data,inlinecrypt wait,check,fileencryption=aes-256-xts,reservedsize=128M,quota
/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/userdata /data ext4 discard,noatime,nosuid,nodev,nomblk_io_submit,noauto_da_alloc,inlinecrypt wait,check,fileencryption=aes-256-xts,quota
```

5.10 配置（`kernel-5.10/.config`）与原厂 stock config 对比：

| 配置 | 原厂 | 5.10 |
| --- | --- | --- |
| `CONFIG_F2FS_FS` | y | 未设置 |
| `CONFIG_FS_ENCRYPTION` | y | 未设置 |
| `CONFIG_F2FS_FS_ENCRYPTION` / `CONFIG_EXT4_FS_ENCRYPTION` | y | 不存在/未设置 |
| `CONFIG_CRYPTO_XTS` | y | m（且没有构建、部署模块） |
| `CONFIG_BLK_INLINE_ENCRYPTION` / `_FALLBACK` / `CONFIG_FS_ENCRYPTION_INLINE_CRYPT` | y | 未设置 |
| `CONFIG_QUOTA` | y | y |
| `CONFIG_EXT4_FS` | y | y |

后果：原厂 userdata 首选 f2fs，5.10 挂不了；即使 /data 是 ext4，fstab 的 `fileencryption=aes-256-xts` 需要 fscrypt，而 5.10 没开 `FS_ENCRYPTION`，`CRYPTO_XTS` 还只是模块（没有模块基础设施）。Android 12 无法按原厂 fstab 完成 /data 挂载与解密。

修复：至少 `F2FS_FS=y`、`FS_ENCRYPTION=y`、`F2FS_FS_ENCRYPTION=y`、`FS_ENCRYPTION_INLINE_CRYPT`（或删掉 fstab 的 inlinecrypt）、`CRYPTO_XTS=y`、`CRYPTO_AES_ARM64_NEON_BLK=y`、`QFMT_V2`（配额格式需确认）；原厂 `BLK_INLINE_ENCRYPTION=y`、`BLK_INLINE_ENCRYPTION_FALLBACK=y`、`FS_ENCRYPTION_INLINE_CRYPT=y`，5.10 全没开，要么一并打开，要么从 vendor fstab 去掉 `inlinecrypt`。改完后按原厂 fstab 验证 /data 挂载。如果选择重格 /data 为未加密 ext4，也必须同步改 vendor fstab 和 Android 12 的加密属性，这不是“对上原厂”。

### 2.5 /reserved-memory 丢了 7 个保留区，TOS/SML/Modem 内存不保留

原厂 12 个子节点，5.10 只剩 4 个：

| 区域 | 原厂地址 / 大小 | 5.10 |
| --- | --- | --- |
| tos-mem | 0x94020000 + 0x3e0000 | 缺 |
| sml-mem | 0x94000000 + 0x20000 | 缺 |
| cp-modem | 0x89600000 + 0x4600000 | 缺 |
| sipc-mem | 0x87800000 + 0x400000 | 缺 |
| iq-mem | 0x98100000 + 0x4000000 | 缺；非 IQ 启动模式下 U-Boot 会主动删除该区，未必是问题 |
| ddrbist-mem | 0x80000000 + 0x1000 | 缺 |
| warm-boot | 0x853f0000 + 0x10000 | 缺 |
| writeback | 0x9eb0c000 + 0x12d000 | 移到根节点 `/writeback@9eb0c000`，不再属于 reserved-memory |
| pstore | 0x9efc0000 + 0x40000 | 换成 pslog，有意关闭 pstore |
| framebuffer / audio-mem / audiodsp-mem | — | 保留 |

U-Boot `fdt_fixup_tee_reserved_mem()` 只会修改已经存在的 `/reserved-memory/tos-mem` 节点，用来写入 TEE 的实际大小；节点不存在时只报 `cann't find tos-mem@xxxx node` 并返回。dtbo 里虽然带 `sml_reserved/tos_reserved`，但 dtbo 本身叠不上（见 2.8）。

后果：TOS/SML 等内存不再被内核保留，内核可能把它分配出去；Trusty、modem、SIPC 运行时都有被踩的风险。这是比“某个外设不工作”更危险的一类问题。

修复：把原厂表里的 TOS/SML/cp-modem/sipc/ddrbist/warm-boot 等区域恢复到 5.10 DTS（iq-mem 按是否需要 IQ 模式决定）；注意 `writeback` 放回 `/reserved-memory` 下（或确认 5.10 显示驱动会自行 memblock_reserve）；pstore 保留 `pslog` 可以另说，但 `tos-mem/sml-mem` 必须保留。

### 2.6 节点路径改名导致 vendor 的块设备/固件路径失效

5.10 DTS 把 eMMC 从原厂 `/soc/ap-apb/sdio@71400000` 改为 `/soc/mmc@71400000`，节点名、父总线都变了。依赖 DT sysfs 路径的地方：

| 位置 | 内容 |
| --- | --- |
| `/vendor/etc/fstab.uws6152_1h10_go` | `/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/{userdata,cache,prodnv,customer}` |
| `/vendor/ueventd.rc` | 同前缀的 `l_*`、`pm_sys`、`miscdata`、`persist`、`system`、`gpsgl`、`gpsbd`、`gnssmodem` 权限规则 |
| `/vendor/etc/init/hw/init.common.rc` | `chown … /dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/l_agdsp` |
| `/vendor/etc/init/charge.rc` | `mount ext4 /dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/prodnv /mnt/vendor` |
| 5.10 DTS `sprd-marlin3` | `sprd,btwf-file-name`、`sprd,gnss-file-name` 仍写旧路径 |
| fstab vold 条目 | USB 设备 `/devices/platform/soc/soc:aon/5fff0000.usb/musb-hdrc.*.auto/usb*`、SD 卡 `/devices/platform/soc/soc:ap-apb/71100000.sdio/...` 都是旧路径 |

后果：在 5.10 DT 下 `/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/` 不会再生成，userdata/cache/prodnv/customer 无法按 vendor fstab 挂载，ueventd 权限规则失效；WiFi/蓝牙/GNSS 驱动也打不开固件路径。这份 vendor 是原厂未修改的，因此这是 5.10 与 vendor 用户态之间的硬契约差异。

修复：二选一。要么在 5.10 DTS 保留原厂 MMC 节点路径/名称（让 symlink 路径不变），要么改 vendor fstab/ueventd/rc 和 DTS 中的固件路径，统一使用 `/dev/block/by-name/...` 或 5.10 新路径。只改内核一侧修不了这个问题。

### 2.7 CPU 拓扑：原厂 4 核，5.10 写成 8 核

原厂 DTB：

| CPU | 兼容 | capacity | cpu-map |
| --- | --- | --- | --- |
| cpu@0/100/200 | arm,cortex-a55 | 544 | cluster0 core0-2 |
| cpu@300 | arm,cortex-a75 | 1024 | cluster1 core0 |

W527 / UWS6152 实际为 4 核（3×Cortex-A55 + 1×Cortex-A75）。5.10 DTS（来自 sp9863a 手机板）：

- cpu@0..700 共 8 个，全部 `arm,cortex-a55`；
- cpu-map 恢复为 cluster0（0-3）+ cluster1（4-7）；
- 节点上无 `capacity-dmips-mhz`；
- `CONFIG_NR_CPUS=256`（原厂 4）；cpufreq 把 CPU0-3 映射到 clus0、CPU4-7 映射到 clus1，实际 A75 是 cpu@300。

后果：PSCI 拉不起 CPU4-7（不存在），scheduler/cpufreq/cooling 会把 A75 当成小核簇成员，频率/电压/功耗全错。`docs/history/qemu-log.md` 第二十三轮把 cpu-map 改成两簇 4 核，是按手机板恢复的，对本机是错的。

修复：按原厂 DT 改回 4 个 CPU 节点、3+1 的 cpu-map、capacity-dmips-mhz、cpufreq 映射（CPU0-2 小簇，CPU3 大簇），`NR_CPUS` 可降回 4。

### 2.8 显示链路缺 master 节点和 /lcds，DTBO 又叠不上

5.10 DTS 有 dpu@20300000、dsi@20400000、dphy、gsp@20300000、panel，但：

- 缺 `/display-subsystem` 节点。5.10 `drivers/gpu/drm/sprd/sprd_drm.c` 只匹配 `sprd,display-subsystem`，probe 里要求 `ports` 和（GSP 开启时）`gsp`；原厂节点为 `ports = <&dpu port>`、`gsp = <&sprd-gsp>`。没有 master，DPU/DSI/GSP 作为 component 无法绑定，DRM 设备不会出现。
- 缺 `/lcds/lcd_co5300_mipi_410x502_qc_hd`。5.10 `sprd_panel.c`（sprd_panel_parse_dt）要求 `lcd_name`（U-Boot 会追加 `lcd_name=…`）然后按 `/lcds/<lcd_name>` 节点读取 `sprd,initial-command`、`sprd,dsi-work-mode`、`sprd,reset-on-sequence`、display-timings 等；5.10 DTS 没有 `/lcds`，panel 节点只有 compatible/reg/reset-gpio。panel probe 会返回 `-ENODEV`。
- DTBO 叠加失败。实测：`fdtoverlay` 把原厂 dtbo 叠到原厂 main dtb 成功（753 节点，出现 `/gpio-keys`、`/flash-lcd`、`/sprd_backlight`）；叠到 5.10 full26 dtb 报 `FDT_ERR_BADOFFSET`，原因是 base 没有 `/__symbols__`（5.10 dtc 没带 `-@`）。即使补 `-@`，dtbo 需要 `dpu`、`panel`、`ddr_dfs`、`pwms`、`reserved_memory`、`wb_reserved` 等 label，而 5.10 DTS 的 label 是 `s5_dpu`/`s5_panel`，且根本不存在 ddr_dfs/pwms/wb_reserved。U-Boot 的 `merge_dtbo()` 出错只打印错误后返回，不会阻止启动，但 overlay 内容全部丢失：gpio-keys（电源键/AI 键）、pwm-backlight、flash-lcd、pinmux（gpio_124/144-147 等）、dpu 的 `sprd,wb-memory`。
- `PWM_SPRD` 未启用、`BACKLIGHT_PWM=m`（未部署），而原厂 dtbo 的背光用 `pwm-backlight` + `&pwms`；5.10 又没有 pwms 节点。

后果：真机 5.10 当前没有可用显示，也没有硬件按键输入（gpio-keys 只在原厂 dtbo 里）。即使是 QEMU，显示也走 virtio-gpu，验证不到这些。

修复：补 `/display-subsystem`（ports 指向 dpu 的 port、gsp 指向 gsp）和 `/lcds/<lcd_name>`（从原厂 dtb 的 lcd 节点搬全部参数）；要么把 dtbo 必要内容（gpio-keys、backlight、pinmux、flash-lcd、dpu sprd,wb-memory）直接并入 base DTS，要么给 base 加 `__symbols__` 并统一 label、补全 dtbo 目标。注意选择后者需要实测 U-Boot 的 fdt_overlay_apply 与 `fdt_fixup_all` 的先后顺序（当前是先 fixup 再 overlay）。

### 2.9 USB 完全没接好

- 5.10 DTB 没有 USB（musb）节点；只有 `hsphy@323b0000`（`sprd,sharkl5-phy`），其 PHY 驱动 `phy-sprd-sharkl5.o` 已编译（`CONFIG_USB_SPRD_PHY=y`，vmlinux 有符号）。
- `CONFIG_USB_MUSB_SPRD=y`，但 `kernel-5.10/drivers/usb/musb/Makefile` **没有** `musb_sprd.o` 的条目；`drivers/usb/musb/built-in.a` 里没有它，`nm vmlinux` 为 0，`musb_sprd.o` 也没生成。
- 原厂 DT 有 `/soc/aon/usb@5fff0000`（`sprd,sharkl5-musb`），5.10 DTS 没有对应节点。
- vendor 的 fstab/ueventd 里 USB/OTG 路径还是旧的 `.../5fff0000.usb/...`。

后果：5.10 真机没有 USB gadget/ADB（调试只能靠 BROM 恢复），USB 相关 HAL/Vold 也不可用。

修复：在 5.10 DTS 按 5.10 musb 驱动 binding 加回 usb@5fff0000 节点，给 `drivers/usb/musb/Makefile` 加 `obj-$(CONFIG_USB_MUSB_SPRD) += musb_sprd.o`，与 hsphy 节点/驱动对接；再验证 ADB。

## 三、驱动与设备树逐项对照

判断“驱动是否完全对上”不能只看 5.10 DTS 里的 compatible 能不能在 vmlinux 找到（之前的审计只做了这一层，且只查了字符串）。按原厂 DTB + vendor 模块清单做反向核对，结果如下。

### 3.1 驱动已在 5.10 树内编译（=y），但 DTB 节点缺失

| 功能 | 原厂 DT 节点 | 5.10 驱动 / 配置 | 5.10 DTB | 结果 |
| --- | --- | --- | --- | --- |
| 加速计/计步 | i2c@70500000/mir3da@26（`da,da217`） | drivers/iio/accel/da217.c，CONFIG_DA280=y | i2c@70500000 整个没有 | 驱动空转 |
| 霍尔/摄像头抽拉 | i2c@70500000/as1509@19（`as,as1509_i2c`） | drivers/input/misc/as1509.c，CONFIG_SENSORS_AS1509=y | 无 | 驱动空转 |
| 心率/血氧/血压 | i2c@70500000/hx3918@0x44（`tyhx,hx3918`） | drivers/misc/hx3918.c，CONFIG_HX3918=y | 无 | 驱动空转 |
| RTC | pmic/rtc@200（`sprd,sc2730-rtc`） | rtc-sc27xx.c 已加 sc2730 兼容 | 无 rtc@200 | 无 /dev/rtc0 |
| 振动 | pmic/vibrator@1b90 | sc27xx-vibra.c，`CONFIG_INPUT_SC27XX_VIBRA=y`，of_match 只有 `sprd,sc2731-vibrator` | 无 | 无振动；且兼容串只到 sc2731 |
| 三色/呼吸灯 | pmic/led-controller@180 | leds-sc27xx-bltc.c，`CONFIG_LEDS_SC27XX_BLTC=y`，of_match 只有 `sprd,sc2731-bltc` | 无 | 无 LED；兼容串也只到 sc2731 |
| 7秒复位 | pmic/hw_reset@1bc0 | 5.10 树内无驱动/配置（原厂 CONFIG_SPRD_7SRESET） | 无 | 未移植 |
| 看门狗 | soc/aon/watchdog@322f0000（`sprd,sharkl5-wdt`） | sprd_wdt.c 存在但无 CONFIG 项（Makefile 用 `CONFIG_SPRD_WATCHDOG`，Kconfig 未定义），且只匹配 `sprd,sp9860-wdt` | 无 | 无 watchdog |
| SPRD timer | timer@3204/3205/322e 等 | `CONFIG_SPRD_TIMER=y` 但无节点 | 无 | 用 ARM arch timer；suspend/wakeup timer 未接 |
| PWM | aon/pwm@32260000（原厂 disabled，dtbo 背光用） | `CONFIG_PWM_SPRD` 未启用；没有 pwms 节点 | 无 | 无 PWM 背光 |
| 显示 master | /display-subsystem | DRM_SPRD=y | 无 | 见 2.8 |
| 面板参数 | /lcds/lcd_co5300… | DRM_SPRD 内 panel 驱动 | 无 /lcds | 见 2.8 |
| USB | usb@5fff0000 | PHY 已编，musb 未进 Makefile | 无 | 见 2.9 |
| 音频/Modem IPC | sprd-sipc / sipx / spipe / spool / seth / mailbox@320a0000 | sipc/spipe/spool 编译，其他配置未开；agdsp-access.c 依赖 `sprd,mailbox` 和 `sprd,sipc-name` | 只有 audio-sipc 和 agdsp-access，无 mailbox/sipc 家族 | 音频 DSP/Modem 通信链断 |
| GNSS/Modem loader | scproc-pubcp、seth、gnss-common-ctl | CONFIG_SPRD_CPROC、SPRD_SIPC_SETH、SPRD_SIPC_ZERO_COPY_SIPX 均未启用/未移植 | 无 | 4G/GNSS 驱动链不完整 |
| ION | /ion、reserved memory | CONFIG_ION_SPRD=y，QEMU 已跑通 | 有 | 通过 |

补充：`sprd-sensor-hub` 原厂即 disabled，不用管；`sprd,map-user`（`/dev/map_user`）、`sprd,dbg-log`、DDR DMC/PTM、apb busmonitor、SoC efuse 等 4.14 专有节点/驱动在 5.10 基本没有移植。

### 3.2 名称改了但功能有对应（静态层面 OK）

| 原厂 | 5.10 | 说明 |
| --- | --- | --- |
| WiFi/BT/FM：sprd-wlan（`sprd,sc2355-wifi`） | sprd-marlin3 + sprd-mtty + sprd-fm（`sprd,marlin3*`） | 5.10 wcn 驱动有对应；但固件路径仍是旧的 71400000.sdio，见 2.6 |
| 触摸 hyn,92xx | hyn,92xx（i2c@70600000/hynitron@5a） | `CONFIG_TOUCHSCREEN_HYNITRON_TS=y`，节点在；Cyttsp5 换成 hynitron；vendor rc 仍 insmod 4.14 cyttsp5（会失败但无碍） |
| 指纹 microarray,mafp | 同（spi@70a00000/fingerprint@2） | madev.c 在，节点在 |
| 相机/CPP/FD/ISP/CSI | sprd,sharkl5-cam、sprd,cpp、sprd,fd、csi/isp/iommu/dcam | 配置 y，节点由后继轮次补齐；仅主机侧编译，未真机 |
| VSP/JPG | sprd,sharkl5-vsp / jpg | 配置 y，节点在；未真机 |
| GPU | sprd,rogue | 节点在；GPU 是 5.10 外置 ko，见第四节 |
| eMMC | sdhci-r11/sdhc-r11p1（5.10 驱动两者都匹配） | 节点为 `/soc/mmc@71400000`，时钟名 `sdio`/`enable`；HS400 延时属性已转成 5.10 binding。未被 QEMU 验证，且块设备路径问题见 2.6 |
| 充电/电量 | eta6947、charger-manager、fgu、adc、typec、tsensor 等 | 配置 y，节点在；第二十三轮已知高级充电（JEITA/WDT 等）尚未并入 |
| PMIC regulator | LDO/DCDC | 5.10 只保留 11 个 regulator（原厂 34 个）；引用关系自洽，但供电域覆盖需真机确认 |
| 音频 codec/VBC | sc2730 audio-codec、sound@0、headset | 节点/驱动在；但缺 mailbox/sipc，完整音频链未验证 |
| Trusty | /trusty、/trusty/irq、/trusty/virtio、/trusty/log | 节点/配置都在（CONFIG_TRUSTY=y） |

### 3.3 vendor 里的 4.14 外置模块对位

`/vendor/lib/modules` 共 15 个 `.ko`，全是 4.14 vermagic，5.10 上一个也 insmod 不了；`/vendor/etc/init` 等仍有 16 条 insmod。逐个对应：

| 原厂模块 | 5.10 对应 | 状态 |
| --- | --- | --- |
| sprd_camera.ko / sprd_cpp.ko / sprd_fd.ko / sprd_sensor.ko / sprd_flash_drv.ko / flash_ic_*.ko | 编进 `CONFIG_SPRD_CAMERA=y`（sprd_camera/isp2.6/cpp/fd/flash） | 已内建；原厂 DTB 本来没有 flash 节点，flash IC 不 probe |
| sprdwl_ng.ko / sprdbt_tty.ko / sprd_fm.ko | drivers/wcn（marlin3/mtty/fm），配置 y | 已内建；固件路径失败见 2.6 |
| cyttsp5_i2c_ts.ko | hynitron 驱动 + i2c@70600000/hynitron | 已替换 |
| pvrsrvkm.ko | `drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko` | 需把 vendor 里的 4.14 ko 换成它（vermagic 已核对一致）；rc 里的相对路径 `insmod vendor/lib/modules/pvrsrvkm.ko` |
| sc27xx-vibra.ko | 内建 sc27xx-vibra 驱动 | 5.10 DTS 无节点且只匹配 sc2731；vendor 的 `/lib/modules` 也没有这个文件 |
| leds-sprd-bltc-rgb.ko（charge.rc 引用） | 内建 LEDS_SC27XX_BLTC | 不在 vendor `/lib/modules` 列表中；5.10 无节点 |
| mmdvfs.ko | 未移植（无对应驱动/配置） | 多媒体 DVFS 缺失 |
| gpio_test.ko | 测试模块 | 不需要 |

GPU 固件：原厂 `/vendor/firmware` 有 `rgx.fw.signed.22.102.54.38` 和指向它的 `rgx.fw.22.102.54.38`，没有 `rgx.sh.22.102.54.38`；仓库 `drivers/gpu-rogue/firmware/` 里有 `rgx.fw.22.102.54.38` 和 `rgx.sh.22.102.54.38` 两份。按 gpu-rogue README，ko 和固件都要部署到 `/vendor/lib/modules`、`/vendor/firmware`，即部署时要同时补 `rgx.sh`，并把 rc 的 insmod 指向新的 ko。

vendor rc 里还有 `sc27xx-vibra.ko`、`leds-sprd-bltc-rgb.ko` 两个文件不在 `/lib/modules` 清单，原厂自身这些 insmod 就会失败。

### 3.4 内核配置缺口（除 2.4 外）

| 配置 | 原厂 | 5.10 | 影响 |
| --- | --- | --- | --- |
| CONFIG_PSTORE / PSTORE_RAM / PSTORE_PMSG | y | 未设置 | 真机崩溃没有 ramoops 日志；项目用 pslog 临时替代，量产建议恢复 ramoops |
| CONFIG_MODVERSIONS | y | 未设置 | 目前 pvrsrvkm.ko 与 vmlinux 同配置构建，vermagic 一致；以后改配置要同步重编 ko |
| CONFIG_DM_VERITY_FEC | y | 未设置 | GSI 的 system 用 `--do_not_generate_fec` 签的；vendor/product 保留原厂含 FEC 的 AVB 描述符。如果启用 dm-verity 且内核不支持 FEC，会有挂载风险；原厂 DT fstab 没有 avb 标志，实际是否走 verity 需确认 |
| CONFIG_ANDROID_LOW_MEMORY_KILLER | y | 上游已移除 | GSI 用 lmkd；vendor Android 9 写旧 sysfs 会失败但不阻断 |
| CONFIG_ANDROID_PARANOID_NETWORK | y | 上游已移除 | 非启动项 |
| CONFIG_SPRD_WATCHDOG | y | 未定义/未启用 | 见 3.1 |
| CONFIG_PWM_SPRD | y | 未启用 | 见 3.1 |
| CONFIG_SPRD_7SRESET / SPRD_CPROC / SPRD_SIPC_SETH / SPRD_SIPC_ZERO_COPY_SIPX | y | 未启用/未移植 | 见 3.1 |
| CONFIG_DEVFREQ_GOV_SPRD_SCENE / DEVFREQ_SPRD_AUTO_DFS / SPRD_DMC_DRV / SPRD_HW_DEVICE_DVFS_CP / SPRD_APSYS_DVFS_DEVFREQ | y | 未启用 | 展讯场景 DVFS/DDR 调频缺失，性能/功耗退化 |
| CONFIG_MEDIA_SUPPORT / VIDEO_DEV / VIDEO_V4L2 / V4L2_MEM2MEM_DEV | y | m（未构建/部署） | 通用 V4L2 栈不可用；展讯相机走自研 misc 栈，不依赖它，但其它 media 功能没有 |
| 原厂 y 而 5.10 变 m 的 41 项（CRYPTO_XTS/AES/AES_ARM64_NEON_BLK/CBC/GCM 等、MEDIA_SUPPORT、BACKLIGHT_PWM、SPI_SPIDEV、IIO_KFIFO_BUF、USB_ACM/SERIAL、网络过滤/隧道等） | y | m，且未构建/部署任何 `.ko` | 实际等于关闭；其中 CRYPTO_XTS 影响 FBE，MEDIA_SUPPORT 影响通用 V4L2 |
| CONFIG_BACKLIGHT_PWM | y | m | 背光缺失的一部分 |
| CONFIG_SPI_SPIDEV / IIO_KFIFO_BUF / USB_ACM / USB_SERIAL / RC_CORE / CUSE | y | m | vendor 期望的 /dev/spidev2.0、IIO 缓冲、USB ACM/串口等不可用 |
| 网络过滤/隧道大类（NF_*、IP6_NF_*、XFRM_* 等） | y | 多数未设或 m | Android 网络/热点/VPN 可能受影响，非启动阻断 |
| CONFIG_SECURITY_PERF_EVENTS_RESTRICT、HARDENED_USERCOPY、RANDOMIZE_BASE、CONFIG_SCHED_WALT、CONFIG_UID_SYS_STATS、CONFIG_PM_WAKELOCKS 等 | y | 未设 | 安全加固/调度/统计差异；非启动阻断，但与原厂不等价 |

`kernel-5.10` 没有构建任何 `.ko`（`find kernel-5.10 -name '*.ko'` 为 0）；`=m` 的配置在真机上等于没有，除非另行编译并部署到 `/vendor/lib/modules`，还要让 init 去加载。

## 四、内核与镜像层面通过/未验证项

- boot 镜像头/AVB：通过（见第一节）。
- `/memory@80000000` 与原厂 `/memory` 的名称差异：已实测 `fdtget -tx root/images/5.10-sp9863a-1h10-full26.dtb /memory reg` 返回 `0 80000000 0 80000000`，libfdt 的 `fdt_nodename_eq_()` 在路径查找时允许省略 unit address，U-Boot 的 `fdt_fixup_ddr_size()` 会命中并正常改写大小；不构成问题（但根节点仍缺 `sprd,sc-id`、`cpuinfo_hardware`）。
- `full26.dtb` 可读、节点 658 个（原厂 main 735 个）；5.10 DTS 与 `full26.dtb` 当前源码一致（`kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb` 与 `root/images/5.10-sp9863a-1h10-full26.dtb` 哈希相同）。
- 5.10 的 compatible 字符串审计（此前轮次做的 140 项 vs vmlinux）只证明“5.10 DTS 里写出来的 compatible 绝大多数能在 vmlinux 里找到字符串”，不证明驱动真的 probe、不证明 DT 漏了原厂硬件、不证明 U-Boot/用户态启动前提。本次发现的缺失多数落在这三类里。
- QEMU 到 `sys.boot_completed=1` 只覆盖 binder/ashmem/ION/SELinux/GSI first-stage 等通用路径；QEMU 用 virtio 存储/GPU/串口和自造的 DT，不覆盖 SPRD 的 CPU 拓扑、eMMC、显示、USB、WCN、PMIC、预留内存和 U-Boot 参数传递。

## 五、修复建议（按顺序）

1. 把原厂 `/chosen/bootargs` 修回 5.10 DTS；这是 U-Boot 能否把 `root=`/`androidboot.hardware=` 传给内核的前提。
2. 把 DTB 按 SPRD dt_table + AVB 重新打包；这是 5.10 能否被 U-Boot 加载的前提。
3. 补 `/firmware/android/{vbmeta,fstab}`（Android 12 格式），同时解决块设备路径改名：保留原厂 MMC 路径或改 vendor fstab/ueventd/rc 与 DTS 固件路径。
4. 打开 F2FS、FS_ENCRYPTION、CRYPTO_XTS=y 等 /data 必需配置，按原厂 fstab 验证 /data 挂载与加密。
5. 恢复 tos/sml/cp-modem/sipc/iq/warm-boot/ddrbist 等 reserved-memory，writeback 放回 reserved-memory。
6. 修 CPU 节点/拓扑为 3×A55+1×A75，同步 cpufreq/OPP/cooling 映射。
7. 补 `/display-subsystem` 与 `/lcds/<lcd_name>`，处理 dtbo（并入 base 或加 `__symbols__`+统一 label），补 gpio-keys/背光/pinmux。
8. 补 USB 节点与 `musb_sprd.o` Makefile 条目，验证 ADB。
9. 把 3.1 的传感器/RTC/振动/LED/watchdog/SIPC/mailbox 等节点和驱动补齐；决定 modem/GNSS/音频 DSP 是否纳入 5.10。
10. 修正 vendor 模块加载：部署 5.10 pvrsrvkm.ko 与 `rgx.fw`/`rgx.sh` 固件，替换或删掉旧 4.14 insmod；处理 `=m` 未部署的模块。
11. 恢复 pstore/ramoops（或确认 pslog 可用）便于真机首次启动排错。

## 附录 A：原厂 DTB 有、5.10 DTB 完全没有 matching compatible 的原厂节点（74 个）

按节点计 74 个（按 compatible 值去重 63 个）；其中“数据节点/改名对应”项并不都是缺陷，列出防止遗漏。路径前导 `//` 统一写成 `/`：

```text
/  sprd,uws6152
/autotest  sprd,autotest
/clk-13m  fixed-factor-clock
/clk-1m  fixed-factor-clock
/clk-250k  fixed-factor-clock
/clk-4m3  fixed-factor-clock
/clk-6m5  fixed-factor-clock
/cpus/cpu@300  arm,cortex-a75, arm,armv8
/debuglog  sprd,debuglog-sharkl5
/display-subsystem  sprd,display-subsystem
/dvfs_pubcp  sprd,sharkl5-pubcp-dvfs
/dvfs_wtlcp  sprd,sharkl5-wtlcp-dvfs
/firmware/android  android,firmware
/firmware/android/fstab  android,fstab
/firmware/android/fstab/product  android,product
/firmware/android/fstab/vendor  android,vendor
/firmware/android/vbmeta  android,vbmeta
/gnss-common-ctl  sprd,gnss-common-ctl
/interrupt-controller@12000000/v2m@0  arm,gic-v2m-frame
/rco-25m  fixed-factor-clock
/rco-2m  fixed-factor-clock
/rco-4m  fixed-factor-clock
/reserved-memory/iq-mem@98100000  sprd,iq-mem
/reserved-memory/pstore@9efc0000  ramoops
/resume_on_reboot  sprd,memdisk
/scene-frequency  sprd,dfs
/scproc-pubcp  sprd,scproc_pubcp
/seth@0  sprd,seth
/seth@1  sprd,seth
/seth@2  sprd,seth
/seth@3  sprd,seth
/seth@4  sprd,seth
/seth@5  sprd,seth
/seth@6  sprd,seth
/seth@7  sprd,seth
/soc/aon/apb-busmonitor@32370000  sprd,sharkl5-apb-busmonitor
/soc/aon/djtag@324e0000  sprd,djtag
/soc/aon/djtag@324e0000/aon-busmonitor@8  sprd,sharkl5-busmonitor
/soc/aon/efuse@32240000  sprd,sharkl5-efuse
/soc/aon/gpio@32070000  sprd,sharkl5-gpio
/soc/aon/i2c@32060000  sprd,sharkl5-hw-i2c
/soc/aon/mailbox@320a0000  sprd,mailbox
/soc/aon/modem-dbg-log@324f0000  sprd,dbg-log-sharkl5
/soc/aon/pwm@32260000  sprd,sharkl5-pwm
/soc/aon/spi@32100000/pmic@0/hw_reset@1bc0  sprd,sc27xx-7sreset, sprd,sc2730-7sreset
/soc/aon/spi@32100000/pmic@0/led-controller@180  sprd,sc27xx-bltc, sprd,sc2730-bltc
/soc/aon/spi@32100000/pmic@0/rtc@200  sprd,sc27xx-rtc, sprd,sc2730-rtc
/soc/aon/spi@32100000/pmic@0/vibrator@1b90  sprd,sc27xx-vibrator, sprd,sc2730-vibrator
/soc/aon/timer@32040000  sprd,sysfrt-timer
/soc/aon/timer@32050000  sprd,sharkl5-timer
/soc/aon/timer@32050020  sprd,sharkl5-suspend-timer
/soc/aon/timer@322e0000  sprd,syst-timer
/soc/aon/usb@5fff0000  sprd,sharkl5-musb
/soc/aon/watchdog@322f0000  sprd,sharkl5-wdt
/soc/ap-apb/apsys-dvfs@71700000  sprd,hwdvfs-apsys-sharkl5
/soc/ap-apb/i2c@70300000  sprd,sharkl5-i2c
/soc/ap-apb/i2c@70400000  sprd,sharkl5-i2c
/soc/ap-apb/i2c@70500000  sprd,sharkl5-i2c
/soc/ap-apb/i2c@70500000/as1509@19  as,as1509_i2c
/soc/ap-apb/i2c@70500000/hx3918@0x44  tyhx,hx3918
/soc/ap-apb/i2c@70500000/mir3da@26  da,da217
/soc/ap-apb/i2c@70600000  sprd,sharkl5-i2c
/soc/ap-apb/i2c@70700000  sprd,sharkl5-i2c
/soc/pub/dmc-controller@31050000  sprd,sharkl5-dmc
/soc/pub/dmc-mpu@31030000  sprd,sharkl5-dmc-mpu
/soc/pub/ptm@31060000  sprd,sharkl5-ptm
/sprd-iq  sprd,iq
/sprd-map-user  sprd,map-user
/sprd-sensorhub  sprd,sensor-hub
/sprd-sipc  sprd,sipc
/sprd-sipx  sprd,sipx
/sprd-spipe  sprd,spipe
/sprd-spool  sprd,spool
/sprd-wlan  sprd,sc2355-wifi
```

## 附录 B：本次核对用过的主要命令与产物

```bash
# boot 头/AVB/哈希（头解析用 Android boot v1 结构，逐字节 diff 偏移 0x8..0xb 的 kernel_size）
avbtool info_image --image root/images/boot-5.10-full26.img
avbtool verify_image --image root/images/boot-5.10-full26.img  # 会按 partition_name=boot 去校验同目录 boot.img；见正文说明

# DTB
dtc -I dtb -O dts -o /tmp/w527-audit/factory.dts root/notes/dtb_real.dtb
dtc -I dtb -O dts -o /tmp/w527-audit/port.dts root/images/5.10-sp9863a-1h10-full26.dtb
fdtoverlay -i /tmp/w527-audit/factory-main.dtb -o /tmp/w527-audit/factory-merged.dtb /tmp/w527-audit/dtbo-64.dtb  # 成功
fdtoverlay -i root/images/5.10-sp9863a-1h10-full26.dtb -o /tmp/w527-audit/port-merged.dtb /tmp/w527-audit/dtbo-64.dtb # FDT_ERR_BADOFFSET

# vendor 内容
debugfs -R "cat /etc/fstab.uws6152_1h10_go" /mnt/usb/data/W527-root/partitions/vendor.bin
debugfs -R "rdump /etc/init /tmp/w527-audit/vendor_rc" /mnt/usb/data/W527-root/partitions/vendor.bin

# 配置/模块
kernel/scripts/extract-ikconfig root/notes/kernel.img > /tmp/w527-audit/stock-image.config
diff <(grep '^CONFIG_' /tmp/w527-audit/stock-image.config | sort) <(grep '^CONFIG_' kernel-5.10/.config | sort)
strings -n 4 kernel-5.10/vmlinux | grep -F 'sprd,sc2730-rtc'
modinfo drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko
```

本次分析用的临时文件在 `/tmp/w527-audit/`（`factory.dts`、`port.dts`、`fdtcmp.py`、`factory-missing-nodes.txt`、`port-unmatched.txt`、`stock-config-diff.txt` 等），重启后不保留；报告已记录全部结论和复现命令。
