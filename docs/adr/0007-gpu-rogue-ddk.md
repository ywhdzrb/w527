# ADR-0007 5.10 GPU 采用 PowerVR Rogue DDK 源码移植

- 状态：已采纳（真机 probe 待验证）
- 日期：2026-12-31

## 背景

原厂 GPU 驱动闭源且与 5.10 不兼容；设备 GPU 为 PowerVR Rogue GE8322（BVNC 22.102.54.38）。

## 决策

- 移植 PowerVR Rogue DDK 1.11@5471373 到 `android13-5.10`，产出 `pvrsrvkm-1.11@5471373-5.10.245.0.ko`。
- 与固件 `rgx.fw.22.102.54.38`、`rgx.sh.22.102.54.38` 一起由 `make_vendor_510.sh` 打进 vendor。
- 开启 `FEATURE_PVR_DVFS=1` + `sprd_gpu_devfreq`；5.10 开启 `CONFIG_MODVERSIONS` 后需同步 `Module.symvers` 重编 ko。

## 后果

- 当前真机图形仍走 SwiftShader（软件渲染）；GPU 真机 probe 未验证。
- 相关文档：`docs/reference/gpu-rogue.md`、`docs/guides/flashing.md`、`docs/status.md`。
