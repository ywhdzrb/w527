# W527 原厂快充补丁逆向报告（cm_* 扩展）

> **状态说明（2026-12-17）**：本文是原厂 4.14 镜像中 charger-manager 二进制扩展的逆向报告；
> 5.10 已换用 4.14 源码版完整 charger-manager（含 JEITA/电流监控/watchdog/电压限制等），
> 原厂镜像里额外的 `cm_*` 二进制补丁函数未在源码树中、未迁入 5.10；如需原厂快充行为以后
> 再按本文补齐。


对象：`vmlinux_prod.elf` 中 charger-manager 的厂商扩展函数（标准 charger-manager.c 里没有，
原厂源码树 `drivers/power/supply/charger-manager.c` 3209 行也无这些函数，属于镜像构建时的补丁版）。

## 1. 函数清单

| 函数 | 地址 | 作用 |
| --- | --- | --- |
| cm_adjust_fast_charge_voltage | 0x861f260 | 通过 power_supply 设置充电电压 |
| cm_enable_second_charger | 0x861f32c | 第二路充电器开关 |
| cm_set_main_charger_current | 0x861f414 | 主充电流档位 |
| cm_fast_charge_disable | 0x862122c | 快充退出（回 5V、电流档 3、清标志） |
| cm_set_fast_charge_setting | 0x8620670 | 快充参数设置 |
| cm_uvlo_check_work | 0x8620580 | 欠压锁定检查（工作队列） |
| cm_track_capacity_monitor | 0x8624378 | 容量跟踪 |
| cm_track_capacity_work | 0x8624140 | 容量跟踪工作 |
| cm_get_bat_info | 0x861fa84 | 电池信息读取 |
| cm_timer / cm_timer_set | 0x94bd2f0/0x94bd300 | 充电定时器状态 |
| cm_suspend_duration_ms | 0x94bd2xx | 挂起时长统计 |

## 2. 核心逻辑（cm_fast_charge_disable 反汇编）

```c
static void cm_fast_charge_disable(struct charger_manager *cm)
{
    if (!cm->fast_charge_enabled)      /* 结构 +0x139 */
        return;

    cm_enable_second_charger(cm, 0);   /* 关第二路充电器 */
    cm_adjust_fast_charge_voltage(cm, 5000000);  /* 5,000,000 uV = 5V */
    cm_set_main_charger_current(cm, 3);          /* 电流档位 3 */

    if (cm->charger_psy)               /* +0x84 */
        cm->cache[+0x7c] = ...;        /* 缓存当前/电压属性，待恢复 */
    if (cm->usb_psy)                   /* +0x88 */
        cm->cache[+0x80] = ...;
    if (cm->battery_psy) {             /* +0xf0 */
        cm->cache[+0xe8] = ...;
        cm_manager_adjust_current(cm); /* 恢复默认电流 */
    }

    cm->fast_charge_enabled = 0;
}
```

## 3. 属性操作模式（cm_adjust_fast_charge_voltage / cm_set_main_charger_current）

```c
psy = power_supply_get_by_name("...");   /* 充电器/主充 power_supply 名字 */
union power_supply_propval val = { .intval = 目标值 };
power_supply_set_property(psy, POWER_SUPPLY_PROP_VOLTAGE_MAX /* 8 */, &val);
power_supply_put(psy);
```

电压设置走 `POWER_SUPPLY_PROP_VOLTAGE_MAX`（属性 8），电流设置走属性 0
（`POWER_SUPPLY_PROP_CURRENT_MAX`），即标准 power_supply 属性接口。

## 4. 状态缓存

charger_manager 结构扩展字段：

| 偏移 | 含义 |
| --- | --- |
| +0x7c / +0x80 | 缓存的充电参数（恢复用） |
| +0x84 / +0x88 | charger_psy / usb_psy 指针 |
| +0xe8 | 缓存电流 |
| +0x139 | fast_charge_enabled 标志 |
| +0xf0 | battery_psy 指针 |

## 5. 结论

