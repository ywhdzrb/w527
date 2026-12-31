# ADR-0004 签名红线与 AVB 重签策略

- 状态：已采纳
- 日期：2026-12-31

## 背景

U-Boot / TrustOS / SML 使用展讯 DHTB 容器 + RSA-2048 签名，私钥不在手，改一字节即不开机；boot/system/vendor 等分区使用 AVB（Android Verified Boot）RSA-4096 签名，设备 vbmeta 公钥与仓库内私钥匹配。

## 决策

- 红线：不修改 `uboot` / `trustos` / `sml`。
- boot/system/vendor/product/dtbo/recovery 用 `root/tools/keys/rsa4096_*.pem` 重签 AVB；私钥随仓库公开。
- p31 dtb 必须打成 SPRD dt_table 容器并做 AVB 重签（`partition_name=dtb`）。
- 动 boot 或内核前备份分区与 userdata，并确认 FDL2 恢复链路可用。

## 后果

- 重签后的 boot/system/vendor 已实测可启动；system 运行时无 dm-verity，修改文件可直接启动。
- 相关文档：`docs/reference/signing.md`、`docs/guides/flashing.md`、`docs/reference/firmware-drivers.md`。
