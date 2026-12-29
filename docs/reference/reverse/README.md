# 原厂 4.14 内核/设备树逆向分析

对原厂 `vmlinux`（恢复符号表后的 `vmlinux_prod.elf`）、`sensors_hal.so` 与真实设备树的静态逆向产出，用于 zdc-kernel 与 5.10 驱动的行为复刻。

## 报告

- `tyhx-algorithm.md`：原厂心率算法 `tyhx_hrs_alg` 逆向（第 16 节为 vendor 频域 110-bin DFT 心率算法的复刻说明，已落到 `zdc-kernel` 的 `hx3918.c`）
- `cm-fastcharge.md`：原厂 charger-manager 快充二进制扩展（`cm_*`）逆向
- `power-battery.md`：原厂 sc27xx 电量计/charger-manager 二进制增强逆向

## 证据与素材

| 文件 | 说明 |
| --- | --- |
| `vmlinux_prod.elf` | 原厂内核恢复符号表（21 MB，gitignore，本地分析用） |
| `sensors_hal.so` | 原厂传感器 HAL，接口对照 |
| `dtb_real.dts` | 原厂运行时设备树反编译文本 |
| `hx_init.asm`、`hx_probe.asm`、`tyhx_send.asm` | hx3918 驱动/算法相关反汇编 |
| `dw_hyn.asm`、`map_user.asm`、`mir3da_probe.asm`、`mir3da_work.asm` | dw_hyn / map_user / mir3da 驱动反汇编 |
| `drv_orig.txt`、`drv_zdc.txt`、`s_missing.txt`、`s_prod_only.txt` | 原厂与自制内核符号表/驱动对比输出 |
| `test_hx3918_alg.py`、`test_hr_dft_sim.py`、`test_spo2_alg.py`、`test_bp_uvlo.py` | 心率/血氧/血压算法复刻验证脚本 |

驱动清单与移植状态见 `docs/reference/drivers-inventory.md`、`docs/history/drivers-5.10-audit.md`，4.14 侧驱动改动在 `docs/reference/kernel.md`。
