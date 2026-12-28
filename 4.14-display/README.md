# 4.14 展讯显示驱动参考源码（#66 内核对应）

> 本快照对应 2026-12-17 的内核 `4.14.98-ywhdzrb #66`；设备当前运行 #104（2026-12-29 由 #103 刷入）。
> `drivers/gpu/drm/sprd` 的后续提交（`sprd_gem_obj_create` 导出、`sprd_panel.c` 背光修复）
> 见 fork `test` 分支，未同步回本快照。

本目录是 `~/ldwj/zdc-kernel/drivers/gpu/drm/sprd/` 顶层显示驱动文件的只读快照，
对应当时真机内核 `4.14.98-ywhdzrb #66`（含 `sprd_panel.c` 的背光调试打印与去掉
`is_enabled` 拒绝的补丁）。上游内核树不入库，这里只放排查亮屏时序/背光/F9 需要的文件：

- `sprd_panel.c`：panel 初始化、`sprd_panel_prepare/enable/disable`、命令表发送、背光
- `sprd_panel.h`：`struct dsi_cmd_desc`、`CMD_CODE_*` 等定义
- `sprd_dsi.c` / `sprd_dsi.h`：`sprd_dsi_encoder_enable/disable` 调用链
- `sprd_drm.c` / `sprd_drm.h`：DRM 驱动注册

## 亮屏 243 ms 时序结论（源码核对）

以 `sprd_panel.c` 行号为准：

1. **`sprd_panel_prepare()`（162–200 行）≈ 35.6 ms**：按 DTS
   `sprd,reset-on-sequence = <1 5 0 5 1 20>` 做 GPIO + `mdelay`，5+5+20 = 30 ms，
   再加 GPIO/regulator/调度开销 ~5.6 ms。
2. **`sprd_panel_enable()`（236–265 行）≈ 189.8 ms**：先同步发送
   `CMD_CODE_INIT`（调用 243–244 行 → `sprd_panel_send_cmds()` 91–126 行）。
   命令流头 4 字节为 `data_type / wait / wc_h / wc_l`，每条命令后 `msleep(cmds->wait)`
   （117 行）。co5300 节点 `sprd,initial-command`（p31 分区十进制偏移 74084）末尾为：

   ```text
   05 00 00 01 12 | 05 78 00 01 11 | 05 32 00 01 29
   ```

   即 `0x11` Sleep Out 后等 **120 ms**（0x78）+ `0x29` Display On 后等 **50 ms**（0x32）
   = 170 ms；其余 26 条 LP DCS 命令传输约 19.8 ms，共 189.8 ms。之后 `panel_enable`
   末尾唯一一次 `backlight_update_status()`（263 行）打印 `[BACKLIGHT] 0->0`
   （此时 `props.brightness` 仍为 0，是灭屏时框架写下的值）。
3. **剩余 53.6 ms**：`sprd_panel.c` 只有两个 `backlight_update_status()` 调用点
   （`disable` 231 行、`enable` 263 行）；`enable` 已同步执行完并打印 `0->0`，随后的
   `[BACKLIGHT] 73->73` 是 Android 用户态通过 sysfs 写入亮度 73 触发
   `sprd_backlight_set_brightness()`（729 行）。这 53.6 ms **不是 DTS 延时**，改 DTB 不会消掉。
4. `sprd,sleep-out-command` 里的 `15 78 00 01 11 15 32 00 01 29` 在代码中只解析保存到
   `CMD_CODE_SLEEP_OUT`（672–673 行），当前 `enable/disable` **从未发送它**。

结论：`prepare done → 可见` 的 243.4 ms = 35.6 ms prepare + 189.8 ms panel_enable
（170 ms 显式 msleep + 19.8 ms DCS 传输）+ 53.6 ms 用户态写亮度。代码确认 170 ms 是
co5300 `initial-command` 的 `0x78` 与 `0x32` 两个 wait 字节写死；不存在第二段 50 ms 延迟。

## 候选 dtb 偏移对应关系（基于原厂 p31 备份十进制偏移）

| 偏移 | 所属属性 | 字节含义 | 运行时是否使用 |
| --- | --- | --- | --- |
| 74084 | `lcd_co5300.../sprd,initial-command` 起点 | — | 是（enable 发送） |
| 74090 | 同上 | `0x78` = 120 ms（0x11 Sleep Out 后） | 是 |
| 74095 | 同上 | `0x32` = 50 ms（0x29 Display On 后） | 是 |
| 74136 | `lcd_co5300.../sprd,sleep-out-command` 起点 | — | 否（`CMD_CODE_SLEEP_OUT` 未发送） |
| 74137 / 74142 | 同上 | `0x78` / `0x32` | 否 |
| 76360 | `lcd_st7801.../sprd,sleep-out-command` 起点 | — | 否（非生效面板且未发送） |
| 76361 / 76366 | 同上 | `0x78` / `0x32` | 否 |

