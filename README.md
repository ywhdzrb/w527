# W527 手表改造与 Linux 5.10 移植

> **警告：项目尚未完工（WIP）**
>
> - Linux 5.10 + Android 12 GSI 已在真机启动并显示桌面（2026-12-20，`sys.boot_completed=1`，FBE、VINTF 全 GOOD），已接通 AGDSP、WiFi、蓝牙与 legacy audio HAL，显示走 SwiftShader 软件渲染；2026-12-24 完成 4.14 zdc-kernel → 5.10 驱动移植收口（见 `qemu/README.md` 第三十一轮），真实面板 DRM/DSI 的两个 modeset 阻断项已在代码层修复、待真机验证。**5.10 真机验证暂停，设备当前运行原厂 Android 9 + 4.14 KSU 内核（#104，含 KVM 与 BakaSU 新 KernelSU）**，5.10 镜像与配置保留在备份目录（见 `realdevice/RESUME.md`），暂不能作为日常系统使用。
> - 真机刷入本项目的 boot / DTB / GSI / 内核模块存在变砖、无法开机、数据丢失或失去原有功能的风险，操作前必须完整备份分区并确认能通过 FDL2 恢复。
> - 仓库是个人学习与研究记录，不提供任何明示或暗示的担保；因使用本仓库内容造成的任何损失由使用者自行承担。
> - 仓库不包含签名私钥、设备序列号、远程控制 token、原厂固件镜像和个人账号信息；构建/刷机前请自行准备密钥并核对设备分区。

BiDeZhi `CD_Watch_A`（Unisoc UWS6152，Android 9）从固件逆向、系统定制到 Linux 5.10 + Android 12 GSI 移植的项目记录。

## 当前状态

已完成（Android 9 / 4.14 原系统）：

- KSU 永久 root（BakaSU，原 ReSukiSU；内核 #104 起为 main `177b0144`）+ Vector 2.2，Magisk 停用
- GMS / Play Store 修复，CMFA 代理，暗色模式模块
- 内核驱动补齐（触摸、传感器、心率/血氧、指纹 SPI、霍尔）、输入法全屏提取编辑、F9 短按熄屏
- 4.14 内核启用 KVM（#101 起）：`CONFIG_VIRTUALIZATION=y`、`CONFIG_KVM=y`，真机 `/dev/kvm` 可用（API v12，CREATE_VM 通过）；为兼容原厂预编译 vendor 模块，`preempt_notifiers`（task_struct）与 `mmu_notifier_mm`（mm_struct）挪到结构体末尾保持旧偏移。`#103` 起 `ext4_unregister_sysfs` 幂等化，修复 KernelSU `nuke-ext4-sysfs` 后关机时 ext4_put_super 的 oops；`#104` 起 KernelSU 升级到 BakaSU main `177b0144`（版本串 `v4.2.0-rc3-177b0144@BakaSU`）
- 自定义表盘「暗夜」、远程控制（WatchRemote）、网易云封面修复等 Xposed 模块

已完成（Linux 5.10 + Android 12 GSI，2026-12-20 真机首次启动）：

