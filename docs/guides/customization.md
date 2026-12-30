# 系统定制记录

> **适用范围（2026-12-30 更新）**：本文是 4.14 / Android 9 日常系统（当前内核
> 4.14.98-ywhdzrb #105 + BakaSU（原 ReSukiSU））上的定制记录。Linux 5.10 + Android 12 GSI 移植
> 的镜像与启动链见 `docs/history/qemu-log.md` 第三十/三十一轮（真机已启动过，5.10 的开机动画/logo 尚无验证）。

开机链上的逐项改动：内核名、开机动画、关机动画、第一屏 logo、F9 熄屏。
全部可逆，原版备份见每节末尾。

## 内核版本名

`uname -a` 当前显示：

```text
Linux localhost 4.14.98-ywhdzrb #105 SMP PREEMPT ... aarch64
Linux version 4.14.98-ywhdzrb (ywhdzrb@host)
```

改动点：

- 源码 `Makefile` 的 `EXTRAVERSION =`（清空作者前缀 `-KawaiiSoraNeko`）
- `.config` 的 `CONFIG_LOCALVERSION="-ywhdzrb"`
- 编译环境变量 `KBUILD_BUILD_USER=ywhdzrb`、`KBUILD_BUILD_HOST=host`

编译与刷入：

以下命令在仓库根目录执行（`TOOLCHAIN`、`zdc-kernel/` 的准备见 [environment.md](environment.md) 与 [kernel.md](../reference/kernel.md)）：

```bash
export PATH="$TOOLCHAIN/bin:$PATH"
export KBUILD_BUILD_USER=ywhdzrb KBUILD_BUILD_HOST=host
make -C zdc-kernel ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- -j16 Image

bash firmware/tools/make_boot.sh zdc-kernel/arch/arm64/boot/Image \
    root/images/boot-ywhdzrb.img

adb push root/images/boot-ywhdzrb.img /data/local/tmp/
adb shell 'su -c "dd if=/data/local/tmp/boot-ywhdzrb.img of=/dev/block/mmcblk0p30 bs=4096; sync"'
adb reboot
```

验证 `adb shell uname -a`。刷完读回分区 sha256 与原镜像一致再重启。

## 开机动画

文件：`/system/media/bootanimation.zip`，标准 bootanimation 格式，zip 必须不压缩（`zip -0`）。

```text
410 502 24
p 1 0 part0
p 0 0 part1
```

`part0` 播放一次（完整视频），`part1` 放最后一帧做无限循环兜底，系统启动完成前一直停在最后一帧。

当前内容：550W（550W 开机动画 mp4，横屏 16:9，居中上下留黑边）。

```bash
ffmpeg -i 视频.mp4 -vf "scale=410:230,pad=410:502:0:136:black,fps=24" \
    -pix_fmt rgb24 part0/%03d.png
cp part0/$(ls part0 | tail -1) part1/001.png
cd pack && zip -0 -r ../bootanimation.zip desc.txt part0 part1
```

刷入：

```bash
adb push bootanimation.zip /sdcard/
adb shell 'su -c "mount -o rw,remount /
cat /sdcard/bootanimation.zip > /system/media/bootanimation.zip
chown root:root /system/media/bootanimation.zip
chmod 644 /system/media/bootanimation.zip
restorecon /system/media/bootanimation.zip; sync"'
```

## 关机动画

文件：`/system/media/shutdownanimation.zip`，格式与开机动画相同。

当前内容：终末地（终末地开机动画 mp4，竖屏直接等比缩放）。

```bash
ffmpeg -i 视频.mp4 -vf "scale=410:502,fps=24" -pix_fmt rgb24 part0/%03d.png
```

替换步骤同上，只改文件名。

## 第一屏 logo

分区 `logo`（p12，3MiB）。内容是**裸 8-bit BMP，410x502，250 色调色板，无签名**。
U-Boot 只是把它当图片读出来显示，不校验——所以第一屏可以随便换。

**U-Boot 显示时做 180° 旋转**，所以 BMP 必须预先存成旋转 180° 的版本。
这个规律是实测出来的：存原图显示 180°，存水平镜像显示上下颠倒，存上下颠倒显示水平镜像。

当前内容：miHoYo（黑底蓝字，2026-12-13）。`root/images/` 另有 12-20 新增的两版定制 logo：
`logo-w527.bin`（白底黑字蓝线）与 `logo-w527b.bin`（黑底浅蓝字），均已 180° 预旋转并补零到 3MiB，
源 BMP 为 `logo-w527.bmp` / `logo-w527b.bmp`。

生成：

