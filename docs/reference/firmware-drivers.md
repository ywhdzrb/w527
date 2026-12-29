# 硬件、驱动与 HAL

## 1. 设备树（dtb/dtbo）

- `dtb` 分区（p31，8MiB）：原厂是 SPRD 容器，头 0x800 后是标准 FDT；
  解压参考：`dd if=dtb.bin of=main.dtb bs=1 skip=2048 count=130596`，
  `dtc -I dtb -O dts main.dtb -o main.dts`。原厂镜像只读参考；5.10 自定义 DTB 必须用
  `firmware/tools/make_dtb_p31.sh` 打包成 SPRD dt_table + AVB 后才能写 p31（裸 FDT 不行）。
- `dtbo`（p32）：FDT@0x40，`dtc` 可解；包含 `flash-lcd`、`gpio-keys`、
  `pwm-backlight`、`adaptive-touchscreen@38`（disabled）、`cyttsp5@24`（disabled）、
  panel target、scene-info 等 overlay 片段。原厂 U-Boot 启动时会把 dtbo merge 进去
  （日志：`merge_dtbo: offset = 0x20 size=0x1899`）。5.10 full28 已把这些节点并入 base DTS；
  U-Boot overlay 失败只打印错误，不影响启动。
- 主 dts：原厂/5.10 都是 `model = "Unisoc UWS6152 1H10 board"`，
  `compatible = "sprd,uws6152"`；5.10 源码在
  `kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dts`（+ `sc9863a.dtsi`），节点/设备路径
  修复见 `docs/history/qemu-log.md` 第三十一轮与 `docs/history/boot-5.10-audit.md` 顶部修复状态。

## 2. 关键硬件与内核驱动

| 功能 | DTS 节点 | 驱动 | 备注 |
| --- | --- | --- | --- |
| 显示 | `lcds/lcd_co5300_mipi_410x502_qc_hd`、`lcd_st7801_mipi_410x502_lk_bdz`；`sprd,generic-mipi-panel` | `drivers/gpu/drm/sprd`（dpu r2p0/r3p0/r4p0、dsi、gsp） | cmdline `lcd_id=ID5300`、`lcd_name=lcd_co5300...` |
| 触摸 | `hynitron@1a`（`hyn,92xx`，i2c3 0x5a） | `drivers/input/touchscreen/hynitron` | 5 点，`display-coords = <0 0 0x19a 0x1f6>`（410x502），posx/posy reverse |
| 充电 | `charger@6a`（`eta,eta6947_chg`，i2c4 0x6a） | `drivers/power/supply/eta6947-charger.c` | monitored-battery、extcon |
| PMIC | `sc2730_pmic: pmic@0`（`sprd,sc2730`） | `drivers/.firmware/sc27xx*` | regulator/ADC/FGU/RTC/EIC/TypeC/快充/音频 codec |
| 加速度计 | `mir3da@26`（`da,da217`） | DA217 驱动 | i2c 0x26，irq gpio |
| 其他 sensor | `as1509@19`（`as,as1509_i2c`） | AS1509 | 0x19，按键 up/down/front/back |
| WiFi/BT | `sprd-wlan`（`sprd,sc2355-wifi`） | SC2355 WCN | 固件在 `wcnmodem` 分区 |
| 摄像头 | `sensor_main@6c` / `sensor_sub@20` | vendor camera HAL | `camera.ums312.so`、`libcamsensor.so` |
| 存储 | dwmmc/sdhci | 内核自带 | eMMC，`mmcblk0p33` = system（259:25） |
| GNSS | `gpsd` / gnss HAL | vendor | `gnssmodem` 分区 |

面板参数（cmdline）：`lcd_size=502x408`、`pixel_clock=13800000`、
`lcd_base=9eb0c000`、`logo_bpix=8`。

## 3. Vendor HAL（Android 9 HIDL）

`lshal` 实测的主要接口：

```text
android.hardware.audio@4.0 / audio.effect@4.0
android.hardware.bluetooth@1.0 / a2dp@1.0（unisoc）
android.hardware.camera.provider@2.4（sprd）
android.hardware.graphics.composer@2.1 / allocator@2.0 / mapper@2.0
android.hardware.health@1.0 / 2.0
android.hardware.keymaster@3.0 / gatekeeper@1.0
android.hardware.light@2.0 / memtrack@1.0 / vibrator@1.0 / sensors@1.0
android.hardware.drm@1.0/1.1（clearkey / widevine）
android.hardware.usb@1.1 / configstore@1.1 / cas@1.0 / soundtrigger@2.0
vendor.sprd.hardware.connmgr@1.0 / cplog_connmgr@1.0
vendor.sprd.hardware.gnss@2.0 / ifaa@1.0 / log@1.0
vendor.sprd.hardware.network@1.0 / power@3.0 / thermal@1.0
```

实现位于 `/vendor/lib64/hw/`：

```text
android.hardware.graphics.composer@2.1-impl.so
android.hardware.graphics.allocator@2.0-impl.so
android.hardware.graphics.mapper@2.0-impl.so
android.hardware.audio@4.0-impl.so / audio.effect@4.0-impl.so
android.hardware.camera.provider@2.4-impl-sprd.so
android.hardware.sensors@1.0-impl.so / sensors.ums312.so
android.hardware.light@2.0-impl.so / lights.ums312.so
android.hardware.memtrack@1.0-impl.so / memtrack.ums312.so
android.hardware.keymaster@3.0-impl.so / gatekeeper@1.0-impl.so
dpu.ums312.so / gsp.ums312.so / gralloc.ums312.so / hwcomposer.ums312.so
camera.ums312.so / libcamsensor.so
```

## 4. Vendor init 服务

`/vendor/etc/init/hw/init.uws6152_1h10_go.rc` 等只定义了少量服务：
`p2p_supplicant`、`vendor.wpa_supplicant`、`wpa_supplicant`、`dhcpcd_*`、
`systemDebuggerd`、`gpsd`、`watchdogd`。历史 Magisk 阶段曾加过
`magisk_boot`/`magisk_late`，2026-12 改用 ReSukiSU（KernelSU）后已删除；其余 HAL 服务
由 `/system/etc/init/*.rc` 定义（stock system 的 rc 文件）。

## 5. 替换 system 时的注意事项

- vendor 分区不动，HAL 全部可复用；system 侧只需要匹配 HIDL 版本与
  `manifest.xml`/`compatibility_matrix.xml`。
- 触摸是**内核 input 设备**（evdev），不需要 Android HAL；只要内核驱动在，
  InputFlinger 就能用。
- 显示需要 composer/allocator/mapper 三个 HAL + gralloc；GSI 侧用 AOSP 的
  `libhwui`/`SurfaceFlinger` 走 HIDL composer 2.1。
- 摄像头、音频、传感器依赖 vendor HAL 的 HIDL 接口，换 system 时不要动 vendor。
- 5.10 + Android 12 GSI 路线只对 vendor 做最小改动：替换 `pvrsrvkm.ko` 与 `rgx` 固件
  （`firmware/tools/make_vendor_510.sh`），其余 vendor HAL/rc 保持原样；first-stage fstab 与
  vbmeta 分区列表由 DTB 的 `/firmware/android` 提供。