- 真机 UEFI 引导 5.10 内核到 Android 12 GSI 用户态：`sys.boot_completed=1`、`dev.bootcomplete=1`，`/data` f2fs FBE 加密挂载，`zygote64`/`zygote`/`surfaceflinger`/`system_server`/`com.android.systemui`/`com.android.launcher3` 存活，adb 在线，dmesg 无 Oops/panic（最终运行状态见 `qemu/README.md` 第三十轮）。
- 真机启动内核（v38，`kernel-5.10` 分支 `w527-full32` commit `beb5128b4`，Image sha `da8f3ea4…`，cache-v38 sha `e4bd3fad…`，基线 `9536d991b`；分支后续提交见下两条）：Trusty SGI 13 映射修复（GICv3 分配全部 16 个 SGI）、ION `attachment->dev` 初始化与 NOMAP carveout 跳过 `dma_sync_sg`、eMMC cache 禁用、MUSB/UDC 修复；v35 按 Android 12 FCM 6 补齐 GKI 内核配置（VINTF 全部 GOOD，不再弹「您的设备内部出现了问题」）；v36 平台 restart handler 避开卡死的 UEFI ResetSystem；v37/v38 reboot notifier 设置 RTC normal alarm +5s 并立即 sc27xx PMIC 断电，由 RTC alarm 重新上电完成真冷启动（`adb reboot` 连续两次验证通过）。
- vendor 侧改造（真机持久化）：真实 FBE fstab（`/cache` 加 `nofail`）、`ro.vndk.version=32` + 精简 VINTF manifest、QEMU 图形/音频/健康 HAL（SwiftShader 软件渲染，`hwcomposer.qemu`/`gralloc.qemu`/`qemu-allocator`/mapper@3.0）、vdc wrapper 与 fsverity no-op、RPMB 字符设备路径兼容；`hwcomposer.qemu` 直接把 client target 写到真机 `/dev/graphics/fb0`（412x502，30fps），`w527-graphics.rc` 在 early-fs 解绑 fbcon，屏幕自动显示 Android 系统界面。
- 2026-12-20 追加（内核 `de1f12b33` / `d7bc55020` / `369ba7a2c`）：
  - AGDSP 开机自启（`w527-agdsp-boot.sh` 从 `l_agdsp` 分区写 sysfs，AGCP 唤醒超时重试），`/dev/audio_pipe_effect` PCM 通路可用。
  - WCN WiFi/BT：`sprdwl_ng.ko`/`sprdbt_tty.ko` 模块开机加载，VINTF 补 `bluetooth@1.0`、`wifi.supplicant@1.1`，`wpa_supplicant` patchelf 加 `libw527_builtins.so`；`cmd wifi` 扫描与蓝牙 ON 正常。
  - 64 位 legacy audio HAL（`realdevice/vendor-tools/w527_audio_hal/`），`boot_completed` 后 bind mount 切换至 legacy 封装并重启 `vendor.audio-hal`；AudioTrack 播放有 pipe/SIPC 回执，听感未验证。
  - 显示：修 `of_drm_find_panel()` 5.10 `ERR_PTR` 误判 panic 与 `sprd_mcu_poweron_cammot` regulator ERR_PTR；`sprd_drm.bringup=1` 注册 master 成功（`/dev/dri/card0`、`card0-DSI-1`，408x502@62Hz）。
- 2026-12-24 驱动移植收口（内核 `c3ae69308`，5.10 分支 `w527-full32`）：
  - 同步 4.14 zdc-kernel 截至 12-23 的驱动改动（当时日常内核 #92，commit `a9a6ccc8c` + 工作树驱动；12-25 的 KVM/ext4 幂等属 4.14 专属，未同步进 5.10）：hx3918 校准 LED + vendor 频域心率算法、da217 EV_ABS 计步、hynitron 手势/双点 dw_hyn 配合、madev 延迟 SPI 读、WCN loopcheck 重试与 suspend 停起。
  - 补齐 5.10 缺失驱动：`i2c-sprd-hw`、`sc2703-regulator`/`sc2703-lcd-regulator`、`fan54015-charger`；配置启用 `DRM_SPRD_GSP`、`I2C_SPRD_HW`、`REGULATOR_SC2703`、`CHARGER_FAN54015`、`HID_KEYTOUCH`、`HID_MULTITOUCH`。
  - 显示路径修复：`i2c-sprd` runtime suspend 后中断不再访问寄存器（消除 `sprd_i2c_isr` synchronous external abort），超时清中断；`sprd_dsi` 删除首次 enable 的静态跳过逻辑，首次 modeset 即完整初始化 DSI/panel/DPU。
