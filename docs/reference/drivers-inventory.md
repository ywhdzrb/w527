# W527 原厂镜像驱动清单与逆向进度

> 2026-12-29 更新：本文是 4.14 原厂镜像的驱动清单与逆向记录。5.10 移植已把这些驱动（含 mir3da/hx3918/as1509/eta6947/AFE 等）内建并补齐 i2c2/PMIC/传感器/USB/SIPC/显示等节点与配置，2026-12-20 已真机启动、12-24 驱动收口；当前状态以 `docs/history/qemu-log.md` 第三十/三十一轮、`docs/history/boot-5.10-audit.md` 顶部状态与 `docs/guides/realdevice-5.10.md` 为准。

数据来源：

| 来源 | 内容 |
| --- | --- |
| 原厂 boot 镜像 Image | vmlinux-to-elf 恢复符号表，86,141 个符号（`/tmp/opencode/vmlinux_prod.elf`） |
| 原厂源码树 `~/ldwj/w527/kernel` | 2025-11-06 完整构建，1,131 个驱动对象文件，带 debug_info vmlinux |
| 设备 DTB 备份 `~/ldwj/w527/root/notes/dtb_real.dtb` | 硬件节点（I2C 地址、GPIO、compatible） |
| vendor 分区备份 `/mnt/usb/data/W527-root/partitions/vendor.bin` | 传感器/指纹/触摸 HAL，确认用户态与内核的接口 |
| 自制内核 `~/ldwj/zdc-kernel` | 当前运行内核，对比基准 |

## 一、总览

- 原厂镜像注册 **939 个 initcall**（level 0-7），其中 level 6（device_initcall）648 个，是驱动注册主体。
- 原厂树编译 **1,131 个驱动对象**（不含 built-in.o），自制内核 1,168 个。
- 两版内核符号差集：原厂有、自制无共 **6,074 个符号**，剔除版本/内联噪音后，实际缺少的驱动功能集中在 8 个组件（见第四节）。
- 原厂源码树不等于镜像构建：镜像里多出 `eta6947`、`mir3da`、`hx3918`、`cst7xx` 等（原厂树 Makefile 未编或源码已删），这些只能从镜像二进制逆向。

## 二、用户功能与驱动的对应关系

传感器 HAL（`vendor/lib64/hw/sensors.ums312.so`）的接口决定驱动必须提供什么：

| 用户功能 | HAL 访问方式 | 需要的驱动 | 当前状态 |
| --- | --- | --- | --- |
| 触摸 | `/dev/input` event | hyn 92xx（CST9217） | 老驱动可用，新驱动已移植待刷机 |
| 加速度/计步 | `/dev/input`（"ST Dw 3-axis Accelerometer"）+ `/sys/class/xr-gsensor/device/` | mir3da | **缺失** |
| 心率 | `/sys/class/hrdrv/hx3605_heartrate/heartrate` | hx3918 | **缺失** |
| 血氧 | `/sys/class/hrdrv/hx3605_heartrate/spo2_enable` | hx3918 | **缺失** |
| 血压 | `/sys/class/hrdrv/hx3605_heartrate/blood` | hx3918 | **缺失** |
| 指纹 | `/dev/madev0`（SPI 桥）+ HAL 协议 | madev（已重写） | 可用，读图数据待解 |
| 摄像头抽拉/旋转 | `/dev/och1970` + input F7/F8/F3/F4 | as1509（已重写） | 可用 |
| 充电 | power_supply + `/sys/class/power_supply` | eta6947 | 可用（开源版替代） |
| 掌压熄屏 | input KEY_POWER + PhoneWindowManager palm 逻辑 | 原厂在 hyn 新驱动/系统层，未定位 | 驱动侧已回退 |

已确认：无 mir3da/hx3918 驱动时，HAL 仍会启动并列出传感器（`sensorservice` 列表来自 HAL 静态表），但 sysfs 节点不存在，心率/血氧/加速度数据读不到。

