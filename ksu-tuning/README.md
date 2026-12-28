# w527-tuning：KernelSU 性能/省电调优（已废弃）

KernelSU 模块（`module.prop`：`id=w527-tuning`，name `W527 Tuning`），`service.sh` 在开机 15 秒后调整：

| 项 | 改动 |
| --- | --- |
| schedutil | `up_rate_limit_us=100`（升频更快）、`down_rate_limit_us=2000`（降频更慢），policy0/policy3 |
| eMMC IO 调度器 | `noop` |
| vm.swappiness | `100` |
| 灭屏降频守护 | `bl_power=4` 时 policy0/policy3 上限 962MHz，亮屏恢复 1.82GHz，0.3s 轮询 |

## 状态：已废弃

`sleep 15` 之后的灭屏降频守护导致待机/后台卡顿，2026-12-22 起设备端已给模块建 `disable` 停用，勿再部署或启用（2026-12-24 commit `0e0e82e` 在脚本头标注废弃）。源码保留供追溯，重启后卸载该目录即完全回滚。