- 已知遗留：真实面板 DRM/DSI 代码修复待真机验证（`sprd_drm.bringup=1` 后 `SETCRTC`）；audio HAL 听感未验证。内核最新补丁见 `patches/kernel-5.10.patch`，真机配置与恢复流程见 `realdevice/RESUME.md`。设备已刷回 4.14（12-25 刷 #103，12-29 升级 #104，含 KVM），5.10 真机验证暂停。

5.10 真机验证状态（2026-12-20 首次真机启动后暂停；2026-12-25 刷回 4.14 #103，12-29 升级 #104）：

- **QEMU 已覆盖**：启动到 `sys.boot_completed=1`，通用内核子系统与 Android 12 启动链；最新配置与回归见 `qemu/README.md` 第三十一轮。
- **真机已验证**（2026-12-20 起，UEFI 路线 v38：`boot-uefi-s16b.img` + cache FAT150 的 `Image.efi`/原厂运行时 FDT）：启动到桌面、`/data` f2fs FBE、VINTF GOOD、SwiftShader 412x502 输出 `/dev/graphics/fb0`、adb 与 `adb reboot` 冷重启、触摸/传感器/按键/振动/充电、AGDSP 自启与音频 PCM 通路（听感未确认）、WiFi 扫描、蓝牙 ON、亮度。
- **代码已就绪待真机验证**（2026-12-24 驱动收口未打包真机镜像）：真实面板 DRM/DSI 全链路（`sprd_drm.bringup=1` 后 `SETCRTC`；`sprd_i2c_isr` 外部中止与 `sprd_dsi` 首次 enable 已在代码层修复）、`hx3918` 频域心率、`hynitron` 手势/双点、`i2c-sprd-hw`/`sc2703`/`fan54015`、WCN loopcheck 重试、音频听感。
- **未移植/未验证**：相机（CPP/FD/flash）、GPU `pvrsrvkm` 真机 probe、VSP/JPG、USB gadget（MTP/PTP/vserial/offload）、FM、IMS/DVFS、cpufreq/hotplug/cooling 的真机行为。
- 5.10 内核已集成展讯 BSP 驱动（含 4.14 展讯 MUSB + USB offload、SIPC/SETH/SIPX、cproc、thermal、charger-manager、PMIC/ADI 变体数据、devfreq APSYS/scene/auto DFS、DMC/Modem DVFS/IQ、IMS bridge、WCN miracast/defrag、FM 回调、USB gadget、debug_log/autotest/sysdump 等）；`boot-5.10-audit.md`（full26）与 `drivers-5.10-audit.md`（full28）列出的缺口已在 full27–full32 逐轮修复，两份报告顶部均有状态说明。可启动的 boot/cache/vendor 镜像备份在 `/mnt/usb/data/W527-root/backup-20261220/`。
- 以上镜像均为本地构建产物（不入库，构建脚本见 `fw-re/tools/`）。详细进展见 [qemu/README.md](qemu/README.md)（最新一节为第三十一轮）、[PORTING-4.14-to-5.10.md](PORTING-4.14-to-5.10.md) 与 [drivers-inventory.md](drivers-inventory.md)。

## 工作区整理

### 2026-12-29（代码对账 + 4.14 归位到 fork）