## 三、硬件驱动清单（原厂镜像编译对象）

### input（50）

acecad, aiptek, evdev, ff-core, ff-memless, gpio_axis, gpio_event, gpio_input, gpio_keys, gpio_matrix, gpio_output, gtco, hanwang, headset_notifier, **hyn_core, hyn_cst226se, hyn_cst3240, hyn_cst36xxes, hyn_cst3xx, hyn_cst66xx, hyn_cst76xx, hyn_cst840u, hyn_cst92xx, hyn_fs_node, hyn_gesture, hyn_i2c, hyn_prox, hyn_spi, hyn_tool, hyn_ts_ext, hynitron_touch**, input, input-compat, input-core, input-leds, input-mt, kbtab, keychord, keycombo, keyreset, libps2, mousedev, och1970, of_touchscreen, sc27xx-vibra, serio, slot_hub, uinput, virtual_touch, xpad

### iio（9）

**da217**, industrialio, industrialio-buffer, industrialio-core, industrialio-event, industrialio-trigger, inkern, kfifo_buf, sc27xx_adc

### power（8）

charger-manager, fan54015-charger, power_supply, power_supply_core, power_supply_leds, power_supply_sysfs, sc27xx-poweroff, sc27xx_fuel_gauge

### misc（51）

agdsp_access, audio-pipe, audio-sipc, audio-smsg, audio_dsp_dump, audio_mem, audio_sblock, bufring, gnss_common_ctl, gnss_dbg, gnss_dump, gnss_pmnotify_ctl, loopcheck, marlin, mcdt_hw, mem_pd_mgr, memory_state_time, rdc_debug, reset, reset_test, sdio_int, sdiohal_common, sdiohal_ctl, sdiohal_if, sdiohal_main, sdiohal_rx, sdiohal_tx, slp_mgr, slp_sdio, slp_test, sprd_audcp_boot, sprd_audcp_dvfs, sprd_jpg, sprd_jpg_common, sprd_vsp, sprd_vsp_pw_domain, sysfs, uid_sys_stats, vsp_common, vsp_isr_func, wcn_boot, wcn_bus, wcn_ca_trusty, wcn_dump, wcn_log, wcn_misc, wcn_op, wcn_parn_parser, wcn_procfs, wcn_slp, wcn_txrx

### net（23）

Space, bsd_comp, dummy, fixed_phy, libphy, loopback, mdio-boardinfo, mdio_bus, mdio_device, phy, phy-c45, phy-core, phy_device, ppp_async, ppp_deflate, ppp_generic, ppp_mppe, pppoe, pppox, pptp, slhc, swphy, tun

### mmc（21）

block, bus, core, debugfs, host, mmc, mmc_block, mmc_core, mmc_ops, pwrseq, queue, sd, sd_ops, sdio, sdio_bus, sdio_cis, sdio_io, sdio_irq, sdio_ops, slot-gpio, sprd-sdhcr11

### usb（90）

buffer, bus, cdc-acm, class-dual-role, common, composite, config, configfs, core, devices, devio, driver, ehci-hcd, ehci-platform, endpoint, epautoconf, f_accessory, f_audio_source, f_fs, f_hid, f_mass_storage, f_midi, f_mtp, f_ptp, f_rndis, f_serial, f_vserial, file, functions, generic, hcd, hub, initializers, libcomposite, message, musb_core, musb_debugfs, musb_gadget, musb_gadget_ep0, musb_hdrc, musb_host, musb_sprd, musb_trace, musb_virthub, notify, of, ohci-hcd, ohci-platform, option_ms, otg-wakelock, phy, phy-sprd-sharkl5, port, protocol, quirks, rndis, scsiglue, sierra_ms, sprd_musbhsdma, storage_common, sysfs, trace, transport, typec, typec_ucsi, u_ether, u_f, u_serial, ucsi, udc-core, urb, usb, usb-common, usb-serial, usb-storage, usb_f_accessory, usb_f_audio_source, usb_f_fs, usb_f_hid, usb_f_mass_storage, usb_f_midi, usb_f_mtp, usb_f_ptp, usb_f_rndis, usb_f_serial, usb_f_vser, usbcore, usbserial, usbstring, usual-tables

