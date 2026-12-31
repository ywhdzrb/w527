# ADR-0005 4.14 内核基于 ZeroDreamCat fork，合入自研驱动与修复

- 状态：已采纳
- 日期：2026-12-31

## 背景

原厂 4.14 内核缺失部分闭源驱动，抽拉、指纹、心率、计步等硬件不可用；另有 KVM 与若干稳定性问题需要修复。

## 决策

- 内核源码用 fork `ywhdzrb/android_uws6152_4.14.98` 分支 `test`（上游 `ZeroDreamCat/android_uws6152_4.14.98` 基线 `f2b04c419`，当前 `8ba8e40a7`），配置 `configs/kernel-4.14.config`。
- 已合入：KVM（#101，兼容原厂 vendor 模块调整结构体布局）、`ext4_unregister_sysfs` 幂等（#103）、eta6947 输入限流保持 EN_ILIM_2（#105），以及 hx3918 频域心率、da217 EV_ABS、hynitron 手势、madev/map_user/as1509/dw_hyn 等驱动。

## 后果

- 当前日常内核为 `4.14.98-ywhdzrb #105`（`root/images/boot-root-414-105.img`）。
- 相关文档：`docs/status.md`、`docs/reference/kernel.md`、`docs/reference/och-driver.md`、`docs/reference/reverse/README.md`。
