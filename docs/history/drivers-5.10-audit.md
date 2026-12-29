# 原厂 4.14 驱动与 5.10 移植驱动逆向对账

> **最新状态（2026-12-29）**：本文正文是 2026-12-18 对 **full28** 的静态对账记录，保留原貌。
> 2026-12-20 5.10 已走 UEFI 路线在真机启动到桌面，2026-12-24 驱动移植收口（`kernel-5.10`
> `w527-full32` commit `c3ae69308`；`patches/kernel-5.10.patch` 1125 文件 / 15.99 MB，
> sha256 `89c0c3e8…`），2026-12-25 设备刷回 4.14 #103（KVM），12-29 升级 KernelSU 后重编
> 并刷入 #104，5.10 真机验证暂停。详见 `docs/history/qemu-log.md` 第三十/三十一轮与
> `docs/guides/realdevice-5.10.md`。

日期：2026-12-18

对账对象：

| 集合 | 位置 | 说明 |
| --- | --- | --- |
| 原厂 boot Image | `root/notes/kernel.img` → `reverse/vmlinux_prod.elf` | 88,525 个符号（kallsyms 恢复），4.14 原厂镜像 |
| 原厂 vendor 模块 | `/mnt/usb/data/W527-root/partitions/vendor.bin` 的 `/lib/modules/*.ko` | 15 个 `.ko`，均为 `4.14.98 SMP preempt mod_unload modversions aarch64` |
| 4.14 源码参考 | `kernel/`（kaliroko/w527-universal-kernel 快照） | 1,016 个 `drivers/` 对象；带该 fork 自己的后期改动 |
| 4.14 运行内核参考 | `~/ldwj/zdc-kernel`（#66/#67） | `drivers/4.14-display/` 等 5.10 移植来源 |
| 移植后内核 | `kernel-5.10/` + `qemu/config-5.10-w527-full28` | AOSP common android13-5.10 + `patches/kernel-5.10.patch`；`drivers/built-in.a` 2,322 个对象 |

5.10 的若干驱动并不是从 `kernel/` 拷来的，而是取自运行中的 `zdc-kernel`。逐文件与两棵 4.14 树比对，`diff` 行数明显更接近 `zdc-kernel` 的有 9 个文件：

```text
drivers/gpu/drm/sprd/sprd_panel.c        factory vs 5.10 914 行，zdc vs 5.10 22 行
drivers/gpu/drm/sprd/sprd_dpu.c          factory 197，zdc 2
drivers/gpu/drm/sprd/sprd_dpu.h          factory 53，zdc 3
drivers/gpu/drm/sprd/sysfs/sysfs_panel.c factory 109，zdc 0
drivers/gpu/drm/sprd/dpu/dpu_r3p0.c      factory 39，zdc 0
drivers/gpu/drm/sprd/dpu/dpu_lite_r2p0.c factory 37，zdc 0
drivers/iio/accel/da217.c                factory 291，zdc 0
drivers/power/supply/sc27xx_fuel_gauge.c factory 57，zdc 0
drivers/wcn/bluetooth/driver/tty-sdio/tty.c factory 448，zdc 8
```

所以“原厂树 vs 5.10”的文件差异里，大部分是 4.14 fork 差异或 4.14→5.10 内核 API 变化；真正需要核对的是**功能性的变体数据、模块版本和私有实现**。下面按这个口径对账。

## 后续修复状态（2026-12-18，full32）

### 第三十一轮驱动移植收口（2026-12-24）

对照 4.14 `zdc-kernel`（#92，commit `a9a6ccc8c` 加工作树驱动改动，83 文件）逐项核对：

| 项 | 5.10 处理 |
| --- | --- |
| zdc 最新提交/工作树驱动改动 | 已同步：`hx3918.c`（LED 校准 + vendor 频域心率，1370 行）、`da217.c`（EV_ABS 计步）、`hynitron/*`（手势/双点、cst92xx 手势门控）、`dw_hyn.c`、`madev.c`（延迟 SPI 读）、`sprdwcn/platform/{loopcheck,wcn_boot}.c`（重试 3 次 + suspend 停起） |
| 4.14 启用但 5.10 缺的驱动 | 已移植：`i2c-sprd-hw.c`（`I2C_SPRD_HW`）、`sc2703-regulator.c`/`sc2703-lcd-regulator.c`（`REGULATOR_SC2703`，适配 5.10 `config->ena_gpiod`）、`fan54015-charger.c`（`CHARGER_FAN54015`） |
| 4.14 启用而 5.10 关闭的已有驱动 | 已打开：`DRM_SPRD_GSP`、`HID_KEYTOUCH`、`HID_MULTITOUCH`；`SPRD_SHARKL5_USB2_PHY` 对应 5.10 的 `USB_SPRD_PHY=y`（`phy-sprd-sharkl5.c`） |
| 4.14 启用的非驱动项/调试项 | 不移植：`SPRD_MEM_OVERLAY_CHECK`（mm 调试检查，真机配置未开防 reserved-memory 重叠误 panic）、`bigfill.c`/`psdump.c`（4.14 侧调试 5.10 ramoops 黑匣子的临时工具）；`soc/sprd/debug/*`、`sprd_ptm.c`、`sprd_memdisk.c` 在 4.14 `.config` 为 `SPRD_DEBUG=n`/`SPRD_MEMDISK=n` 未编入 |
| 5.10 显示路径收尾 | `i2c-sprd.c` runtime PM 中断防护（消除 `SETCRTC` 时 `sprd_i2c_isr` synchronous external abort）与超时清中断；`sprd_dsi.c` 删除首次 `encoder_enable` 跳过；待真机验证（`sprd_drm.bringup=1`） |

配置：`realdevice/kernel-5.10.config`（sha256 `51101620…`）与 `qemu/config-5.10-qemu`
（sha256 `da1891fd…`）同步新增 6 项；内核 commit `c3ae69308`，补丁 1125 文件 / 15.99 MB（sha256 `89c0c3e8…`）。

> 本文正文是 2026-12-18 对 **full28** 的静态对账记录，保留原貌；P0/P1 缺陷已在
> full29 修复，剩余驱动/软件缺口已在 full30 全部移植或确认原厂未启用（见下方
> full30 表）。历史配置快照 `qemu/config-5.10-w527-*` 与 .bak 备份已从工作区清理，
> 当前统一配置为 `qemu/config-5.10-qemu`。

| 审计项 | full28 问题 | 当前状态（full29） |
| --- | --- | --- |
| 3.1 P0 ADI | 缺 sharkl5 变体，slave offset/window/mask/WDT 寄存器错 | 换回 4.14 完整 `spi-sprd-adi.c`：`sharkl5_data`（slave offset 0x20000、窗口 8K、17-bit 地址掩码、wdt base 0x40/rst 0x1bac/en 0x1808/clk 0x1810），匹配 `sprd,sharkl5-adi` |
| 3.2 P0 MFD | `sc2730` 误用 `sc2731_data`（IRQ base 0x140/16） | 新增 `sc2730_data`（IRQ base 0x80、10 个 IRQ、charger_det 0x1ba0）并绑定 `sprd,sc2730`；同时删除 EARLYLOG/kmsg_dump 调试打印 |
| 3.3 P1 poweroff | 写 sc2731 寄存器 0xc2c/0xdf0/BIT(3) | 换回 4.14 变体数据驱动：sc2730 用 0x1820/0x1a48/BIT(2)（并含 sc2721/sc2731） |
| 3.4 P1 振动 | sc2730 用 sc2731 位域 BIT(9)/BIT(8)/GENMASK(13,12) | 换回 4.14 变体数据驱动：sc2730 用 BIT(14)/BIT(13)/0 |
| 3.5 P1 LED | 4.14 变体寄存器表缺失（0x1808/0x1810 + BIT(12) 清 PD） | 换回 4.14 `leds-sc27xx-bltc.c`（含 sc2730/sc2731/sc2721 变体数据） |
| 3.6 P1 PWM | DTS 时钟名与 5.10 驱动不匹配导致 -ENODEV | DTS 改为 `enable0/pwm0...` 4 组时钟并指定 parent `ext_26m`；驱动补 `PWM_PAT_LOW/HIGH=0xffff` 写；probe 可通过 |
| 四 vendor 模块 | CPP 用 r6p0、FD 用 fd2.0、WCN trusty stub | CPP 换回 `lite_r5p0`、FD 换回 `fd1.0`（与 4.14 源码逐字节一致，编进 5.10 栈）；恢复 4.14 真实 `wcn_ca_trusty.c`（Trusty TIPC 校验） |
| 其他 | eMMC 缺原厂 HS400ES/ADMA 属性 | sdio@71400000 补 `mmc-hs400-enhanced-strobe`、`mmc-sleep-awake`、`sprd,sdio-adma`、`voltage-ranges` |
| 遗留（full29） | WCN 3 函数/FM 2 回调、mmdvfs、pvrsrvkm 构建差异 | full29 时 WCN 3 函数与 FM 2 回调在 4.14 源码树中没有实现（原厂模块专有）、mmdvfs 71 函数未移植；**ful30 已从原厂 `.ko` 反汇编还原/完成移植，见下一表** |

full29 产物：`boot-5.10-full29.img` sha256 `c5ec4a7b…`（Image `6ccf74b6…`）、
`5.10-sp9863a-1h10-full29.dtb` `f950ad27…`、`5.10-dtb-p31-full29.img` `49013707…`、
`vendor-5.10-full29.img` `6a59e9de…`（FEC roots=2）、`qemu/config-5.10-qemu`
sha256 `d1413c43…`。QEMU 回归见 `docs/history/qemu-log.md` 第二十六轮。

### full30 补齐（2026-12-18）

