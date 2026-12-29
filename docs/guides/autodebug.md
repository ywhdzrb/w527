# W527 自动 debug 平台

主机侧单文件工具 `w527.py`，配合设备侧 `/data/w527/` 启动日志（由 vendor rc 的 `w527usbfix` 服务产生，见 `realdevice/`），把 W527 5.10 的日常调试操作自动化。

## 前置

- 主机装好 `adb`、`python3`、`Pillow`、`numpy`
- 设备通过 USB 连接；冷启动后 adb 通常自动在线（warm reboot 后若 USB 异常见下文 `reboot-test`）

## 命令

| 命令 | 作用 |
| --- | --- |
| `./w527.py wait [--timeout 90]` | 轮询等待 adb 上线（1s 间隔） |
| `./w527.py info` | uptime、内核版本、boot/crypto/显示/进程、USB 属性与 UDC state |
| `./w527.py shot [--out x.png]` | 抓 `/dev/graphics/fb0` 转 PNG，判定黑屏/花屏/正常（nonzero 比例 + 相邻行差） |
| `./w527.py usb` | `info` + `/data/w527/` 最近一次 usbfix 日志 |
| `./w527.py logs [--out dir]` | 收集 dmesg、logcat（all/crash）、vintf、props、/data/w527 日志、fb0 截图到报告目录 |
| `./w527.py reboot-test [--timeout 150] [--wait-cold 300]` | `adb reboot` 并验证自动恢复；失败且给了 `--wait-cold` 时等待你手动冷启动，自动读取上次 warm boot 留在 `/data/w527` 的日志与 dmesg 并存成失败报告 |
| `./w527.py diag` | 一键诊断：info + VINTF 摘要 + usbfix 日志 + 全量日志+截图 |
| `./w527.py deploy` | 推送 `realdevice/vendor-config/` 到设备 `/vendor`（remount rw、chmod/chown/chcon、sync、逐文件 sha 校验） |
| `./w527.py full-check` | info + VINTF 摘要 + 画面判定 + usbfix 日志 |

报告默认落在 `tools/autodebug/reports/`（`.gitignore` 忽略）。

## 设备侧配合

- `w527usbfix` 服务在 `on boot` 启动，等 `sys.boot_completed=1` 后把本次启动的 `dmesg`、USB/UDC 状态写入 `/data/w527/`；若 UDC 未 configured 会先走 `sys.usb.config none → adb` 属性恢复，再直接重绑 configfs 的 UDC。
- 设备无 adb 时（例如 warm reboot 后 USB 没枚举），系统到桌面后该脚本仍会运行并把日志写到 `/data/w527/`；断电重启回到冷启动后，主机用 `reboot-test --wait-cold` 或 `usb` 即可读出上次启动的日志定位问题。