### spi（5）

spi, spi-bitbang, spi-sprd, spi-sprd-adi, spidev

### i2c（9）

i2c-algo-bit, i2c-boardinfo, i2c-core, i2c-core-base, i2c-core-of, i2c-core-smbus, i2c-dev, i2c-sprd, i2c-sprd-hw

### gpio / pinctrl / regulator / thermal / leds / rtc / watchdog

- **gpio**（9）: devres, gpio-eic-sprd, gpio-pmic-eic-sprd, gpio-sprd, gpiolib, gpiolib-devprop, gpiolib-legacy, gpiolib-of, gpiolib-sysfs
- **pinctrl**（8）: core, devicetree, pinconf, pinconf-generic, pinctrl-sprd, pinctrl-sprd-sharkl5, pinctrl-utils, pinmux
- **regulator**（9）: core, devres, dummy, fixed-helper, helpers, of_regulator, sc2703-lcd-regulator, sc2703-regulator, sc2730-regulator
- **thermal**（15）: of-thermal, power_allocator, sc27xx_tsensor_thermal, sprd_cluster0_thm, sprd_cluster1_thm, sprd_cpu_cooling, sprd_cpu_device, sprd_soc_thm, sprd_thermal, sprd_thm_comm, thermal-generic-adc, thermal_core, thermal_helpers, thermal_sys, thermal_sysfs
- **leds**（4）: led-class, led-core, led-triggers, ledtrig-pattern
- **rtc**（10）: class, hctosys, interface, rtc-core, rtc-dev, rtc-lib, rtc-proc, rtc-sc27xx, rtc-sysfs, systohc
- **watchdog**（6）: pretimeout_panic, sprd_wdt, watchdog, watchdog_core, watchdog_dev, watchdog_pretimeout

### 其他子系统规模

media(125), gpu(119), hid(84), base(46), soc(32), clk(22), md(20), tty(20), scsi(19), staging(16), devfreq(15), cpufreq(11), of(11), hwtracing(10), dma-buf(8), nvmem(8), cpuidle(7), edac(7), trusty(6), block(5), clocksource(5), irqchip(5), char(4), crypto(4), dma(4), mfd(3), pwm(3), virtio(3), android(2), dax(2), firmware(2), hwspinlock(2), perf(2), phy(2), ras(2), amba(1), cpuhotplug(1), pci(1), reset(1)

## 四、镜像独有驱动的逆向状态

原厂镜像符号表里有、原厂源码树里找不到源码的驱动（闭源或已从源码树删除）：

| 驱动 | 硬件 | 节点/接口 | 函数数 | 状态 |
| --- | --- | --- | --- | --- |
| as1509 | 摄像头抽拉/旋转 hall，I2C2 0x19 | `/dev/och1970`、input F7/F8/F3/F4 | 20 | 已完成，`drivers/och-driver/as1509.c` |
| mas | 指纹，SPI2 | `/dev/madev0` | 25 | SPI 桥完成，读图数据待解 |
| hx3918 | 心率/血氧/血压，I2C2 0x44 | `/sys/class/hrdrv/hx3605_heartrate/*` | 86+算法 72 | 骨架已写（`zdc-kernel/drivers/misc/hx3918.c`），编译通过，算法待移植 |
| mir3da | 加速度/计步，I2C2 0x26 | input "accelerometer"/"step_counter" + `/sys/class/xr-gsensor` | 81 | 已用 da217.c 重写并补齐 HAL 接口，编译通过 |
| eta6947 | 充电 IC，I2C4 0x6a | power_supply | 19 | 开源版替代可用，高级接口缺失 |
| cst7xx / cst8xxT | 触摸芯片变体 | input | 15/15 | 源码树有 cst8xxT.c（已加编），cst7xx.c 缺失（W527 不用） |
| dw_hyn 扩展 | 触摸定制 sysfs | `/sys/devices/virtual/dw-tp/` | 7 | 待逆向 |
| cm 充电管理 | eta6947 配套 | `cm-chargers = "eta6947_charger"` | 12 | 待分析 |
| map_user | 未知 | 未知 | 11 | 待分析 |
| sprd_debuglog | 调试日志 | debugfs | 72 | 可选 |