| full30 审计项 | full29 状态 | 当前状态（full30） |
| --- | --- | --- |
| WCN 缺失函数 | 原厂模块专有，4.14/5.10 源码无实现 | 从 `sprdwl_ng.ko` 反汇编还原 `sprdwl_enable_miracast`（`WIFI_CMD_MIRACAST=82`，命令 0x52，1 字节负载）、`sprdwl_set_miracast`（16 字节 `android_wifi_priv_cmd`，type==5 取 +4 u32）、`sprdwl_defrag_recover`（按 `sta_lut_index` 清 skb 队列）；`sprdwl_ioctl` 的 0x89f2（`SPRDWLGETSSID`）分支接 `sprdwl_set_miracast`，`sprdwl_cfg80211_set_rekey` 与 `sprdwl_report_disconnection` 调 `sprdwl_defrag_recover`（新增 spinlock） |
| FM 回调 | 缺 `fm_rx_cback`/`fm_tx_cback` | 从 `sprd_fm.ko` 反汇编还原并 `EXPORT_SYMBOL_GPL`（原厂在 `__ksymtab_gpl`）；5.10 `wake_lock_timeout` 等价为 wakelock 接口，CRC `75ce25ed`/`f948aec6` 与原厂逐位一致 |
| mmdvfs | 71 函数未移植 | 4.14 `r1p0` 21 个源文件移植到 `drivers/misc/sprd_camera/mmdvfs/`，`CONFIG_SPRD_MMDVFS=y`；适配 5.10 `scaling_min/max_freq`、OPP 必需（mmsys 无 OPP 时动态占位）、`get_cur_freq` 输出；原厂 DTB/DTBO 无 `sprd,hwdvfs-*` 节点，真机不会 probe |
| devfreq/APSYS | 未移植 | `drivers/devfreq/apsys`（DPU/VSP/VDSP/sys 共 10 对象）、`sprd_scene_governor`、`sprd_dfs_auto_drv`、`SPRD_HW_DEVICE_DVFS_CP` 移植并启用（`DEVFREQ_GOV_SPRD_SCENE`/`DEVFREQ_SPRD_AUTO_DFS`/`SPRD_APSYS_DVFS_DEVFREQ`/`SPRD_HW_DEVICE_DVFS_CP=y`）；DFS 改动态 OPP 后注册；DTS 补 `apsys-dvfs`/`scene-frequency`/`dvfs_pubcp`/`dvfs_wtlcp` |
| DMC / Modem / PMIC | 未移植 | `SPRD_DMC_DRV`（proc_ops 适配、去重复 iounmap）、`SPRD_IQ`（修 `sprd_iq_remove` vbase 判空反向并停 `iq_thread`）、`SPRD_SIP_FW`、`SPRD_PMIC_SYSCON` 移植并启用；DTS 补 `dmc-mpu`（原始数组）/`dmc-controller`/`sprd-iq`；`sprd_sip_svc_init` 仅根 compatible 含 `sprd,` 前缀时执行 SMC（避免 QEMU 无 EL3 触发未定义指令 panic） |
| 调试/产测 | 未移植 | `SPRD_AUTOTEST`（core/gpio/pinctrl/otg）、`SPRD_SYSDUMP`+`SPRD_MINI_SYSDUMP`（`ns_to_kernel_old_timeval`/`ktime_get_real_ts64`/`rtc_time64_to_tm`/`proc_ops`/`shash_desc` 适配，`sprd_crash_notes` 改名避开 5.10 kexec 全局 `crash_notes`）、`SPRD_MODEM_DEBUG`+`SPRD_MIPI_LOG_R5P0`（debug_log core/sysfs/serdes/sharkl5）移植并启用 |
| USB / MUSB | `USB_SPRD_OFFLOAD` 关闭 | `musb_host.c` 的 `musb_offload_*`、urb_enqueue offload 判定、`hc_driver` offload_config/set_offload_mode 与 `hcd.h` 字段移植；`sound/usb` 展讯 offload 定制（card.c kcontrols、endpoint start/stop `offload_config`、pcm find_format sync 过滤、usbaudio.h 字段）移植；`USB_SPRD_OFFLOAD=y`、`SND_USB_AUDIO=y` |
| USB gadget | MTP/PTP/vser/gser 缺失 | `f_mtp`/`f_ptp`/`f_vserial` 与 `f_serial` gser 定制、configfs `bcdDevice=0xffff`/`acc_disconnect` 修复、`composite.c` OS string 回退移植；`USB_CONFIGFS(+UEVENT/SERIAL/F_FS/RNDIS/MASS_STORAGE/F_ACC/AUDIO_SRC/MIDI/MTP/PTP/VSERIAL)=y`；`make_vendor_510.sh` 清理 vendor rc 中原厂 4.14 ko 的 insmod 行（保留 pvrsrvkm.ko）；`f_vserial` 的 `CONFIG_SPRD_IQ` 分支未启用（5.10 无 `in_iqmode` 提供者） |
| IMS bridge | 未移植 | `net/ims_bridge/` 7 对象移植（`proc_create_net_data/single` per-net proc、5.10 nf_conntrack API、`flowi*_to_flowi_common`、const 修复）；原厂 `esp4.c` 的 `imsbr_esp_update_esphs` 与 ESP 发送 seq 同步移植并导出到 `include/net/esp.h`；启用 `SPRD_IMS_BRIDGE(+TEST)`、`XFRM_USER/SUB_POLICY/STATISTICS/INTERFACE`、`INET/INET6_{AH,ESP,IPCOMP,ESPINTCP}` |
| mem overlay 检查 | 未移植 | `SPRD_MEM_OVERLAY_CHECK` 加入 `mm/memblock.c`（`memblock_add_range` 向 reserved 添加时与已有 reserved 重叠即 panic）与 `mm/Kconfig`（depends ARCH_SPRD default y），开关两态编译通过 |
| 配置对齐 | 多项原厂 =y 缺失/差异 | `DEFAULT_SECURITY_SELINUX`（替换 DAC）、`HARDENED_USERCOPY`、`PANIC_ON_OOPS`/`PANIC_TIMEOUT=5`/`BOOTPARAM_SOFTLOCKUP_PANIC`、`DM_CRYPT`/`DM_DEFAULT_KEY`、`EXFAT_FS`、`GPIO_SYSFS`/`INPUT_UINPUT`/`HIDRAW`、IPv6 netfilter 全套与 IPv4 REJECT/LOG/addrtype、BRIDGE/VETH/MACVLAN/tc ingress/basic、crypto 算法（MD5/CMAC/CCM/DES/SHA512 等）与 USER_API 内建、`CFG80211_CERTIFICATION_ONUS=y` + `CFG80211_REQUIRE_SIGNED_REGDB=n`（允许非签名 regdb） |
| TRUSTY_FIQ | 未移植 | 确认原厂 4.14 亦未编译：`drivers/trusty/Makefile` 无 `trusty-fiq*.o` 条目，原厂 `.config` 只是 Kconfig 残留，原厂 4.14 `System.map`/vmlinux/Image 中 `trusty_fiq`/`fiq_glue_register` 均为 0 符号；5.10 保留 `trusty-fiq.h`，不是实际功能缺口 |
| 相机电源域空指针 | — | `mmsys_pw_domain_r6p0.c` 的 `check_drv_init()` 在 `pw_info` 为空时仍继续解引用、`sprd_cam_domain_disable()` 失败未返回；QEMU 无 camera 电源域节点时打开 sensor 触发 Oops（开启 `PANIC_ON_OOPS` 后 panic）。已修为空即返回并补 `-ENODEV`，重编后 QEMU 不再 panic，`sysdump` panic notifier 也在触发时验证生效 |
| SPRD_EFUSE / USB2 PHY | 原厂 =y 但 5.10 符号不同 | `SPRD_EFUSE` 的 `ap_efuse` 节点在原厂 DTB 为 disabled，5.10 已用 `SPRD_CACHE_EFUSE=y` 覆盖；USB2 PHY 5.10 用 `CONFIG_USB_SPRD_PHY=y`（`phy-sprd-sharkl5.c`） |
| 仍未解决/未验证 | — | `mmdvfs`、DPU/VSP/VDSP DVFS 真机无对应 DTS 节点不会 probe；`sprdwl` miracast/defrag 原函数无锁（5.10 加锁保护）；`pvrsrvkm` 与原厂模块构建差异仍在；真机全部未刷机验证（设备离线） |

full30 产物：`boot-5.10-full30.img` 36700160B sha256 `b729b0f4…`（Image 33087496B
sha256 `34ec0488…`）、`5.10-sp9863a-1h10-full30.dtb` 102485B `995548bf…`、
`5.10-dtb-p31-full30.img` 8388608B `4ab399ad…`、`vendor-5.10-full30.img`
419430400B `a2e37f8c…`（FEC roots=2；`pvrsrvkm.ko` 1856328B sha256 `4bab9b42…`）、
`qemu/config-5.10-qemu` sha256 `679a67ec…`。QEMU 回归见 `docs/history/qemu-log.md` 第二十七轮。

### full31 遗留清零（2026-12-18）

