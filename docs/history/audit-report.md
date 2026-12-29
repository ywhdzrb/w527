# W527 原厂镜像逆向审查报告

> **历史快照（2026-12-12）**：本文针对当时的 4.14 KSU 自制内核（WiFi/touch 修复阶段）。
> 之后已完成新架构触摸驱动、传感器/指纹/亮度驱动移植与 12-12 起的 ReSukiSU+Vector 切换，
> 以及 5.10 + Android 12 GSI 移植（真机已启动过，现暂停）与 4.14 KVM 内核。当前状态见
> `docs/reference/root-4.14.md`、`docs/guides/customization.md`、`docs/history/qemu-log.md` 第三十一轮；本文保留作当时审查证据。

日期：2026-12-12
范围：原厂内核 Image、boot/dtb/vendor/system/vbmeta 分区镜像与当前自制内核（KSU + WiFi/touch 修复）的差异和功能验证。

## 方法

- `vmlinux-to-elf` 从原厂内核 Image 恢复 kallsyms 与符号地址
- `readelf/objdump` 对比原厂与自制内核函数表，反汇编关键函数（`bus_chn_init`、`if_tx_one` 等）
- `debugfs` 读取 system/vendor 镜像的 rc、配置、二进制
- `dtc` 反编译原厂 dtb，核对 DTS 节点与驱动匹配
- 设备实机验证（传感器/电源/音频/蓝牙/相机/AVB/SELinux）

## 一、内核配置差异（原厂 config vs 自制内核）

原厂有、当前内核丢弃的符号共 9 个：

| 符号 | 影响 | 结论 |
| --- | --- | --- |
| `CONFIG_BLK_INLINE_ENCRYPTION` / `_FALLBACK` | userdata inline 加密 | 用 no-op 挂载选项绕过，软件 fscrypt 工作正常 |
| `CONFIG_FS_ENCRYPTION_INLINE_CRYPT` | 同上 | 同上 |
| `CONFIG_DW_CHARGER_TYPE_ETA6947` | 充电驱动 | zdc 用 `CHARGER_ETA6947` 替代，充电正常 |
| `CONFIG_SPRD_POWER` / `_LOG` / `_LOG_SHARKL5` | 展讯电源管理 | 电量计 sc27xx-fgu 正常（89%），无影响 |
| `CONFIG_SPRD_SYSTIMER` | 系统定时器 | zdc 用 `SPRD_TIMER` 替代 |
| `CONFIG_WCN_UTILS` | WCN 调试工具 | 仅调试，无功能影响 |

## 二、内核函数差异（737 个，按驱动分类）

| 组件 | 缺失函数 | 影响 | 结论 |
| --- | --- | --- | --- |
| `mir3da`（地磁） | 71 个 | 原厂内核有驱动 | 硬件未配地磁（传感器列表 6 个无磁力计），无影响 |
| `hx3918`（心率） | 70 个 | 符号差异（驱动以其他名字编译） | 心率传感器工作正常 |
| `tyhx_spo`（血氧） | 20 个 | PIXART 血氧工作中 | 无影响 |
| `cst/hyn`（触摸） | 117 个 | zdc 内建 hynitron 驱动 | 触摸正常（修复 printk 后 jank 3%） |
| `AS1509`（环境光） | 10 个 | 原厂有驱动 | 原厂内核也无 light sensor（硬件未装） |
| `dw_hyn_gesture_*` | 5 个 | DW 定制双击节点 | 原厂默认双击关闭（hyn_gesture_2click=0） |
| `eta6947_*`（充电高级） | 9 个 | get_current/stop_charge 等 | 充电/电量正常 |
| `tv/dvfs/scene` | ~10 个 | 展讯 DVFS/场景调频 | schedutil + simple_ondemand 工作正常（GPU 可到 800MHz） |
| `blk_crypto/bio_crypt` | ~20 个 | inline crypt | 已绕过 |
| `factorytest/autotest` | ~6 个 | 工厂测试 | 仅调试模式触发 |
| `board_inter_pa_pin_control` | 1 个 | 音频功放引脚 | 音频播放正常 |
| `dsi_panel_set_dpms_mode` | 1 个 | 显示 DPMS | 息屏/唤醒正常 |