### 4.1 已完成的移植

- **hyn 新架构触摸驱动**（原厂树 `hyn_core.c` + `hyn_lib/` + `hyn_chips/`，V2.23 20251104）：已替换自制内核里的老版 hynitron 驱动，编译通过，待刷机验证。新驱动带原厂 palm/gesture/prox 框架（`HYN_GESTURE_EN=0`、`HYN_PROX_TYEP=0` 与原厂一致）、ESD、固件升级、sysfs 全套。与老驱动的差异：中断/报点/手势/固件的实现全部换成原厂逻辑。
- **da217/mir3da**（`drivers/iio/accel/da217.c` 重写）：input "accelerometer"（±2048mg）+ "step_counter"（0~65535）+ class `xr-gsensor`/`device`（gsensor、enable、scsensor、delay、gsensorname）。寄存器：0x00 控制、0x01 CHIP_ID=0x13、0x02~0x07 XYZ、0x0D 计步块、0x11 模式。
- **dw_hyn**（`drivers/input/misc/dw_hyn.c` 新建）：class `dw-tp` + device `device` + 属性 `hyn_gesture_mode`（rw）、`hyn_gesture_2click`（rw）、`tpname`（ro）。行为按原厂 dw_hyn_dev_init 重定位表恢复（原厂直接写 hyn_ts_data 字段，这里用模块全局变量）。
- **map_user**（`drivers/misc/map_user.c` 新建）：misc `/dev/map_user`，ioctl `0xc0186f18`（结构 `{u64 phy_addr; u64 reserved; u64 size;}`），mmap 用 `vm_iomap_memory` 映射物理内存。原厂用于厂商服务访问共享内存。
- **hx3918 骨架**（`drivers/misc/hx3918.c`）：chip id 0x00=0x27、软复位 0x01、FIFO 0x40/0x41/0x3D；input "hx3918"（ABS_RX/RY/RZ + REL_X/Y/Z）；misc `/dev/ty_heartrate`；class `hrdrv`＋device `hx3605_heartrate`＋attrs（heartrate/blood/wear_status/set_mode/heartrate_enable/spo2_enable/factory_test/hx3918_test）。已从镜像反汇编提取 49 条心率初始化寄存器序列（0x16~0xFB，含厂商 0xF0~0xFB 区），FIFO 按 3 字节/样本解析、0x3D 清 FIFO，心率算法为简化估计（原厂 tyhx 算法库待移植）。
- **as1509**（hall）：按原厂镜像反汇编重写，四位置判断 + input 键 + ioctl。
- **madev**（指纹 SPI 桥）：按原厂 mas 驱动反汇编重写。

### 4.2 逆向结论（剩余项）

**eta6947 充电器：无需逆向**。zdc 的 `drivers/power/supply/eta6947-charger.c`（1370 行，ZeroDreamCat 维护）已包含 prod 的全部功能：`get_current`、`set_termina_vol`、`set_current`、OTG、watchdog、usb 属性。符号表差异只是编译内联（源码在 504/285 行），不是功能缺失。

**cm 快充补丁：硬件不支持，不移植**。反汇编 `cm_fast_charge_disable` 确认是 9V/12V 快充状态机（`cm_adjust_fast_charge_voltage(cm, 5000000uV)`、双充 `cm_enable_second_charger`、快充开关缓存在 charger_manager 结构 +0x139/+0x84）。W527 充电为 5V/1A，无快充 IC，这些补丁不会生效。zdc 的 charger-manager 核心（monitor/notify/suspend/jeita）与原厂树完全一致。

