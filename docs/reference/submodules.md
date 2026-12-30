# 子模块与外部仓库

主仓库 `submodules/` 下有 27 个 git 子模块（见 `.gitmodules`），锁定各自的上游提交。主仓库克隆后这些目录默认是空的，按需初始化：

```bash
git submodule update --init submodules/kernel_common
git submodule update --init submodules/Vector
```

只用 `kernel.md` 的方式直接克隆内核 fork 到 `zdc-kernel/`、`kernel-5.10/` 也可以（两目录已在 `.gitignore`），不初始化 `submodules/` 不影响构建与阅读。4.14 内核 fork 自带子模块 `KernelSU`（指向 BakaSU），克隆内核树时要加 `--recursive` 或补跑 `git submodule update --init --recursive`。

## 内核与驱动

| 子模块 | 上游 | 分支 / 锁定提交 | 用途 |
| --- | --- | --- | --- |
| `submodules/android_uws6152_4.14.98` | `ywhdzrb/android_uws6152_4.14.98` | `test` `a02fbd38c` | 4.14 日常内核主线 fork |
| `submodules/kernel_common` | `ywhdzrb/kernel_common` | `w527-full32` `c3ae69308` | 5.10 移植内核主线 fork |
| `submodules/BakaSU` | `Baka-SU/BakaSU` | `main` `177b01445` | KernelSU fork（原 ReSukiSU），4.14 内核内置的 KSU |
| `submodules/KernelSU` | `tiann/KernelSU` | `dc48a9d7b` | 上游 KernelSU 参考 |
| `submodules/w527-universal-kernel` | `kaliroko/w527-universal-kernel` | `main` `0f037e700` | 社区 4.14 内核参考（未用于日常内核） |
| `submodules/susfs4ksu` | `simonpunk/susfs4ksu` | `30e66dc3a` | SUSFS 参考（4.14 适配已放弃，见 `modules/kernel-susfs`） |
| `submodules/sprd_bsp_modules` | `copslock/sprd_bsp_modules` | `becb9f7d7` | 展讯 SharkL5 BSP 模块源码（GPU DDK 1.11@5471373 基线） |
| `submodules/ge8300-drivers` | `knulli-cfw/ge8300-drivers` | `3213ecb88` | GE8300 GPU 固件（`rgx.fw.*` / `rgx.sh.*`）来源 |
| `submodules/platform_bionic` | `aosp-mirror/platform_bionic` | `731631f30` | Android bionic/libc 参考 |
| `submodules/android_external_fec` | `khadas/android_external_fec` | `791afbe58` | AOSP libfec 参考（`firmware/tools/fec_tool.c`） |
| `submodules/android_external_avb` | `LineageOS/android_external_avb` | `01ecfc9c3` | AOSP AVB / avbtool 参考 |
| `submodules/kali-nethunter` | `offensive-security/kali-nethunter` | `4d6dded81` | NetHunter 参考 |

## Root 与模块框架

| 子模块 | 上游 | 分支 / 锁定提交 | 用途 |
| --- | --- | --- | --- |
| `submodules/Vector` | `JingMatrix/Vector` | `88f8e1faa` | LSPosed fork（设备在用 2.2） |
| `submodules/LSPosed` | `LSPosed/LSPosed` | `f8927757e` | 旧 LSPosed 参考（Android 9 不兼容，已弃用） |
| `submodules/ZygiskNext` | `Dr-TSNG/ZygiskNext` | `cddf38d5b` | Zygisk 提供者（设备在用 1.5.3） |
| `submodules/PlayIntegrityFork` | `osm0sis/PlayIntegrityFork` | `10725c90e` | Play Integrity Fix（设备在用 v19） |
| `submodules/Riru` | `RikkaApps/Riru` | `2d513afd5` | 早期 Riru 框架参考 |
| `submodules/Magisk` | `topjohnwu/Magisk` | `master` `6c807d35b` | 早期 root 方案参考（4.14 已停用） |
| `submodules/bindhosts` | `bindhosts/bindhosts` | `9b253b4a5` | KSU hosts 管理模块参考 |

## 解锁与刷机研究

| 子模块 | 上游 | 锁定提交 | 用途 |
| --- | --- | --- | --- |
| `submodules/CVE-2022-38694_unlock_bootloader` | `TomKing062/CVE-2022-38694_unlock_bootloader` | `41d8c1ac2` | 解锁 bootloader 研究 |
| `submodules/CVE-2022-38691_38692` | `TomKing062/CVE-2022-38691_38692` | `ea1cd3159` | 38691/38692 路线 PoC 参考（`tools/unlock/`） |
| `submodules/action_big_resign_with_magisk` | `TomKing062/action_big_resign_with_magisk` | `926c29e6e` | 重签 bsp+vbmeta+boot 并打 Magisk 的脚本参考 |
| `submodules/spreadtrum_flash` | `TomKing062/spreadtrum_flash` | `67304bcca` | 展讯下载模式工具参考 |
| `submodules/spd_dump` | `CE1CECL/spd_dump` | `5b352b408` | 展讯 BROM/FDL 工具（`root/tools/spd_dump` 的上游） |
| `submodules/action_spd_dump_it` | `TomKing062/action_spd_dump_it` | `fc5c93327` | `spd_dump` 自动化脚本参考 |

## 代理客户端

| 子模块 | 上游 | 锁定提交 | 用途 |
| --- | --- | --- | --- |
| `submodules/ClashMetaForAndroid` | `MetaCubeX/ClashMetaForAndroid` | `a4d06cee6` | 手表代理客户端（CMFA）参考 |
| `submodules/FlClash` | `concord-net/FlClash` | `5269f135e` | 代理客户端参考（手表未使用） |

锁定提交是主仓库索引里记录的版本；需要其他版本时在对应子模块目录 `git fetch` / `git checkout`，或改 `.gitmodules` 后 `git submodule sync`。研究结论见 [unlock-research.md](unlock-research.md)，模块状态见 [root-4.14.md](root-4.14.md)。