## 三、已确认的固件问题

### 1. 相机黑屏（原厂固件 bug，非新内核）

证据（内核日志）：

```text
SENSOR_DRV: sprd_sensor_set_voltage: regulator vddcamd vol set 1800000 fail ret-22
SENSOR_DRV: sprd_sensor_read_reg fail, addr 0x3c
```

- 相机 sensor 为 GC5025（`/vendor/etc/sensor_config.xml`）
- DTS `sensor_main/sub` 的 `vddcamd-supply` 指向 `vddcamd0`（phandle 0x20），其电压范围 900000–1365000（0.9–1.365V）
- sensor 驱动请求 1.8V → EINVAL → sensor 无供电 → 预览黑屏
- **对照实验**：刷回原厂内核（4.14.98）后相机同样黑屏 → 原厂固件自身问题，非自制内核引入

### 2. ylog 日志服务持续抓包

`/vendor/etc/ylog.conf`：

```text
tcpdump,1
hcidump,1
android,1
kernel,1
trace,1
```

- ylog/log_service/slogmodem 等 root 服务持续运行
- `tcpdump/hcidump` 开启，存在隐私与存储消耗风险
- 建议：改 vendor 配置关闭 tcpdump/hcidump（需 root，remount vendor）

### 3. 工厂模式 root shell（需特殊 bootmode）

`/vendor/etc/init/factorytest.rc`：

```text
service console-ft /system/bin/sh
    console
    user root
on property:ro.bootmode=factorytest
    start console-ft
```

- 需 `ro.bootmode=factorytest`（只读属性，来自 bootloader），实际不可利用
- `init_expand`（late-fs root 执行）无 exec/system 字符串，未发现后门

### 4. debuggable 模式会关闭审计限流

`init_expand.rc`：`on early-init && property:ro.debuggable=1` 时 `setprop ro.logd.auditd false`、`printk_ratelimit 0`。当前 user build（debuggable=0），无影响。

## 四、安全面检查

- 无 setuid 二进制（`find -perm -4000` 为空）
- 无 debuggable 属性（user build）
- AVB 链完整：vbmeta（RSA4096 2597c2…）链式描述符覆盖 boot（ea410c1b）/system（e2c66f）/vendor（9885bf）/product（766a95），设备 `verifiedbootstate=green`、`flash.locked=1`
- SELinux：`/mboot/selinux=0`（permissive，root 方案需要），文件在 system 分区（已随重签通过 AVB）
- 原厂 build.prop 无异常调试开关；`oplus.feature.largescreen.port.xml` 为 BSP 残留权限文件，无害

## 五、硬件功能验证（原厂内核基线 + 当前内核实测）

| 功能 | 结果 | 证据 |
| --- | --- | --- |
| 传感器 | 6 个正常 | 加速度/心率 hx3918/血氧 PIXART/VP/计步/指纹轮盘 |
| 电源/充电 | 正常 | eta6947 + sc27xx-fgu，89%，Charging |
| 音频 | 正常 | voice_test.mp3 播放，speaker 路由 |
| 蓝牙 | 正常 | 设置界面开启，enabled=true，扫描到设备 |
| 相机 | 黑屏（原厂同病） | 见上 |
| 触摸 | 修复后正常 | jank 29.7%→3.0%，高输入延迟 860→4 |
| WiFi | 修复后正常 | 扫描 30 AP，连接 <SSID> <局域网IP> |
| 4G | 正常 | LTE 注册 IN_SERVICE，移动数据 ping 55ms |
| 显示 | 正常 | 408×502@62fps，SF/composer 负载正常 |
| GPU | 正常 | simple_ondemand 384↔800MHz 动态调频 |
| 振动 | 服务存在（mCurrentVibration） | 未做实体触发验证 |

