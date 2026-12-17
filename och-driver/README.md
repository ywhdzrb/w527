# W527 缺失驱动移植（AS1509 转轴 hall + MicroArray 指纹）

> **状态说明（2026-12-17）**：本文是 2026-12-13 在 4.14 自编内核上的移植记录。这些驱动
> 已合入 4.14 日常内核（boot-drv12+），并同样移植进 `kernel-5.10`（`CONFIG_SENSORS_AS1509`、
> `CONFIG_MADEV_SPI`、传感器 da217/hx3918；5.10 DTS 已补 i2c2@70500000 节点与 spi 指纹节点）。
> 指纹读图无纹理问题仍未解决（4.14/5.10 均待硬件/时序调试）。5.10 整体状态见
> `../qemu/README.md` 第 24/25 轮。

2026-12-13 晚。自编内核（zdc-kernel 4.14.98）缺原厂闭源驱动，导致：

- 摄像头抽拉/旋转检测失效（AS1509 3D 霍尔）
- 指纹不可用（MicroArray SPI 指纹）

两者均已逆向原厂内核（vmlinux-to-elf 恢复符号表）并写出源码。

## AS1509 转轴 hall（已完成）

`as1509.c` → `zdc-kernel/drivers/input/misc/`

协议（I2C2 @0x19，DTB `as1509@19` compatible `as,as1509_i2c`）：

- WIA 0x00 = 0x89
- 初始化：写 0x07=0x01 → sleep 15ms → 0x48=0x00 → 0x04=0x08 → 0x21=0x00
  → 读 0x05 写回 (v&0x3f)|0x80 → 0x59 平均=2 → 0x08 ODR 高 4 位=0x70
- 数据：0x11 起 6 字节（X/Y/Z 小端 int16）
- 状态：0x10 bit0 = DRDY
- 位置判断：四参考点（in/out/front/back）曼哈顿距离最近
- 按键：key-code-up/down/front/back（DTB，默认 KEY_F7/F8/F3/F4）
- `/dev/och1970` ioctl：
  - 0x80046101 读状态
  - 0x40046102 读 XYZ（3×int16）
  - 0x4004611f set inout（short[6]）
  - 0x40046120 set front/back（short[6]）
  - 0x40046103-08 阈值（空实现）
- sysfs：`/sys/class/och1970/device/{enable,xyz,pos}`
- 校准数据：`/mnt/customer/hall_data`，SystemUI BootReceiver 开机通过 JNI（liboch1970.so）写入

已验证：位置识别正常、相机自动拉起。

## MicroArray 指纹（驱动层完成，图像采集待调）

`madev.c` → `zdc-kernel/drivers/misc/`

SPI2 上的 `fingerprint@2`（compatible `microarray,mafp`），协议：

- `/dev/madev0`（misc）
- write()：拷贝到 tx_buf 并 SPI 全双工传输（发 tx_buf 收 rx_buf）
- read()：SPI 全双工传输（tx_buf 内容重发），返回 rx_buf
- ioctl：
  - 0x40044d26 set speed（原厂空实现）
  - 0x40044d02 / 0x40044d27 等待事件（指纹中断唤醒，5s 超时）
  - 0x4dxx 其他返回 0
- 中断：fpint-gpios（GPIO13/eic_async），唤醒等待队列
- 初始化（probe）：`{8C,FF,FF,FF}` → sleep 8ms → `{00,FF,FF,FF}`
  → `{8C,FF,FF,FF}` → sleep 8ms → `{04,FF,FF,FF}`
  → 读 chipid（13 字节帧：`{70,0...}` + `{90,08,0...}`）
- 寄存器读写：4 字节帧 `{reg, val, 0xff, 0xff}`，读响应在下一帧 rx[2]（回显）/rx[3]（数据）
- 寄存器：0x50=1、0x38=1 后读图；读图帧首字节 0x78 其余 0xFF

当前状态：

- SPI 通信正常（产品码 0x45 两阶段读取通过）
- 中断计数正常（用户按压时触发）
- HAL 打开 /dev/madev0，系统识别指纹硬件（设置里指纹菜单出现，可进录入向导）
- **待解决**：HAL 采集的图像无指纹纹理（`maxc=-1,minc=65535`，pressret=0），
  「触摸传感器」页面按指纹不前进。疑似读图数据格式/时序与 HAL 期望不一致，
  或指纹芯片模拟前端需要额外初始化。

## 构建

```bash
cd ~/ldwj/zdc-kernel
export CROSS_COMPILE=~/ldwj/toolchains/aarch64-linux-android-4.9/bin/aarch64-linux-android-
export ARCH=arm64
make -j16 Image
bash ~/ldwj/w527/fw-re/tools/make_boot.sh arch/arm64/boot/Image /tmp/opencode/boot-xxx.img
```

config：`CONFIG_SENSORS_AS1509=y`、`CONFIG_MADEV_SPI=y`。

刷入：`dd if=boot.img of=/dev/block/mmcblk0p30 bs=1048576`（toybox dd 不认 1M 后缀）。

## 原厂内核逆向资料

- `/tmp/opencode/vmlinux_prod.elf`（符号表恢复后的原厂内核）
- `/tmp/opencode/as1509.asm`、`mas_ioctl.asm`、`probe.asm`、`thresh.asm`（反汇编）
- `/tmp/opencode/libma.asm`（指纹 HAL 反汇编）