**sprd_debuglog：TEE 依赖，不可实现**。`debug_driver_probe` 调用 `sprd_sip_svc_get_handle()`（TrustZone SIP SVC），读取安全固件日志，属于安全监控通道，非硬件驱动。

### 4.2.1 用户态验证状态（合成波形/查表，不依赖设备）

| 算法 | 测试脚本 | 结果 |
| --- | --- | --- |
| hx3918 心率（基线+IIR+峰值+插值） | reverse/test_hx3918_alg.py | 7/7 通过，0 误差 |
| hx3918 血氧（R 值 + 校准曲线） | reverse/test_spo2_alg.py | 8/8 通过（±2%） |
| 血压年龄表 + cm UVLO | reverse/test_bp_uvlo.py | 15/15 + 7/7 通过 |

运行方式：`python3 reverse/test_hx3918_alg.py` 等，无需设备。

**hx3918 算法：完整逆向报告已产出**（`~/ldwj/w527/docs/reference/reverse/tyhx-algorithm.md`）。原厂 `tyhx_hrs_alg` 是 27,776 字节单函数（6950 条汇编，纯整数定点），处理流程已逐段恢复：

1. 三通道 12 位归一化（`>>4`）
2. 4 点样本历史 + 去毛刺（突变 20000 沿用历史值）
3. 自适应基线 DC 跟踪（AC 突变 20000 时校正基线）
4. 超限检测（50000，计数上限 10，超 4 次且 count>320 置不良 50）
5. 三通道滤波历史初始化（count==9）
6. AC 历史 15 元素移位（count>25 且 count%3==0）
7. 每秒任务：`tyhx_check_living_std` + 5 秒滑动平均（+0xfb0）
8. `tyhx_motion_pedometer` 三通道计步
9. **两级 IIR 带通**：`y1 = ac - ((-109*y1_1 + 51*y1_2)>>6)`，`y2 = y1 - ((-83*y2_1 + 42*y2_2)>>6)`
10. 缓冲归一化（`-1024` 后分 0xff/0x1ff/0x2ff/0x3ff 截断）
11. `tyhx_hrm_snr` 双通道功率比（归一化移位阈值 16960）
12. 6 点窗口峰值检测（±3 容差，峰值位置 +0xf46）
13. 结果状态机（预热 400 样本 = 16 秒，状态 0 无效 / 1 有效 / 2 无结果，佩戴 +0xf68）

驱动已加入与原厂同系数的 IIR 带通（0x85f70d8/0x85f71d0 段），峰值检测与状态机按上述结构实现。

### 4.3 无需处理

- 原厂有而自制无的配置项：inline crypto（已用软件 fscrypt 绕过）、sprd_power、sysdump、wcn_utils（调试）。
- 硬件未装：light sensor（原厂也无）、地磁（DTB 无节点）。
- 版本差异：ext4/f2fs 厂商补丁、nl80211 新函数、perf/trace 细节。

## 四.3 驱动覆盖证明（initcall 对比）

原厂镜像 938 个 initcall 与自制内核 964 个对比，**仅 12 个缺失，且全部已覆盖**：

| 缺失 initcall | 处理 |
| --- | --- |
| as1509_i2c_init | 已重写（drivers/och-driver/as1509.c） |
| eta6947_init | 开源版替代（eta6947-charger.c） |
| hx3918_heartrate_init | 已重写（drivers/misc/hx3918.c） |
| mas_init | 已重写（drivers/misc/madev.c） |
| mir3da_init | 已重写（drivers/iio/accel/da217.c） |
| sprd_debuglog_driver_init | 接口分析（TEE 依赖） |
| cpu_feature_match_AES/SHA1/SHA2_init | CPU 加密特性，配置差异非驱动 |
| sprd_systimer_init | zdc 用 SPRD_TIMER 替代 |
| sysdump_sysctl_init | 崩溃转储，非硬件驱动 |
| wcn_init_debugfs | WiFi debugfs，调试用 |