- **候选 A** 只改 0x32（74095/74142/76366）：生效的只有 74095（co5300 Display On 后
  等待），其余两处是未发送/未生效节点的字节；风险低。若新值如 0x0a（10 ms），亮屏可从
  ~243 ms 降到 ~203 ms。
- **候选 B** 额外改 0x78（120 ms Sleep Out 后等待）：作用于生效的 74090，低于面板时序
  要求可能导致黑屏/闪屏/初始化异常，**不建议先刷**；保留 0x78=120 ms。
- 建议先刷候选 A，重启后看 dmesg：`[PANEL] prepare done` → `[BACKLIGHT] 0->0`
  （差值应≈120+新值+LP传输）→ `[BACKLIGHT] 73->73`（+≈54 ms 不变）。失败可 `su -c dd`
  写回 `~/dtb.img`；设备侧最好同时确认有 FDL2 恢复 p31 的兜底。
  （vbmeta 描述符未覆盖 dtb，但 `ro.boot.flash.locked=1` 不保证 SPL 对 dtb 完全无校验。）

## 亮度调节（问题 2）源码核对

`sprd_panel.c:729-766`：

- 已去掉 `panel->is_enabled` 拒绝逻辑；`is_enabled=false` 时只打印
  `[BACKLIGHT] panel flag off, send anyway` 并继续发送（对应 dmesg 里
  `sprd_dsi_encoder_disable()` 后的背光写入）。
- `level = brightness * max_level / 255`（`max_level` 取 `oled-backlight/sprd,max-level`
  = 0xff），通过 `sprd_panel_send_cmds` 发送 DCS `0x51 <level>`。
- 若仍感觉“亮度无效”：先确认 dmesg 中调亮度时是否出现
  `[BACKLIGHT] brightness=N -> level=N`；日志变化但屏幕不变时，注意
  `sprd_panel_send_cmds()` 目前**忽略** `mipi_dsi_dcs_write_buffer()` 返回值（117 行附近），
  可在该处打印/检查返回值，并确认 Android 写的是 `/sys/class/backlight/sprd_backlight`
  （日志 73->73 表明当前路径确实走到了这里）。原厂 DTS 的 `brightness-levels` 有 256 档
  （level 0→0x51 00，1..239 映射 0x51 11..ff，高段饱和到 ff），当前实现按线性
  `brightness*max_level/255` 发送 0x51；低亮度曲线略有差异，但不是“完全无效”的原因。

## F9 熄屏（问题 3）源码/模块核对

- 仓库里的 `xposed-f9sleep/` 是**已停用的旧独立模块**：`F9Sleep.java` 的
  `KEYCODE_F9 = 132`，只匹配 keycode 132。W527 上 F9 在 Android 层实际是
  **139（KEYCODE_MENU）**（见 `root/README.md` 与 `xposed-imefix`），因此旧
  `F9Sleep.apk` 在真机上收不到 F9 事件；420 ms/500 ms 是旧模块常量，不是当前 ROM 逻辑。
- 当前有效的 F9 实现在 `xposed-imefix/src/com/example/imefix/IMEFix.java:80-176`
  （`hookF9Sleep`/`onF9Key`）：`KEYCODE_F9 = 139`（兼容 132），`sF9Down`/重复事件防止
  长按误触发，首次 DOWN 后 420 ms 若仍为单击（`!sF9Down && sF9TapCount==1`）反射调用
  `PowerManager.goToSleep()`；日志 `IMEFix: F9 short press -> sleep`。
- 报告里 `mF9KeyPressCounter:1, maxCount:5` + 300 ms 窗口属于 ROM 自带 F9 计数逻辑
  （不是 F9Sleep 模块），叠加后可能引入额外 ~1 s 延迟或由 ROM 调
  `input keyevent 223`（KEYCODE_SLEEP）。排查步骤：
  1. 确认设备启用的模块：`/data/adb/lspd/cli modules list` / Vector 管理器，停用旧
     `xposed-f9sleep`，只保留 `IMEFix`；看 logcat 是否有 `IMEFix: F9 short press -> sleep`。
  2. 检查 settings global 的 `short/double/triple/long_press_f9_behavior`
     （当前日常机为 `0/1/3/7`）；若要彻底排除 ROM 逻辑，可临时把非零项设 0 并观察
     `mF9KeyPressCounter`/`input keyevent 223` 是否消失。
  3. 若确认只剩 IMEFix，420 ms 短按判定窗口 + 灭屏动画约 ~1 s 属正常范围；可把
     `F9_SLEEP` 延时从 420 ms 调小（代价：双击窗口变短），或改成在 ACTION_UP 判断
     短按且无第二次 DOWN 再触发（需保留双击判定）。
- 2026-12-24 仓库新增 `../f9/`：不依赖 Xposed 的纯 shell 手势引擎（evdev 读 KEY_F9，
  单/双/长按状态机，常驻 `PowerCtl` app_process 经 binder 调 PowerManager，
  KernelSU `service.d` 自启），与上述 IMEFix hook 并行，见 `../f9/README.md`。
