# ADR-0001 日常 root 用内核级 KernelSU（BakaSU）替代 Magisk

- 状态：已采纳
- 日期：2026-12-31

## 背景

设备为 system-as-root，boot 分区无 ramdisk（`ramdisk_size=0`），Magisk 的 boot 修补、magiskinit 与 `/init` wrapper 路线均失败，boot 级 Zygisk 不可达；SPL 解锁研究未走通，修改 U-Boot 会因 DHTB 签名不开机。

## 决策

- 4.14 日常内核内建 KernelSU（`CONFIG_KSU=y`，su 域 `u:r:ksu:s0`），当前使用 BakaSU（原 ReSukiSU）main `177b0144`，版本串 `v4.2.0-rc3-177b0144@BakaSU`。
- Xposed 模块改用 Vector 2.2（LSPosed fork）+ Zygisk Next 1.5.3 加载。
- Magisk vendor 启动路线停用，仅保留 `/system/bin/su` 兼容；旧 LSPosed Riru 1.9.2 停用。

## 后果

- root 不依赖 ramdisk，升级内核即带 root；KernelSU 首次替换 `/data/adb/ksud` 期间有空窗，升级内核后首次启动若模块/伪装失效，重启一次即可恢复。
- 5.10 尚未集成 KSU。
- 相关文档：`docs/reference/root-principle.md`、`docs/reference/boot-chain.md`、`docs/guides/modules/README.md`。
