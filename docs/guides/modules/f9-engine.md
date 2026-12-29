# F9 手势熄屏引擎

纯 shell 实现的实体 F9 手势引擎，不依赖 Xposed/LSPosed。通过读取 gpio-keys 的 evdev 节点识别单击、双击、长按，再由常驻 `app_process`（`PowerCtl`）经 binder 调 `PowerManager` 熄屏/亮屏。

- `f9sleep.sh`：手势引擎（日志版本 v12，头注释沿用 v11）。读 `/dev/input/eventN`（默认 `event6`，可用 `DEV` 覆盖；以 `getevent -pl` 里 gpio-keys 的实际节点为准），状态机 `HOLD_MS=400` 长按、`DOUBLE_MS=200` 双击窗；亮屏时单击熄屏、灭屏时单击亮屏；熄屏前先把背光写 0（`INSTANT=1`）压掉视觉延迟。日志 `/data/adb/f9sleep.log`。
- `PowerCtl.java`：常驻 `app_process` 守护。`PowerCtl daemon <fifo>` 读 `/data/adb/f9power.fifo`，`w`=wakeUp、`s`=goToSleep。编译成 dex 后放 `/data/adb/powerctl.dex`。
- `f9-autostart.sh`：KernelSU `service.d` 钩子（v2）。等 `sys.boot_completed=1` 与开机动画结束，用 Termux 的 bash（`/data/data/com.termux/files/usr/bin/bash`）拉起引擎，之后每 20s 看护；`/data/adb/f9sleep.sh` 丢失时才从 Termux 家目录（`SRC=/data/data/com.termux/files/home/f9sleep.sh`）补回。防重复按 `/proc/<pid>/cmdline` 校验，避免 PID 复用误判。存在 `/data/adb/f9sleep.off` 时暂停拉起。

## 依赖与部署

设备端需要 Termux（引擎由 Termux 的 bash 执行），`f9-autostart.sh` 放 KernelSU 的 `/data/adb/service.d/`：

```bash
adb push modules/f9/f9sleep.sh /data/adb/f9sleep.sh
adb push modules/f9/f9-autostart.sh /data/adb/service.d/f9-autostart.sh
adb push modules/f9/powerctl.dex /data/adb/powerctl.dex
adb shell chmod 755 /data/adb/f9sleep.sh /data/adb/service.d/f9-autostart.sh
# PowerCtl.java 改动后重编：d8 PowerCtl.java --output out/（生成 classes.dex）
# 再把 classes.dex push 成 /data/adb/powerctl.dex
```

`powerctl.dex` 被 `.gitignore` 忽略，仓库里不放预编译产物；设备上已有 `/data/adb/powerctl.dex` 时可直接沿用。重启后自动生效。手动暂停：`touch /data/adb/f9sleep.off && pkill -f f9sleep.sh`。

## 已知失败路径

- evdev 直写 `KEY_POWER(116)` 或 `input keyevent 26`：ROM 当成「回主页」，不熄屏。
- evdev 直写 `KEY_SLEEP(142)`：无反应（gpio-keys 只声明 0x43/0x74）。
- 唯一有效的熄屏路径是 `input keyevent 223`（`KEYCODE_SLEEP`），每次冷启动 `app_process` 约 350ms，因此改用常驻 `PowerCtl`。

与 Xposed 版的关系：`modules/xposed-imefix` 的 `hookF9Sleep`（捕获 `PhoneWindowManager.interceptKeyBeforeQueueing`，keycode 139）是另一套实现；`modules/xposed-f9sleep` 是已废弃的旧独立模块。