- 4.14 改动不再停留在工作树 + patch：`zdc-kernel` 剩余 29 个改动文件与 36 个新驱动源文件拆成 11 个提交，与之前未推的 `a9a6ccc8c` 一起推到 fork `test`（最新 `a02fbd38c`）；`zdc-kernel/.gitmodules` 的 KernelSU 指向原仓库更名后的 `Baka-SU/BakaSU`，子模块升级到其 main `177b0144`（原 ReSukiSU 239e1e88 上的 4.14 susfs 适配不再使用）。
- 用新版 KernelSU 重编 4.14 内核 #104：`Image` sha256 `21d3990b…`，boot 镜像 `root/images/boot-root-414-104.img`（sha256 `35d32bd5…`），KernelSU 版本串 `v4.2.0-rc3-177b0144@BakaSU`；2026-12-29 通过 WatchRemote 远程刷入 `mmcblk0p30` 并验证启动（uname #104、KSU root 正常、boot 分区 sha256 一致）。
- `patches/kernel-4.14.patch` 改由 fork 分支导出（`git diff f2b04c419 HEAD`，71 文件 / 2.4 MB，sha256 `a2225d29…`，不含 `.dtbo`，`git apply --check` 通过）；`patches/kernel-5.10.patch` 重新导出为可应用版本（`--binary` 保留 `firmware/regulatory.db`，排除第三方 PDF：1125 文件 / 15.99 MB，sha256 `89c0c3e8…`）。
- 主仓库子模块指针更新：`android_uws6152_4.14.98` → `a02fbd38c`、`BakaSU` → `177b0144`（上游 `Baka-SU/BakaSU` main）；删除了多余的 `ywhdzrb/BakaSU` fork（12-22 建、12-29 停用的 `w527` 适配分支随之作废），`.gitmodules` 的 BakaSU 改指上游。
- 文档按代码/磁盘现状对账：重写 5.10 真机验证状态（区分已验证/待验证/未移植），补 `boot-5.10-audit.md` 顶部状态；新增 `xposed-imefix`/`xposed-noswipe`/`xposed-integrity-spoof`/`ksu-tuning`/`unlock`/`kernel-susfs`/`reverse` 的 README；同步各文档的补丁数字与 sha。

### 2026-12-25

- `root/images/`（1.9G→689M）：删除 12-21～12-25 的试验镜像（`boot-root-414-69..83`、`boot-root-414-100`、`boot-ywhdzrb-hrled*`/`hr4..6`、`boot-w527-disc-hr7..12`、`nocache`/`sensorfix`/`wcnloop`、`Image_ywhdzrb_restore`、`vendor-wifi-fix.img`）；保留当前内核 `boot-root-414-103.img`、KVM 首个可用 `boot-root-414-101.img`、`boot-ywhdzrb.img`、原厂 `boot.img`、`boot_backup_414.img`/`dtb_backup_414.img`、full32 四件套（`boot-5.10-full32.img`、`5.10-dtb-p31-full32.img`、`5.10-sp9863a-1h10-full32.dtb`、`vendor-5.10-full32.img`）、`logo.*` 与 `tailscale.apk`；各版驱动迭代记录见 `realdevice/RESUME.md` 与 git log。
- `kernel-5.10`：`make clean`（2.3G→1.4G；源码与 `.config` 保留，QEMU 用 `qemu/Image-5.10-qemu` 不受影响）。
- `qemu/`：删除 `vendor.img`、`userdata.img`（`start.sh` 首次运行自动重建，`vendor-root/` 保留）。
- `root/work/`：删除 10 月 POC 阶段的 8 个试验 boot 镜像（`boot_ksu*.img` 等），保留 `boot.sh` 与 `init.rc.orig`。
- 缓存/中间目录：`.playwright-mcp/`、`watchface/work/`、`gpu-rogue/driver/binary_sharkl5_android_release/`、全仓 `__pycache__` 已清；`kbuild-clean/`（10-31 旧构建输出）已删。
- 重新编译 5.10 内核：`cp qemu/config-5.10-qemu kernel-5.10/.config && make -C kernel-5.10 ARCH=arm64 LLVM=1 olddefconfig Image`（或 `qemu/build-kernel.sh`），产物生成后按 `patches/README.md` 打包镜像。

### 2026-12-18（历史）

