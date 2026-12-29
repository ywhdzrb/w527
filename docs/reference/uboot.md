# W527 U-Boot 逆向分析（2026-11-06）

> **状态说明（2026-12-25）**：本文是 2026-11 的 U-Boot/boot 级 Magisk 逆向记录；
> 当前日常 root 已改为内核级 ReSukiSU（KernelSU），5.10 移植的 p31 boot 链为
> U-Boot 读取 p31 SPRD dt_table+AVB、dtb bootargs、无 ramdisk 的 boot Image
> （真机实际走 UEFI 路线，见 `docs/history/qemu-log.md` 第三十/三十一轮）；详见 `docs/reference/root-4.14.md`。

目标：确认 U-Boot 是否具备加载 ramdisk 的能力，以及为什么实际没有加载。

## 1. 镜像结构

`uboot` 分区（p9）1MiB，DHTB 容器：

| 偏移 | 内容 |
| --- | --- |
| `0x0000` | DHTB 头（`44 48 54 42`），`0x38` 处 4 字节为镜像长度 `0x8bf80` |
| `0x1000` | U-Boot 代码入口（ARM64，`b` + `mrs x1, CurrentEL`） |
| `0x8bf80` | 内置控制 DTB（含 `heap@4`、`carveout_fastboot` 等节点） |

代码段大小约 **569 KB**（`0x1000` - `0x8bf80`）。

## 2. 加载基址：0x9efd8000

反推方法：在数据段里穷举搜索"指向已知字符串的 8 字节指针"。

- 字符串 `load_sd_ramdisk` 在文件偏移 `0x636c0`
- 在文件偏移 `0x7fb68` 处找到指针值 `0x9f03b6c0`
- `0x9f03b6c0 - 0x636c0 = 0x9efd8000`

因此 **TEXT_BASE = 0x9efd8000**（同区域还有 `_boot_load_kernel_ramdisk_image`、`fdt_initrd_norsvmem` 等字符串的重定位项）。

> 注：`0x7fb68` 一带是**重定位表**（连续 8 字节指针），不是命令表。

## 3. 启动流程

U-Boot 默认环境变量（`.rodata` 内 `default_environment`）：

```text
bootargs=mem=512M loglevel=7 console=ttyS0,115200n8 init=/init mtdparts=sprd-nand:256k(spl),768k(2ndbl),512k(kpanic),-(ubipac)
bootcmd=cboot normal
bootdelay=0
baudrate=115200
```

`bootcmd` 不是标准 `distro_bootcmd`，而是展锐自定义命令 **`cboot`**，参数 `normal`。

`miscdata` 分区是工厂数据（SN/IMEI/MCDACABI），`misc` 分区为空，**没有找到持久化的 env 分区**——说明环境变量可能不持久化（`CONFIG_ENV_IS_NOWHERE` 或存在镜像内部），因此 `bootdelay=0` 无法改，进不了 U-Boot 命令行。

## 4. ramdisk 相关字符串（均已确认存在）

在文件偏移 `0x62000`–`0x70000` 的字符串池内：

```text
load_sd_ramdisk
read_sd_ramdisk
_boot_load_kernel_ramdisk_image
_get_kernel_ramdisk_dt_offset
fdt_initrd_norsvmem
linux,initrd-start
linux,initrd-end
ramdisk_addr_r
initrd=
Ramdisk image is corrupt or invalid
## Loading init Ramdisk from Legacy Image at %08lx ...
## Loading init Ramdisk from multi component Legacy Image at %08lx ...
   Loading Ramdisk to %08lx, end %08lx ... 
Skipping %s for failure retrieving initrd
```

结论：**U-Boot 源码里确实有完整的 ramdisk 支持代码**（`boot_ramdisk_high`、`fdt_initrd` 那一套都在），不是"根本没有这个功能"。

## 5. 卡在哪

- `"cboot\0"` 作为独立命令名字符串**不存在**（全文件只有 `"cboot normal"`、`"cboot could enter..."`、`"emmcboot"` 等），说明链接器做了字符串合并，无法通过字符串引用反查命令表项。
- Ghidra 对 raw binary 的 `adrp + add` 组合解析不完整（没有重定位表），`linux,initrd-start`、`Loading Ramdisk to` 等字符串都显示 "no refs"。
- 手工在 `objdump` 输出里检索 `adrp x?, 0x62000` + `add x?, x?, #0x6c0` 能找到引用 `load_sd_ramdisk` 的代码（`0x2568` 一带，函数 `FUN_00002528`），但那是**日志输出**（`bl 0xea98`，printf 类），不是加载逻辑本身。

