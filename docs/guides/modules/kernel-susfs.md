# SUSFS 4.14 补丁与模块脚本（已放弃）

SUSFS v1.5.5（susfs4ksu `kernel-4.14` 分支）的内核补丁、KernelSU 侧脚本与二进制，2026-11/12 尝试用于 4.14 内核的 root 隐藏。

## 文件

- `10_enable_susfs_for_ksu.patch`：给 KernelSU Kconfig 加 SUSFS 相关配置项
- `50_add_susfs_in_kernel-4.14.patch`：内核 4.14 的 SUSFS 钩子补丁（`fs/Makefile` 等）
- `susfs.c`、`susfs.h`、`susfs_def.h`、`susfs_def_new.h`、`susfs_new.h`、`sus_su.c`、`sus_su.h`：SUSFS 内核源码
- `ksu_susfs_arm64`：susfs 用户态工具（arm64 二进制）
- `susfs_module.prop`、`susfs_module_service.sh`、`susfs_module_postfs.sh`、`susfs_module_utils.sh`：KSU 模块脚本（id `susfs4ksu`，v1.5.5）

## 状态：已放弃

ReSukiSU 追踪的是 5.10+ 新版 SUSFS API（`susfs_set_current_proc_no_su`、`susfs_is_current_proc_no_su`、`susfs_add_sus_map` 等），4.14 分支停在 1.5.x，缺十几个新 API；编译到最后 KSU 接口不兼容（细节见 `docs/guides/customization.md` 的「SUSFS（已放弃）」）。这些文件未合入 `zdc-kernel`，保留作研究记录。
