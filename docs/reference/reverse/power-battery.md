# W527 电源/电池子系统逆向报告

> **状态说明（2026-12-25）**：本文是原厂 4.14 电源/电量计二进制增强的逆向记录；5.10 使用
> 4.14 源码版 sc27xx_fuel_gauge/charger-manager 与完整电源节点（见 `docs/history/qemu-log.md` 第三十/三十一轮），
> 镜像中二进制专有增强函数未迁入。

对象：`vmlinux_prod.elf` 中 charger-manager 扩展与 sc27xx 电量计增强
（标准驱动里没有、原厂源码树也没有的函数与 sysfs 节点）。

## 1. battery 校准 sysfs（4 个属性）

设备节点：`/sys/class/power_supply/battery/battery_*`

| 属性 | show 地址 | store 地址 | 含义 |
| --- | --- | --- | --- |
| battery_cnom | 0x861fcc8 | 0x861f0b4 | 额定容量（mAh） |
| battery_ocv_tab_cap | 0x861fb88 | 0x861f0cc | OCV 表容量点 |
| battery_ocv_tab_vol | 0x861fc08 | 0x861f0c4 | OCV 表电压点 |
| battery_rint | 0x861fc90 | 0x861f0bc | 电池内阻 |

show 实现：从 charger_manager 扩展字段读取（结构偏移 +0x110、+0xd4、+0xec），
`scnprintf` 输出；store 解析用户输入写回（失败返回 -EINVAL）。

用途：工厂/售后校准工具写入电池参数，电量算法（OCV→容量、内阻补偿）使用。
普通用户不可见，缺失不影响日常电量显示（zdc 的 sc27xx_fgu 用 DTS 电池参数）。

## 2. sc27xx 电量计增强（5 个函数）

| 函数 | 地址 | 行为 |
| --- | --- | --- |
| sc27xx_fgu_save_last_cap | 0x86257d0 | 电量写入 PMIC 寄存器（12 位掩码 0xfff） |
| sc27xx_fgu_save_normal_temperature_cap | 0x862586c | 常温电量保存（寄存器写） |
| sc27xx_fgu_save_boot_mode | 0x8625918 | 保存启动模式到 PMIC |
| sc27xx_fgu_get_boot_voltage | 0x8625cc4 | 开机读电池电压 + ADC 转换 + OCV 校正 |
| sc27xx_fgu_low_capacity_match_ocv | 0x8625e40 | 低电量时用 OCV 重新匹配容量 |

实现模式（反汇编）：

```c
/* save_last_cap：写 PMIC 寄存器保存电量 */
regmap_update_bits(pmic, reg, 0xfff, cap);
udelay(10);

/* get_boot_voltage：开机读电压并转 OCV */
regmap_read(pmic, reg, &adc);
current = sc27xx_fgu_adc_to_current(adc);
vbat_ocv = sc27xx_fgu_get_vbat_ocv(current, ...);
```

作用：**断电记忆**——关机时把电量/启动模式存进 PMIC，开机恢复，避免重启后电量跳变。
zdc 的标准 sc27xx_fgu 每次开机重新采样，电量可能在重启瞬间跳变 1-3%。

## 3. sdiohal（WiFi SDIO 传输层，11 符号）

`sdiohal_alloc_frag`、`sdiohal_send`、`sdiohal_tx_fill_puh`、`sdiohal_config_packer_chain`、
`sdiohal_sdio_tx_status`、`sdiohal_mutex_init/deinit`、`sdiohal_print_list_data`、
`sdiohal_print_mbuf_data`、`sdiohal_sleep_flag_init`

原厂 WCN 驱动用 sdiohal 作为 SDIO 收发抽象层。zdc 的 sprdwcn 是旧架构直接走 SDIO，
WiFi 功能已实测正常（扫描/连接/传输），符号差异只是实现层次不同，不影响功能。

## 4. 结论

| 项 | 价值 | 决定 |
| --- | --- | --- |
| battery 校准 sysfs | 工厂校准 | 不实现（DTS 参数已够用） |
| sc27xx_fgu 断电记忆 | 电量显示平稳 | 可选：需要时按上述寄存器写实现 |
| sdiohal | 无（WiFi 已工作） | 不实现 |

全部接口与行为已记录，后续需要电量记忆功能时可直接按第 2 节实现。