## 6. 下一步（需要外部条件）

| 方案 | 条件 | 可行性 |
| --- | --- | --- |
| 串口调试 | 拆机接 `ttyS1`（115200n8），可看完整 U-Boot 输出并中断进命令行 | 最直接，硬件成本低 |
| 命令表结构体扫描 | 写脚本遍历 `.u_boot_list` 段（需要段表，raw binary 没有） | 需要先构造 ELF 包装 |
| 动态插桩 | 需要能改 U-Boot 或模拟执行（QEMU 加载 raw + 外设模型） | 工作量大 |

## 7. 对 boot 级 Magisk 的意义

即使 `cboot` 确实加载 ramdisk，还差最后一步：内核侧要能识别。而原厂内核：

```text
CONFIG_ANDROID_BOOT_IMAGE  ← 不存在
CONFIG_DEVTMPFS            ← 未开启
```

所以要让 boot 级跑通，需要**同时**解决：

1. U-Boot 侧把 ramdisk 地址写进 DTB 的 `linux,initrd-start/end`
2. 内核侧能挂根（没有 devtmpfs，ramdisk 里必须自带静态设备节点）

第 1 条要靠串口确认 `cboot` 的行为，第 2 条可以在 ramdisk 里用 `mknod` 硬编码（`mmcblk0p33` = 259:25）绕开。

## 8. 复现命令

```bash
# 提取 U-Boot 代码段（跳过 DHTB + 0x1000 头）
dd if="$W527_BACKUP/partitions/uboot.bin" of=uboot_raw.bin bs=1 skip=4096 count=569216
# 反汇编
aarch64-linux-gnu-objdump -D -b binary -m aarch64 uboot_raw.bin > uboot.asm
# Ghidra 导入（基址 0；analyzeHeadless 在 Ghidra 安装目录 support/ 下）
analyzeHeadless /tmp/ghproj w527 -import uboot_raw.bin \
  -processor AARCH64:LE:64:v8A -loader BinaryLoader -loader-baseAddr 0x0
```

## 9. fastboot boot 实测不可用（2026-11-06 补测）

想用 `fastboot boot` 临时启动验证 ramdisk，做了对照实验：

| 镜像 | 结果 |
| --- | --- |
| 原厂内核 + 297KB ramdisk | `Booting FAILED (Status read failed (Protocol error))`，设备重启回系统 |
| **原厂内核 + 无 ramdisk** | **同样 `Protocol error`** |

纯内核也失败，说明 **`fastboot boot` 这个命令在本机 U-Boot 上不可用**（只支持 `fastboot flash`，不支持临时启动）。
因此"fastboot boot 带 ramdisk 失败"不能作为 ramdisk 有问题的证据，只能刷入 boot 分区验证——而刷入已证明原厂内核 + ramdisk 不启动。

## 10. 最终障碍清单

| 障碍 | 证据 | 能否绕过 |
| --- | --- | --- |
| U-Boot 不传 ramdisk | 真实 cmdline 无 `initrd=`；DTB `chosen` 无 `linux,initrd-start/end`；默认 env 无 `ramdisk_addr_r`（标准 bootm 会打印 `Skipping ... for failure retrieving initrd`） | env 不持久化（uboot 分区尾部全 0），无法改 |
| 内核不识别 boot.img | `CONFIG_ANDROID_BOOT_IMAGE` 不存在 | 需重编译，但源码缺 `drivers/sprd` |
| 内核无 devtmpfs | `# CONFIG_DEVTMPFS is not set` | ramdisk 可自带静态节点绕开 |
| 无法进 U-Boot 命令行 | `bootdelay=0` + env 不持久化 | 需串口 |
| fastboot boot 不可用 | 纯内核也 Protocol error | 只能刷写 |

结论：**在当前无串口、无完整内核源码的条件下，boot 级 Magisk 不可达**。
（2026-12 更新：已用内核级 ReSukiSU/KernelSU 实现 root，无需 boot 级 Magisk。）