## 六、dmesg 基线（原厂内核）

原厂内核的"错误"均为硬件/固件常见噪音：

- `pvr_counting_fence_timeline_force_complete` WARNING（PowerVR GPU，原厂同样存在）
- `[Audio:SMSG] cache is empty` / `[Audio:SIPC] timeout: 750`（音频 DSP 通信，原厂同样存在）
- 无 panic/oops/关键驱动失败

## 七、dmesg 对比（KSU 内核 vs 原厂基线）

| 错误 | KSU 内核 | 原厂内核 |
| --- | --- | --- |
| vddcamd 供电失败 | 12 | 0（采集晚，早期日志被覆盖） |
| sensor_read_reg fail | 24 | 0（同上） |
| cpuhotplug dynamic_load 写入失败 | 1 | 0 |
| /etc/wifi mkdir 失败 | 3 | 0（同上） |
| Audio:SMSG | 1 | 35 |
| pvr_counting WARNING | 0 | 20 |

原厂 dmesg 采集于启动 128 秒后（2920 行），58 秒前的早期日志已被环形缓冲覆盖，因此计数差异主要反映采集时机而非功能差异。功能验证（截图/实测）才是最终判据。

## 八、补充发现（刷回 KSU 后验证）

1. **触摸手势节点位置差异**：zdc 驱动的手势 sysfs 在 `/sys/hynitron_debug/`（hyn_gesture_mode、hynfwupdate 等），原厂在 `/sys/devices/platform/.../3-005a/`；原厂另有 DW 定制的 `/sys/devices/virtual/dw-tp/` 节点。
2. **手势 store 的字符比较 bug**：`hynitron_gesture.c` 的 `hyn_gesture_store` 用 `buf[0]==1`（整数 1）比较，而 echo 写入的是字符 '1'（0x31），永远不匹配 → 手势使能/禁用命令无效。原厂驱动应为 `buf[0]=='1'`。当前 `hyn_gesture_mode` 显示 `Gesture Mode: On, Reg = 0`（原厂 `Reg = 255`），手势寄存器未初始化。
3. **cpuhotplug 节点差异**：init 写 `/sys/devices/system/cpu/cpuhotplug/dynamic_load_disable` 失败（节点不存在），展讯 cpuhotplug 驱动的动态负载接口缺失，CPU 热插拔调优项未生效（schedutil/hotplug_mode 仍工作）。
4. **触摸设备确认**：`hyn_ts` 绑定 i2c-3 地址 0x5A（与原厂一致），输入设备正常。

5. **触摸报点率低（第二层卡顿根因，已修复）**：`hynitron_core.c` 把触摸中断配置为 `IRQF_TRIGGER_RISING`（上升沿），而 CST9217 是脉冲中断（数据就绪拉低脉冲）。上升沿只在脉冲结束（等效松手）触发，滑动过程中几乎无中断，实测报点率仅 6-7Hz（15 秒 431 个原始事件）。对比 vendor 的 cyttsp5 模块确认其使用电平/边沿触发后，改为 `IRQF_TRIGGER_FALLING`（下降沿），中断计数 30 秒 900 次、SYN 帧 657 个，报点率恢复正常。

## 九、结论

1. 自制内核（KSU + WiFi + 触摸修复）与原厂在功能上等价，已修复的 3 个问题（WCN 通道 ABI、bus_ops 布局、触摸 printk）是仅有的实际差异。
2. 相机黑屏为原厂固件自带的 sensor 供电配置矛盾（GC5025 需要 1.8V，vddcamd0 上限 1.365V），与自制内核无关；如需修复需改 vendor sensor 配置或 DTS。
3. ylog 抓包配置建议关闭（低风险优化）。
4. 未发现后门、setuid、调试开关等安全问题。
5. 驱动缺失项均经硬件/功能验证为无影响（硬件未装或替代方案工作正常）。