```python
from PIL import Image

im = Image.open('miHoYo-1024.png').convert('RGBA')
# 白底变透明
px = list(im.getdata())
im.putdata([(0,0,0,0) if (r>240 and g>240 and b>240) else (r,g,b,a) for r,g,b,a in px])
logo = im.resize((380, 380), Image.LANCZOS)
bg = Image.new('RGBA', (410, 502), (0, 0, 0, 255))
bg.alpha_composite(logo, (15, 61))
# 关键：预旋转 180°
bg = bg.transpose(Image.ROTATE_180).convert('RGB')
bg.convert('P', palette=Image.ADAPTIVE, colors=250).save('logo.bmp')
```

刷入：

```bash
python3 -c "bmp=open('logo.bmp','rb').read(); \
    open('logo.img','wb').write(bmp + b'\x00'*(3145728-len(bmp)))"
adb push logo.img /data/local/tmp/
adb shell 'su -c "dd if=/data/local/tmp/logo.img of=/dev/block/mmcblk0p12 bs=4096; sync"'
adb reboot
```

`p13 fbootlogo`（fastboot 模式下的 logo）同格式，换法相同。

## F9 短按熄屏

F9 在 Android 层的 keycode 是 **139（MENU）**，不是标准的 132。

熄屏逻辑在 IMEFix 模块（`modules/xposed-imefix/`），hook `PhoneWindowManager.interceptKeyBeforeQueueing`：

| 操作 | 行为 |
| --- | --- |
| 短按（420ms 内无第二击、已松手） | 熄屏 |
| 双击 / 三击 / 长按 | 放行系统原行为 |

系统自带 F9 行为配置在 `settings global` 的 `short_press_f9_behavior` 等键，
枚举 0-7 只有 无 / 返回 / 主页 / 打开应用 / 切换风格 / 截图 / SOS / 音量，没有熄屏，所以才需要模块。

相关坑：

- Vector 给 system_server 注入模块时，scope 要包含 `system`、`system_server`（只写 `android` 不够，模块加载不触发）
- 改 Vector 模块状态用 CLI：`/data/adb/lspd/cli modules enable/disable`，它写 WAL；手动 `cp` 数据库会丢 WAL 里的状态
- 另有不依赖 Xposed 的纯 shell 引擎 `modules/f9/`（evdev 读 KEY_F9 + 常驻 `PowerCtl` app_process + KernelSU `service.d` 自启），见 `docs/guides/modules/f9-engine.md`

## 性能/省电调优（已废弃）

> **状态（2026-12-29）**：`w527-tuning` 已废弃——灭屏降频守护导致待机/后台卡顿，2026-12-22 起
> 设备端已给模块建 `disable` 停用，勿再部署或启用（见 `docs/guides/modules/ksu-tuning.md`）。

KSU 模块 `w527-tuning`（源码 `modules/ksu-tuning/`，曾装在 `/data/adb/modules/w527-tuning/`，现已 disable）：

| 项 | 改动 |
| --- | --- |
| schedutil | `up_rate_limit_us=100`（升频更快）、`down_rate_limit_us=2000`（降频更慢） |
| IO 调度器 | eMMC 用 `noop` |
| vm.swappiness | 100 |
| 灭屏降频 | `bl_power=4` 时 CPU 上限 962MHz，亮屏恢复 1.82GHz（已废弃原因） |

灭屏守护用 `setsid` 常驻，每 0.3 秒轮询背光状态。卸载模块并重启即回滚。

## SUSFS（已放弃）

尝试给内核打 SUSFS 补丁（susfs4ksu kernel-4.14 分支），编译到最后一步失败：

- ReSukiSU 追踪的是 5.10+ 的新版 SUSFS API（`susfs_set_current_proc_no_su`、`susfs_is_current_proc_no_su`、`susfs_add_sus_map` 等）
- 4.14 分支停留在 2025-02 的旧版（1.5.x），缺少十几个新 API
- 补丁本身能适配（bits.h 改 bitops.h、fdinfo.c 的 `inotify_mark_user_mask` 等），但 KSU 侧的接口不兼容

结论：4.14 非 GKI 内核目前没有可用的 SUSFS（KSU 隐藏只能靠 KSU 自带功能）。

## 表盘

见 [docs/guides/watchface.md](watchface.md)。

## 备份索引

| 项目 | 原版备份 |
| --- | --- |
| boot 镜像 | `root/images/boot.img` |
| 开机动画 | `/data/local/tmp/bootanimation.zip.orig` |
| 关机动画 | `/data/local/tmp/shutdownanimation.zip.orig` |
| 第一屏 logo | `root/images/logo.orig.bin`（3MiB 分区镜像） |
| miHoYo BMP（12-13） | `root/images/logo-mihoyo.bmp` |
| 定制 logo（12-20） | `root/images/logo-w527.bin`（白底）、`logo-w527b.bin`（黑底浅蓝字），源图 `logo-w527*.bmp` |
