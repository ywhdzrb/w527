# ADR-0008 设备端定制 = 仓库内 Xposed 模块 + 设备端 KSU 模块；F9 走 keycode 139

- 状态：已采纳
- 日期：2026-12-31

## 背景

W527 小屏、无完整 GMS 认证流程，需要定制输入法体验、手势、伪装与充电行为；F9 在 Android 层上报 139（`KEYCODE_MENU`）而非 132。

## 决策

- 仓库 `modules/` 放 Vector 加载的 Xposed 模块：IMEFix（输入法全屏提取 + F9 短按熄屏）、NoSwipe、WebPFix、IntegritySpoof 等。
- 设备端使用 KernelSU 模块：`w527-prop-spoof`（Pixel 10 Pro XL 伪装）、PlayIntegrityFork v19、`chargeboost` 等；`w527-tuning` 与 SUSFS 停用/放弃。
- F9 短按熄屏在 IMEFix 里 hook `PhoneWindowManager.interceptKeyBeforeQueueing`，兼容 keycode 139；旧 F9Sleep（132）废弃；另有纯 shell `f9` 手势引擎。

## 后果

- 模块变更通常需要重启设备；Xposed 模块依赖 Vector 2.2 + Zygisk Next 1.5.3。
- 相关文档：`docs/guides/modules/README.md`、`docs/guides/modules/imefix.md`、`docs/guides/modules/f9-engine.md`、`docs/status.md`。