- `kernel-5.10` 移植源码提交到本地分支 `w527-full32`（`d93a26be5`，后续提交 `2e2df130f`、`cd8a38da5`、`beb5128b4`、`de1f12b33`/`d7bc55020`/`369ba7a2c`、`c3ae69308`；基线 `9536d991b`），`patches/kernel-5.10.patch` 与 commit 同步重导（当前 1125 个文件 / 15.99 MB，sha256 `89c0c3e8…`）；真机最终 `.config` 与 vendor 配置存于 `realdevice/`。
- `kernel/`（4.14 参考树）`make clean`（2.9G→1.2G，`.config` 保留，源码未改动）。
- `root/images/` 只保留 full32 四件套与 4.14 原厂/当前内核备份（4.0G→651M）；旧 `full2..31`、实验 dtb、旧 `boot-drv*.img`/`new-boot-*.img` 已删。
- `qemu/` 删除 `dl/` 缓存、`vendor.img`、`userdata.img`、`logs/*`；`gpu-rogue/driver/binary_sharkl5_android_release`、`watchface/work`、全仓 `__pycache__` 已清，保留 `gpu-rogue/out` 最终 ko 与固件。总占用 8.1G→3.7G。

## 从哪开始读

| 想看什么 | 看哪里 |
| --- | --- |
| 5.10 移植进展、QEMU 验证、已知问题 | [qemu/README.md](qemu/README.md) |
| 真机 5.10 状态、配置与恢复手册 | [realdevice/RESUME.md](realdevice/RESUME.md)、[realdevice/README.md](realdevice/README.md) |
| 原厂 4.14 与 5.10 boot 的启动/驱动对账 | [boot-5.10-audit.md](boot-5.10-audit.md) |
| 4.14 → 5.10 API 适配与驱动清单 | [PORTING-4.14-to-5.10.md](PORTING-4.14-to-5.10.md)、[drivers-inventory.md](drivers-inventory.md) |
| 原厂 4.14 驱动/ vendor 模块与 5.10 驱动对账 | [drivers-5.10-audit.md](drivers-5.10-audit.md) |
| 真机自动化调试（adb 截图/日志/部署/诊断） | [autodebug/README.md](autodebug/README.md) |
| 4.14 显示驱动快照、亮屏 243ms 时序与 F9 熄屏核对 | [4.14-display/README.md](4.14-display/README.md) |
| F9 手势熄屏引擎（evdev + PowerCtl + KSU 自启） | [f9/README.md](f9/README.md) |
| 手表端 AI Agent（Termux 脚本 ask） | [README-ask.md](README-ask.md) |
| 内核改动补丁（4.14 日常内核 / 5.10 移植） | [patches/README.md](patches/README.md) |
| GPU 驱动源码与构建 | [gpu-rogue/README.md](gpu-rogue/README.md) |
| 完整经历、踩坑、教训 | [fw-re/docs/journey.md](fw-re/docs/journey.md) |
| 系统定制（内核名/开机/关机/第一屏/F9） | [CUSTOMIZATION.md](CUSTOMIZATION.md) |
| 固件结构、分区、签名、引导链 | [fw-re/README.md](fw-re/README.md) |
| 当前 root 是怎么做的 | [root/PRINCIPLE.md](root/PRINCIPLE.md) |
| 自定义表盘 | [watchface/README.md](watchface/README.md) |
| 远程控制 | [remote-control/README.md](remote-control/README.md) |
| 网易云封面修复模块 | [xposed-webpfix/README.md](xposed-webpfix/README.md) |
| 输入法全屏提取编辑 + F9 短按熄屏（IMEFix） | [xposed-imefix/README.md](xposed-imefix/README.md) |
| 禁用手表上滑/边缘手势（NoSwipe） | [xposed-noswipe/README.md](xposed-noswipe/README.md) |
| Java 层完整性伪装（IntegritySpoof） | [xposed-integrity-spoof/README.md](xposed-integrity-spoof/README.md) |
| KSU 调优模块（已废弃） | [ksu-tuning/README.md](ksu-tuning/README.md) |
| SUSFS 4.14 补丁与模块脚本（已放弃） | [kernel-susfs/README.md](kernel-susfs/README.md) |
| SPL 解锁 / FDL 研究源码 | [unlock/README.md](unlock/README.md) |
| 原厂内核/算法逆向报告与素材 | [reverse/README.md](reverse/README.md) |
| 2026-12-12 原厂镜像审查快照（历史） | [audit-report.md](audit-report.md) |