| full31 遗留项 | full30 状态 | 当前状态（full31） |
| --- | --- | --- |
| pvrsrvkm 与原厂构建差异 | `FEATURE_PVR_DVFS=0`、多 `gPVRPowerAlawysOn` parm、无 `sprd_gpu_devfreq` tracepoint、内核无 tracing | 构建启用 `FEATURE_PVR_DVFS=1` → 编译 `pvr_dvfs_device.c`（devfreq/OPP：`devfreq_target`/`devfreq_cur_freq`/`devfreq_get_dev_status`/`InitDVFS`）；删除 `gPVRPowerAlawysOn` module_param（modinfo 仅剩 `gPVRDebugLevel`，与原厂 stock 一致）；内核对齐原厂 tracing 配置（`FTRACE/TRACING/EVENT_TRACING/TRACEPOINTS/ENABLE_DEFAULT_TRACERS=y`，关闭 KPROBES/UPROBES），`sprd_init.c` 编出原厂同名 `sprd_gpu_devfreq` tracepoint（5.10 13 符号 vs 原厂 12，多出新 tracepoint API 的 `__traceiter_*`/`__SCK__`）；新 ko 1,964,760B sha256 `6de12052…`。剩余为原厂 527/idh 分支源码差异（旧 common_rgx*_bridge/rgxray 调试桥、`PVR_RI_DEBUG` 旧命名、`PDVFSProcessCoreClkRateChange` 旧接口），不影响 GPU 功能与 devfreq 接口 |
| FM_DUMP_DATA | 默认关闭，与原厂模块含 dump_buf 不一致 | `fmdrv_main.c` 开启 `#define FM_DUMP_DATA`，`fm_rx_cback`/`fm_tx_cback` 的 dump_buf 路径与原厂一致；目录编译 0 error/warning |
| f_vserial `SPRD_IQ` 分支 | full29 时未启用 `SPRD_IQ` | full30 已启用 `CONFIG_SPRD_IQ=y`，f_vserial 的 `in_iqmode()`/`kernel_vser_register_callback`/`vser_iq_write` 分支已编入（vmlinux 符号齐全），原厂 `sprd_iq.c` 也未导出 `in_iqmode`（内建解析） |
| DPU/VSP DVFS 与 mmdvfs DTS 节点 | 真机 DTS 无节点，驱动不会 probe | 5.10 DTS 补 `dpu-dvfs`（`sprd,hwdvfs-dpu-sharkl5`，OPP 153/192/256/307/384MHz，work/idle=3/1）与 `vsp-dvfs`（`sprd,hwdvfs-vsp-sharkl5`，OPP 256/307/384MHz，work/idle=384/256MHz），以及 7 个 camera IP 节点（isp/cpp/jpg/fd/mtx/dcam-if/dcam-axi，sharkl5 `work-index-def` 与 OPP）和 `mmsys-dvfs`（`sprd,topdvfs_controller = <&topdvfs_controller>` + 可选 sys dvfs 属性显式 0）；`SUPPORT_SWDVFS` 未定义故无需 clocks 属性；QEMU 用 virt DTB 不受影响 |
| SPRD sysfrt/syst timer | 4.14 源码无驱动，仅 defconfig 与 DTS 节点 | 5.10 DTS 补 `aon_sysfrt: timer@32040000`（`sprd,sysfrt-timer`，`clocks=<&ext_32k>`）与 `aon_systimer: timer@322e0000`（`sprd,syst-timer`）；确认 `timer-sprd.c` 只匹配 `sprd,sharkl5-timer`/`sprd,sharkl5-suspend-timer`（原厂 4.14 亦然），两节点是原厂 DT 硬件描述、无驱动，不是功能缺口 |
| 真机验证 | 设备离线未刷 | 仍离线（`adb` 无设备、`rc.py` `[watch offline]`），full31 全部镜像未刷真机；无软件侧未决项 |

full31 产物：`boot-5.10-full31.img` 36700160B sha256 `902ccea6…`（Image 36276232B
sha256 `ee6b85e2…`）、`5.10-sp9863a-1h10-full31.dtb` 104316B `3612e573…`、
`5.10-dtb-p31-full31.img` 8388608B `30407029…`、`vendor-5.10-full31.img`
419430400B `d3e80ab5…`（FEC roots=2；`pvrsrvkm.ko` 1964760B sha256 `6de12052…`）、
`qemu/config-5.10-qemu` sha256 `693f5d58…`。QEMU 回归见 `docs/history/qemu-log.md` 第二十八轮。

### full32 深度审计修复（2026-12-18）

| full32 审计发现 | 处理 |
| --- | --- |
| pinctrl 驱动重复注册 / 依赖修复 | 5.10 同时编译 `pinctrl-sprd-sc9860.c` 与 `pinctrl-sprd-sharkl5.c`，两者都以 `sprd-pinctrl` 注册 platform_driver；sc9860 先注册导致 sharkl5（真机 DTS compatible `sprd,sharkl5-pinctrl`）被 driver core 拒绝（QEMU 日志 `Error: Driver 'sprd-pinctrl' is already registered, aborting...`）。关闭 `CONFIG_PINCTRL_SPRD_SC9860` 后又发现 5.10 hidden `PINCTRL_SPRD` 仅由 SC9860 select，导致 SHARKL5 也被 Kconfig 移除（built-in.a 空）；已把 `PINCTRL_SPRD_SHARKL5` 改为 `select PINCTRL_SPRD`，vmlinux 确认 `sprd_pinctrl_driver`/`sprd,sharkl5-pinctrl` 编入且无 sc9860 |
| regulatory.db 固件缺失 | 原厂 4.14 用 `CFG80211_INTERNAL_REGDB` 内建频域表，5.10 无该选项且 vendor 无 `regulatory.db`（QEMU 日志 `Direct firmware load for regulatory.db failed with error -2`）。将 wireless-regdb 的 `regulatory.db`（4492B sha256 `31b14900eb290e98…`）放入 `kernel-5.10/firmware/regulatory.db`，配置 `CONFIG_EXTRA_FIRMWARE="regulatory.db"` + `CONFIG_EXTRA_FIRMWARE_DIR="firmware"` 编入内核（vmlinux `_fw_regulatory_db_bin` 符号确认）；顶层 `firmware/tools/regulatory.db` 留档；补丁用 `git diff --binary` 导出并验证可 apply 到干净 HEAD |
| SPRD_AUTOTEST_OTG 误启 | 原厂 4.14 `# CONFIG_SPRD_AUTOTEST_OTG is not set`，full30 误启导致 `failed to find otg node.`；关闭对齐原厂 |
| 配置残余缺口（原厂=y、5.10 未启） | 开启：`DM_VERITY_VERIFY_ROOTHASH_SIG`（select `SYSTEM_DATA_VERIFICATION`，对应原厂 `DM_VERITY_AVB`）、`NLS_UTF8`、`IPV6_MULTIPLE_TABLES`、`UHID`、`BRIDGE_NETFILTER`、`INET_DIAG_DESTROY`/`INET_UDP_DIAG`/`INET_RAW_DIAG`、`PM_WAKELOCKS`/`PM_AUTOSLEEP`、`THERMAL_WRITABLE_TRIPS`、`LEDS_TRIGGER_PATTERN`、`SPRD_EFUSE`、`CRYPTO_CTS`/`CRYPTO_XCBC`/`CRYPTO_LZ4`/`CRYPTO_LZO`、`TCP_MD5SIG`、`IPV6_TUNNEL`/`IPV6_VTI`/`IPV6_SIT`、`IP_NF_ARPFILTER`/`IP_NF_ARP_MANGLE`、`IPV6_ROUTE_INFO`、`NETFILTER_XT_MATCH_QUOTA2(_LOG)`、`NETFILTER_XT_TARGET_CONNSECMARK`、`SPI_BITBANG`、`NETFILTER_XT_TARGET_CT/IDLETIMER/MARK/CONNMARK/NFLOG/NFQUEUE/REDIRECT/TCPMSS/TPROXY`、`NETFILTER_XT_MATCH_MARK/CONNMARK/SOCKET/OWNER/BPF/STATISTIC/STRING/QUOTA/CONNLIMIT/HASHLIMIT/HELPER/IPRANGE/MULTIPORT/COMMENT` 等、`NF_CONNTRACK_SIP/FTP/MARK`、`NF_CT_NETLINK`、`NETFILTER_NETLINK_LOG/QUEUE`、`IP_NF_RAW` 等。为使 Image 不超 35MiB boot 分区，未自启用 5.10 `MEDIA_SUPPORT`（会默认拉入整套 V4L2/media core，W527 展讯 camera 不依赖）以及 `L2TP/PPP/PPPOE`、arptables/security 表、冷门 xt match/helper（TEE/CLASSIFY/SECMARK/ESP/IPCOMP/SCTP/ECN/H323/AMANDA/SANE/NETBIOS/IRC/PPTP/TFTP 等） |
| Image 超 boot 分区 | MEDIA_SUPPORT 等开启后 -O2 Image 增至 37,304,328B 超过 35MiB boot 分区（36,700,160B）。对齐原厂 4.14 启用 `CONFIG_CC_OPTIMIZE_FOR_SIZE=y`（-Os），并在此基础上恢复全部原厂功能配置（见下），最终 Image 35,248,136B，`make_boot.sh` 成功且 `avbtool verify_image` 通过（余量 ~1.45MB） |
| 第二批次功能缺口（152 差异筛出） | 追加开启：`ZRAM`/`ZSMALLOC`/`ZBUD`（原厂 zram swap）、`IP_ADVANCED_ROUTER`/`IP_MULTIPLE_TABLES`（Android 策略路由必需）、`IPV6_SUBTREES`/`ROUTER_PREF`/`OPTIMISTIC_DAD`、`SW_SYNC`、`SOFTLOCKUP_DETECTOR`/`DETECT_HUNG_TASK`、`ARMV8_DEPRECATED`/`SWP_EMULATION`、`DM_UEVENT`、`RELAY`、`ENCRYPTED_KEYS`、`USB_HIDDEV`、`NL80211_TESTMODE`、`CFG80211_REG_CELLULAR_HINTS`、`NETFILTER_XT_MATCH_QUOTA2`、`NET_SCH_HTB`/`NET_CLS_U32`/`NET_CLS_FW`/`NET_EMATCH`/`NET_IPGRE_DEMUX`/`NET_IPVTI`、`CRC_CCITT`、`NLS_ASCII`/`MSDOS_FS`、`QUOTA_NETLINK_INTERFACE`、`UID_SYS_STATS`、`CLEANCACHE`、`CRYPTO_CRYPTD`/`CRYPTO_ENGINE`；并在 -Os 空间允许下恢复 `MEDIA_SUPPORT`、`L2TP`/`PPP`/`PPPOE`、arptables/security 表、冷门 xt match/helper、`WATCHDOG_PRETIMEOUT_GOV`、`CRYPTO_DEV_VIRTIO`/`MD4`/`TWOFISH` 等原厂项（仅保留 SCHED_DEBUG/SLUB_STATS/F2FS_CHECK_FS/RANDOMIZE_BASE 等调试/性能项与无硬件 HID/红外/游戏手柄驱动未启；`SPRD_AUDIO_SAUDIO` 原厂亦 n、触摸 DTS `hyn,92xx` 由 `TOUCHSCREEN_HYNITRON_TS` 驱动匹配 + `DW_HYN_TP` sysfs、加速度计由重写 `da217` 替代 mir3da，均核实编入） |
| GSI 首启 userdata 兼容 | 5.10 DTS `/firmware/android/fstab` 的 `data`/`data_ext4` 条目增加 `formattable` 标志（`wait,check,formattable,fileencryption=aes-256-xts,...`），配合 Android 12 `fs_mgr_do_format` 在旧加密 userdata 挂载失败时自动格式化（真机首次刷入 full32 需重刷更新后的 DTB/p31，哈希见下） |
| pvrsrvkm CRC/-Os | 配置变更后 `pvrsrvkm.mod.o` 按新 `Module.symvers` 重编且继承 -Os，ko 1,888,640B sha256 `e35d4fd8…`（重新打包入 vendor full32） |
| 补丁与文档 | `patches/kernel-5.10.patch` 1101 文件 / 16MB（含二进制 `firmware/regulatory.db`），与 `kernel-5.10` 本地分支 `w527-full32`（commit `d93a26be5`）一致，在基线 `9536d991b` worktree `git apply --check` 通过；全仓 Markdown lint 0 error；当前产物哈希与文档一致；工作区整理后构建产物已清理（`.config` 保留） |
| QEMU 启动审计 | full31 串口日志 0 内核 Oops/panic/WARNING（user 态 GSI sepolicy unknown-class 告警属 permissive 环境）；上述 pinctrl/regulatory/otg 日志问题已修；设备仍离线（adb 无设备、`rc.py [watch offline]`） |

