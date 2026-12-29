# 解锁 / boot 级 root 可行性调研（2026-11-06）

> **状态说明（2026-12-25）**：本文是 2026-11 对 Magisk/SPL 解锁等 boot 级 root 的调研，
> “boot 级 Magisk/Zygisk 不可达”结论仍成立；但 2026-12-12 起日常系统已用内核级
> ReSukiSU（KernelSU）+ Vector 2.2 实现 root/模块注入（见 `docs/reference/root-4.14.md`），
> 5.10 移植见 `docs/history/qemu-log.md` 第三十一轮。

## 1. 设备 SoC 确认

```text
ro.board.platform = ums312
ro.product.board  = uws6152_1h10_go
Hardware          = Unisoc UWS6152
```

`UWS6152` 是产品型号，**SoC 实际是 UMS312**。

## 2. 找到的开源研究

[TomKing062](https://github.com/TomKing062)（649 stars）整理了 Unisoc 的签名绕过与 root 方案：

| 仓库 | 作用 |
| --- | --- |
| `CVE-2022-38694_unlock_bootloader` | BootROM 漏洞，一次性绕过签名（需按机型适配） |
| `CVE-2022-38691_38692` | **持久化**绕过 SPL 的 boot chain 签名检查 |
| `action_big_resign_with_magisk` | 重签 bsp+vbmeta+boot，boot 打 Magisk |
| `spreadtrum_flash` | 第三方下载模式工具 |

CVE-2022-38691 支持列表里 **`ums312` = working**，但支持机型只有魅蓝 10/10s、PCCY13Pro（均 Android 9），本机不在其中。

## 3. Wiki 给出的 Android 9 方案

> **big resign**（especially for fused ums312/ums512/ud710）

流程（fused 机型）：

1. `gen_spl-unlock-legacy` 处理原厂 splloader（去签名检查）
2. `CVE-2022-38691` 的 patcher 持久化（`ums312.cfg`：execute `0x5700`、g_n `0x2168`、g_sig `0x2268`）
3. 重签 `boot` + `vbmeta`（**本机有 boot 私钥** `rsa4096_boot.pem`）
4. 刷入 → 解锁 BL
5. 解锁后 U-Boot 可能走非 secure 路径，ramdisk 加载可能就通了

## 4. 实测进展

### 4.1 SPL 位置

不在分区表 `by-name` 里，而在 **eMMC boot 分区 `/dev/block/mmcblk0boot0`**（179:8）。

```bash
dd if=/dev/block/mmcblk0boot0 of=/data/local/tmp/spl.bin bs=1024 count=64
```

前 0x40 字节确认：`DHTB` 魔数，`0x30` 处大小 `0xdd40`（56640 字节），代码从 `0x1000` 开始。

### 4.2 `gen_spl-unlock-legacy` 不匹配

工具逻辑：在 SPL 里找

```text
bl <check>      ; 9400xxxx
cbz w0, <skip>  ; 3400xxxx
b <fail>        ; 14000000
```

然后把 `[start, end)` 用 `0xD503201F`（NOP）填掉。

实测输出 `0xe1f4`，但**差异 0 字节**——只截断了 padding，没有找到该模式。

反汇编确认本机 SPL 的实际形态是：

```text
35ac: bl   0x2b84
35b0: cbz  w0, 0x3644
35b4: adrp x0, 0xd000     ; 不是 b，模式不匹配
```

### 4.3 SPL 里没有软件签名验证

- 搜 SHA256 K 表首值 `0x428a2f98`：**未命中**
- 搜 SHA256 IV `0x6a09e667`：**未命中**
- 搜 RSA 指数 `0x10001`：只在寄存器配置代码里出现

结论：**签名验证走硬件加密引擎（Unisoc CE）**，不是软件 RSA/SHA256。这也解释了为什么通用 patch 工具找不到特征——厂商实现与参考机型不同。

## 5. 当前判断

| 项 | 结论 |
| --- | --- |
| CVE 是否可用于本机 | SoC 支持，但机型未适配，`gen_spl-unlock-legacy` 打不上补丁 |
| 能否手写 patch | 需要先定位硬件 CE 的调用点，逆向量大 |
| 风险 | **极高**：改 SPL 失败可能连 BROM 都进不去 |
| Wiki 提示 | "resign 会擦除 userdata"（vbmeta 改动影响加密） |

## 6. 若继续，需要做的事

1. 在 SPL 里定位调用 Unisoc CE（`0x32800000` 区）做签名验证的代码路径
2. 找到「验证失败 → 停机」的分支并 NOP
3. 生成 patched SPL，**先用 FDL2 在可回滚的前提下测试**
4. 成功后再重签 boot + vbmeta，刷入带 Magisk ramdisk 的 boot

## 7. 产物

```text
~/ldwj/w527/tools/unlock/
  gen_spl-unlock-legacy.c   已编译
  gen_fdl1-dl.c             已编译
  gen_spl-unlock.c          未编译（依赖缺失）
  cve38691_main.c / sha256.c / Makefile
  ums312.cfg
  spl_orig.bin              从 mmcblk0boot0 提取（64KB）
  spl_work.bin              gen_spl 输出（未改动，仅截断）
```

## 8. 固件版本判断（决定性）

```text
U-Boot 2015.07 (Sep 23 2026 - 17:21:12 +0800) SHARKL5
```

**固件编译于 2026-09-23**。SPL 本身没有版本字符串（stripped），但和 U-Boot 同批次。

CVE-2022-38691/38692 是 **2022 年**披露的漏洞，厂商有整整 4 年时间修补。

`gen_spl-unlock-legacy` 在本机 SPL 上打不上补丁，正是**该漏洞已被修复（或实现被替换）**的直接证据：

- 参考机型（魅蓝 10/10s，2022 年前固件）：软件 RSA/SHA256 校验，特征码 `bl+cbz+b`
- 本机（2026-09 固件）：SPL 里搜不到 SHA256 常量表，校验走 Unisoc 硬件 CE

社区目前没有针对 2026 年 Unisoc 固件的公开解锁方案（作者也确认"没人做"）。

**结论：本机 boot 级 root / Zygisk 在公开手段下不可达。**

## 9. 降级方案（2026-11-06 调研，同样不可行）

vbmeta 检查结果：

```text
Rollback Index:           0
Flags:                    0
（所有 Chain Partition descriptor 的 Flags 均为 0）
```

**没有启用防降级保护**——理论上可以刷旧版 boot/vendor/system。

但这条路卡在**固件来源**：

- CD_Watch_A / UWS6152 是小众儿童手表，官网、论坛、GitHub 均无公开固件包
- 搜索只能找到小米手环、三星手表等主流设备的固件归档
- 没有旧固件 → 无法回退到 CVE 有效的版本

即使找到旧固件，还有第二道关：SPL 在 eMMC boot0，BootROM 会校验其 DHTB 签名。同厂商密钥签的旧版 SPL 理论上能通过，但版本与硬件批次的兼容性未知。

**结论**：降级路线因缺少固件源而不可行。

## 10. Zygisk Next 完整安装尝试（2026-11-07）

之前手动安装失败（`Module files corrupted`），怀疑是漏了文件。这次按 `customize.sh` 的完整逻辑复现：

| customize.sh 的操作 | 本次是否做到 |
| --- | --- |
| `bin/arm64-v8a/zygiskd` → `bin/zygiskd64` | 是 |
| `bin/armeabi-v7a/zygiskd` → `bin/zygiskd32` | 是 |
| `ln -s ./zygiskd64 bin/zygiskd` | 是 |
| `lib/armeabi-v7a/*.so` → `lib/` | 是 |
| `lib/arm64-v8a/*.so` → `lib64/` | 是 |
| `machikado.arm64_32` → `machikado` | 是 |
| `cp module.prop module.prop.orig` | 是 |
| 保留所有 `.sha256` | 是 |

环境：Magisk 27.0（满足 26402 要求）。

结果：

- `mazoku` 的 sha256 与 `mazoku.sha256` **完全匹配**
- `zygiskd daemon` 返回 rc=0 但立即退出
- `/data/adb/zygisksu/.abort_msg` = `❌ Module files corrupted`

**结论**：不是文件布局问题。`zygiskd` 校验的是**运行时环境**（很可能需要 boot 级 Magisk 提供的接口/socket），非 boot 级 Magisk 无法满足，报错信息具有误导性。

已回滚：Magisk 26.4 + Riru + LSPosed，`rirud`/`lspd` 正常。