## 仓库结构

```text
fw-re/            固件逆向文档与构建/恢复脚本
  docs/           分区表、签名、引导链、驱动、自建系统、全程记录
  tools/          make_boot / make_dtb_p31 / make_vendor_510 / sign_system / restore_* 等
4.14-display/     4.14 显示驱动（#66）只读快照、亮屏 243ms 时序与 F9 核对
patches/          4.14（zdc-kernel）与 5.10 内核改动补丁、.config 与说明
gpu-rogue/        PowerVR Rogue DDK 1.11@5471373 源码与 5.10 构建脚本
qemu/             QEMU virt + Android 12 GSI 验证环境、HAL 源码、配置与 README
realdevice/       真机 5.10 部署配置、vendor 配置与 RESUME 手册
autodebug/        真机 adb 自动化调试工具 w527.py
f9/               F9 手势熄屏引擎（evdev + PowerCtl app_process + KSU 自启）
5.10-archive/     5.10 移植过程存档与调试记录
port-5.10/        5.10 移植早期驱动草稿（历史）
reverse/          4.14 原厂内核/设备树静反分析（3 篇报告 + 反汇编/符号表证据 + 算法验证脚本）
root/             4.14 root 记录、工具脚本与 POC 源码
watchface/        自定义表盘「暗夜」生成器与部署脚本
remote-control/   手表远程控制服务端 + Web 控制台 + 手表端 App 源码
xposed-imefix/    IMEFix：输入法全屏提取编辑 + F9 短按熄屏
xposed-f9sleep/   已废弃的独立 F9 熄屏模块（逻辑并入 IMEFix）
xposed-noswipe/   禁用手势/侧滑的 Xposed 模块
xposed-webpfix/   网易云音乐封面修复模块
xposed-integrity-spoof/  Play Integrity 修复模块
och-driver/       指纹/霍尔/传感器驱动源码
unlock/           SPL/FDL 解锁研究源码
kernel-susfs/     SUSFS 4.14 补丁与模块脚本（已放弃）
ksu-tuning/       KSU 调优模块 w527-tuning（已废弃）
submodules/       外部仓库 git 子模块声明（按需 git submodule update --init）
kernel/ kernel-5.10/  本地 4.14 参考树 / 5.10 工作树（不入库）
ask               手表 Termux 端 AI Agent 脚本（配合 README-ask.md）
```

## 5.10 移植补丁与构建

完整 5.10 内核源码树体积较大，未放入仓库；本项目的改动以补丁形式保存在 `patches/kernel-5.10.patch`（15.99 MB，1125 个文件，第三方 PDF 已排除，二进制 `firmware/regulatory.db` 以 `GIT binary patch` 形式包含），基于 AOSP common `android13-5.10` 提交 `9536d991bb596a507f46aafe6b5f64fe9e599e78`。本地 `kernel-5.10` 工作树已在分支 `w527-full32`（commit `c3ae69308`）提交全部移植源码，与补丁一致；`.config` 留在树内，构建产物已清（重编用 `qemu/build-kernel.sh`）。应用与构建命令见 [patches/README.md](patches/README.md)，打包 boot/p31 dtb/vendor 镜像见 `fw-re/tools/{make_boot,make_dtb_p31,make_vendor_510}.sh`，QEMU 回归见 [qemu/README.md](qemu/README.md)。

GPU 驱动源码位于 `gpu-rogue/driver/`，固件与预编译产物不入库，来源与构建方法见 [gpu-rogue/README.md](gpu-rogue/README.md)。

## 不包含在仓库中的内容

- 签名私钥：`root/tools/keys/*.pem`（AVB 重签前请自行准备与设备 `vbmeta` 匹配的密钥）
- 本地凭据：`remote-control/token.txt`、`.opencode/` 笔记
- 大体积二进制：内核完整源码树、boot/DTB/GSI 镜像、分区备份、APK/固件二进制、原厂提取物
- 第三方文档：海栎创触摸芯片移植手册（已在补丁中排除）