full32 产物：`boot-5.10-full32.img` 36700160B sha256 `5d7f25f2…`（Image 35248136B
sha256 `5b1968ec…`）、`5.10-sp9863a-1h10-full32.dtb` 104340B `b9faa43a…`、
`5.10-dtb-p31-full32.img` 8388608B `dfe8c74a…`、`vendor-5.10-full32.img`
419430400B `8b20d23b…`（FEC roots=2；`pvrsrvkm.ko` 1888640B `e35d4fd8…`）、
`qemu/config-5.10-qemu` sha256 `8476d4f9…`、`firmware/tools/regulatory.db` 4492B
sha256 `31b14900eb290e98…`。QEMU 回归见 `docs/history/qemu-log.md` 第二十九轮。

## 一、结论摘要

1. 文件覆盖完整：5.10 的 782 个驱动补丁文件里，452 个与 4.14 原厂树逐字节相同，190 个有改动，140 个是原厂树 `drivers/` 下没有的新增文件（其中 128 个来自 `kernel/modules/common/camera/`，6 个来自 zdc-kernel 重写驱动，其余 6 个为 5.10 基线/新增文件）。相机、触摸、传感器、音频、WCN、PMIC、显示、USB、GPU 都有 5.10 实现。
2. 发现 **2 个启动/基础通信级缺陷（P0）**和 **4 个功能级缺陷（P1）**，都是“5.10 基线驱动只加了 compatible，没有同步原厂 SoC/PMIC 变体数据”（`docs/history/boot-5.10-audit.md` 的 2.9 节在 full27/28 补了 compatible/节点，但变体数据没有跟着补）：
   - `drivers/spi/spi-sprd-adi.c`：缺 sharkl5 变体，PMIC 的 ADI 地址偏移、窗口、地址掩码和看门狗/复位寄存器全按 sc9860 走，PMIC 寄存器读写会失败；
   - `drivers/mfd/sprd-sc27xx-spi.c`：`sprd,sc2730` 映射到 `sc2731_data`，PMIC 中断基址从 0x80/10 变成 0x140/16；
   - `drivers/power/reset/sc27xx-poweroff.c`：sc2730 仍写 sc2731 的 0xc2c/0xdf0/BIT(3)，原厂 sc2730 是 0x1820/0x1a48/BIT(2)；
   - `drivers/input/misc/sc27xx-vibra.c`：sc2730 仍用 sc2731 的位定义（BIT(9)/BIT(8)/GENMASK(13,12)），原厂 sc2730 是 BIT(14)/BIT(13)/0；
   - `drivers/leds/leds-sc27xx-bltc.c`：sc2730 仍用 sc2731 的寄存器表 0xc08/0xc18/0xebc，原厂 sc2730 是 0x1808/0x1810/0 加 BIT(12) 清 PD（注：原厂 4.14 config 未编译该驱动，5.10 打开了配置和 compatible）；
   - `drivers/pwm/pwm-sprd.c`：5.10 驱动要求 `"enable0"/"pwm0"` 等时钟名，DTS 仍是原厂的 `"clk_parent"/"clk_pwm0"/"clk_pwm0_eb"` 等，探测直接返回 `-ENODEV`（注：原厂 base DT 的 pwm 节点是 disabled，5.10 改成 okay 才触发）。
3. 原厂 vendor 模块与 5.10 内建驱动逐函数对账：
   - `sprd_camera.ko`（565 个函数符号）、`sprd_sensor.ko`、`sprd_flash_drv.ko`、`flash_ic_ocp8137.ko`、`flash_ic_sc2703.ko` 的源码/符号在 5.10 内建栈里都有对应（相机模块内嵌 64 个 `.c` 路径，除自动生成的 `sprd_camera.mod.c` 外 63 个全部能在 5.10 `drivers/misc/sprd_camera/` 找到，未匹配的函数符号基本都是 static 内联/编译器产物）；
   - **`sprd_cpp.ko` 版本不对**：模块符号集合对应 4.14 源码 `cpp/lite_r5p0`（22 个非 init/exit 符号全部命中；`lite_r4p0` 少 4 个逻辑函数，加 init/exit 共 6 个符号不命中），5.10 用的却是 `lite_r6p0`（24 个模块符号里 6 个逻辑函数在 r6p0 源码中已改名/不存在）；
   - **`sprd_fd.ko` 版本疑点**：原厂模块的日志串是 fd1.0 无 `pr_fmt` 前缀的格式（没有 `fd_core: %d %d %s :` / `fd_drv: %d %d %s :`、没有 `fd is used` / `hw fd device node has been opened`），5.10 的 `fd/` 目录与 fd2.0 逐字节相同；
   - `sprdwl_ng.ko` 的 355 个函数中 350 个在 5.10 有同名符号，缺失的 `sprdwl_enable_miracast`、`sprdwl_set_miracast`、`sprdwl_defrag_recover` 在 5.10 和 4.14 源码树里都找不到实现；
   - `sprdbt_tty.ko` 基本对齐；`sprd_fm.ko` 主体齐全，少两个原厂导出回调 `fm_rx_cback`/`fm_tx_cback`；
   - `mmdvfs.ko` 的 71 个函数完全没移植，但原厂 base DTB/DTBO 里没有匹配它的 `sprd,hwdvfs-*` 节点（只有 `sprd,hwdvfs-apsys-sharkl5`），只有 `camera.rc` 里仍保留 `insmod mmdvfs.ko`，是否真被使用需要真机确认；
   - `pvrsrvkm.ko` 5.10 由 DDK 源码重编，函数符号 1,816 个，和原厂 1,935 个只有 1,594 个同名，5.10 模块多出 `gPVRPowerAlawysOn`/`gPVRCurFreq` 参数；源码/构建配置与原厂模块不是同一构建，需要真机验证 GPU。
4. 5.10 里仍然缺失、但对启动不致命的原厂功能：APSYS/mm DVFS（`drivers/devfreq/apsys/*`、`sprd_scene_governor`、`sprd_dfs_auto_drv`，原厂 DT 有 `sprd,hwdvfs-apsys-sharkl5`）、DMC 驱动、modem DVFS/IQ、SPRD SIP SVC、PMIC syscon debug、autotest、sysdump/debug_log 系列。这些多是性能/调试/测试/Modem 功能；5.10 DTS 中大多没有对应节点，不会 probe，但功能也没有。

## 二、文件与对象级统计

### 2.1 补丁文件来源

`patches/kernel-5.10.patch` 共 965 个 `diff --git` 条目。

| 范围 | 条目 | 说明 |
| --- | --- | --- |
| `drivers/` | 792 | 782 个最终文件存在；10 个是删除 5.10 基线中的旧 ION 文件 |
| `sound/soc/sprd/` | 90 | 63 相同、22 改动、5 删除（旧 `sprd-mcdt.*`、`sprd-pcm-compress.c`、`sprd-pcm-dma.*`，这些在 4.14 也没有编入） |
| 其余 | 83 | `include/`、`arch/arm64/boot/dts/`、`kernel/power/` 等 |

782 个最终驱动文件的来源：

| 来源 | 数量 |
| --- | --- |
| 与 4.14 `kernel/<path>` 逐字节相同 | 452 |
| 与 4.14 `kernel/<path>` 不同 | 190 |
| 4.14 `kernel/drivers/` 无同路径文件 | 140 |

140 个“新文件”包含 128 个在 `kernel/modules/common/camera/` 下有同名文件的相机/ISP/CPP/FD/flash/CSI 文件、6 个 zdc-kernel 重写驱动（`as1509.c`、`dw_hyn.c`、`hx3918.c`、`madev.c`、`map_user.c` 与 `hynitron/LICENSE`），其余 6 个为 `gpu/drm/sprd/ion.h`、`sprd_camera/cam_compat.h`、`sprd_camera/flash/Kbuild`、`sprd_camera/flash/Makefile`、`mmc/host/sdhci-sprd.c`、`thermal/gov_power_allocator.c`。