其余 926 个 initcall 在自制内核中都有对应实现。硬件驱动层面无遗漏。

### 4.3.1 hx3918 sysfs 属性对齐

从镜像 `hx3918_attr_list`（0x8a1dfb8）重定位表恢复原厂 7 个属性，与我驱动对比：

| 原厂属性 | 原厂权限 | 驱动状态 |
| --- | --- | --- |
| heartrate | rw（写 1 启动测量/写 0 停止） | 已对齐为 rw |
| spo2_enable | rw | 一致 |
| blood | rw | 已对齐（rw） |
| wear_status | rw | 一致 |
| set_mode | rw | 一致 |
| hx3918_test | rw | 一致 |
| factory_test | rw | 一致 |

原厂 heartrate 的 store（0x85efe8c）写状态字段 +1624 并调用 `hx3918_init` / `hx3918_hrs_disable`，
是心率测量开关；驱动已按此实现（写 1 初始化并调度，写 0 取消）。

## 四.4 运行时验证（内核 #64，boot-drv12）

设备实机验证通过（2026-12-14，远程控制通道）：

| 驱动 | 验证内容 | 结果 |
| --- | --- | --- |
| hyn 92xx 触摸 | input event3 有 ABS_MT 事件，压力/坐标正常 | 通过 |
| da217 加速度 | input event4 三轴数据（±2048 范围） | 通过 |
| da217 计步 | `/sys/class/xr-gsensor/device/scsensor` 可读 | 通过 |
| hx3918 心率 | `/sys/class/hrdrv/hx3605_heartrate/` 全属性，input "hx3918" | 通过（未佩戴时 0） |
| dw_hyn | `/sys/devices/virtual/dw-tp/device/`（tpname=hyn_ts） | 通过 |
| map_user | `/dev/map_user`（boot-drv11 改为直接注册） | 通过 |
| as1509 / madev | `/dev/och1970`、`/dev/madev0` | 通过 |
| 显示背光 | DSI 0x51 亮度命令生效（修复 is_enabled 拦截） | 通过 |

发现并修复的两个运行时问题：

1. **亮度调节无效**：`sprd_backlight_set_brightness` 检查 `panel->is_enabled`，开机时面板由 bootloader 点亮、内核 DRM 未走 enable 流程，标志一直 false → 亮度命令全部被拒绝。修复：去掉该检查（仅打印日志后继续发送）。
2. **HYN 触摸日志刷屏**：`HYN_ENTER()` 无条件 printk(KERN_ERR)，每次触摸中断打印。修复：改为空宏。

## 五、证据位置

- 镜像符号（持久备份）：`~/ldwj/w527/reverse/vmlinux_prod.elf`
- 符号差集：`~/ldwj/w527/reverse/s_missing.txt`、`s_prod_only.txt`
- 驱动对象清单：`~/ldwj/w527/reverse/drv_orig.txt`、`drv_zdc.txt`
- DTB 反编译：`~/ldwj/w527/reverse/dtb_real.dts`
- 传感器 HAL：`~/ldwj/w527/reverse/sensors_hal.so`
- 反汇编片段：`~/ldwj/w527/reverse/hx_probe.asm`、`mir3da_probe.asm`、`mir3da_work.asm`
- 原厂源码树：`~/ldwj/w527/kernel/drivers/`
- 已重写驱动：`~/ldwj/w527/drivers/och-driver/`
- 4.14 内核镜像：设备当前运行 `root/images/boot-root-414-104.img`（#104，升级 KernelSU，2026-12-29 远程刷入）；上一版 `boot-root-414-103.img`（#103，含 KVM）；驱动迭代期的 `boot-drv*.img` 已清理
