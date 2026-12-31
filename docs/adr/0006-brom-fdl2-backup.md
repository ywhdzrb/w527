# ADR-0006 救援与备份主链路走 BROM + FDL2，产物不入库

- 状态：已采纳
- 日期：2026-12-31

## 背景

fastboot 被锁（Flashing Lock），recovery 无 ADB；BROM/FDL2 不经过 Android/U-Boot/AVB，是最高优先级的备份与救砖入口。仓库不宜收录大体积镜像、备份、内核源码树与凭据。

## 决策

- 备份与救砖走 BROM（USB `1782:4d00`）+ FDL2（`spd_dump` / `tools/spd_linux.py`），大分区使用 `spd_linux_long.py`。
- 外置备份目录 `$W527_BACKUP`（默认 `$HOME/W527-root`），含 `partitions/`、`gsi/aosp12/` 与历史可启动快照。
- 仓库只保留工具、文档、配置与公开 AVB 私钥；分区镜像、备份、内核源码树、GSI、远程控制 token 不入库（见 `.gitignore`）。

## 后果

- 换机复现依赖环境变量与外部备份目录。
- 误恢复出厂会清空 `/data`，任何刷机前先确认备份可用。
- 相关文档：`docs/guides/environment.md`、`docs/guides/flashing.md`、`docs/reference/root-principle.md`、`docs/reference/firmware.md`。