### 2.2 对象与 initcall

原厂 `kernel/` 树 `drivers/` 下 1,016 个对象，5.10 `drivers/built-in.a` 里 2,322 个对象，同路径相交 643 个；其余 373 个缺失路径绝大多数是 5.10 上游对象改名/拆分（DRM、HID、USB gadget、netfilter 等）或未启用（Android 9 专用 LMK/uid_sys_stats、PPP、media RC、HID 等），不能直接当功能缺口。

按与 W527 外设相关的 242 个 4.14 驱动对象过滤，39 个在 5.10 没有同路径对象，归类见第七节。

原厂 Image 可解析出 914 个 initcall 函数名，5.10 `System.map` 有 1,393 个。SPRD 相关缺失 initcall 28 个，其中可解释的替换有：

| 原厂 initcall | 5.10 对应 |
| --- | --- |
| `as1509_i2c_init` | `as1509_i2c_driver_init` |
| `hx3918_heartrate_init` | `hx3918_driver_init` |
| `eta6947_init` | `eta6947_charger_driver_init` |
| `mir3da_init` | `da217_driver_init` |
| `sc2703_regulator_driver_init` | `sc2730_regulator_driver_init` |
| `sprd_sdhc_driver_init` | `sdhci_sprd_driver_init` |
| `sprd_drm_driver_init` / `sprd_panel_driver_init` | 同名存在 |

其余是第七节的 DSP/DVFS/DMC/调试驱动缺口，加上 `usb_audio_driver_init`、`audio_sourcemod_init`（USB audio 未启用）和 `sprd_systimer_init`（已知未移植）。

### 2.3 关键组件对象统计

对象取自 4.14 构建树与 5.10 `drivers/built-in.a`；same/mod 为同路径对象对应源码的内容对比。

| 目录 | 4.14 对象 | 5.10 对象 | 同路径 | same | mod | 4.14 有 5.10 无 |
| --- | --- | --- | --- | --- | --- | --- |
| `drivers/gpu/drm/sprd` | 58 | 58 | 58 | 44 | 14 | 0 |
| `drivers/input/touchscreen/hynitron` | 17 | 17 | 16 | 16 | 0 | 1 |
| `drivers/misc/sprd_audio` | 10 | 10 | 10 | 8 | 2 | 0 |
| `drivers/misc/sprd_vsp` | 4 | 4 | 4 | 3 | 1 | 0 |
| `drivers/misc/sprd_jpg` | 2 | 2 | 2 | 2 | 0 | 0 |
| `drivers/misc/sprdwcn` | 33 | 31 | 31 | 18 | 13 | 2 |
| `drivers/soc/sprd` | 32 | 24 | 24 | 16 | 8 | 8 |
| `drivers/usb/musb` | 10 | 9 | 8 | 0 | 8 | 2 |
| `drivers/power/supply` | 7 | 11 | 5 | 0 | 5 | 2 |
| `drivers/thermal` | 15 | 33 | 12 | 6 | 6 | 3 |
| `drivers/cpufreq` | 11 | 26 | 11 | 3 | 8 | 0 |
| `drivers/cpuhotplug` | 1 | 1 | 1 | 0 | 1 | 0 |
| `drivers/clk/sprd` | 8 | 7 | 7 | 7 | 0 | 1 |
| `drivers/pinctrl/sprd` | 2 | 3 | 2 | 1 | 1 | 0 |
| `drivers/i2c/busses` | 2 | 22 | 1 | 0 | 1 | 1 |
| `drivers/spi` | 5 | 20 | 4 | 0 | 4 | 1 |
| `drivers/gpio` | 9 | 27 | 6 | 1 | 5 | 3 |
| `drivers/rtc` | 10 | 20 | 4 | 0 | 4 | 6 |
| `drivers/watchdog` | 6 | 12 | 3 | 0 | 3 | 3 |
| `drivers/iio` | 9 | 10 | 8 | 1 | 7 | 1 |
| `drivers/nvmem` | 8 | 10 | 3 | 0 | 3 | 5 |
| `drivers/staging/sprd` | 7 | 2 | 2 | 1 | 1 | 5 |
| `drivers/devfreq` | 15 | 3 | 3 | 1 | 2 | 12 |
| `drivers/firmware` | 2 | 39 | 0 | 0 | 0 | 2 |
| `drivers/mfd` | 3 | 21 | 3 | 0 | 3 | 0 |
| `drivers/dma` | 4 | 28 | 4 | 1 | 3 | 0 |
| `drivers/hwspinlock` | 2 | 3 | 2 | 0 | 2 | 0 |
| `drivers/tty/serial` | 3 | 34 | 3 | 0 | 3 | 0 |

`mod` 里有大量是 4.14→5.10 内核 API 适配（`class_create` 返回值、`timer_setup`、wakeup_source、`drm_panel_init` 等），不代表功能被删。

## 三、P0/P1 缺陷详情

### 3.1 P0：ADI 驱动缺少 sharkl5/SC2730 变体

`kernel-5.10/drivers/spi/spi-sprd-adi.c` 是 5.10 上游 sc9860 驱动，补丁只加了 compatible（552–559 行）：

```c
{ .compatible = "sprd,sc9860-adi", },
{ .compatible = "sprd,sharkl5-adi", },
```

它没有 `of_device_get_match_data()`，也没有 4.14 的 `sprd_adi_variant_data`。两边的差异是实质性的：

| 项 | 4.14 `kernel/drivers/spi/spi-sprd-adi.c` | 5.10 |
| --- | --- | --- |
| 变体数据 | `sharkl5_data`（147–153 行），match 带 `.data = &sharkl5_data`（605–606 行） | 无 |
| slave offset | sharkl5 用 `ADI_15BIT_SLAVE_OFFSET = 0x20000`，`slave_pbase = res->start + data->slave_offset`（535 行） | `ADI_SLAVE_OFFSET = 0x8000`（58、489–490 行） |
| 窗口 | `ADI_SLAVE_ADDR_SIZE = SZ_8K`（57 行） | `SZ_4K`（57 行） |
| 地址掩码 | `REG_ADDR_LOW_MASK = GENMASK(16, 0)`，回读地址右移 2（71、258 行） | `GENMASK(11, 0)`，无右移（70、215 行） |
| SC2730 看门狗/复位 | `SC2730_WDT_BASE 0x40`、`SC2730_RST_STATUS 0x1bac`、`SC2730_MODULE_EN 0x1808`、`SC2730_CLK_EN 0x1810` | 仍用 sc9860 的 `0x80/0xee8/0xc08/0xc18`（84–91、326–402 行） |

原厂 Image 的 `sharkl5_data`（符号地址 `0xffffff8009080838`）按 u32 读出为 `{0x20000, 0x1bac, 0x40, 0x1808, 0x1810}`；`sprd_adi_of_match` 中的 sharkl5 表项 data 指针经重定位解析也指向该结构。

后果：

- 5.10 DTS 的 PMIC 子节点 `power-controller@1800`、`poweroff@1820`、`vibrator@1b90`、`tsensor@1b34`、`hw_reset@1bc0` 的寄存器都在 0x1000 以上（见 `kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dts` 的 121、1804、2941 行附近），`sprd_adi_check_paddr()` 会因 `paddr > slave_pbase + 0x1000` 返回 `-EINVAL`；
- 低于 0x1000 的 PMIC 子设备（`adc@504`、`fgu@c00`、`typec@380`、`rtc@200`、`led-controller@180` 等）读写也会落到错误的 slave offset 和错误的地址掩码上。

这是 5.10 full28 目前最容易在真机第一屏就阻断启动的问题，QEMU 不实例化这颗 PMIC，测不出来。

### 3.2 P0：PMIC MFD 把 sc2730 映射成 sc2731 的数据

`kernel-5.10/drivers/mfd/sprd-sc27xx-spi.c:251-254`：

```c
static const struct of_device_id sprd_pmic_match[] = {
    { .compatible = "sprd,sc2731", .data = &sc2731_data },
    { .compatible = "sprd,sc2730", .data = &sc2731_data },
    {},
};
```

4.14 驱动和原厂镜像都有 `sc2730_data = { .irq_base = 0x80, .num_irqs = 10 }`（`kernel/drivers/mfd/sprd-sc27xx-spi.c:28,57-59,254-255`），而 `sc2731_data` 是 `{0x140, 16}`。原厂镜像里 `sc2730_data` 的字节也直接读得到：

```text
ffffff80089da388 <sc2730_data>: 80 00 00 00 0a 00 00 00
ffffff80089da390 <sc2731_data>: 40 01 00 00 10 00 00 00
```

5.10 用 sc2731 的 `0x140` 作为 regmap IRQ 的 `status_base/mask_base`，所有 PMIC 子设备中断（EIC、FGU、ADC、typec、RTC 等）都挂到错误寄存器上。5.10 新增的 `sprd_pmic_detect_charger_type()` 还取 `sc2731_data.charger_det = 0xedc`；原厂 4.14 DTS 的 `sprd,sc27xx-syscon` 给出的 sc2730 充电检测地址是 `<0x1800 0x1ba0 0x1b98>` 中的 0x1ba0（函数本身在 5.10 里没有被任何驱动调用，但后续启用会踩坑）。

### 3.3 P1：poweroff 驱动写错 sc2730 寄存器

`kernel-5.10/drivers/power/reset/sc27xx-poweroff.c:15-20,50-54` 只有一套寄存器：

```c
#define SC27XX_PWR_PD_HW  0xc2c
#define SC27XX_SLP_CTRL   0xdf0
#define SC27XX_LDO_XTL_EN BIT(3)
```

4.14 按 PMIC 分变体（`kernel/drivers/power/reset/sc27xx-poweroff.c:15-25,69-78,103`）：

