# ADR-0003 5.10 真机采用 UEFI 启动路线

- 状态：已采纳
- 日期：2026-12-31

## 背景

5.10 真机需要不依赖原厂内核的启动方式，同时保留在线更新内核的能力。

## 决策

- boot 分区写 `boot-uefi-s16b.img`，cache 分区（FAT150）放 `Image.efi`（`kernel-5.10/arch/arm64/boot/Image`）、原厂运行时 FDT `uws6152.dtb`、`startup.nsh` 与 `simpleinit.uefi.cfg`。
- p31 dtb 容器（SPRD dt_table + AVB 重签）路线只保留为旧产物，不作为真机启动路径。
- 在线更新内核只替换 cache 的 `Image.efi`。

## 后果

- 2026-12-20 以该路线（v38）首次到桌面。
- cache 分区被占用为启动分区；相关文档：`docs/guides/flashing.md`、`docs/guides/realdevice-5.10.md`、`docs/reference/realdevice-layout.md`。
