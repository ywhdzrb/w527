# 设备端模块索引

源码位于 `modules/`。设备端另有若干不在本仓库的 KSU 模块（`w527-prop-spoof`、`playintegrityfix`、`w527-dark-mode`、`w527-bgboost`、`w527-ksu-su-fix` 等），状态见 [status.md](../../status.md)。

## Xposed 模块（Vector 2.2 加载）

| 模块 | 仓库目录 | 作用 | 状态 | 文档 |
| --- | --- | --- | --- | --- |
| IMEFix | `modules/xposed-imefix` | 输入法全屏提取编辑 + 讯飞网络伪装 + F9 短按熄屏 | 在用 | [imefix.md](imefix.md) |
| NoSwipe | `modules/xposed-noswipe` | 禁用手表底部上滑/边缘手势 | 在用 | [noswipe.md](noswipe.md) |
| WebPFix | `modules/xposed-webpfix` | 网易云音乐手表版封面修复 | 在用 | [webpfix.md](webpfix.md) |
| IntegritySpoof | `modules/xposed-integrity-spoof` | Java 层设备完整性伪装（Build/root 痕迹/Play Integrity） | 在用 | [integrity-spoof.md](integrity-spoof.md) |
| F9Sleep | `modules/xposed-f9sleep` | 旧独立 F9 熄屏模块（keycode 写错为 132） | 已废弃 | [f9sleep-legacy.md](f9sleep-legacy.md) |

## KernelSU / 内核侧

| 模块 | 仓库目录 | 作用 | 状态 | 文档 |
| --- | --- | --- | --- | --- |
| F9 手势引擎 | `modules/f9` | 纯 shell F9 手势（evdev + PowerCtl，KSU `service.d` 自启） | 在用 | [f9-engine.md](f9-engine.md) |
| w527-tuning | `modules/ksu-tuning` | 性能/省电调优（schedutil、noop、灭屏降频） | 已废弃（12-22 停用） | [ksu-tuning.md](ksu-tuning.md) |
| SUSFS 4.14 | `modules/kernel-susfs` | SUSFS v1.5.5 补丁与 KSU 模块脚本 | 已放弃 | [kernel-susfs.md](kernel-susfs.md) |