| 项 | sc2730 | 5.10 实际写入的是 sc2731 |
| --- | --- | --- |
| `PWR_PD_HW` | `0x1820` | `0xc2c` |
| `SLP_CTRL` | `0x1a48` | `0xdf0` |
| `LDO_XTL_EN` | `BIT(2)` | `BIT(3)` |

原厂 Image 中 `sc2730_data` 符号（`0xffffff8008a20918`）的字节为 `20 18 00 00 48 1a 00 00 04 00 00 00`，与 4.14 源一致；5.10 DTS `poweroff@1820` 节点绑定 `sprd,sc27xx-poweroff`/`sprd,sc2730-poweroff`（`sp9863a-1h10.dts:1804`），并命中 5.10 的无数据 `of_match`，所以真机 `poweroff` 下发会写错寄存器。

### 3.4 P1：振动马达 sc2730 位定义未同步

`kernel-5.10/drivers/input/misc/sc27xx-vibra.c:13-15` 只有 sc2731 位：

```c
#define CUR_DRV_CAL_SEL   GENMASK(13, 12)
#define SLP_LDOVIBR_PD_EN BIT(9)
#define LDO_VIBR_PD       BIT(8)
```

4.14 对 sc2730 使用 `SC2730_CUR_DRV_CAL_SEL = 0`、`SC2730_SLP_LDOVIBR_PD_EN = BIT(14)`、`SC2730_LDO_VIBR_PD = BIT(13)`（`kernel/drivers/input/misc/sc27xx-vibra.c:17-19,43-46`），由 match data 选择；原厂 Image 的 `sc2730_data`（`0xffffff800908fcd0`）按 u32 读出正是 `{0, 0x4000, 0x2000}`。5.10 `sc27xx-vibra.c:138` 只加了 `.compatible = "sprd,sc2730-vibrator"`，没有变体数据，探针拿到的仍是 sc2731 的位，振动 LDO/PD 控制会写到错位。

### 3.5 P1：BLTC LED sc2730 寄存器表未同步

`kernel-5.10/drivers/leds/leds-sc27xx-bltc.c:11-13,69-79` 对 sc2730 仍用 sc2731 的地址：

```c
#define SC27XX_MODULE_EN0  0xc08
#define SC27XX_CLK_EN0     0xc18
#define SC27XX_RGB_CTRL    0xebc
```

4.14 的 `sc2730_data`（`kernel/drivers/leds/leds-sc27xx-bltc.c:16-18,84-87,112-116`）是 `MODULE_EN0=0x1808`、`CLK_EN0=0x1810`、`RGB_CTRL=0`，其中 `RGB_CTRL=0` 走 `ctrl_base` 的 `SC2730_RGB_PD BIT(12)` 清零路径。5.10 `leds-sc27xx-bltc.c:343` 只加了 compatible `sprd,sc2730-bltc`，没有上述数据。LED/呼吸灯及充电灯控制会写错寄存器。

注意：从原厂 Image 提取的 stock config 是 `# CONFIG_LEDS_SC27XX_BLTC is not set`，原厂 Image 里也搜不到 `sprd,sc2730-bltc`；5.10 的 `.config:6265` 把它打开了，于是这个“只加 compatible”的驱动会在 5.10 上 probe 并写错 PMIC 寄存器。修复时应连同配置/节点一起决定：要么按 4.14 数据正确启用，要么保持原厂 4.14 的未启用状态。

### 3.6 P1：PWM 驱动与 DTS 时钟名不匹配

5.10 `drivers/pwm/pwm-sprd.c:46-51,219-236` 使用上游 ums512 风格的时钟名：

```c
static const char * const sprd_pwm_clks[] = {
    "enable0", "pwm0", "enable1", "pwm1",
    "enable2", "pwm2", "enable3", "pwm3",
};
```

5.10 DTS 的 `pwm@32260000`（`kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dts:2758-2766`）仍是原厂 4.14 的：

```dts
clock-names = "clk_parent", "clk_pwm0", "clk_pwm0_eb",
              "clk_pwm1", "clk_pwm1_eb", "clk_pwm2",
              "clk_pwm2_eb", "clk_pwm3", "clk_pwm3_eb";
```

`devm_clk_bulk_get()` 在 channel 0 找不到 `"enable0"` 返回 `-ENOENT`，循环 `break`，随后 `if (!i)` 打印 no available PWM channels 并返回 `-ENODEV`；PWM 控制器和 `pwm-backlight`（DT 里 `sprd_backlight`，`pwms = <&pwms 2 40000>`）都不会注册。原厂 4.14 base DTB 里 `pwm@32260000` 本身是 `status = "disabled"`（`reverse/dtb_real.dts:1737-1745`），5.10 DTS 改成 `status = "okay"` 后才触发 probe 失败。屏幕亮度主路径是 panel 的 `sprd_backlight`（DCS 0x51，见 `docs/reference/4.14-display.md`），不依赖 PWM，但该节点在 5.10 是死节点，且 4.14 驱动的 `PWM_PAT_LOW/HIGH`、`PWM_DIV` 等寄存器初始化在 5.10 驱动里没有对应。

### 3.7 其他同类检查

- `drivers/watchdog/sprd_wdt.c`、`drivers/rtc/rtc-sc27xx.c`、`drivers/hwspinlock/sprd_hwspinlock.c` 同样只补了 compatible，但原厂 4.14 这些驱动没有 sc2730/sharkl5 变体数据（寄存器表共用），5.10 与 4.14 的差异是 5.10 上游重构或删了兼容项，按静态对账不构成同类缺陷。
- `drivers/gpio/gpio-pmic-eic-sprd.c` 也补了 sc27xx-eic/sc2730-eic 两个匹配；该类硬件没有变体数据，DT 节点用 sc2730-eic 可以匹配。

## 四、原厂 vendor 模块对账

从 `vendor.bin` 导出的 15 个 `.ko` 位于 `vendor/lib/modules`（原厂 root 为 `/lib/modules`），模块函数符号用 `nm --defined-only` 取得，缺失项再和 5.10 源码文本对照。

| 模块 | 模块内函数 | 5.10 同名符号 | 源码/结论 |
| --- | --- | --- | --- |
| `sprd_camera.ko` | 565 | 511 | 缺 54 中 51 个在 5.10 相机源码里（static 被内联/改名），仅 `init_module`/`cleanup_module`/一个 `.isra...part` 不存在；模块内嵌 64 个 `.c` 路径，除 `sprd_camera.mod.c` 外 63 个全部能在 5.10 相机树找到；**完整** |
| `sprd_sensor.ko` | 60 | 57 | 缺 init/exit 与 `sprd_sensor_burst_write_common`（5.10 源码里只剩同名 pr_err 字符串，函数已被内联/合并）；源码 = `receiver_r2p1` + `sprd_sensor_core/drv`；**完整** |
| `sprd_cpp.ko` | 24 | 15 | 模块 match `lite_r5p0`（22 个非 init/exit 函数全部在 r5p0 源码里），`lite_r4p0` 少 4 个逻辑函数；5.10 `cpp/` 与 `lite_r6p0` 逐字节相同，r6p0 少下面 6 个逻辑函数：`convert_param_to_drv`、`sprd_scale_drv_free_mem`、`sprd_scale_slice_parm_set`、`sprd_scaledrv_dev_enable`、`sprd_scaledrv_start`、`sprd_scaledrv_stop`（`sprd_scaledrv_slice_param_check` 仍在源码中但被内联）；**版本错误，应回到 lite_r5p0** |
| `sprd_fd.ko` | 12（仅全局符号，局部可能已 strip） | 10 | 模块缺 init/exit；**版本疑点**：模块的日志字符串不含 fd2.0 的 `pr_fmt` 前缀（`fd_core: %d %d %s :`/`fd_drv: %d %d %s :`），也没有 fd2.0 的 `fd is used`/`hw fd device node has been opened`，5.10 的 `fd/` 与 `fd2.0` 逐字节相同；原厂模块更接近 `fd1.0` |
| `sprd_flash_drv.ko` | 6 | 4 | 缺 init/exit；**完整** |
| `flash_ic_ocp8137.ko` | 2 | 0 | 仅 init/exit（实际 probe 是 i2c_driver 宏生成）；5.10 `ocp8137` 完整 |
| `flash_ic_sc2703.ko` | 3 | 1 | 符号 `sc2703_torch_mode_ac_charge_switch` 在 5.10 `sc2703s_drv.c` 存在（描述同为 “Sprd Sc2703 Flash Driver”）；**完整** |
| `flash_ic_aw3642.ko` | 2 | 0 | 5.10 没有 aw3642 驱动；原厂 DTS/DTBO 无 flash 节点，设备上没有这个芯片节点，**未使用** |
| `sprdwl_ng.ko` | 355 | 350 | 缺 init/exit + `sprdwl_enable_miracast`/`sprdwl_set_miracast`/`sprdwl_defrag_recover`（这两个 miracast 和一个 defrag 函数在 5.10/4.14 树均无源码）；**Miracast/defrag 功能缺失** |
| `sprdbt_tty.ko` | 36 | 30 | 缺 init/exit、`mtty_rx_cb`/`mtty_tx_cb`/`hex_dump`（5.10 分成 `mtty_sdio_*`/`mtty_pcie_*`，`hex_dump` 在源码中），**基本对齐** |
| `sprd_fm.ko` | 89 | 82 | 缺 init/exit、3 个 static 内联函数（`dump_buf`/`rds_event_set`/`wifi_nvm_buf_operate`），以及 `fm_rx_cback`/`fm_tx_cback`（原厂导出符号，5.10 源码里只出现在注释中，其他厂商模块没有 import 它们）；主体功能完整 |
| `mmdvfs.ko` | 71 | 0 | 完整源码在 `kernel/modules/common/camera/mmdvfs/`，5.10 未移植；原厂 `camera.rc` 会 `insmod mmdvfs.ko`；但 base DTB/DTBO 无匹配的 `sprd,hwdvfs-*` 节点，待确认是否实际生效 |
| `pvrsrvkm.ko` | 1,935 | 1,816（重编） | 见下 |
| `cyttsp5_i2c_ts.ko` | 47 | 0 | 触摸芯片是 `hyn,92xx`（DTBO 中 `cyttsp5@24` 节点 `status = "disabled"`），**未使用** |
| `gpio_test.ko` | 2 | 0 | 产测模块，**不需要** |