- 快充补丁是「9V/12V 高压快充」状态机：电压 5V↔9V 切换、双充并联、UVLO 欠压保护、容量跟踪。
- 全部通过标准 `power_supply_set_property` 下发给充电器驱动，不直接操作寄存器。
- W527 手表充电规格 5V/1A，无高压快充 IC，这些补丁在硬件上不会触发有效路径
  （`cm_fast_charge_disable` 的 5V 回退除外）。
- zdc 的标准 charger-manager 已覆盖监控、通知、JEITA、挂起/恢复，充电功能正常。
  若后续需要快充逻辑，可按上述接口在 charger-manager.c 内实现，无需逐指令移植。

## 6. 剩余函数伪代码

### cm_uvlo_check_work（0x8620580，欠压锁定）

```c
static void cm_uvlo_check_work(struct work_struct *work)
{
    struct charger_manager *cm = ...;
    int uV = get_batt_uV(cm);          /* 读电池电压 */
    int cap = ...;                     /* 电量百分比 */

    if (uV < cm->uvlo_threshold) {     /* 结构 +0xdc */
        if (cap <= 4) {                /* 0xa4+0xa4：容量 <= 4% */
            set_batt_cap(cm, 0);
            orderly_poweroff(true);    /* 关机保护电池 */
        }
    }
    if (uV < 7663)                     /* 7.663V 阈值，mV 单位反汇编 0x1def */
        queue_delayed_work_on(4, ...); /* 继续检查 */
}
```

行为：电量 ≤4% 且电压低于阈值 → 强制关机；与内核 `poweroff` 机制一致。

### cm_track_capacity_work（0x8624140，容量跟踪）

```c
static void cm_track_capacity_work(struct work_struct *work)
{
    struct file *f = filp_open("/mnt/vendor/battery/calibration_data/.battery_file",
                               O_RDWR, 0644);
    if (IS_ERR(f)) { dev_warn(cm->dev, "failed to open track file.\n"); ... }
    /* kernel_read 读历史校准数据；power_supply_get_property(CAPACITY=37)
     * 读当前容量；把容量/电压/温度写回文件。
     * 常数：1000（百分比放大）、1830/5399（电压/温度补偿曲线点） */
}
```

行为：持久化电池容量校准数据（跨重启保持电量显示准确），文件路径
`/mnt/vendor/battery/calibration_data/.battery_file`。

### cm_set_fast_charge_setting（0x8620670）

快充参数设置入口，写 charger_manager 结构的快充档位字段后调用
`cm_set_main_charger_current` / `cm_adjust_fast_charge_voltage`，与第 2 节逻辑一致。

## 7. 补全结论

原厂 charger-manager 补丁的完整功能：

| 功能 | 触发 | 行为 |
| --- | --- | --- |
| 快充切换 | 快充适配器 | 9V/12V 电压、电流档位、双充 |
| UVLO 保护 | 电压 <7.663V 且电量 ≤4% | 强制关机 |
| 容量跟踪 | 定时 | 写 `/mnt/vendor/battery/calibration_data/.battery_file` |
| 看门狗 | 定时 | 喂充电器 watchdog |
| JEITA | 温度 | 标准 charger-manager 已有 |

UVLO 的 4% 关机逻辑对电池保护有价值，但 zdc 的 PMIC/charger-manager 已有低电关机路径；
容量跟踪文件是厂商校准数据，非必需。均不移植，记录供后续需要时实现。

### cm_set_fast_charge_setting 补充（0x8620670）

```c
psy = power_supply_get_by_name("...");
power_supply_set_property(psy, 3, &val);   /* 属性 3 = 快充档位/状态 */
power_supply_put(psy);
/* 快充状态变化时通知用户空间（Android 电源 UI） */
strncmp(name, "fast_charge", ...); strncpy(uevent_env, ...);
kobject_uevent(&psy->dev.kobj, KOBJ_CHANGE);
```

同时通过 `kobject_uevent(KOBJ_CHANGE)` 向用户空间广播快充状态，`is_polling_required`
判断是否轮询模式。这是快充 UI 显示的数据通道。
