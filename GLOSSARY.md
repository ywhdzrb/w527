# 术语表

w527 项目核心术语与口径。详细说明见各术语所在文档；项目状态以 [docs/status.md](docs/status.md) 为准。

## 硬件与平台

| # | 术语 | 在本项目中的含义 |
| --- | --- | --- |
| 1 | W527 / CD_Watch_A | BiDeZhi CD_Watch_A（`uws6152_1h10_go`），原厂 Android 9，410×502 圆屏 |
| 2 | UWS6152 / UMS312 | 展讯平台；SoC 实为 UMS312（3×A55 + 1×A75），4GB RAM |
| 3 | SC9863A / SharkL5 | 5.10 复用的平台代码（`sp9863a-1h10`），GPU 为 PowerVR Rogue GE8322 |
| 4 | SC2730 | 主 PMIC（regulator/ADC/RTC/TypeC/音频 codec） |
| 5 | ETA6947 | 充电芯片（i2c4 0x6a）；#105 修复 EN_ILIM_2 保持 |
| 6 | HX3918 | 心率/血氧传感器；频域心率算法已复刻进驱动 |

## 启动链、分区与签名

| # | 术语 | 在本项目中的含义 |
| --- | --- | --- |
| 7 | BROM | Boot ROM（USB `1782:4d00`）；断电+按住侧键+贴四点线进入，最高优先级救砖入口 |
| 8 | SPL | Secondary Program Loader；位于 eMMC boot0，DHTB 容器 |
| 9 | FDL1 / FDL2 | 展讯下载模式两级 loader；主机经 `spd_linux.py` 读写 eMMC |
| 10 | DHTB | 展讯签名容器；U-Boot/TrustOS/SML 私钥不在手，改一字节即不开机 |
| 11 | AVB / vbmeta | Android Verified Boot；boot/system/vendor 等 RSA-4096 签名，私钥在 `root/tools/keys/` 且随仓库公开 |
| 12 | system-as-root | system 分区直接当根，`/init` 在 system 根目录；boot 分区无 ramdisk（`ramdisk_size=0`） |
| 13 | UEFI 路线 | 5.10 真机启动方式：`boot-uefi-s16b.img` + cache FAT150 的 `Image.efi` + 原厂运行时 FDT `uws6152.dtb` |

## 内核与 5.10 移植

| # | 术语 | 在本项目中的含义 |
| --- | --- | --- |
| 14 | `4.14.98-ywhdzrb` / #105 | 4.14 日常内核（内建 KernelSU）；#105 为设备当前运行版本 |
| 15 | `kernel-5.10` / `w527-full32` | 5.10 移植树：fork `ywhdzrb/kernel_common` 分支 `w527-full32`（最新 `08129a3a5`） |
| 16 | GSI | Android 12 arm64 ab vanilla（`system-squeak-arm64-ab-vanilla.img`） |
| 17 | `sprd_drm.bringup=1` | 5.10 真实面板 DRM bring-up 开关，SETCRTC 路径待真机验证 |
| 18 | PowerVR Rogue DDK / `pvrsrvkm.ko` | 5.10 GPU 驱动（BVNC 22.102.54.38）+ rgx 固件 |

## root、模块与工具

| # | 术语 | 在本项目中的含义 |
| --- | --- | --- |
| 19 | KernelSU / BakaSU | 内核级 root（`CONFIG_KSU=y`，su 域 `u:r:ksu:s0`）；BakaSU 为 KernelSU fork（原 ReSukiSU） |
| 20 | Vector 2.2 + Zygisk Next | LSPosed fork + Zygisk 实现，用于加载 Xposed 模块；旧 LSPosed Riru 已停用 |
| 21 | IMEFix / F9 keycode 139 | 输入法全屏提取 + F9 短按熄屏；F9 的 Android keycode 是 139（KEYCODE_MENU） |
| 22 | w527-prop-spoof / PIF | 机型伪装（Pixel 10 Pro XL）+ Play Integrity 指纹 |
| 23 | WatchRemote | 远程控制套件：TCP 9443 / WS 8444 / HTTP 8081 |
| 24 | DialConf.xml / ClockConfig | 表盘配置格式；`launcher.db` 的 `t_clock_config` 是渲染权威 |