`pvrsrvkm.ko`：原厂模块 1,935 个函数符号，5.10 从 DDK 源码重编后 1,816 个；1,594 个同名，原厂独有 341 个、新模块独有 222 个；原厂 modinfo 只有 `gPVRDebugLevel`，新模块多 `gPVRPowerAlawysOn`、`gPVRCurFreq` 两个模块参数。两边固件 BVNC 都是 22.102.54.38（原厂模块字符串），5.10 源码标注 1.11@5471373，但源码分支/构建配置与原厂模块不同，不能视为逐函数对齐；需要在真机验证 GPU，并在可行时把 DDK 配置改回原厂构建（或对照两边的 `pvrsrvkm` 功能表）。

`mmdvfs` 的源码虽然在 4.14 `kernel/modules/common/camera/mmdvfs` 里，但它依赖的 DT 节点在 `reverse/dtb_real.dts` 和 DTBO 反编译结果里都搜不到 `sprd,hwdvfs-*` 的匹配（只有 `sprd,hwdvfs-apsys-sharkl5` 属于 `devfreq/apsys`），因此不能仅凭 `camera.rc` 的 insmod 就认定它是必要功能；若原厂真机有额外的 overlay 提供这些节点，则 5.10 需要补驱动和节点。

## 五、显示、触摸、音频、相机等 5.10 源码核对

### 5.1 显示

`kernel-5.10/drivers/gpu/drm/sprd/` 的 58 个对象、源码与运行中的 4.14 树（`drivers/4.14-display/` 快照）只差 5.10 DRM API 适配：

- `sprd_panel.c` 24 行：`sprd_panel_get_modes(struct drm_panel *, struct drm_connector *)` 签名、删除 `mode->vrefresh` 字段赋值、`drm_panel_init()` 新签名、`drm_panel_add()` 返回值处理；
- `sprd_dsi.c` 10 行：`drm_panel_get_modes` 双参数、`drm_connector_attach_encoder`、`drm_bridge_attach(..., 0)`、`ioremap_nocache`→`ioremap`；
- `sprd_drm.c` 8 行：去掉 `DRIVER_PRIME`/`DRIVER_HAVE_IRQ`，`drm_dev_unref`→`drm_dev_put`；
- `sprd_panel.h`、`sprd_dsi.h`、`sprd_drm.h` 与 `drivers/4.14-display/` 逐字节相同。

注意：5.10 采用的是运行树 #66 的 panel/dpu 源码，不是 4.14 `kernel/` 树的原厂简单 panel 驱动（factory 的 `sprd_oled_set_brightness`/`sprd_panel_parse_lcddtb` 在 5.10 中不存在）。这是对 `docs/reference/4.14-display.md` 里亮屏时序结论的延续，行为应按 #66 核对，不能按 factory 树核对。

### 5.2 触摸

`hynitron` 目录 4.14 有 17 个对象，5.10 有 17 个，同路径 16 个源文件逐字节相同；`Makefile`/`hyn_core.h` 为 5.10 适配改动；原厂 `hynitron_touch` 老驱动（4.14 单独对象）未移植，5.10 仍用 `hyn_core` + `hyn_chips`/`hyn_lib` 新架构，DT 节点 `hyn,92xx` 位于 i2c2。原厂 vendor 的 `cyttsp5_i2c_ts.ko` 未启用，DTBO 里 cyttsp5 节点是 disabled，不需要移植。

### 5.3 相机、传感器、CPP、FD、flash

- `sprd_camera.ko` 内嵌源文件路径共 64 个（含自动生成的 `sprd_camera.mod.c`），其余 63 个在 5.10 `drivers/misc/sprd_camera/` 全部包含；`isp2.6/adpt/sharkl5` 与模块内嵌路径一致；
- `sprd_sensor.ko` 与 `sensor/csi2/sprd/receiver_r2p1` 对应，5.10 `sprd_sensor_core.c`/`sprd_sensor_drv.c` 的改动只是（同 zdc 源）`sprd_sensor_set_voltage`→`cam_sensor_set_voltage` 改名和 wakeup_source 指针 API；
- 5.10 的 `flash/ocp8137`、`flash/sc2703s` 与 4.14 源码逐字节相同；
- `sprd_cpp.ko` 与 `sprd_fd.ko` 的版本问题见第四节；
- `mmdvfs.ko` 未移植，见第四节。

### 5.4 音频

`sound/soc/sprd/` 的 15 个叶对象在 4.14 都有对应（4.14 对象表里另有 4 个 `snd-soc-*` 聚合对象，5.10 用 `built-in.a` 组织方式不同）；5.10 只删了 4.14 未编译的旧 `sprd-pcm-dma`/`sprd-pcm-compress`/`sprd-mcdt` 文件。`drivers/misc/sprd_audio` 10 个对象中 8 个源码相同、2 个（`audio_mem.c`、`audio-pipe.c`）是 5.10 API 适配；`sprd-vsp` 只改了 wakeup_source 指针化。音频链在源码级完整。

### 5.5 WCN

`sprdwcn`/`drivers/wcn` 里的 8 个 WCN 对象和源码大体来自 4.14（部分文件为 5.10 API 适配）；原厂 3 个 module 对账见第四节。需要单列：`wcn_ca_trusty.c` 在 5.10 被替换成 22 行 stub（`kernel-5.10/drivers/misc/sprdwcn/platform/wcn_ca_trusty.c:16-22`），`wcn_firmware_sec_verify()` 只打印 “trusty unavailable” 并返回 0，原厂通过 Trusty TIPC 做 WCN/GNSS 固件安全启动校验的路径被跳过。对启动是放行，对安全是降级；`camera`/`wcn` 的 Trusty 验证同理可查。

### 5.6 上游驱动替代（I2C/GPIO/SPI/串口/MMC）

| 驱动 | 5.10 状态 | 与原厂 4.14 差异 |
| --- | --- | --- |
| `i2c-sprd.c` | 未改基线（上游新版） | DT compatible 从 `sprd,sharkl5-i2c` 改为 `sprd,sc9860-i2c`（5.10 DTS 已改），上游增加 timeout/新 PM 处理；无功能缺口 |
| `gpio-sprd.c` | 未改基线（上游新版） | 5.10 DTS 使用 `sprd,sc9860-gpio`；5.10 已含 `SPRD_GPIO_IC` 清除，4.14 fork 反而没有；无缺口 |
| `spi-sprd.c` | 未改基线（上游新版，含 DMA） | DTS 用 `sprd,sc9860-spi`；新增 DMA 支持，无缺口 |
| `sprd_serial.c` | 未改基线（上游新版，含 DMA） | DTS 用 fallback `sprd,ums312-uart`/`sprd,sc9836-uart`，能匹配；无缺口 |
| `sdhci-sprd.c` | 补了 `sprd,sdhc-r11p1` 匹配（5.10 上游基线） | 替换 4.14 的 `sprd-sdhcr11.c`；DTS eMMC 改走 `sprd,sdhci-r11`，延迟属性改成 `sprd,phy-delay-mmc-*`。原厂 eMMC 节点的 `mmc-hs400-enhanced-strobe`、`sprd,hs400es-dly`、`sprd,sdio-adma`、`mmc-sleep-awake`、`voltage-ranges` 在 5.10 DTS 未保留；上游驱动虽支持 HS400ES，但 DT 没开，属于**性能/能力小幅降级** |

### 5.7 传感器重写驱动

`as1509.c`、`dw_hyn.c`、`hx3918.c`、`madev.c`、`map_user.c`、`da217.c` 与 `zdc-kernel` 中版本逐字节相同；对应的原厂闭源/镜像独有驱动是 as1509/mas/hx3918/mir3da，原厂 4.14 源码树里的 och1970/dw_hyn/map_user 是被替换对象。4.14 Image 的镜像独有驱动函数和 5.10 重写件的符号名本来就不一一对应（实现重写而非直接搬运），功能对账沿用 `docs/reference/drivers-inventory.md` 的逆向结论和 `reverse/` 下的反汇编证据。5.10 DTS 已包含 hx3918@44、as1509@19、mir3da@26。

## 六、配置差异

> 以下为 full28 快照；full30 已补齐新增驱动 CONFIG 与关键配置对齐（见顶部 full30 表）。

5.10 与 stock config（从原厂 Image 内嵌 config 提取）之间 SPRD/外设相关差异 111 项。除了第七节的未移植驱动外，值得注意：

- `CONFIG_USB_SPRD_DMA`、`CONFIG_USB_SPRD_OFFLOAD`、`CONFIG_USB_SPRD_DMA_V3`：原厂 4.14 开启，5.10 关闭（`sprd_musbhsdma.c` 不在 `drivers/usb/musb` 对象里），MUSB 的 offload/DMA 特性不可用，只能走 PIO/普通路径；
- `CONFIG_MMC_SPRD_SDHCR11` → 5.10 改 `CONFIG_MMC_SDHCI_SPRD`（见 5.6）；
- `CONFIG_DEVFREQ_GOV_SPRD_SCENE`、`CONFIG_DEVFREQ_SPRD_AUTO_DFS`、`CONFIG_SPRD_APSYS_DVFS_DEVFREQ`、`CONFIG_SPRD_HW_DEVICE_DVFS_CP`：原厂开启，5.10 无；
- `CONFIG_SPRD_DMC_DRV`、`CONFIG_SPRD_IQ`、`CONFIG_SPRD_MODEM_DEBUG`、`CONFIG_SPRD_AUTOTEST*`、`CONFIG_SPRD_SYSDUMP`、`CONFIG_SPRD_MINI_SYSDUMP`、`CONFIG_SPRD_SIP_FW`、`CONFIG_SPRD_PMIC_SYSCON`、`CONFIG_SPRD_SYSTIMER`：原厂开启，5.10 无；
- `CONFIG_SPRD_SHARKL5_USB2_PHY`（原厂）→ 5.10 用 `CONFIG_USB_SPRD_PHY`，驱动已并入，属于改名；
- `CONFIG_ANDROID_LOW_MEMORY_KILLER`、`CONFIG_UID_SYS_STATS`、`CONFIG_MEMORY_STATE_TIME`、LMK 等 Android 9 特性在 5.10/Android 12 不再需要（Android 12 走 lmkd 用户态）；
- `CONFIG_USB_F_MTP`/`F_PTP`/`F_VSERIAL`/`F_ACC`/`F_MIDI` 等 Android 9 的 gadget function 配置在 5.10 未启用；5.10 保留 `USB_F_FS`/configfs，是否影响该设备的 USB 组合模式需按 vendor USB 配置核对。