## 红线

- 不改 `uboot` / `trustos` / `sml`（DHTB 签名，没有私钥，改一字节就不开机）
- 动 boot 或内核前先备份 userdata 和原厂分区；真机操作先确认 FDL2 恢复链路可用

## 外部仓库与子模块

外部引用的仓库都作为 git 子模块挂在 `submodules/` 下（按需 `git submodule update --init --depth 1 <path>`）。**只有需要改代码的仓库才 fork 到本人名下**（当前只有 4.14 内核 `android_uws6152_4.14.98`），其余一律直接引用上游：

| 子模块 | 来源 | 说明 |
| --- | --- | --- |
| `submodules/android_uws6152_4.14.98` | fork（上游 `ZeroDreamCat`） | 4.14 日常内核主线：`test` 分支最新 `a02fbd38c`（全部改动已提交）；`patches/kernel-4.14.patch` 是其相对上游的快照 |
| `submodules/BakaSU` | `Baka-SU/BakaSU`（原 `ReSukiSU/ReSukiSU`，已改名） | KernelSU 上游（main `177b0144`）；`ywhdzrb/BakaSU` fork 已删，`w527` 适配分支作废 |
| `submodules/w527-universal-kernel` | `kaliroko/w527-universal-kernel` | 4.14 参考树 |
| `submodules/kernel_common` | `aosp-mirror/kernel_common`（`android13-5.10`） | 5.10 移植基线 `9536d991b` |
| `submodules/susfs4ksu` | `gitlab.com/simonpunk/susfs4ksu` | SUSFS 补丁 |
| `submodules/sprd_bsp_modules` | `copslock/sprd_bsp_modules` | PowerVR DDK 基线 |
| `submodules/ge8300-drivers` | `knulli-cfw/ge8300-drivers` | GE8300 固件 |
| `submodules/platform_bionic` | `aosp-mirror/platform_bionic` | bionic 头文件参考 |
| `submodules/android_external_fec` | `khadas/android_external_fec` | external/fec 源码 |
| `submodules/android_external_avb` | `LineageOS/android_external_avb` | avbtool |
| `submodules/Magisk` | `topjohnwu/Magisk`（v26.4） | 旧 Magisk 路线参考 |
| `submodules/KernelSU` | `tiann/KernelSU` | KernelSU 上游 |
| `submodules/LSPosed` | `LSPosed/LSPosed`（v1.9.2） | 旧 LSPosed |
| `submodules/Riru` | `RikkaApps/Riru` | 旧 Riru |
| `submodules/ZygiskNext` | `Dr-TSNG/ZygiskNext`（v1.5.3） | 模块注入 |
| `submodules/Vector` | `JingMatrix/Vector`（v2.2） | Xposed 模块框架 |
| `submodules/PlayIntegrityFork` | `osm0sis/PlayIntegrityFork` | susfs 模块脚本引用 |
| `submodules/bindhosts` | `bindhosts/bindhosts` | 脚本引用 |
| `submodules/CVE-2022-38694_unlock_bootloader` | `TomKing062` | Unisoc BROM/解锁研究 |
| `submodules/CVE-2022-38691_38692` | `TomKing062` | 持久化签名绕过 |
| `submodules/action_big_resign_with_magisk` | `TomKing062` | 重签 vbmeta/boot |
| `submodules/spreadtrum_flash` | `TomKing062` | 下载模式工具 |
| `submodules/spd_dump` | `CE1CECL/spd_dump` | BROM 工具源码 |
| `submodules/action_spd_dump_it` | `TomKing062` | spd_dump 构建 |
| `submodules/ClashMetaForAndroid` | `MetaCubeX/ClashMetaForAndroid` | CMFA 代理 |
| `submodules/FlClash` | `concord-net/FlClash` | FlClash 代理 |
| `submodules/kali-nethunter` | `offensive-security/kali-nethunter` | NetHunter |