## 七、未移植/替代的 4.14 驱动清单

> 以下表格为 full28 快照；full30 已将 devfreq/APSYS、DMC、Modem DVFS/IQ、SIP、PMIC syscon、autotest/sysdump/debug_log、USB offload 等移植或对齐（见顶部 full30 表）。

过滤器：原厂 4.14 `drivers/` 构建对象中与 W527/SPRD 外设相关的 242 个，5.10 `drivers/built-in.a` 没有同路径对象的 39 个。

| 类别 | 对象 | 评估 |
| --- | --- | --- |
| PMIC/充电/LLDO 未使用变体 | `fan54015-charger`、`sc2703-regulator`、`sc2703-lcd-regulator` | W527 使用 eta6947 / sc2730，属于多板共用驱动，**无影响** |
| 被替代 | `och1970`、`hynitron/hynitron_touch`、`mmc/host/sprd-sdhcr11`、`nvmem/nvmem-*` 旧文件、`nvmem_sprd_efuse` 旧文件、`clk/sprd/clk-sprd` 包装对象、`usb/musb/musb_hdrc` | 由 `as1509`、hyn 新架构、`sdhci-sprd`、`sc27xx-efuse`/`sprd_cache_efuse`、逐对象构建的 clk、5.10 musb core 替代，**功能有对应** |
| 原厂即未启用 | `i2c-sprd-hw`（原厂 DT 节点 disabled） | **无影响** |
| 运行时性能/DVFS | `devfreq/apsys/*` 10 个、`devfreq/sprd/*` 2 个（scene governor、auto DFS） | **未移植**；5.10 DTS 也没有 `apsys-dvfs`/`scene-frequency` 节点；VSP/JPG 等驱动回退到直设父时钟 |
| Modem/音频周边 | `soc/sprd/modem/dvfs/sprd_cp_dvfs`、`modem/iq/sprd_iq`、`firmware/sprd_sip_svc` | **未移植**；SIP 弱符号在 clk 中是空实现，`sprd,sec-clk` 节点在 DT 中不存在；Modem 功能（本机不一定有 Modem）缺失 |
| 调试/产测 | `autotest/*`（3）、`debug/sysdump`、`staging/sprd/debug_log/*`（5）、`sprd_pmic_syscon` | **未移植**；仅调试/产测，非启动必需 |
| 内存/总线 | `soc/sprd/pub/dmc_drv` | **未移植**；原 DMC/DDR 信息与 DFS 监控失效，DTS 节点已去掉 |
| USB | `sprd_musbhsdma`（5.10 关闭 `USB_SPRD_DMA`） | **未编译**；见第六节 |

另外，`sprd_hub`/`iio/sprd_hub`、`mmdvfs`、`sprd-wlan` 旧接口等在原厂 4.14 config 中本来未启用或不属于 Image 内建；5.10 的 `drivers/wcn`、`sprd_audio` 等已覆盖外设主路径。

## 八、建议修复顺序

1. **先修 P0**：从 4.14 `drivers/spi/spi-sprd-adi.c` 补回 `sprd_adi_variant_data` 和 `sharkl5_data`（slave offset 0x20000、8K、17-bit 掩码、SC2730 的 WDT/RST 寄存器），并在 5.10 probe 用 `of_device_get_match_data`；随后恢复 `drivers/mfd/sprd-sc27xx-spi.c` 的 `sc2730_data`（0x80/10）与匹配表。若不修这两项，真机 PMIC 总线/中断不可用。
2. 从 4.14 补回 `sc27xx-poweroff.c`、`sc27xx-vibra.c`、`leds-sc27xx-bltc.c` 的 sc2730 变体数据（含 leds 的 RGB_PD 特殊处理），并检查 `sc27xx-poweroff` 的 `poweroff@1820` 节点匹配。
3. PWM：要么把 4.14 `pwm-sprd.c` 的完整实现移植到 5.10，要么把 DTS `clock-names`/`clocks` 按 5.10 上游驱动改写成 `enable0/pwm0/...` 并确认寄存器语义一致。
4. 相机：5.10 的 CPP 源切回 `kernel/modules/common/camera/cpp/lite_r5p0`（并对 5.10 API 适配）；FD 用原厂模块对应的 `fd1.0` 重新编译验证；传感器已是 `receiver_r2p1`。
5. 若有需求再补：APSYS/DVFS、DMC、`sprd_sip_svc`、WCN Miracast/defrag、WCN Trusty CA、MUSB DMA/offload、eMMC HS400ES 属性、UFS/SPRD debug 驱动。GPU 重编模块需对齐原厂 DDK 构建配置并真机验证。

## 九、复现命令

```bash
cd ~/ldwj/w527

# 1. 补丁文件来源统计（452 same / 190 modified / 140 new，10 deletions）
python3 - <<'PY'
import re, os
files = [l.split()[2][2:] for l in open('patches/kernel-5.10.patch')
         if l.startswith('diff --git ')]
drv = [f for f in files if f.startswith('drivers/')]
final = [f for f in drv if os.path.exists('kernel-5.10/' + f)]
print(len(files), len(drv), len(final), len(drv) - len(final))
PY

# 2. 5.10 实际链接的驱动对象
ar t kernel-5.10/drivers/built-in.a | wc -l

# 3. vendor 模块导出与符号
mkdir -p /tmp/w527vendor
for m in sprd_camera sprd_cpp sprd_fd sprd_sensor sprdwl_ng sprdbt_tty sprd_fm mmdvfs pvrsrvkm; do
  debugfs -R "dump /lib/modules/$m.ko /tmp/w527vendor/$m.ko" \
          /mnt/usb/data/W527-root/partitions/vendor.bin >/dev/null 2>&1
  echo "== $m"; nm --defined-only /tmp/w527vendor/$m.ko | grep -v '\$'
done

# 4. CPP 版本：模块符号集 vs lite_r5p0/lite_r6p0 源
nm --defined-only /tmp/w527vendor/sprd_cpp.ko | awk '$2 ~ /^[TtWw]$/ && $3 !~ /^\$/ {print $3}' | sort > /tmp/cpp_mod.txt
grep -ohE '\b[A-Za-z_][A-Za-z0-9_]*\s*\(' \
  kernel/modules/common/camera/cpp/lite_r5p0/*.c | tr -d ' (' | sort -u > /tmp/cpp_r5.txt
comm -23 /tmp/cpp_mod.txt /tmp/cpp_r5.txt   # 预期只剩 init_module/cleanup_module
cmp kernel/modules/common/camera/cpp/lite_r6p0/cpp_core.c kernel-5.10/drivers/misc/sprd_camera/cpp/cpp_core.c

# 5. 原厂 Image 里的 sc2730_data / poweroff data
objdump -s --start-address=0xffffff80089da388 --stop-address=0xffffff80089da398 reverse/vmlinux_prod.elf
objdump -s --start-address=0xffffff8008a20918 --stop-address=0xffffff8008a20928 reverse/vmlinux_prod.elf

# 6. 5.10 与 factory/zdc 的显示源码差异
diff -u drivers/4.14-display/sprd_panel.c kernel-5.10/drivers/gpu/drm/sprd/sprd_panel.c
diff -u drivers/4.14-display/sprd_dsi.c   kernel-5.10/drivers/gpu/drm/sprd/sprd_dsi.c
diff -u drivers/4.14-display/sprd_drm.c   kernel-5.10/drivers/gpu/drm/sprd/sprd_drm.c

# 7. 原厂 vendor 模块加载脚本
for f in $(debugfs -R "ls -p /etc/init" /mnt/usb/data/W527-root/partitions/vendor.bin | \
           awk -F/ '$6 ~ /\.rc$/ {print $6}'); do
  debugfs -R "cat /etc/init/$f" /mnt/usb/data/W527-root/partitions/vendor.bin 2>/dev/null |
    grep -H 'insmod\|modprobe' --label="$f"
done
```

## 十、限制

- 本次对账全部为主机侧静态证据：原厂 Image 符号表、vendor `.ko` 二进制、4.14/5.10 源码、5.10 编译产物。真机未刷 full28，以上 P0/P1 均未在设备上实测；QEMU 不实例化 PMIC/ADI、PWM、vibra、LED 和 WCN 硬件，无法覆盖。
- 原厂模块中部分局部符号被 strip（如 `sprd_fd.ko`），函数数按可读符号统计；已用模块内嵌字符串、源码和 5.10 符号交叉验证。
- `kernel/` 树（kaliroko fork）和 `zdc-kernel` 树都不是纯净的 4.14 原始发布树，二者差异已在本文件开头列出；5.10 中 9 个文件取自 zdc-kernel。
- `vendor.bin` 内 `/lib/modules` 的 15 个 `.ko` 只覆盖 vendor 模块；`pvrsrvkm.ko` 的 5.10 重编产物在 `drivers/gpu-rogue/out/`，未入库。
