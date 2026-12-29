# W527 5.10 + Android 12 GSI 的 QEMU 验证环境

在 QEMU `virt` 机器上运行 `kernel-5.10` 与 Android 12 GSI（phhusson v416
squeak arm64-ab-vanilla），给 5.10 内核改动提供主机侧运行时回归。W527 真机离线时
先用它验证内核通用部分与 Android 启动链路。

能验证：Android 内核子系统（binder/ashmem、4.14 Android ion、SELinux、cgroup、bpf）、
Android 12 启动流程（first-stage init、DT fstab、SELinux 策略运行时编译、second-stage
init、console shell）、任何架构无关的内核改动。

不能验证：展讯专有驱动（SharkL5 时钟、DPU/DSI、WCN、IOMMU、snd_soc/sprd、传感器），
QEMU virt 没有对应硬件节点，这些驱动不会 probe。

> **当前状态（2026-12-24，第三十一轮）**：
>
> - 驱动移植收口完成（内核 commit `c3ae69308`，`patches/kernel-5.10.patch` 1125 文件 /
>   15.99 MB）：同步 4.14 zdc-kernel 的 hx3918/da217/hynitron/dw_hyn/madev/WCN loopcheck
>   最新驱动改动，补齐 `i2c-sprd-hw`/`sc2703` 稳压器/`fan54015` 充电驱动，配置启用
>   `DRM_SPRD_GSP`、`I2C_SPRD_HW`、`REGULATOR_SC2703`、`CHARGER_FAN54015`、
>   `HID_KEYTOUCH`、`HID_MULTITOUCH`。显示真实面板路径的两个 modeset 阻断项
>   （`i2c-sprd` runtime PM 中断外部中止、`sprd_dsi` 首次 enable 跳过）已修代码，
>   待真机验证；QEMU 回归见第三十一轮。真机已于 2026-12-25 刷回 4.14 KSU 内核 #103
>   （KVM），12-29 升级刷入 #104（BakaSU main 177b0144），5.10 真机验证暂停。
> - 以下第三十轮记录保留为 2026-12-20 真机状态（v38 内核镜像未包含第三十一轮改动）。
>
> **真机状态记录（2026-12-20，第三十轮）**：
>
> - **真机已完整启动并显示系统界面**：Linux 5.10 + Android 12 GSI 在 W527 上达到
>   `sys.boot_completed=1`、`dev.bootcomplete=1`，`/data` f2fs FBE 正常，surfaceflinger /
>   system_server / SystemUI / Launcher3 存活，adb 在线，dmesg 无 Oops/panic；HWC 把
>   SurfaceFlinger 画面写到 `/dev/graphics/fb0`（412x502，30fps，SwiftShader 软件渲染），
>   fbcon 在 boot_completed 后解绑，开机自动显示系统界面；最终内核 v38（Image sha256
>   `da8f3ea4…`，cache-v38 镜像 sha256 `e4bd3fad…`，`kernel-5.10` 分支 `w527-full32`
>   commit `beb5128b4`：v35 补齐 FCM 6 GKI config、v36 平台 restart handler、
>   v37/v38 用 PMIC poweroff + RTC normal alarm 实现真正的冷重启，`adb reboot`
>   已连续两次验证通过）。详见第三十轮。
> - 真机启动路线为 UEFI boot（`boot-uefi-s16b.img`）+ cache FAT150 里的 `Image.efi` 与
>   原厂运行时 FDT，不是 full32 的 `sp9863a` p31 dtb 路线；可启动的 boot/cache/vendor
>   镜像已备份到 `/mnt/usb/data/W527-root/backup-20261220/`。
> - QEMU：`Image-5.10-qemu` sha256 `5b1968ec…`；full32 回归 `BOOT_COUNT=1 UPTIME=101.52`，
>   surfaceflinger/system_server/com.android.systemui 存活，`pvrsrvkm` 正常加载，
>   0 Oops/panic；pinctrl 重复/regulatory.db 加载失败/otg 警告均为 0 条。
> - 本地生成镜像（不入库）：`root/images/boot-5.10-full32.img`、
>   `5.10-dtb-p31-full32.img`（SPRD dt_table + AVB）、`5.10-sp9863a-1h10-full32.dtb`、
>   `vendor-5.10-full32.img`（FEC roots=2）；统一配置 `qemu/config-5.10-qemu`
>   （sha256 `8476d4f9…`）。
> - 工作区整理（2026-12-18，2026-12-25 再次清理）：旧 full 镜像、`kernel-5.10`/`kernel`
>   构建产物、`qemu/dl/`、`qemu/vendor.img`、`qemu/userdata.img` 已清理；`vendor.img`/
>   `userdata.img` 由 `start.sh` 首次运行自动重建（`vendor-root/` 保留），12-24 重建的
>   `vendor.img`/`userdata.img` 与 `kernel-5.10` 构建产物已于 12-25 清掉；`kernel-5.10`
>   源码在本地分支 `w527-full32`（基线 `9536d991b`，最新 commit `c3ae69308`）。
>   真机 vendor 配置与内核 `.config` 存于 `realdevice/`。

## 环境组成

| 文件 / 目录 | 作用 |
| --- | --- |
| `Image-5.10-qemu` | 5.10 内核 Image（当前 `kernel-5.10` 树编译，含 QEMU virt 所需选项） |
| `config-5.10-qemu` | 对应内核 `.config` 副本（W527 + QEMU 通用） |
| `virt-qemu.dts` / `virt-qemu.dtb` | QEMU `virt` 设备树 + 注入的 DT fstab（见下文） |
| `vendor-root/` / `vendor.img` | 256MiB vendor 分区；`vendor.img` 首次运行由 `start.sh` 从 `vendor-root/` 重建（当前已清理） |
| `userdata.img` | 1GB ext4 数据分区（vdb，挂 `/data`）；首次运行由 `start.sh` 自动创建（当前已清理） |
| `start.sh` | 前台启动 QEMU（串口到终端，`--graphic` 开 GTK 窗口，`--timeout` 限时） |
| `console.py` | 用 pty 驱动串口 shell 自动执行命令并保存日志，如 `./console.py "uname -a"` |
| `build-kernel.sh` | 重编 `kernel-5.10` 并同步 `Image-5.10-qemu` 与 `.config` |
| `logs/` | 启动与命令历史日志 |

system 分区直接用 `/mnt/usb/data/W527-root/gsi/aosp12/system-squeak-arm64-ab-vanilla.img`，
通过 `/tmp/opencode/qemu-system-overlay.qcow2`（qcow2 overlay，只读挂载）引用，
不改动原镜像。overlay 丢了会自动重建。

## 快速开始

```bash
cd ~/ldwj/w527/qemu
./start.sh                                   # 串口到当前终端，Ctrl-C 退出
./start.sh --graphic                         # 带 virtio-gpu 窗口（需桌面会话）
./start.sh --timeout 30 --log logs/run.log
./console.py "uname -a" "getprop ro.build.version.release"
./build-kernel.sh                            # 改完 kernel-5.10 后重编
```

改内核后验证流程：改 `~/ldwj/w527/kernel-5.10` 源码，跑 `./build-kernel.sh`，
再 `./console.py "..."` 或看启动日志。

## 启动参数与分区映射

QEMU 参数（`start.sh`）：

```text
-M virt,gic-version=3 -cpu cortex-a72 -smp 4 -m 4096 -no-reboot
-kernel Image-5.10-qemu -dtb virt-qemu.dtb
-append "console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=6 root=/dev/vda ro init=/init \
         androidboot.selinux=permissive androidboot.hardware=qemu"
```

块设备顺序：`vda` = system（GSI overlay，ro）、`vdb` = userdata（`/data`）、
`vdc` = vendor（`/vendor`，ro）。另有 virtio-rng 与可选的 virtio-gpu/tablet/keyboard。

内核配置在 W527 基础上增加了 4 项（对真机无害）：`CONFIG_VIRTIO_INPUT`、
`CONFIG_DRM_VIRTIO_GPU`、`CONFIG_HW_RANDOM_VIRTIO`、`CONFIG_RTC_DRV_PL031`。
其余所需项（`ARCH_SPRD` 之外的 ARM64 virt 支持、ARM_PSCI_FW、ARM_GIC_V3、PCI/PCI_HOST_GENERIC、
VIRTIO_PCI/MMIO/BLK/NET、SERIAL_AMBA_PL011、EXT4、FUSE、OVERLAY_FS、SELINUX、CGROUPS、
ASHMEM、ION、ANDROID_BINDER_IPC 等）原 W527 Android 配置里已有。

## 关键设计

GSI 镜像的 ext4 带 `orphan_file`（incompat 0x4000），5.10 ext4 不支持，所以
system 只能 ro 挂载（`root=/dev/vda ro`）；写入全部落在 userdata 与 `/tmp`。

GSI 的 system-as-root 镜像没有设备 fstab，Android 12 first-stage init 找不到 fstab 会
`InitFatalReboot`。解决方式是利用 init 的 DT fstab 读取路径
（`/proc/device-tree/firmware/android/fstab`）：用 QEMU `dumpdtb` 导出 virt 设备树，
经 `virt-qemu.dts` 在根下加 `firmware/android` 节点：

```dts
firmware {
    android {
        compatible = "android,firmware";
        fstab {
            compatible = "android,fstab";
            system { compatible = "android,system"; dev = "/dev/block/vda"; type = "ext4"; mnt_flags = "ro"; fsmgr_flags = "wait,first_stage_mount"; };
            vendor { compatible = "android,vendor"; dev = "/dev/block/vdc"; type = "ext4"; mnt_flags = "ro"; fsmgr_flags = "wait,first_stage_mount"; };
            data   { compatible = "android,data";   dev = "/dev/block/vdb"; type = "ext4"; mnt_flags = "noatime,nosuid,nodev"; fsmgr_flags = "wait,formattable"; };
        };
    };
};
```

first-stage init 据此把 `vda` 挂到 `/system`、`vdc` 挂到 `/vendor`、`vdb` 挂到 `/data`，
再 switch root 到 `/system`。

GSI 没有 `/vendor` 的 SELinux 策略，init 运行时编译策略需要
`/vendor/etc/selinux/plat_sepolicy_vers.txt` 等文件。`vendor-root/etc/selinux/` 放最小占位：

- `plat_sepolicy_vers.txt` = `32.0`（与 GSI Android 12 平台版本一致）
- `vendor_sepolicy.cil`、`plat_pub_versioned.cil`、`nonplat_sepolicy.cil`（空 CIL 占位）

init 用 GSI 自带的 `plat_sepolicy.cil`/`system_ext_sepolicy.cil` 加上这些空 vendor 策略
编译并加载成功（permissive 模式运行）。改 `vendor-root/` 后要删掉 `vendor.img` 重新生成
（`start.sh` 检测到缺失会重建，也可以 `rm vendor.img` 后启动一次）。

## 已验证（2026-12-16）

5.10.245 在 QEMU virt 上启动到 Android 12 console shell，串口可交互：

```text
console:/ $ uname -a
Linux (none) 5.10.245-g9536d991bb59-dirty #27 SMP PREEMPT Wed Dec 16 13:00:14 CST 2026 aarch64
console:/ $ getprop ro.build.version.release
12
console:/ $ getprop ro.build.fingerprint
google/treble_arm64_bvS/phhgsi_arm64_ab:12/SQ3A.220705.003.A1/221109:userdebug/test-keys
console:/ $ id
uid=2000(shell) gid=2000(shell) groups=2000(shell),1007(log),3009(readproc) context=u:r:shell:s0
```

启动日志关键节点（`logs/qemu-boot-6.log`）：`init first stage started` →
`ReadFstabFromDt` 成功 → `Switching root to '/system'` → `SELinux policy` 编译加载成功 →
`init second stage started` → servicemanager/hwservicemanager/audioserver 等 service 启动 →
`console:/ $`。

QEMU 环境已经抓到一个真机日志里很难看到的 5.10 bug 并修掉：4.14 ion 的
`ion_system_heap_create()` 写外部 `heaps[0]`，该数组由 `sprd_ion_probe()` 延迟分配；
QEMU 没有 `sprd,ion` 节点时数组为 NULL，device_initcall 阶段空指针 Oops 直接 panic。
修改：不再写 `heaps[0]`，直接 `ion_device_add_heap(heap)`。

## 当前状态（第二轮推进）

vendor 目录已补：`build.prop`（`ro.vndk.version=32`、`ro.vndk.lite=false`、
`ro.zygote.disable_gl_preload=true`）、`etc/vintf/manifest.xml`、
`etc/init/qemu-vendor.rc`、空 `etc/selinux/*_property_contexts`。

`qemu-vendor.rc` 做的事：

- `on early-init`：`service.adb.tcp.port=5555`、`ro.crypto.state=unencrypted`（QEMU
  无加密分区，zygote-start 条件之一）、`ro.zygote=zygote64_32`、放开 printk ratelimit
- `on late-fs`：置 `odsign.key.done=1` 和 `odsign.verification.done=1`（无 KeyMint
  HAL 时 odsign 永远等不到，卡住 post-fs-data 的 `wait_for_prop`）；启动 `qshell`
  （延迟 12s 重开串口 shell，默认 `console` 服务在 post-fs 会被 phh `rw-system.sh` 停掉）
- `on boot`：`stop surfaceflinger`（GSI 无 EGL 实现，SurfaceFlinger 一启动就 abort；
  它的 rc 里有 `onrestart restart zygote`，会和 `netd.rc` 的 `onrestart restart zygote`
  形成 zygote<->netd 重启死循环）
- 定义 `zygote` / `zygote_secondary` 服务（带 `stdio_to_kmsg`）：GSI 没有设
  `ro.zygote`，`import /system/etc/init/hw/init.${ro.zygote}.rc` 解析时为空不生效，
  所以由 vendor rc 定义 zygote 服务

已验证结果：`linkerconfig` 成功生成 `/linkerconfig/ld.config.txt`；zygote64/zygote
进程能起来并进入 preload（logcat 可见 `Zygote : Preloading classes...` /
`Verified 2763 classes from mainline modules`）；`/vendor/etc/vintf/manifest.xml`
把 keystore2 的 SIGSEGV（getHidlInstances 空指针）改成了 SIGABRT。

## 第三轮推进：zygote abort 根因与 system_server

zygote 每约 15s 收 SIGABRT 的根因抓到了（`logcat -b main`）：

```text
F zygote64: jni_internal.cc:748] JNI FatalError called: (system_server) Not allowlisted (38): /dev/kmsg_debug
F zygote64: runtime.cc:669] ... android::zygote::ForkCommon -> FileDescriptorTable::Create
```

zygote 本身 preload 已成功，死在这条路径上：vendor rc 里给 zygote 服务加的
`stdio_to_kmsg` 让 init 把它的 stdout 接到 `/dev/kmsg_debug`，zygote fork
system_server 时白名单检查拒绝该 fd。删掉 `zygote`/`zygote_secondary` 两处
`stdio_to_kmsg` 后：zygote64/zygote 稳定运行，`system_server` 成功 fork（`ps` 可见
`system 614 471 ... S system_server`）。

system_server 继续启动时卡在等 `installd` AIDL 服务（servicemanager lazy start
`ctl.interface_start aidl/installd` 返回 error 0x20，此时 init 还没走到
`on boot` 的 `class_start main`）。vendor rc 加 `on zygote-start start installd`
提前拉起 installd 后，`installd running`，system_server 继续（内存到 ~178MB，
进入 system_server 的线程 dump 阶段）。`sys.boot_completed` 仍未置位，主要缺口是
SurfaceFlinger（无 EGL 实现）和 KeyMint/audio 等 vendor HAL。

## 第四轮：system_server 卡点

修复 zygote/installd 后，`system_server` 稳定运行但每 1s 循环：

```text
W ServiceManager: Waited one second for SurfaceFlinger (is service started? are binder threads started and available?)
I servicemanager: Since 'SurfaceFlinger' could not be found, trying to start it as a lazy AIDL service
W libc: Unable to set property "ctl.interface_start" to "aidl/SurfaceFlinger": error code: 0x20
```

system_server 启动时阻塞等待 `SurfaceFlinger` 服务；SurfaceFlinger 因 GSI 无 EGL 实现被
vendor rc 停掉（见第三轮），servicemanager 的 lazy start 又因 `ctl.interface_start`
属性写入被拒（0x20）起不来。**不解决 SurfaceFlinger 就过不了这一步，`sys.boot_completed`
不会置位。**

尝试过的 SwiftShader 来源：Termux 的 `swiftshader_2025.06.25-2_aarch64.deb`（5MB）
解包后只有 `libvk_swiftshader.so` + `vk_swiftshader_icd.json`（Vulkan ICD），没有
EGL/GLES 库；Android 12 的 SurfaceFlinger 需要 EGL+GLES（或 ANGLE on Vulkan）。
下一步从 Android 模拟器/cuttlefish 的 arm64 vendor 镜像提取 ANGLE（`libEGL_angle.so`/
`libGLESv2_angle.so`）或旧版 `libEGL_swiftshader.so`/`libGLESv2_swiftshader.so`，
放进 `/vendor/lib64/egl/` 并在 vendor build.prop 设 `ro.hardware.egl=...`。

## 第五轮：ANGLE + SwiftShader 尝试

从 AOSP arm64-v8a-31_r03 模拟器镜像（`dl/arm64-31.zip`，635MB）的 vendor 分区提取
ANGLE 库：`libEGL_angle.so`、`libGLESv2_angle.so`、`libGLESv1_CM_angle.so` 放到
`vendor-root/lib64/egl/`；从 Termux 取 `libvk_swiftshader.so`（Vulkan 软件 ICD）、
`libc++_shared.so`、`libandroid-shmem.so` 放到 `vendor-root/lib64/`，
`/vendor/etc/vulkan/icd.d/vk_swiftshader_icd.json` 指向它；vendor build.prop 加
`ro.hardware.egl=angle`、`ro.hardware.vulkan=swiftshader`；去掉 `on boot stop
surfaceflinger`；vendor.img 扩到 64MB。

结果：SurfaceFlinger 越过了「couldn't find an OpenGL ES implementation」，ANGLE 加载
成功并进入 `GLESRenderEngine::chooseEglConfig`，但随后 abort：

```text
Abort message: 'no suitable EGLConfig found, giving up'
  #03 GLESRenderEngine::chooseEglConfig
  #04 SkiaGLRenderEngine::create
```

Termux 的 libvk_swiftshader.so 不支持 Android WINDOW surface（无
VK_KHR_android_surface WSI），ANGLE 给出的 EGLConfig 不满足 SurfaceFlinger 要求
（需要 EGL_PBUFFER_BIT|EGL_WINDOW_BIT + RGBA8888）。surfaceflinger 仍重启 → 它
rc 里的 `onrestart restart zygote` 再次引发 zygote/netd 重启循环（所以之前才 stop 它）。
下一步：换支持 Android WSI 的 Vulkan/EGL 实现（模拟器 vulkan.ranchu 需 goldfish
pipe 设备不可用；要么给 SwiftShader 补 VK_KHR_android_surface，要么找旧版
libEGL_swiftshader.so/GLES 库），或试 SurfaceFlinger 的 Vulkan/skia 后端属性绕开
EGLConfig 检查。

## 第六轮：EGL shim 尝试

为绕过 chooseEglConfig，用 NDK 编译了 `libEGL_swiftshader.so` shim（源码
`/tmp/opencode/egl_shim.c`，转发全部 99 个 ANGLE EGL 符号，拦截 eglChooseConfig 去掉
`EGL_WINDOW_BIT` 重试、eglGetConfigAttrib 伪造 WINDOW_BIT/ALPHA_SIZE=8/CAVEAT=NONE、
eglCreateWindowSurface 失败回退 pbuffer）；`libGLESv2_swiftshader.so`/`libGLESv1_CM_swiftshader.so`
是 ANGLE 库的 symlink，`ro.hardware.egl=swiftshader`。

结果：shim 被加载（`libEGL: loaded /vendor/lib64/egl/libEGL_swiftshader.so`，
`dlopen (libGLESv2_swiftshader.so) success`），但 ANGLE 在 Android 平台初始化 Vulkan
失败：

```text
E libEGL: ANGLE Error:Display.cpp:878 (initialize): ANGLE Display::initialize error 0:
  Internal Vulkan error (-3): Initialization of an object could not be completed for implementation-specific reasons
W libEGL: eglInitialize(...) failed (EGL_NOT_INITIALIZED)
```

原因：ANGLE 的 Android Vulkan display（DisplayVkAndroid）需要 `VK_KHR_android_surface`，
Termux 的 libvk_swiftshader.so 只支持 `VK_KHR_surface` + `VK_EXT_headless_surface`
（strings 验证无 android_surface）。下一步要么在 shim 的 eglGetDisplay 里改为
`eglGetPlatformDisplayEXT` 指定 ANGLE 的 headless/offscreen 平台（需确认该 ANGLE 构建
支持），要么换支持 VK_KHR_android_surface 的 ICD，或试模拟器的 vulkan.ranchu
（需 goldfish pipe 设备，QEMU virt 无）。

## 第七轮：旧版 SwiftShader GLES 让 SurfaceFlinger 通过 EGL

下载 AOSP API 29 老模拟器镜像（`dl/arm64-29.zip`，498MB），其 vendor 分区
（`dl/e29/vendor-part.img`）带旧版 guest 端纯软件 GLES 库：`libEGL_swiftshader.so`
（2.7MB）、`libGLESv2_swiftshader.so`（14MB）、`libGLESv1_CM_swiftshader.so`（13MB，
依赖 libcutils/libhardware/libnativewindow/libsync/libc++ 等 GSI 自带库，不依赖
Vulkan）。替换掉 ANGLE + Vulkan 方案，放 `vendor-root/lib64/egl/`，`vendor.img`
96MB。`libEGL: loaded /vendor/lib64/egl/libEGL_swiftshader.so` 等三库加载成功。

SurfaceFlinger 日志显示它已通过 EGL/GLES 初始化（不再有 OpenGL/EGLConfig 报错），
新的 abort 点是缺 HWComposer HAL：

```text
Abort message: 'failed to get hwcomposer service'
  Hwc2::impl::Composer::Composer -> HWComposer::HWComposer -> SurfaceFlinger::init
```

## 第八轮：移植 emulator vendor 的 graphics HAL

从 API31 emulator vendor 分区（整体 rdump 到 `/tmp/opencode/v31`）拷入：

- `/vendor/bin/hw/android.hardware.graphics.composer@2.3-service`、`allocator@3.0-service`
- `/vendor/lib64/hw/hwcomposer.ranchu.so`、`android.hardware.graphics.mapper@3.0-impl-ranchu.so`、`gralloc.default.so`
- `/vendor/etc/init/*graphics*.rc`，vendor manifest 写入 composer@2.3/allocator@3.0/mapper@3.0 三个 HIDL 声明
- v31/lib64 中 173 个非系统库；并从 GSI system.img 提取 `android.hardware.graphics.*@*.so`、`libfmq/libcrypto/libdrm/libgralloctypes` 到 `vendor-root/lib64`（vendor 进程 linker namespace 不能加载 /system/lib64 中这些库，否则报 CANNOT LINK）
- build.prop 加 `ro.hardware.hwcomposer=ranchu`、`ro.hardware.gralloc=default`；vendor.img 256MB

结果：composer/allocator 二进制手动运行不再 CANNOT LINK（probe56/57），crash buffer
不再有 SurfaceFlinger abort（`failed to get hwcomposer service` 已越过，SurfaceFlinger
进程 506 与 system_server 627 稳定存活）。但 `vendor.hwcomposer-2-3` /
`vendor.gralloc-3-0` 的 init service 没有成为常驻进程，hwservicemanager 仍循环报
`android.hardware.graphics.composer@2.1::IComposer/default is not registered`，
SurfaceFlinger 在 `HidlServiceManagement getService ... Trying again` 等 HWC 注册。
下一步查 composer 服务进程为何不常驻（手动运行/日志、是否需要改 exec 方式或设备节点）。

## 第九轮：virtio-gpu 设备与 composer 退出原因排查

`console.py` 的 QEMU 命令行补上 `-device virtio-gpu-pci -device virtio-tablet-pci
-device virtio-keyboard-pci`。启动日志确认内核 virtio-gpu DRM 正常 probe：

```text
[drm] Initialized virtio_gpu 0.1.0 0 for virtio5 on minor 0
virtio_gpu virtio5: [drm] fb0: virtio_gpudrmfb frame buffer device
crw-rw-rw- 1 root graphics 226, 0 /dev/dri/card0
crw-rw-rw- 1 root graphics 226, 128 /dev/dri/renderD128
```

前台运行 `/vendor/bin/hw/android.hardware.graphics.composer@2.3-service` 立即
`RC=1` 退出且无 stdout 输出（之前探测的“无输出”实际是立即失败）。`strings` 显示
composer service 通过 hw_get_module("hwcomposer") 加载 `hwcomposer.ranchu.so`，而
`hwcomposer.ranchu.so` 依赖 `/dev/dri/card0`（已有）与 `/dev/goldfish_sync`（不存在，
还有 cuttlefish 配置库）。下一步抓 composer 退出时的 logcat（-b all 全量，此前只看
main buffer 尾部被 SurfaceFlinger 等待日志淹没）确认退出点，考虑用 goldfish_sync
stub/mknod 或其他 HWC 实现（如用 virtio-gpu DRM 的 drm_hwcomposer）。

## 第十轮：抓到 composer 退出根因（goldfish_pipe）

`logcat -c` 后前台运行 composer 再 dump 全量日志，拿到真正退出原因：

```text
E android.hardware.graphics.composer@2.3-service: Couldn't set SCHED_FIFO: 1
D RanchuHwc: isMinigbmFromProperty: Is not using minigbm, in goldfish mode.
E ...composer@2.3-service: open_verbose_path:50: Could not open '/dev/goldfish_pipe': No such file or directory
E ...composer@2.3-service: open_verbose:121: both vsock and goldfish_pipe paths failed
E ...composer@2.3-service: connect: failed to connect to opengles pipe
E RanchuHwc: createPrimaryDisplay: Failed to get host connection
E RanchuHwc: OpenDevice: failed to initialize device displays.
E ...composer@2.3-service: failed to open hwcomposer device: Invalid argument
-> RC=1
```

`hwcomposer.ranchu` 是 goldfish 模拟器的 host 连接型 HWC（通过 `/dev/goldfish_pipe`
或 vsock 连 host 侧 OpenGLES 渲染），普通 QEMU virt 没有 goldfish pipe/host 服务，
无法使用；并不是缺 `/dev/goldfish_sync`。下一步需要换 HWC：

- 写一个 dummy HWC2 HAL 模块（实现 `hwc2_device_t` 函数表，让已有的
  `composer@2.3-service` 通过 `hw_get_module("hwcomposer")` 加载；NDK sysroot 无
  `hardware/hwcomposer2.h`，需要从 AOSP 源码取头），或
- 移植 AOSP `drm_hwcomposer`（基于 `/dev/dri/card0` virtio-gpu）

## 第十一轮：QEMU 上 Android 12 启动完成（sys.boot_completed=1）

最终链路：5.10 内核 + 自建 vendor + Android 12 GSI，在 QEMU virt（TCG）上约 68s 置位
`sys.boot_completed=1`，`./boot-auto.sh` 可复现：

```text
BOOT_COUNT=1 UPTIME=90.93
system 496 surfaceflinger
system 594 system_server
u0_a90 799 com.android.systemui
[68.4] init: processing action (sys.boot_completed=1) from (/system/etc/init/hw/init.rc:1197)
```

新增组件（都在本目录，各自有 build.sh，产物装进 vendor-root 后重建 vendor.img）：

- hwc-qemu：最小 HWC2 HAL（`hwcomposer.qemu.so`，`ro.hardware.hwcomposer=qemu`）。
  1024x768@5Hz 主显、接受所有图层、presentDisplay 空转、5Hz vsync 回调。
  vsync 周期从 60Hz 降到 200ms：TCG + 软件渲染下 60Hz 回调会灌满 SF 队列。
- mapper-qemu：最小 `IMapper@3.0` passthrough（替换
  `vendor/lib64/hw/android.hardware.graphics.mapper@3.0-impl-ranchu.so`）。
  importBuffer 克隆 handle、freeBuffer 释放、getTransportSize 回报 fd/int 数、
  createDescriptor 按 `[width,height,format,layerCount,usage_lo,usage_hi]` 编码、
  lock/unlock 对 handle 的 memfd 做 mmap。头文件用 host 上 Debian
  `hidl-gen 10.0.0+r36` 由 AOSP 12.1 的 .hal 生成（include/）。
  ABI 坑：NDK clang++ 默认 libc++ 命名空间 `std::__ndk1` 与平台 `std::__1` 不兼容，
  dlopen 报 `cannot locate symbol`。必须 `-nostdinc++ -isystem include/libcxx`
  （AOSP 12 libcxx 头）+ `-fno-rtti -fno-exceptions -nostdlib++`，并显式 NEEDED
  平台库（libhidlbase/libutils/libcutils/libc++/mapper@3.0.so），否则 dlopen 解析不到符号。
- allocator-qemu：最小 `IAllocator@3.0` 服务（`vendor/bin/hw/qemu-allocator`），
  allocate 解析上述 descriptor，用 memfd 建像素内存并编码 native_handle：
  `numFds=1 data[0]=memfd`，`numInts=8 data[1..8]=[magic 0x51454d55, w, h, format,
  stride, usage_lo, usage_hi, layerCount]`。emulator goldfish allocator 依赖
  /dev/goldfish_address_space，allocate 直接失败（`Failed to allocate ...: 7`）。
- gralloc-qemu：legacy gralloc HAL（`gralloc.qemu.so`，`ro.hardware.gralloc=qemu`）。
  SwiftShader 的 libEGL 通过 `hw_get_module("gralloc")` 加载，lock() 按 fd 缓存
  mmap handle 的 memfd 返回像素地址（默认 fb gralloc 不认我们的 handle，SwiftShader
  glClear 写空指针）。
- stub-libs：链接 dummy 库用的 GSI 平台 .so（libc++/libutils/libhidlbase/
  libhwbinder/libcutils/libbase/liblog/libbinder）。
- vendor HAL（从 `/tmp/opencode/v31` 的 API31 emulator vendor 抽取）：
  - health：`android.hardware.health@2.1-service` + `android.hardware.health@2.0-impl-2.1.so`
    （BatteryService 的 onStart 依赖，缺了 system_server 启动失败）
  - keymaster：`android.hardware.keymaster@4.1-service` + `keymaster@4.x` 库 +
    libkeymaster4*/libpuresoftkeymasterdevice.so（keystore2 legacy wrapper 用 SOFTWARE）
  - audio：`android.hardware.audio.service` + `audio@6.0-impl.ranchu.so` 等 +
    libaudioutils/libhidlmemory/android.hidl.memory@1.0（audioserver / AudioService）
  - libhwbinder.so/libbinder.so 放 vendor-root/lib64（vendor namespace 看不到系统库）
  - vintf manifest 增补 health(2.1)/keymaster(4.1)/audio(6.0)/audio.effect(6.0)。
    VINTF 坑：同一个 `<name>` 只能一个 `<hal>` 元素；同一 HIDL major 只能写最高
    minor 版本（写 2.0+2.1 会报 Duplicated major version），低 minor 由高 minor 兼容。
- vendor rc（qemu-vendor.rc）：
  - `setprop debug.renderengine.backend gles`：SkiaGL 动态 shader 路径下 SwiftShader
    4.1.0.5 的 Reactor JIT 运行约 80s 后在 `sw::Renderer::executeTask` 匿名 JIT 页
    SEGV_ACCERR 崩；SF 渲染卡顿还拖死 system_server（等 SF 卡 30-60s，watchdog
    WAITED_HALF/杀）。切旧 GLES 引擎后 SF 稳定、boot 一次通过。
  - 删除 zygote 的 `onrestart restart audioserver/media/netd` 和 zygote_secondary 的
    `onrestart restart zygote`：与 netd.rc 的 `onrestart restart zygote` 会形成
    zygote ↔ netd 重启死循环。
  - late-fs `mkdir /data/anr 0777 system system`（方便读 ANR，文件本身 0600 仍读不到）。
  - vendor rc 服务启动失败的根因：`Service::Start()` 在无 `seclabel` 时调用
    `ComputeContextFromExecutable()`（`getfilecon` + 域转换，permissive 下也做）；
    `mkfs.ext4 -d` 打的 vendor 分区没有 `security.selinux` xattr，`getfilecon` 失败；
    `/system/bin/sh`（→ mksh）也没有 init→shell 的域转换。两者都在 fork 前返回错误，
    不设 `init.svc.*` 也无 kmsg 日志（所以看起来像 `start` 静默失效）。修复：服务定义
    显式 `seclabel u:r:shell:s0`；health/keymaster/audio/allocator/composer 五个 HAL
    服务定义都写进 qemu-vendor.rc，并在 `on zygote-start` 里 start（自动拉起，无需手动）。

内核配置（kernel-5.10/.config，已重编 Image-5.10-qemu）：

- `CONFIG_BPF_UNPRIV_DEFAULT_OFF=n`：为 y 时 sysctl unprivileged_bpf_disabled=2
  （永久），netd 无 CAP_BPF/CAP_SYS_ADMIN，所有 bpf() 返回 EPERM，trafficcontroller
  起不来；system_server 调 `trafficSwapActiveStatsMap()` 抛 ServiceSpecificException 崩溃
- `CONFIG_NET_KEY=y`：netd 的 `synchronizeKernelRCU()` 用
  `socket(AF_KEY, SOCK_RAW, PF_KEY_V2)` 同步 RCU，缺 AF_KEY 返回 EAFNOSUPPORT(97)，
  同样让 system_server 在 `trafficSwapActiveStatsMap` 上崩
- `CONFIG_NETFILTER_XT_MATCH_BPF=y`：netd 用 iptables `-m bpf --object-pinned`
- 已有：CONFIG_BPF_SYSCALL/CGROUP_BPF/BPF_JIT

运行方式：`./boot-auto.sh`（内部 `console.py` 等启动后 70s 读 BOOT_COUNT 和进程
列表，5 个 HAL 服务由 qemu-vendor.rc 自动拉起）。调试用
`./console.py --min-wait N --settle S --hold H "cmd1" "cmd2"`。

## 第十二轮：VSP/JPG 驱动与 headset 节点移植（真机镜像 full16）

- VSP/JPG 从 4.14 移植到 5.10：`drivers/misc/{sprd_vsp,sprd_jpg}`、
  `include/uapi/video/{sprd_vsp.h,sprd_jpg.h,sprd_vsp_pw_domain.h,sprd_mmsys_pw_domain.h}`、
  `include/dt-bindings/soc/sprd,sharkl3-regs.h`、`drivers/devfreq/apsys/sprd_dvfs_vsp.h`
  （仅头；`CONFIG_SPRD_APSYS_DVFS_DEVFREQ` 未开时走直设父时钟分支）。
  依赖的 5.10 已有设施：4.14 sprd_ion（`sprd_ion_get_buffer`/`sprd_ion_get_phys_addr`）、
  `sprd_iommu_*`、`syscon_get_args_by_name`、`sharkl5-clk`（与 4.14 同源 1933 行）。
  唯一源码改动是 `sprd_vsp.c` 的 wakeup_source API 指针化
  （`wakeup_source_register` / `__pm_stay_awake(ptr)` / `__pm_relax(ptr)`）。
  Kconfig/Makefile 接入（`sprd_jpg/Kconfig` 的 help 缩进修成 tab 缩进 + `help`）。
- 配置（QEMU 与真机同步）：`CONFIG_SPRD_VSP=y`、`CONFIG_SPRD_JPG=y`
  （`SPRD_JPG_CALL_VSP_PW_DOMAIN=n`）、`CONFIG_SC27XX_ADC=y`（headset ADC 驱动）。
- DTS（`sp9863a-1h10.dts`，另含第十一轮的 pmic_eic/pmic_adc/&sprd_headset）：
  - `jpg: jpg-codec@62700000`：interrupts `<GIC_SPI 42 IRQ_TYPE_LEVEL_HIGH>`；
    syscons `<&s5_mm_ahb_regs 0x04 0x02>, <&s5_aon_apb_regs 0x00 0x200>`；
    `jpg_qos = <&s5_jpg_qos>`；`iommus = <&iommu_jpg>`；
    clocks `<&s5_aonapb_gate 7>, <&s5_mm_gate 1>, <&s5_mm_gate 7>,
    <&s5_mm_clk 6>, <&s5_pll2 10>, <&s5_pll2 3>, <&s5_pll2 9>`
  - `vsp: video-codec@20500000`：interrupts `<GIC_SPI 34 IRQ_TYPE_LEVEL_HIGH>`；
    syscons 5 组（ap_ahb reset 0x04/0x2800、pmu_apb 0x18/0x2000000、0x18/0x1000000、
    0xbc/0xff00、aon_apb 0x04/0x20）；`iommus = <&iommu_vsp>`；`sprd,qos = <&s5_vsp_qos>`；
    clocks `<&s5_apahb_gate 2>, <&s5_pll2 9>, <&s5_pll2 12>, <&s5_pll2 2>, <&s5_ap_clk 21>`
  - `s5_vsp_qos: qos@2`、`s5_jpg_qos: qos@4`（值照 4.14 DTB 的 `vsp_qos`/`jpg_qos`）
  - 数值全部取自 4.14 DTB（`/tmp/opencode/dtb_real.dts` 的 phandle 反查 + 4.14 dts 宏）。
- 产物与验证：
  - 真机：`root/images/boot-5.10-full16.img`（36700160B，sha256 e4fc585b…，AVB 重签，
    vmlinux 符号 `jpg_probe`/`vsp_probe`/`sc27xx_adc_probe`/`sprd_headset_soc_probe`）、
    `root/images/5.10-sp9863a-1h10-full16.dtb`（47935B，sha256 a94de9d6…，含
    headset + vsp + jpg + qos 节点，dtc 反编译确认）；配置 `qemu/config-5.10-w527-full16`。
  - QEMU：`qemu/Image-5.10-qemu` 更新为含 VSP/JPG/SC27XX_ADC 的构建（sha256 c64ca74b…），
    `./boot-auto.sh` 回归仍 `BOOT_COUNT=1`（sys.boot_completed=1 @78.4s，systemui 在跑）。

## 第十三轮：相机驱动移植（isp2.6 + sharkl5 + receiver_r2p1，真机镜像 full17）

- 栈选型：4.14 设备 DTB 的 `dcam@62900000` 是 `sprd,sharkl5-cam`（对应
  `modules/common/camera/core/isp2.6` + `adpt/sharkl5`），csi 节点的
  `syscon-names`/`clock-names`（`csi_dhpy_c_sel`、`mipi_csi_src` 等）对应
  `sensor/csi2/sprd/receiver_r2p1`；旧的 r2p0 版 `drivers/misc/sprd_camera` 与
  r2p0v2 CSI 均与真机 DTB 不匹配，未采用。
- 源码（`kernel-5.10/drivers/misc/sprd_camera/`）：
  - `isp2.6/{src,inc,adpt/sharkl5/{inc,block},test,compat}`：
    Makefile 定义 `PROJ_SHARKL5`，源文件按目录 wildcard。
  - `sensor/{sprd_sensor_core,sprd_sensor_drv,compat_sensor_drv}`、
    `csi2/receiver_r2p1/{csi_api,csi_driver,dphy_drv}`、`flash/flash_drv`、
    `common/`、`interface/`；uapi 头 `sprd_mm.h`、`sprd_img.h`、`mm_ahb.h` 等。
  - 5.10 兼容改动（`cam_compat.h` 以 `-include` 强制注入）：
    `struct timespec/timeval`、`ktime_get_ts`、`ktime_to_timeval`、`timespec_sub`、
    `do_gettimeofday`；`cam_core.c` 的 `setup_timer` 改 `timer_setup`；
    `sprd_sensor_core.c` 的 wakeup_source 改指针（`wakeup_source_register/unregister`）；
    `csi_api.c`/`dphy_drv.c` 的 `ioremap_nocache` 改 `ioremap`；
    sensor 驱动符号改名避开 `sprd_mcu.c` 冲突
    （`cam_sensor_set_voltage/cam_sensor_sync_lock/unlock`）。
  - 电源域：`drivers/soc/sprd/domain/mmsys_pw_domain_r6p0.c`（来自 4.14，
    匹配真机 DTB 的 `sprd,mm-domain`，导出 `sprd_cam_pw_on/off`、
    `sprd_cam_domain_eb/disable`），`CONFIG_SPRD_MM_PW_DOMAIN_R6P0=y`；
    未采用匹配 `sprd,cam-domain` 的 `camsys_pw_domain_r5p0.c`（真机 DTB 无此节点）。
- DTS（`sp9863a-1h10.dts`，全部经 dtc 反编译确认 phandle 解析正确）：
  - `&regulators` 增加 `LDO_VDDCAMIO`/`LDO_VDDCAMD0`/`LDO_VDDCAMA0`；
  - `mm_domain`（`sprd,mm-domain`，syscons pmu 0x24/0x24/0x10c + mm_ahb 0x0c，
    clocks 7 路 sharkl5：`s5_aonapb_gate 7`、`s5_mm_gate 7/8`、`s5_mm_clk 0/1`、
    `s5_pll2 15/25`）；`s5_anlg_phy_g10_regs@323f0000`；
  - `s5_i2c0: i2c@70300000` + `sensor_main@6c` / `sensor_sub@6e`（`sprd,sensor-*`，
    `sprd,phyid=1`、`csi=<&csi0>`、reset/power-down gpio 44/46、三路 regulator）；
  - `s5_mm_qos: mm-qos` 下 `dcam_qos@0`/`isp_qos@1`/`cpp_qos@2`/`mm_qos_threshold@5`；
  - `s5_mipi_csi_phy`（phy@0..4，syscons 用 `s5_anlg_phy_g10_regs`）；
  - `isp@62000000`、`csi@62300000/62400000/62500000`（`sprd,csi-regs0/1/2`，
    ip-version 0x200）、`cpp@62800000`、`dcam@62900000`（`sprd,sharkl5-cam`，
    4 段 reg、3 个中断、14 路时钟、qos/iommu 引用）。
- 产物与验证：
  - 配置 `qemu/config-5.10-w527-full17`（含 `CONFIG_SPRD_CAMERA=y`、
    `CONFIG_SPRD_MM_PW_DOMAIN_R6P0=y`）。
  - 真机：`root/images/boot-5.10-full17.img`（36700160B，sha256 1d6c04c1…，AVB 重签）、
    `root/images/5.10-sp9863a-1h10-full17.dtb`（54795B，sha256 46888013…）；
    vmlinux 含 `camcore_probe`、`sprd_mm_pw_notify_register`、
    `sprd_sensor_core_module_init`、`sprd_img_driver` 等符号。
  - QEMU：`qemu/config-5.10-qemu` 同步开启相机与 mm 电源域，`Image-5.10-qemu` 更新
    （sha256 1df86724…），`./boot-auto.sh` 回归仍 `BOOT_COUNT=1`（UPTIME=101.70，
    surfaceflinger/system_server 存活）。
  - 相机仅主机侧编译链接通过，未真机验证。

## 第十四轮：CPP 驱动（lite_r6p0）移植，真机镜像 full18

- 缺口：相机子系统缺 CPP（DTS 已有 `compatible = "sprd,cpp"` 的节点，5.10 树内无驱动
  匹配）。
- 选型：4.14 `modules/common/camera/cpp/` 有 lite_r3p0/r4p0/r5p0/r6p0 四版，取最新
  `lite_r6p0`（r5p0 带调试打印；r6p0 超时 5000、DEBUG 0、独立 cpp_ioctl.c、寄存器含
  BP trim/YUV regulate，且读 cpp_qos/awrqos 与 sprd,cam-ahb-syscon，与真机 DTS 匹配）。
  树内没有 BSP_BOARD_CAMERA_MODULE_CPP_VERSION 配置记录，若真机 CPP 异常可回退试 lite_r5p0。
- 源码：拷到 `drivers/misc/sprd_camera/cpp/`（cpp_core.c 内 `#define CPP_IOCTL` 后
  include cpp_ioctl.c，另有 dma_drv.c/rot_drv.c/scale_drv.c）；Makefile 增加
  `-I$(src)/cpp` 与 `cpp/*.c`。零改动通过 5.10 编译（用到的 uapi 头
  sprd_rot_k.h/sprd_scale_k.h/sprd_dma_copy_k.h 及 linux/sprd_iommu.h、linux/sprd_ion.h
  均已存在），全内核 Image 链接通过。
- 产物：`qemu/config-5.10-w527-full18`（内容与 full17/qemu 配置相同，CPP 编在
  CONFIG_SPRD_CAMERA 内）、`root/images/boot-5.10-full18.img`（36700160B，sha256
  87f7ebac…，AVB 重签）、`root/images/5.10-sp9863a-1h10-full18.dtb`（54795B，sha256
  46888013…，与 full17 相同）；vmlinux 含 `sprd_cpp_driver`、`sprd_cppcore_probe` 等
  26 个 cpp 符号。
- QEMU：`Image-5.10-qemu` 更新（sha256 eeaaa39d…，与真机 Image 同源），
  `./boot-auto.sh` 回归 `BOOT_COUNT=1`（UPTIME=101.62，
  surfaceflinger/system_server/com.android.systemui 存活）。
- CPP 仅主机侧编译链接通过，未真机验证。

## 第十五轮：FD 人脸检测与 flash 芯片驱动，真机镜像 full19

- FD：4.14 `modules/common/camera/fd/` 有 fd1.0/fd2.0 两版，取 fd2.0（带 model cfg/
  fine tune 与 sprd_iommu_restore，5.10 sprd_iommu 已提供该接口）。源码在
  `drivers/misc/sprd_camera/fd/`（fd_core.c/fd_drv.c/fd_reg.h），Makefile 加
  `-I$(src)/fd` 与 `fd/*.c`，零改动编译通过。
  - DTS 追加 `fd@62a00000`（`sprd,fd`，reg 0x62a00000 1MB，GIC_SPI 40，
    `interrupts_name = "fdraw"`，4 路 sharkl5 时钟 mm_gate 10/3、mm_clk 7、
    pll2 2，5 个 mm_ahb syscon：fd_eb/fd_rst/fd_save_rst/fd_lpc/fd_dvfs_eb，
    iommus=<&iommu_fd>，fd_qos=<&fd_qos>）与 `&s5_mm_qos` 下的 `fd_qos@3`
    （arqos/awqos = 0x01）。
- flash：4.14 `flash/` 下三个模块：框架 flash_drv（已编）加两颗 i2c 芯片驱动
  `ocp8137`（compatible `sprd,flash-ocp8137`）与 `sc2703s`（`sc2703s_drv.c` +
  `sc2703s_reg.h`）。两芯片驱动拷到 `drivers/misc/sprd_camera/flash/{ocp8137,sc2703s}/`，
  编进 CONFIG_SPRD_CAMERA，编译链接通过（vmlinux 含 `flash_init`、
  `sprd_flash_register`、`sprd_flash_ic_driver_init`、`sprd_flash_sc2703s_drvier_init`）。
  真机 4.14 DTB 中没有 flash 芯片节点（手表无闪光灯），两 i2c 驱动不会 probe；若真机
  需要闪光灯，按实际芯片型号补对应 i2c 节点（所需属性见驱动 of_match 与 probe）。
- 产物：
  - `qemu/config-5.10-w527-full19`（与 full18 配置相同，FD/flash 编在 SPRD_CAMERA 内）；
  - `root/images/boot-5.10-full19.img`（36700160B，sha256 653afacb…，AVB 重签）；
  - `root/images/5.10-sp9863a-1h10-full19.dtb`（55286B，sha256 e3a8f4d9…，新增 fd 节点与
    fd_qos，dtc 反编译确认）；
  - 裸 Image sha256 ab72e003…（30668808B）。
- QEMU：`Image-5.10-qemu` 同步为同一 Image（sha256 ab72e003…），`./boot-auto.sh`
  回归 `BOOT_COUNT=1`（UPTIME=101.64，surfaceflinger/system_server 存活）。
- FD/flash 仅主机侧编译链接通过，未真机验证。

## 第十六轮：GPU Rogue 驱动（展讯 DDK 1.11@5471373）移植，真机镜像 full20

- 源码来源：GitHub `copslock/sprd_bsp_modules` 仓库的 `gpu/rogue/`，是展讯 sharkl5 BSP
  的 PowerVR Rogue 完整 DDK 1.11@5471373 源码（`sharkl5_android` 构建目录 RVNC/BVNC
  `22.102.54.38`，含 `services/system/rgx_sprd` 展讯平台适配与 `platform/sharkl5`），
  拷入 `~/ldwj/w527/drivers/gpu-rogue/`。
- 5.10 内核适配（构建脚本 `drivers/gpu-rogue/build-pvrsrvkm.sh`，KERNELDIR=5.10，
  `CROSS_COMPILE=aarch64-linux-gnu- KERNEL_CC=clang`，假 JDK/Android/NDK 环境在
  `drivers/gpu-rogue/build-env/`，5.10 树已 `modules_prepare` 生成 `scripts/module.lds`）：
  - `osfunc.c`：`getrawmonotonic`+`struct timespec` 改 `ktime_get_raw_ts64`+
    `struct timespec64`；`down_write/up_write(&mm->mmap_sem)` 改
    `mmap_write_lock/unlock()`；`ioremap_nocache` 改 `ioremap`。
  - `osfunc_arm64.c`：`get_dma_ops`+`dma_ops->sync_single_*` 改标准
    `dma_sync_single_for_device/cpu()`。
  - `physmem_osmem_linux.c`：一处无条件 4 参 `vm_map_ram` 改 3 参；其余通过
    `PVRSRV_FORCE_SLOWER_VMAP_ON_64BIT_BUILDS=1` 走 vmap/vunmap 分支保留原 pgprot。
  - `pvr_debug.c`：`PVRDebugFSCreateEntry/RemoveEntry` 改名 CreateFile/RemoveFile 并
    去掉多出的 NULL 参数；`physmem_dmabuf.c`：删 5.10 已移除的 `dma_buf_ops.map`，
    `dma_buf_kmap/kunmap` 逐页循环改 `dma_buf_vmap/vunmap` 整块。
  - `dma_support.c`：`__get_order` 改 `get_order`。
  - 同步机制：加 `export KERNEL_PATH := kernel4.14`（sharkl5_android Makefile）与
    `SUPPORT_DMA_FENCE=1`，走 DDK 原生 dma-fence 路径（`pvr_sync_file.o`、
    `pvr_fence.o`、`pvr_sw_fence.o`、`pvr_counting_timeline.o`），不依赖 5.10 已删除的
    `drivers/staging/android/sync.h`。
  - 符号校验：`cp kernel-5.10/vmlinux.symvers kernel-5.10/Module.symvers` 后重跑
    modpost/链接通过（220 个未定义符号全部在 5.10 内核导出表中；CONFIG_MODVERSIONS=n）。
- 模块产物：`drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko`（strip-debug 后
  1840880B，sha256 `cebf5f55…`，含第十七轮两处运行时修复；同目录保留未 strip 版
  16MB）。modinfo：vermagic
  `5.10.245-g9536d991bb59-dirty SMP preempt mod_unload aarch64`，alias
  `of:N*T*Csprd,rogue`。
- 固件：驱动 `RGXLoadAndGetFWData` 按 BVNC 请求 `rgx.fw.22.102.54.38`（失败回退
  `rgx.fw.22.102p.54.38`）。已从 GitHub `knulli-cfw/ge8300-drivers`（同 BVNC
  22.102.54.38）下载 `rgx.fw.22.102.54.38`（118784B，sha256 `26202635…`，MIPS ELF）
  与 `rgx.sh.22.102.54.38`（404192B）到 `drivers/gpu-rogue/firmware/`。部署时放设备
  `/vendor/firmware/`（或 `/lib/firmware/`）。
- DTS（`sp9863a-1h10.dts`）：
  - `&regulators` 增加 `vddmodem: DCDC_MODEM`（min 200000 / max 1596875，
    always-on）；
  - 新增 `s5_gpu_dvfs_apb_regs: syscon@60110000` 与 `s5_gpu_qos: qos@0`
    （arqos/awqos=6，arqos/awqos-threshold=0xf）；
  - 新增 `gpu: gpu@60000000`（`sprd,rogue`，1MB reg，`gpu-supply=<&vddmodem>`，
    9 个 syscons + syscon-names，`sprd,syscon-pmu-apb=<&s5_pmu_apb_regs>`，
    IRQ GIC_SPI 60，`operating-points`/`sprd,dvfs-lists`（384/512/614.4/768/800 MHz，
    clk 列 6..10 对应 5 个父时钟源）/`sprd,dvfs-scene-*`，`sprd,qos=<&s5_gpu_qos>`，
    11 路 clocks：`s5_aonapb_gate 8`、`s5_gpu_clk 0..4`、`s5_pll2 2/8/21/1/27`）。
    dtc 反编译确认 gpu-supply→DCDC_MODEM、qos→qos@0、clock phandle 全部正确。
  - 5.10 DTS 原有 `s5_gpu_apb_regs@60100000` 与 `s5_gpu_clk`
    （`sprd,sharkl5-gpu-clk`，0x60100000）直接复用。
- 产物：`root/images/boot-5.10-full20.img`（36700160B，sha256 `353909f7…`，内核
  Image 与 full19 相同 `ab72e003…`）、`root/images/5.10-sp9863a-1h10-full20.dtb`
  （56624B，sha256 `a5e31163…`）、`qemu/config-5.10-w527-full20`（同 full19）。
  QEMU Image 未变（`ab72e003…`），启动结果沿用 `BOOT_COUNT=1 UPTIME=101.64`。
- 未真机验证：原厂 Android 9 vendor 用户态库应为展讯 BSP 配套 DDK 1.11@5471373，
  但 KM/UM 版本握手、固件兼容性（固件来自同 BVNC 的 GE8300 1.11 包）、GPU 上电与
  DVFS 需真机日志确认。

## 第十七轮：QEMU 实载 pvrsrvkm.ko 理论验证（捕获并修复两处 5.10 崩溃）+ 配置审计

- QEMU 实载方法：GSI 为 user 构建（shell uid=2000，无可用 su），改把模块放进
  `qemu/vendor-root/pvrsrvkm.ko` 并在 `qemu/vendor-root/etc/init/qemu-vendor.rc` 的
  `on zygote-start` 段加 `insmod /vendor/pvrsrvkm.ko`，重建 `vendor.img`（备份
  `/tmp/opencode/vendor.img.bak`）。
- 首轮 insmod 触发 panic #1：`dma_sync_single_for_device+0x18` NULL 解引用
  （栈：`PVRSRVDriverInit → TLStreamCreate → DevmemAllocateExportable →
  CacheOpExec → OSCPUCacheFlushRangeKM`，模块初始化早期 `psDevConfig->pvOSDevice`
  还是 NULL）。修复 `osfunc_arm64.c` 的三个 cache range 函数：dev 为空时回退
  `caches_clean_inval_pou(pvVirtStart, pvVirtEnd)`（5.10 arm64 导出符号），dev 非空
  仍走 `dma_sync_single_for_device/cpu`。
- 第二轮 insmod 触发 panic #2：`of_clk_get+0x24` NULL 解引用。根因：模块 init 自注册
  名为 `rgxnohw` 的占位 platform device（无 of_node），probe 进 `RgxSprdInit →
  RgxFreqInit → of_clk_get(NULL, ...)`。真机上 DT 的 `gpu@60000000`
  （compatible `sprd,rogue`）先经 of_match_table 匹配 probe，占位设备的第二次 probe
  会被 `SysDevInit` 的 `gsDevices[0].pvOSDevice` 检查挡掉；QEMU 无该 DT 节点所以占位
  设备先跑。修复 `platform/sharkl5/sysconfig.c` 的 `SysDevInit` 入口：
  `pvOSDevice` 或 `of_node` 为空直接返回 `PVRSRV_ERROR_INVALID_DEVICE`。
- 第三轮 insmod 成功：
  - `/proc/modules`：`pvrsrvkm 1544192 0 - Live 0x0000000000000000 (O)`
  - `/sys/bus/platform/drivers/pvrsrvkm` 已注册
  - dmesg 仅预期日志：`pvrsrvkm: loading out-of-tree module taints kernel.`、
    `PVRSRVDeviceCreate: Failed to get device config (PVRSRV_ERROR_INVALID_DEVICE)`、
    `[drm:pvr_drm_load] failed to create device node ...`，无 panic。
  - 改动后的 ko：1840880B，sha256 `cebf5f55…`。
- 带 vendor insmod 的 `./boot-auto.sh` 回归：`BOOT_COUNT=1 UPTIME=101.69`，
  surfaceflinger/system_server/com.android.systemui 存活（`logs/boot-full20-insmod.out`）。
- 配置/DTS 理论审计（DTB 113 个 compatible vs vmlinux + `.config`）发现真机配置缺口
  （待下一轮补）：
  - 源码已在树内但 CONFIG 未启用：`I2C_SPRD`（DTS i2c0/i2c3 `sprd,sc9860-i2c`）、
    `SERIAL_SPRD`（`sprd,ums312-uart`）、`GPIO_SPRD`（ap_gpio `sprd,sc9860-gpio`）、
    `SPI_SPRD`（spi0-3 `sprd,sc9860-spi`）、`PINCTRL_SPRD`/`PINCTRL_SPRD_SC9860`、
    `SPRD_DMA`（`sprd,sharkl5-dma`）、`DRM_SPRD_GSP`（`sprd,gsp-core`）、
    `CHARGER_SC2731`、`FUEL_GAUGE_SC27XX`、`SPRD_THERMAL`。
  - 4.14 设备 DTB 有而 5.10 DTS 缺的节点：spi0-3（spi2 下挂指纹 `fingerprint@2`）、
    PMIC 子节点 `fgu@c00`/`typec@380`/`fchg@400`/`tsensor@1b34`、`battery`
    （simple-battery 参数）、`extcon-gpio`、thermal sensors/zones；
    4.14 `drivers/power/supply/eta6947-charger.c`（`eta,eta6947_chg`，
    i2c charger@6a）未移植 5.10。
  - 审计误报：`sprd,csi-regs0/1/2`（sensor 驱动按 phandle 初始化，无独立 platform
    driver）、`sprd,sc9863a-*` 时钟（sc9863a.dtsi 残留节点，未被引用）、
    `sprd,rogue`（外部 .ko）、`sprd,sc27xx-*`（驱动实际匹配 `sprd,sc2730-*` 第二
    compatible）、`android,CustomIPI`（trusty 主兼容 `android,trusty-smc-v1` 已存在）。

## 第十八轮：真机驱动 CONFIG 补齐 + eta6947/FGU 移植 + DTS 补全，真机镜像 full21

- 启用 CONFIG（在 full20 基础上）：`I2C_SPRD`、`SERIAL_SPRD`+`SERIAL_SPRD_CONSOLE`、
  `GPIO_SPRD`、`SPI_SPRD`、`PINCTRL_SPRD`、`PINCTRL_SPRD_SC9860`、`SPRD_DMA`、
  `DRM_SPRD_GSP`、`CHARGER_SC2731`、`FUEL_GAUGE_SC27XX`、`CHARGER_MANAGER`、
  `SPRD_THERMAL`、`EXTCON`/`EXTCON_USB_GPIO`。
  - GSP 编译修复：拷入 4.14 的 `include/drm/gsp_cfg.h`、`include/drm/gsp_{lite_r2p0,
    lite_r3p0,r6p0,r7p0,r8p0}_cfg.h`、`include/uapi/drm/gsp_cfg.h`；`gsp_kcfg.h` 补
    `struct timespec` 兼容定义；`gsp_core.c` 的 `setup_timer` 改
    `timer_setup`+`from_timer`（`gsp_core.h` 原型同步）；DTS `gsp_core0` 的
    compatible 补 `"sprd,gsp-lite_r3p0-sharkl5"`（4.14/5.10 驱动 of_match 都没有
    `sprd,gsp-core`）。
- 移植 `eta6947-charger.c`（4.14 原厂 1370 行，i2c `eta,eta6947_chg`）与 4.14
  `sc27xx_fuel_gauge.c`（支持 sc2730，替换 5.10 上游 1352 行版；5.10 上游备份
  `/tmp/opencode/sc27xx_fuel_gauge.c.5.10-upstream`）。配套：
  - `include/linux/power_supply.h`：enum 末尾加 `POWER_SUPPLY_PROP_USB_HC/USB_OTG/
    CHARGE_ENABLED/CHARGE_COUNTER_EXT/FEED_WATCHDOG`，`power_supply_propval` 加
    `int64val`，新增 `power_supply_vol_temp_table`/`power_supply_capacity_temp_table`/
    `power_supply_charge_current` 与 `power_supply_battery_info` 的
    temp/cap/resistance 表字段与 `cur`；`power_supply_sysfs.c` 属性表同步加 5 项；
    `power_supply_core.c` 的 `power_supply_get_battery_info` 初始化 `cur.*=-EINVAL`
    并解析 `charge-{sdp,dcp,cdp,aca,unknown,fchg}-current-microamp`。
  - `charger-manager.h` 加展讯 `enum cm_event_types`/`cm_notify_event` 声明，
    `charger-manager.c` 加空实现（5.10 无展讯通知链，非必需联动暂缺）。
  - `drivers/power/supply/{Kconfig,Makefile}` 加 `CHARGER_ETA6947`。
- DTS（`sp9863a-1h10.dts`）：
  - aliases 补 `i2c0/i2c3/i2c4`、`spi0-3`（i2c-sprd/spi-sprd 用 `of_alias_get_id`
    取控制器号，原 i2c3 也缺别名）。
  - `&regulators` 加 `vddusb33: LDO_VDDUSB33`；`&pmic` 加 `sprd,sc27xx-syscon`
    （reg 三值 0x1800/0x1ba0/0x1b98）、`fgu@c00`、`typec@380`、`fchg@400`
    （disabled）、`tsensor@1b34`（osc/tout 子节点）。
  - `&{/soc}` 加 `i2c4@70700000`（apapb_gate 13/ap_clk 8/GIC_SPI 15）与
    `charger@6a`（eta6947，phys=<&hsphy>、monitored-battery=<&bat>、
    extcon=<&extcon_gpio>、otg-vbus regulator）；`spi0-3@70{8,9,a,b}00000`
    （GIC_SPI 5-8、时钟 apapb_gate 5-8/ap_clk 9-12/pll2 3，spi2 下
    `fingerprint@2` microarray,mafp 9.6MHz、暂不带 fpint-gpios）；`hsphy@323b0000`
    （`sprd,sharkl5-phy`、syscon-enable/anag2、vddusb33、extcon）；thermal sensor
    节点 `cluster0-sensor@15`/`cluster1-sensor@16`/`soc-sensor@17`（
    `sprd,cluster0/1/soc-thermal`）。
  - `&{/}` 加 `bat: battery`（simple-battery 全部参数含 ocv 表与 charge-*-current）、
    `extcon_gpio`（`linux,extcon-usb-gpio`，vbus-gpios=<&pmic_eic 0 0>）、
    `thermal-zones/soc-thmzone`（polling-delay + 3 trips，无 cooling-maps）。
- 产物：`root/images/boot-5.10-full21.img`（36700160B，sha256 `dd94dd95…`，Image
  30892032B，sha256 `04f6bf3d…`）、`root/images/5.10-sp9863a-1h10-full21.dtb`
  （61729B，sha256 `256031ae…`）、`qemu/config-5.10-w527-full21`；vmlinux 含
  `eta6947_charger_driver/probe`、`sc27xx_fgu_probe`、`sprd_i2c_driver`、
  `sprd_spi_driver`、`sprd_gpio_driver`、`sprd_dma_driver`、`gsp_core_hang_handler`、
  `usb_extcon_driver` 等。
- QEMU：`Image-5.10-qemu` 更新为 `04f6bf3d…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.63`（第一次运行因 surfaceflinger 75s SIGABRT 重启 zygote
  后 101s 未完成，历史 full19/20 也有同类 SwiftShader 崩溃；重跑通过）。pvrsrvkm.ko
  仍正常加载并返回 `PVRSRV_ERROR_INVALID_DEVICE`（无 DT gpu 节点）。
- compatible 审计（127 个，vmlinux 缺 38）：新匹配成功的串确认在 vmlinux
  （`sprd,sc9860-i2c/spi/gpio`、`sprd,sharkl5-dma`、`sprd,gsp-lite_r3p0-sharkl5`、
  `eta,eta6947_chg`、`sprd,sc2730-fgu`、`sprd,sharkl5-phy`、`linux,extcon-usb-gpio`）。
  新发现的真缺口（下一轮）：
  - **PMIC 子驱动 compatible 不匹配 sc2730**：5.10 的 `sc27xx_adc.c`（仅
    `sprd,sc2731-adc`）、`gpio-pmic-eic-sprd.c`（`sprd,sc2731-eic`）、
    `rtc-sc27xx.c`（`sprd,sc2731-rtc`）都不匹配真机节点的 `sprd,sc27xx-*`/
    `sprd,sc2730-*`；`sc2730-regulator.c` 的 platform_driver 无 of_match_table
    （`.name="sc27xx-regulator"`），of_platform_populate 后不会绑定 → adc/eic/
    regulator/rtc 在真机上不 probe（fgu 依赖 pmic_adc、pmic_eic）。
  - typec/fast-chg/tsensor 驱动（4.14 `sc27xx_typec.c`、`sc2730_fast_charger.c`、
    `sc27xx_tsensor_thermal.c`）与 thermal 系列（`sprd_cluster0/1_thm.c`、
    `sprd_soc_thm.c`、`sprd_thm_comm.c`、`sprd_cpu_cooling.c`、`spmd`）未移植。
  - ap-eic 节点（`sprd,sharkl5-eic-*`）与 `GPIO_EIC_SPRD` 未补，指纹 `fpint-gpios`
    暂缺；pinctrl 驱动 5.10 匹配 `sprd,sc9860-pinctrl` 而真机节点为
    `sprd,sharkl5-pinctrl`（DTS 未加 pinctrl 节点）。
  - 审计误报（同第十七轮）：`sprd,csi-regs*`、`sprd,sc9863a-*` 残留时钟、
    `sprd,rogue`（外部 ko）、`sprd,headset`/`audio-codec-dig-agcp`、
    `sprd,sc27xx-*` 前缀（第二 compatible `sc2730-*` 匹配）、`android,CustomIPI`、
    `sprd,gsp-core`（第二 compatible 匹配）、`sprd,sp9863a-1h10`（machine）、
    coresight 节点（未配 CONFIG_CORESIGHT）。

## 第十九轮：PMIC sc2730 兼容 + typec/tsensor/thermal 驱动移植 + ap-eic/pinctrl，真机镜像 full22

- PMIC 子驱动 sc2730 兼容：
  - `sc27xx_adc.c` 换为 4.14 版（含 sc2730_adc_scale_init/sc2730_data；5.10 上游备份
    `/tmp/opencode/sc27xx_adc.c.5.10-upstream`）。
  - `gpio-pmic-eic-sprd.c` 换为 4.14 版（支持 `sprd,sharkl5-eic-*` 与多段 reg；
    备份 `/tmp/opencode/gpio-eic-sprd.c.5.10`），of_match 增加 `sprd,sc27xx-eic`/
    `sprd,sc2730-eic`；开 `CONFIG_GPIO_EIC_SPRD=y`。
  - `rtc-sc27xx.c` of_match 加 `sprd,sc2730-rtc`；`sc2730-regulator.c` 增加
    `of_match_table`（`sprd,sc27xx-regulator`/`sprd,sc2730-regulator`）。
  - **修复 `drivers/regulator/Makefile` 漏掉 `obj-$(CONFIG_REGULATOR_SC2730)
    += sc2730-regulator.o`**（此前 CONFIG 为 y 但驱动从未编进 vmlinux）。
  - `sc27xx-poweroff.c` 增加 of_match_table（`sprd,sc27xx-poweroff`/
    `sprd,sc2730-poweroff`）。
- 驱动移植：
  - `drivers/usb/typec/sc27xx_typec.c`（4.14）：加 `<linux/extcon-provider.h>`；
    按 5.10 typec 框架把 dr_set/pr_set/vconn_set 改成 `struct typec_port *` 签名并挂
    `typec_capability.ops = &sc27xx_typec_ops`；Kconfig `USB_SC27XX_TYPEC`，
    `CONFIG_TYPEC=y`。
  - `drivers/thermal/sc27xx_tsensor_thermal.c`（4.14）：Kconfig
    `SC27XX_TSENSOR_THERMAL`。
  - `drivers/thermal/sprd_thermal.c` 替换为 4.14 展讯框架版（5.10 上游版备份
    `/tmp/opencode/sprd_thermal.c.5.10-upstream`），加 `sprd_thm_comm.c/h`、
    `sprd_cluster0_thm.c`、`sprd_cluster1_thm.c`、`sprd_soc_thm.c`、
    `sprd_dedicate_thm.c`；Kconfig/Makefile 加 `SPRD_DEDICATE_THERMAL`、
    `SPRD_CLUSTER0_THERMAL`、`SPRD_CLUSTER1_THERMAL`、`SPRD_SOC_THERMAL`（均 y），
    编译 0 error。
  - pinctrl：`pinctrl-sprd.c/h` 换为 4.14 版（备份
    `/tmp/opencode/pinctrl-sprd.{c,h}.5.10`），加 `pinctrl-sprd-sharkl5.c` 与 4.14
    `pinctrl-sprd-sc9860.c`（匹配 5 参数框架），Kconfig
    `PINCTRL_SPRD_SHARKL5=y`，补 `<linux/of_device.h>`。
- DTS（`sp9863a-1h10.dts`）：
  - `&{/soc}` 加 ap-eic 四节点 `eic_debounce@32000000`/`eic_latch@32000080`/
    `eic_async@320000a0`/`eic_sync@320000c0`（`sprd,sharkl5-eic-*`，4 段 reg，
    GIC_SPI 72）与 `pin_controller: pinctrl@32450000`（`sprd,sharkl5-pinctrl`，
    暂不含 pinmux 子节点）；
  - `fingerprint@2` 加 `fpint-gpios = <&eic_sync 13 0>`；
  - `&pmic` 加 `poweroff@1820`。
  - 尚未补：`ap_thm0/1/2`（thermal@32200000/210000/220000）与 `ap_efuse` nvmem
    calib cells、thermal-zones 的 cluster0/1/gpu 等完整 zones（当前仅 soc-thmzone）。
- 产物：`root/images/boot-5.10-full22.img`（36700160B，sha256 `ba9c6520…`，内 Image
  30986240B，sha256 `15bf4a78…`）、`root/images/5.10-sp9863a-1h10-full22.dtb`
  （62837B，sha256 `936e3ed8…`）、`qemu/config-5.10-w527-full22`；vmlinux 含
  `sc2730_regulator_probe/driver`、`sc27xx_adc_driver`、`sc27xx_typec_driver`、
  `sc27xx_fgu_probe`、`sprd_eic_driver`、`sprd_pinctrl_core_probe` 等。
- compatible 审计（133 个，vmlinux 缺 34，较 full21 少 4）：确认已在 vmlinux：
  `sprd,sc2730-regulator`/`sc27xx-regulator`、`sprd,sc2730-adc`、
  `sprd,sc27xx-eic`/`sc2730-eic`、`sprd,sc2730-rtc`、`sprd,sc2730-typec`、
  `sprd,sc2730-tsensor`、`sprd,cluster0-thermal`/`cluster1-thermal`/`soc-thermal`、
  `sprd,sharkl5-pinctrl`、`sprd,sc2730-poweroff`。剩余 34 项几乎全为审计误报/残留
  （`sprd,sc27xx-*` 前缀由第二 compatible 匹配；`sprd,csi-regs*`；
  `sprd,sc9863a-*` 残留时钟；`sprd,gsp-core` 第二 compatible；`sprd,rogue` 外部 ko；
  `sprd,headset`/`audio-codec-dig-agcp`；`android,CustomIPI`；coresight；machine
  compatible）；真实剩余：`sprd,sc27xx-fast-chg`（fchg 节点 disabled、fast charger
  驱动未移植）与未加的 ap_thm thermal 节点。
- QEMU：`Image-5.10-qemu` 更新为 `15bf4a78…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.62`（logs/boot-full22b.out，surfaceflinger/system_server/
  com.android.systemui 存活）。

## 第二十轮：cache-efuse/fast charger 移植 + ap_thm/thermal-zones/pinctrl 子节点，真机镜像 full23

- 驱动移植：
  - `drivers/nvmem/sprd_cache_efuse.c`（4.14 `sprd,sharkl5-cache-efuse`，
    `CONFIG_SPRD_CACHE_EFUSE=y`）；5.10 适配：`vm_map_ram(pages,count,-1,prot)` 改
    `vmap(pages, count, VM_MAP, prot)`，`vm_unmap_ram` 改 `vunmap`（保留 nocache prot）。
  - `drivers/power/supply/sc2730_fast_charger.c`（4.14 `sprd,sc2730-fast-charger`，
    `CONFIG_FAST_CHARGER_SC2730=y`）；DTS `fchg@400` 保持 disabled（与 4.14 一致）。
  - `CONFIG_GENERIC_ADC_THERMAL=y`（给 `tboard_thermistor`）。
- DTS（`sp9863a-1h10.dts`，由 `/tmp/opencode/gen_full23.py` 从 reverse DTB 转换，
  仅按属性白名单 `thermal-sensors/cooling-device/trip/io-channels/clocks/nvmem-cells/
  interrupt-parent` 做 phandle→label 替换）：
  - 新增 `cache_efuse: efuse@15c00`（含 thm0/1/2 sign/ratio/sen cells 与 dvfs bin
    cells）；`&{/soc}` 加 `ap_thm0/1/2`（`thermal@32200000/210000/220000`，
    `sprd,sharkl5-thermal`，`clocks=<&s5_aonapb_gate 32/33/34>`，nvmem-cells 引用
    cache_efuse cells，子节点 prometheus0/ank1/ank2/prometheus1、cputop/ank0、
    gpu-sensor）；`tboard_thermistor`（`generic-adc-thermal`，io-channels=<&pmic_adc 1>，
    含 lookup table）；`tsensor@1b34` 加标签 `pmic_tsensor`。
  - 删除 full21 的精简 `soc-thmzone`，换成 4.14 完整 `thermal-zones`（soc-thmzone、
    prometheus/ank1/ank2/prometheus0/ank/ank0/gpu/cluster0/cluster1/osctsen/outtsen/
    board 共 13 个 zone，含 trips 与 cooling-maps）及根级 `cooling-devices`
    （cluster0/1-cooling）、`gpu-cooling-devices`（gpu-cooling0）。
  - `&pin_controller` 补 7 个 pinmux 子节点（iis-matrix-cfg-inf0@e/f、
    iis-matrix-cfg-inf1@f、vbc-iis-inf-sys@0/1、extint0_gpio144、extint0_eic0）。
  - dtb 编译通过（69,172B）。
- 产物：`root/images/boot-5.10-full23.img`（36700160B，sha256 `a4c40bdb…`，内 Image
  31053824B，sha256 `3ac481b9…`）、`root/images/5.10-sp9863a-1h10-full23.dtb`
  （69172B，sha256 `dbda79d2…`）、`qemu/config-5.10-w527-full23`。
- compatible 审计（138 个，vmlinux 缺 35）：
  - 新增确认 OK：`sprd,sharkl5-cache-efuse`、`sprd,sharkl5-thermal`、
    `generic-adc-thermal`、`sprd,sc2730-fast-charger`；`sprd,sc27xx-regulator`
    因 sc2730-regulator 编入已不再 missing。
  - 新增 2 项真实缺失（cooling 驱动未移植）：`sprd,cluster-cooling`（4.14
    `sprd_cpu_cooling.c`/`sprd_cpu_device.c` 依赖 4.14 cpufreq 头/驱动，未移植）、
    `sprd,mali-power-model`（GPU 动态功耗模型驱动未移植）；其余为误报/残留/外部 ko
    （`sc27xx-*` 前缀由第二 compatible 匹配、`csi-regs*`、`sc9863a-*` 残留时钟、
    `gsp-core`、`rogue`、`headset`/`audio-codec-dig`、`CustomIPI`、coresight、
    machine compatible）。
- QEMU：`Image-5.10-qemu` 更新为 `3ac481b9…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.59`（logs/boot-full23.out，surfaceflinger/system_server
  存活）。

## 第二十一轮：sprd cpufreq/OPP + sprd_cpu_cooling/device 移植，真机镜像 full24

- 驱动移植（4.14 → 5.10）：
  - cpufreq：`sprd-cpufreqhw.c/.h`、`sprd-cpufreq-common.c/.h`、
    `sprd-hwdvfs-normal.c/.h`、`sprd-sysfs-normal.c`、`sprd-hwdvfs-archdata.c/.h`
    → `drivers/cpufreq/`；Kconfig.arm 加 `ARM_SPRD_HW_CPUFREQ` /
    `ARM_SPRD_HW_CPUFREQ_NORMAL`，均 y。
  - devfreq：`sprd-top-dvfs.c` → `drivers/devfreq/`，`SPRD_TOP_DVFS_DEVFREQ=y`。
  - thermal cooling：`sprd_cpu_cooling.c`、`sprd_cpu_device.c` 与
    `include/linux/{sprd_cpu_cooling.h,sprd_cpu_device.h,sprd-cpufreq.h}`，
    `SPRD_CPU_COOLING=y`、`SPRD_CPU_COOLING_DEVICE=y`；关闭 `CPU_FREQ_THERMAL`
    （4.14 同样用 sprd_cpu_cooling.c 替代上游 cpufreq_cooling.c，避免同名符号冲突）。
- 5.10 适配：
  - cpufreq core：`include/linux/cpufreq.h` 增 `CPUFREQ_ADJUST (2)` 与
    `extern struct kobject *cpufreq_global_kobject`；`drivers/cpufreq/cpufreq.c`
    导出 `cpufreq_global_kobject`，并在 `cpufreq_set_policy()` 的
    `verify()` 后触发 `CPUFREQ_ADJUST` 策略 notifier 并再次 verify（供
    sprd_cpu_cooling 限频）。
  - `sprd-cpufreqhw.c`：verify 参数改 `struct cpufreq_policy_data *`；
    `cpufreq_table_validate_and_show` 改 `policy->freq_table = freq_table`；
    `set_boost` 签名加 `struct cpufreq_policy *`（调用点同步）。
  - `sprd-hwdvfs-normal.c`：`i2c_lock_adapter/unlock_adapter` 改
    `i2c_lock_bus/unlock_bus(..., I2C_LOCK_ROOT_ADAPTER)`。
  - `sprd_cpu_cooling.c`：`cpufreq_quick_get_target`→`cpufreq_quick_get`；
    `cpufreq_frequency_get_table`→本地 helper（`cpufreq_cpu_get`+
    `policy->freq_table`+put）；notifier data 类型改
    `struct cpufreq_policy_data *`；`trace_thermal_power_cpu_get_power` 6→5 参数
    （合并 dynamic+static power）；3 个 cooling ops 回调去掉 5.10 已移除的
    `struct thermal_zone_device *` 参数（用 `thermal_core.h` 的
    `thermal_instance` 链表取 tz，`get_static_power` 对 tz NULL 用 25℃）；
    删除 5.10 ops 不存在的 `.online_everything`/`.update_max_freq` 字段（函数
    `__maybe_unused`）；`PM_QOS_CLUSTER0_CORE_MAX` 占位宏，
    `pm_qos_add/update_request` 改 no-op helper（4.14 展讯 pm_qos 扩展与
    sprd_hotplug 驱动未移植）。
  - `sprd_cpu_device.c`：去掉不存在的 `#include <linux/sprd_otp.h>`。
- DTS（`/tmp/opencode/gen_full24.py` 从 reverse 转换，375 行）：
  - `&{/soc}` 加 `topdvfs_controller@322a0000`（`sprd,sharkl5-topdvfs`/syscon，
    含 dcdc 子配置，syscons 引用 `s5_aon_apb_regs`/`s5_pmu_apb_regs`）与
    `cpudvfs_dev@322a8000`（`sprd,sharkl5-cpudvfs`，含 cluster/dev 子节点与
    OPP 表）。
  - `&{/}` 加 `dvfs_dcdc_cpu0_supply`/`dvfs_dcdc_cpu1_supply`、`cpufreq_clus0`/
    `cpufreq_clus1`/`cpufreq_scu`/`cpufreq_periph`/`cpufreq_gic`（nvmem-cells 引用
    `cache_efuse` 的 `dvfs_bin_cpu0/cpu1/dsu` cells）。
  - `&CPU0..2 { cpufreq-data-v1 = <&cpufreq_clus0>; }`、`&CPU3 { =
    <&cpufreq_clus1>; }`。
  - aliases 加 `cooling-device0=&cluster0_cooling`、
    `cooling-device1=&cluster1_cooling`、`gpu-cooling0=&gpu_cooling0`
    （`sprd_cpu_device.c` 用 `of_alias_get_id(child, "cooling-device")`）。
  - dtb 编译通过（87,268B）。
- 产物：`root/images/boot-5.10-full24.img`（36700160B，sha256 `4630cb69…`，内 Image
  31059976B，sha256 `bd3d783e…`）、`root/images/5.10-sp9863a-1h10-full24.dtb`
  （87268B，sha256 `ee9f982b…`）、`qemu/config-5.10-w527-full24`。
- compatible 审计（140 个，vmlinux 缺 35）：确认新增 OK：`sprd,sharkl5-topdvfs`、
  `sprd,sharkl5-cpudvfs`。经查 `sprd,cluster-cooling` 与 `sprd,mali-power-model`
  **不是 of_match 驱动**：`sprd_cpu_device.c` 用
  `of_find_node_by_name(NULL, "cooling-devices")` + `for_each_child_of_node` +
  `of_alias_get_id(child, "cooling-device")` 读取节点数据，不需要 compatible 匹配
  字符串 → 这两项从"真实缺失"改判为审计规则局限；其余 33 项均为已知误报/残留/
  外部 ko 类。**审计真实缺失已清零**。
- QEMU：`Image-5.10-qemu` 更新为 `bd3d783e…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.56`（logs/boot-full24.out，surfaceflinger/system_server
  存活）。
- 未验证/弱化点：sprd cpufreq/OPP、top-dvfs、cpu cooling 仅编译链接通过，未真机
  运行；PM QoS 热插拔联动为 no-op（sprd_hotplug 未移植）；5.10 IPA 不调用
  `online_everything`/`update_max_freq`。

## 第二十二轮：补齐上一轮全部 no-op 软件弱化（PM QoS/hotplug/cooling 扩展/charger 通知），真机镜像 full25

- PM QoS 旧框架恢复：把 4.14 `kernel/power/qos.c` 裁剪为
  `kernel/power/pm_qos_legacy.c`（744 行：13 个 class 的 `pm_qos_array`、旧 API
  `pm_qos_add/update/remove_request`/`pm_qos_request`/`pm_qos_add/remove_notifier`、
  按 class 注册的 `/dev/<class>` misc 节点与 debugfs；底层 `pm_qos_read_value`/`pm_qos_update_target`/
  `pm_qos_update_flags` 复用 5.10 `kernel/power/qos.c`，删除了 4.14 重复定义与
  `trace_pm_qos_*` 调用），加入 `kernel/power/Makefile`；`include/linux/pm_qos.h`
  补展讯 class enum（`PM_QOS_CLUSTER0/1_FREQ_MAX/MIN`、`CORE_MAX/MIN` 等 13 类）、
  `CPU_CLUSTER0/1`、默认值宏、旧 API 声明、`pm_qos_request` 加
  `pm_qos_class`/`work` 字段、`PM_QOS_SUM` 类型（5.10 qos.c 的 pm_qos_get_value
  补 SUM 分支）。
- cpufreq core 展讯扩展：`include/linux/cpufreq.h` 的 policy 加 `pm_qos_freq_nb`、
  `target_freq`；`drivers/cpufreq/cpufreq.c` 加
  `pm_qos_clusterx_freq_handler/init/exit`（PM_QOS_CLUSTERx_FREQ_MAX/MIN notifier
  触发 `__cpufreq_driver_target` 重应用），`cpufreq_driver->init` 后 init、
  policy inactive 时 exit；`__cpufreq_driver_target` 记录 `policy->target_freq`
  并按集群 qos min/max clamp。
- `sprd_cpu_cooling.c`：删除占位宏与 no-op helper，恢复真实
  `pm_qos_add_request`/`pm_qos_update_request`（`HOTPLUG_CLUSTER_NUM` 对应
  CORE_MAX/MIN class）；恢复 ops `.online_everything`/`.update_max_freq` 字段，
  去掉 `__maybe_unused`。
- thermal 冷却扩展：`include/linux/thermal.h` 的 `thermal_cooling_device_ops` 加
  `online_everything`/`update_max_freq`；`gov_power_allocator.c` 的
  `allow_maximum_power` 调 `online_everything`，新增 `allow_maximum_freq` 并在
  `power_allocator_throttle` 的 trip 匹配后调用。
- sprd_hotplug：4.14 `drivers/cpuhotplug/sprd_hotplug.c` 移植到 5.10
  `drivers/cpuhotplug/`，新建 Kconfig（`SPRD_CPU_HOTPLUG_GOV`）/Makefile 并接入
  `drivers/Kconfig`/`drivers/Makefile`，`CONFIG_SPRD_CPU_HOTPLUG_GOV=y`；适配
  `init_timer_deferrable`→`timer_setup(..., TIMER_DEFERRABLE)`、
  `dbs_check_cpu_sprd` 回调签名改 `struct timer_list *`。
- charger-manager `cm_notify_event` 真实实现：按 psy 名匹配 charger/fuel gauge
  对应的 cm；BATT_FULL/BATT_IN/BATT_OUT/EXT_PWR_IN_OUT/CHG_START_STOP 触发
  `cm_monitor()`（try_charger_enable + power_supply_changed）并
  `schedule_work(&setup_polling)`；其他事件调用
  `power_supply_changed(cm->charger_psy)`。
- 复核 `sprd,mali-power-model`/`gpu-cooling-devices`：4.14 内核树与 pvrsrvkm DDK
  均无消费者；`sprd,cluster-cooling` 由 `sprd_cpu_device.c` 按 `cooling-devices`
  节点名与 `cooling-device` alias 读取 → 两者为纯 DT 数据节点，无缺失驱动。
- 未并入：4.14 charger-manager 的 JEITA 温度补偿/充电电流调节/watchdog feed 等
  大改版功能仍在 5.10 上游 charger-manager 之外（当前为轮询+事件触发的基础充停）。
- 产物：`root/images/boot-5.10-full25.img`（36700160B，sha256 `0cabd250…`，内 Image
  31064072B，sha256 `7cb6a103…`）、`root/images/5.10-sp9863a-1h10-full25.dtb`
  （87268B，sha256 `ee9f982b…`，同 full24）、`qemu/config-5.10-w527-full25`。
- QEMU：`Image-5.10-qemu` 更新为 `7cb6a103…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.55`（logs/boot-full25.out，surfaceflinger/
  system_server/com.android.systemui 存活）。
- compatible 审计：140 个 / vmlinux 缺 35（与 full24 相同，均为误报/残留/外部 ko/
  DT 数据节点）；新增符号确认：`pm_qos_add_request`、`pm_qos_update_request`、
  `pm_qos_power_init`、`dbs_check_cpu_sprd`、`sprd_corechange_task`、
  `cm_notify_event`。

## 第二十三轮：修复验证代理审计出的阻断级问题（DTS 拓扑/charger-manager 实例化、PM QoS misc 冲突、thermal KABI、notifier 生命周期），真机镜像 full26

- PM QoS legacy 修复：
  - 5.10 `qos.c` 已注册 `/dev/cpu_dma_latency`（cpu_latency_qos），legacy 初始化
    同步注册同名 misc 会在第一项就 `-EEXIST` 失败，导致后续 11 个 `/dev` 节点
    全部缺失。现在 `pm_qos_legacy.c` 跳过 `PM_QOS_CPU_DMA_LATENCY` 的 misc 注册
    （只保留其 debugfs 节点），其余 11 个 class 正常注册；失败路径回滚已注册节点。
  - `qos.c` 的 `pm_qos_lock` 去掉 static，与 legacy 共用同一把锁保护 constraints
    链表；删除未用的 `pm_qos_flags_remove_req`/`pm_qos_set_value`/重复前置声明与
    孤立 kernel-doc；legacy add 时清零 `req->qos`；旧 API 声明移出
    `#ifdef CONFIG_CPU_IDLE`。
  - QEMU 验证：日志无 `cpu_dma_latency setup failed`/duplicate filename；串口检查
    `/dev` 下 `cluster0/1_freq_max/min`、`cluster0/1_core_max/min`、
    `network_latency`、`memory_bandwidth` 与 5.10 自带 `cpu_dma_latency` 全部存在
    （logs/check-pmqos-full26.out，BC=1）。
- CPU 拓扑与 cpufreq 映射（真机 DTS 硬缺口）：
  - `sc9863a.dtsi` 的 `cpu-map` 由单簇 8 核恢复为 `cluster0`(CPU0-3) +
    `cluster1`(CPU4-7) 两簇，使 `topology_physical_package_id` / `coregroup_mask`
    正确区分大小簇。
  - `sp9863a-1h10.dts` 的 `cpufreq-data-v1` 修正为 CPU0-3 → `cpufreq_clus0`、
    CPU4-7 → `cpufreq_clus1`（此前 CPU3 误配 clus1、CPU4-7 没有属性）。
- cpufreq PM QoS notifier 生命周期：
  - `pm_qos_clusterx_freq_init()` 从 `cpufreq_driver->init` 后移到 `cpufreq_online`
    成功末尾（`cpufreq_table_validate_and_sort` 与策略 min/max 就绪之后），
    避免窗口期用 0 limits 触发限频；`struct cpufreq_policy` 增加
    `pm_qos_freq_registered` 标记，init/exit 幂等，notifier 注册失败回滚已注册项；
    错误路径 `out_free_policy` 补 `pm_qos_clusterx_freq_exit()`。
- thermal KABI 与 cooling 回调：
  - `thermal_cooling_device_ops` 不再在 `ANDROID_KABI_RESERVE(1)` 后追加字段，
    改为 `ANDROID_KABI_USE(1, const struct thermal_cooling_device_ext_ops *ext_ops)`
    复用预留槽（pahole 实测结构体仍为 56 字节，上游 ABI 不变）；新增
    `struct thermal_cooling_device_ext_ops { online_everything, update_max_freq }`。
  - `gov_power_allocator.c` 改为检查 `ops->ext_ops` 后调用；`sprd_cpu_cooling.c`
    直接 include `<linux/pm_qos.h>`，补齐 tz 为空时的保护（`passive_delay`、
    `temperature`、`sprd_cpufreq_update_opp` 均走 25℃/0 兜底），unregister 时
    `pm_qos_remove_request()` 清理 CORE_MAX 请求。
- charger-manager 实例化与事件处理：
  - `sp9863a-1h10.dts` 新增 root 下 `charger-manager` 节点（`cm-chargers =
    "eta6947_charger"`、`cm-fuel-gauge = "sc27xx-fgu"`、`vddgen0-supply =
    <&vddgen0>`、`regulator@0` + `cable@0` 带 `extcon = <&pmic_typec>`），补
    `vddgen0: DCDC_GEN0` regulator 与 `pmic_typec` label。
  - `charger-manager.c` 补回 4.14 的 `uevent_notify`、`fullbatt_handler`、
    `battout_handler`、`misc_event_handler`、`cm_notify_type_handle`；probe 前
    收到的事件缓存到 `cm_event_type/cm_event_msg` 并在加入 `cm_list` 时重放；
    `cm_notify_event` 持 `cm_list_mtx` 执行事件处理（消除解锁后使用 `cm` 的
    UAF）；extcon 解析支持 `cm-cable-extcon` 字符串或 `extcon` phandle
    （`extcon_find_edev_by_node`）；psy 未就绪返回 `-EPROBE_DEFER`；头文件补
    `!CONFIG_CHARGER_MANAGER` 的 `cm_notify_event` 空桩。
- `sprd_hotplug.c` 初始化错误路径：`kzalloc` 失败返回 `-ENOMEM`；kobject/sysfs/
  pm_notifier 失败时 `kobject_put`、`del_timer_sync`、`kthread_stop` 并释放。
- 未并入（仍存在的差距，真机前知悉）：
  - charger-manager 4.14 的 JEITA 温度补偿/充电电流调节/watchdog feed、充满
    电压复检 work（5.10 结构无 `fullbatt_vchk_work`/`force_set_full` 字段）。
  - thermal 4.14 的 `thm_enable`/`reset_done`（Android thermal HAL 关闭限频的
    sysfs 接口；5.10 走 `trace_android_vh_enable_thermal_power_throttle` hook，
    当前默认等价于 thm_enable=1）。
  - legacy `PM_QOS_CPU_DMA_LATENCY` 内核类未与 5.10 `cpu_latency` 桥接；树内无
    调用者，`/dev/cpu_dma_latency` 使用 5.10 原生节点。
- 产物：`root/images/boot-5.10-full26.img`（36700160B，sha256 `5c14e197…`，内 Image
  31064072B，sha256 `40da85e6…`）、`root/images/5.10-sp9863a-1h10-full26.dtb`
  （88239B，sha256 `7f13e3c2…`，含双簇 cpu-map、charger-manager、vddgen0）、
  `qemu/config-5.10-w527-full26`（等值于 `qemu/config-5.10-qemu` 与
  `kernel-5.10/.config`，sha256 `1a3259be…`，配置项未变）。
- QEMU：`Image-5.10-qemu` 更新为 `40da85e6…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.84`（logs/boot-full26.out；75s 处 SwiftShader
  SIGABRT 后 zygote 重启，97s systemui 拉起，surfaceflinger/system_server/
  com.android.systemui 均在）。check-pmqos-full26.out 确认 `/dev` 节点齐全。
- compatible 审计：DTS compatible 140 个 / vmlinux 缺 35（与 full24/full25 相同，
  均为误报/残留/外部 ko/DT 数据节点），真实缺失 0。

## 第二十四轮：按 boot 对账报告（docs/history/boot-5.10-audit.md）修复真机启动链 P0，full27

针对 `docs/history/boot-5.10-audit.md` 列出的真机启动缺口逐项修复，QEMU 回归通过（真机仍未刷）：

- `/chosen/bootargs` 恢复原厂完整串（`earlycon=sprd_serial,0x70100000,115200n8
  console=ttyS1,115200n8 loop.max_part=7 loglevel=1 swiotlb=1 init=/init
  root=/dev/mmcblk0p30 rootfstype=ext4 ro rootwait
  androidboot.hardware=uws6152_1h10_go androidboot.dtbo_idx=0 printk.devkmsg=on`），
  并追加 `androidboot.selinux=permissive`；`stdout-path` 改为
  `/soc/ap-apb/serial@70100000`。
- p31 DTB 容器与 AVB：新增 `firmware/tools/make_dtb_p31.sh`，生成 SPRD dt_table
  （magic 0x44525053/version 1/entry platform 0x1808、variant 1、soc_rev 0x20000、
  offset 0x800、size 0x20000）+ FDT@0x800 + `avbtool add_hash_footer`
  （partition_name dtb、partition_size 8MiB、boot key）。产物
  `root/images/5.10-dtb-p31-full27.img`（8388608B，sha256 `03e32b64…`，
  Original image size 133120、VBMeta offset 135168、AVB0@0x21000、AVBf@0x7fffc0，
  `avbtool verify_image --key rsa4096_boot.pem` 通过）。
- `/firmware/android`：新增 `vbmeta`（parts = vbmeta,boot,recovery,system,vendor,product）
  与 `fstab`：system/vendor/product 使用 `wait,first_stage_mount`，data 用 f2fs
  （原厂 flags `wait,check,fileencryption=aes-256-xts,reservedsize=128M,quota`）
  并附 `data_ext4`（`mnt_point = "/data"`）回退，dev 均为
  `/dev/block/platform/soc/soc:ap-apb/71400000.sdio/by-name/...`。
- 块设备路径：在 `/soc` 下重建 `ap-apb` simple-bus，节点改为
  `sdio@71400000`（3.5.10 原来直接放在 `/soc` 下叫 `mmc@71400000`），恢复
  `/soc/ap-apb/sdio@71400000` 设备层级；vold fstab、ueventd/init rc 与 marlin3
  的 `wcnmodem/gnssmodem` 固件路径全部对齐。另在 ap-apb 下补 `i2c@70500000`。
- `/data` 配置：`CONFIG_NR_CPUS=4`、`F2FS_FS`(+XATTR/SECURITY/POSIX_ACL)、
  `FS_ENCRYPTION`+`FS_ENCRYPTION_INLINE_CRYPT`、`BLK_INLINE_ENCRYPTION`
  (+FALLBACK)、`CRYPTO_XTS`、`CRYPTO_AES_ARM64_NEON_BLK`、`QFMT_V2`、
  `DM_VERITY_FEC`、`PSTORE`/`PSTORE_RAM`/`PSTORE_PMSG`/`PSTORE_CONSOLE`、
  `PWM_SPRD`、`BACKLIGHT_PWM`、`SPRD_WATCHDOG`、`SPRD_7SRESET`、
  `INPUT_SC27XX_VIBRA`、`SPI_SPIDEV`、`IIO_KFIFO_BUF`、`USB_ACM`、`USB_SERIAL`、
  `RC_CORE`、`CUSE` 均启用；`MODVERSIONS` 仍关闭（与现有 pvrsrvkm ko 匹配）。
- CPU 拓扑：`sc9863a.dtsi` 改为真机 4 核（CPU0-2 Cortex-A55 capacity 544，
  CPU3 Cortex-A75 capacity 1024；cpu-map cluster0 3 核 + cluster1 1 核；pmu 4 个
  SPI 112-115；删除 CPU4-7、ETM4-7 与 funnel big 输入），board 的
  `cpufreq-data-v1` 改为 CPU0-2→`cpufreq_clus0`、CPU3→`cpufreq_clus1`。
- reserved-memory：补齐 warm-boot/ddrbist/sipc-mem/cp-modem/sml/tos（0xbe0000）/
  iq-mem/writeback/ramoops(pstore)，writeback 从 `/soc` 移入 reserved-memory
  并保留 `s5_wb_reserved` 供 dpu 引用；`/memory@80000000` 等保留。
- 显示/DTBO 内容并入 base DTS：新增 `/display-subsystem`（ports=<&dpu_port>、
  gsp=<&gsp>）、`sprd-gsp` master（cores=<&gsp_core0>）、`/lcds/lcd_co5300_mipi_410x502_qc_hd`
  （原厂 lcds 节点，panel 加 `sprd,force-attached`）、gpio-keys（Power/AI Key）、
  `sprd_backlight`(pwm-backlight, pwms=<&pwms 2 40000>)、`flash-lcd`、
  pin_controller 的 gpio_124/144-147 pinmux 节点与 pinctrl 属性；`ddr_dfs` 节点
  在 5.10 DTS 不存在，其 DTBO scene 属性未搬（非启动必需）。
- 外设与驱动：`aon` simple-bus 下新增 `usb@5fff0000`（sprd,sharkl5-musb，
  usb-phy=<&hsphy>、extcon_gpio）、`pwm@32260000`、`watchdog@322f0000`、
  `mailbox@320a0000`；PMIC 下补 `rtc@200`、`vibrator@1b90`、`led-controller@180`、
  `hw_reset@1bc0`（7sreset）；`i2c2@70500000` 下补 tyhx,hx3918、as,as1509_i2c、
  da,da217 节点；SIPC/SPIPE/SPOOL/SIPX/SETH 节点照原厂补入。驱动匹配：
  pwm-sprd 加 sharkl5-pwm、sprd_wdt 加 sharkl5-wdt、sc27xx-vibra 加
  sc2730-vibrator、leds-sc27xx-bltc 加 sc2730-bltc，移植 4.14
  `drivers/soc/sprd/sprd_7sreset.c` 并加 `CONFIG_SPRD_7SRESET`。
- USB MUSB：把 4.14 展讯对 musb core/gadget/host/寄存器/DMA 的私有改动 backport
  到 5.10 `drivers/usb/musb/`（musb_regs.h/musb_core.h/musb_dma.h/musb_core.c/
  musb_gadget*.c/musb_host*.c/musb_sprd.c 等），Makefile 加
  `obj-$(CONFIG_USB_MUSB_SPRD) += musb_sprd.o`，目录级编译 0 error 0 warning；
  `CONFIG_USB_MUSB_SPRD=y` 已参与 full27 整内核链接（真机枚举/ADB 仍未验证）。
- vendor 分区工具：新增 `firmware/tools/make_vendor_510.sh`，生成
  `root/images/vendor-5.10-full27.img`（419430400B，sha256 `7fe3b636…`）：
  替换 `/lib/modules/pvrsrvkm.ko` 为 1.84MB 的 5.10 版、原厂 signed 固件链接换成
  5.10 DDK 的 `rgx.fw.22.102.54.38`(118784B) 与 `rgx.sh.22.102.54.38`(404192B)、
  保留 `u:object_r:vendor_file:s0` xattr 与 root:root 0644，用 vendor key 重签
  AVB hashtree（`avbtool verify_image` 通过）。宿主无 `fec` 工具，本镜像 hashtree
  描述符 FEC num roots=0（stock 为 2）。
- 仍未完成/未验证：`CONFIG_SPRD_SIPC_SETH`/`ZERO_COPY_SIPX` 开启后 seth/sipx
  在 5.10 编译失败（timer_setup/netdev_ops 等 API），已保持关闭，仅保留 SIPC/
  SPIPE/SPOOL 内建与节点；`CONFIG_SPRD_CPROC` 驱动仍未移植；SPRD timer 节点
  未补（arch timer 正常）；charger-manager JEITA/watchdog、thermal thm_enable
  等上一轮差距不变；所有真机路径（U-Boot 读 p31、first-stage 挂 vendor/data、
  GPU 固件加载、USB ADB、显示/触摸/传感器）仍需设备上线后验证。
- 产物（full27）：
  - `root/images/boot-5.10-full27.img` 36700160B，sha256 `df39e7f3…`
    （内 Image 31782920B，sha256 `0d435a17…`）
  - `root/images/5.10-sp9863a-1h10-full27.dtb` 98825B，sha256 `83459d0d…`
  - `root/images/5.10-dtb-p31-full27.img` 8388608B，sha256 `03e32b64…`
  - `root/images/vendor-5.10-full27.img` 419430400B，sha256 `7fe3b636…`
  - `qemu/config-5.10-w527-full27` = `qemu/config-5.10-qemu` = `.config`
    （sha256 `2a222fc2…`）
- QEMU：`Image-5.10-qemu` 更新为 `0d435a17…`，`./boot-auto.sh` 回归
  `BOOT_COUNT=1 UPTIME=101.55`（logs/boot-full27.out；surfaceflinger/
  system_server/com.android.systemui 存活，日志无 Call trace/BUG/panic）。

## 第二十五轮：补齐剩余驱动/配置缺口（SETH/SIPX、cproc、timer、4.14 charger-manager、thermal thm_enable、CPU_DMA 桥接、MODVERSIONS、vendor FEC），full28

- `SPRD_SIPC_SETH`/`ZERO_COPY_SIPX`：按 5.10 API 修 seth.c/sipx.h/swcn_blk.h
  （`dcache_inval_poc` 替换 `__inval_dcache_area`、`timer_setup` + `from_timer`
  回调、`ndo_tx_timeout` 加 txqueue、`eth_random_addr`、`init_timer`→
  `timer_setup`），`SETH`/`ZERO_COPY_SIPX`/`MEM_CACHE_EN`/`SETH_RAWIP` 全部启用并
  编译通过。
- `SPRD_CPROC`：从 4.14 移植 `drivers/soc/sprd/modem/cproc/sprd_cproc.c` 与
  `sprd_cproc.h`/`include/linux/sprd_cp.h`，适配 5.10（`proc_ops`、
  `access_ok(addr,size)`），接入 `drivers/soc/sprd/Kconfig/Makefile` 并启用；
  DTS 补 `scproc-pubcp`（`scproc@800000` pm_sys/cali_lib 与 `scproc@4400` cptl，
  syscons 用 `s5_aon_apb_regs`/`s5_pmu_apb_regs`）。
- SPRD timer：5.10 `timer-sprd.c` 补 `sprd,sharkl5-timer`/`sharkl5-suspend-timer`/
  `roc1-*`/`orca-*` 声明；aon 下补 `timer@32050000`/`timer@32050020` 节点
  （`ext_32k`）。sysfrt/syst 两节点无 5.10 驱动未补。
- charger-manager：整体换回 4.14 完整版并适配 5.10（properties 指针 const 读写、
  psy 缺失返回 `-EPROBE_DEFER`），恢复 JEITA 温度/电流监控、充电电流调节、
  watchdog feed、`cm-shutdown-voltage`/`cm-tickle-time-out`/`cm-one-cap-time`/
  `cm-charge-voltage-max/drop`/`cm-fullbatt-vchkdrop-ms` 充满电压复检等；
  DTS 补 `cm-fullbatt-vchkdrop-ms/cm-wdt-interval/cm-shutdown-voltage/
  cm-tickle-time-out/cm-one-cap-time/cm-charge-voltage-max/cm-charge-voltage-drop`。
- thermal：`struct thermal_zone_params` 用 KABI reserve 槽并放 `thm_enable`/
  `reset_done`（结构大小不变），`thermal_sysfs.c` 增加 `/sys/class/thermal/
  thermal_zoneX/thm_enable` 属性；`gov_power_allocator.c` bind 初始化
  `thm_enable=1,reset_done=0`，throttle 移植 4.14 的禁限频/单次放行逻辑。
- legacy PM QoS `PM_QOS_CPU_DMA_LATENCY` 与 5.10 `cpu_latency` 桥接：
  `pm_qos_add/update/remove/request/update_request_timeout` 对该 class 转发到
  `cpu_latency_qos_*`，并触发 legacy class notifier；`/dev/cpu_dma_latency`
  仍为 5.10 原生节点。
- `CONFIG_MODVERSIONS=y`：重编内核并重新构建 `pvrsrvkm.ko`（vermagic 含
  `modversions`，1856344B，sha256 `a76ca405…`），同步更新 QEMU vendor-root 与
  full28 vendor 镜像；QEMU 实测 pvrsrvkm 正常 insmod（probe 因无 DT 节点返回
  INVALID_DEVICE，符合预期）。
- vendor FEC：新增 `firmware/tools/fec_tool.c`（基于 AOSP external/fec 的
  libfec_rs 实现 avbtool 所需的 `--print-fec-size`/`--encode`，实测对原厂
  data+hashtree 编码输出与原厂 FEC 数据逐字节一致）；用其重新生成
  `vendor-5.10-full28.img`，AVB hashtree 描述符 FEC num roots=2、FEC offset
  415989760 与 stock 一致，vendor key 校验通过。
- 产物（full28）：
  - `root/images/boot-5.10-full28.img` 36700160B，sha256 `1bb0ea33…`
    （内 Image 31913992B，sha256 `be2a780c…`）
  - `root/images/5.10-sp9863a-1h10-full28.dtb` 100072B，sha256 `606e9266…`
  - `root/images/5.10-dtb-p31-full28.img` 8388608B，sha256 `0d32efb5…`
  - `root/images/vendor-5.10-full28.img` 419430400B，sha256 `f841a9b8…`
    （FEC roots=2）
  - `qemu/config-5.10-w527-full28` = `qemu/config-5.10-qemu` = `.config`
    （sha256 `d1413c43…`）
- QEMU 回归：`Image-5.10-qemu` 更新为 `be2a780c…`，`./boot-auto.sh` 得
  `BOOT_COUNT=1 UPTIME=101.62`（logs/boot-full28.out）；日志显示
  `pvrsrvkm: loading out-of-tree module taints kernel`，无版本不匹配/未知符号，
  无 Call trace/BUG/panic；SwiftShader 在 82s 再次 SIGABRT 重启 zygote，快照时
  只有 surfaceflinger/system_server（boot_completed 已在 77s 置 1）。
- 剩余：SPRD sysfrt/syst timer 无驱动节点；vendor init 仍尝试 insmod 原厂 4.14
  模块（除已替换的 pvrsrvkm 外都会因 vermagic 失败，但 5.10 已有内建替代）；
  所有真机路径仍未验证（设备离线）。

## 第二十六轮：按 drivers-5.10-audit 修复 PMIC/ADI 变体数据、PWM、CPP/FD 版本与 WCN trusty，full29

- **P0 `spi-sprd-adi.c`**：换回 4.14 完整驱动，含 `sharkl5_data` 变体
  （slave offset 0x20000、窗口 8K、17-bit 地址掩码、WDT base 0x40 / rst 0x1bac /
  en 0x1808 / clk 0x1810），`sprd,sharkl5-adi` 不再落到 sc9860 布局。
- **P0 `sprd-sc27xx-spi.c`**：新增 `sc2730_data`（IRQ base 0x80、10 个 IRQ、
  charger_det 0x1ba0）并绑定 `sprd,sc2730`；清除 EARLYLOG/kmsg_dump 调试打印。
- **P1 sc2730 变体驱动**：`sc27xx-poweroff.c`、`sc27xx-vibra.c`、
  `leds-sc27xx-bltc.c` 换回 4.14 变体数据版本（poweroff 0x1820/0x1a48/BIT(2)；
  振动 BIT(14)/BIT(13)/0；LED 寄存器 0x1808/0x1810 与 BIT(12) 清 PD）。
- **P1 PWM**：DTS 时钟名改为 5.10 驱动要求的 `enable0/pwm0/enable1/pwm1/...`，
  并加 `assigned-clock-parents = <&ext_26m>`；驱动补 `PWM_PAT_LOW/HIGH=0xffff`
  写入（保持 DUTY 最后写）；probe 不再 -ENODEV。eMMC 节点补回
  `mmc-hs400-enhanced-strobe`、`mmc-sleep-awake`、`sprd,sdio-adma`、`voltage-ranges`。
- **vendor 模块版本对齐**：CPP 从 `lite_r6p0` 换回 `lite_r5p0`、FD 从 `fd2.0`
  换回 `fd1.0`（与 4.14 源码逐字节一致，5.10 编译链接通过）；`wcn_ca_trusty.c`
  从 stub 换回 4.14 真实 Trusty TIPC 校验实现（编译通过）。
- **工作区清理**：`qemu/config-5.10-w527-*` 历史配置快照与两个 `.bak` 备份从
  工作区/仓库移除（保留唯一配置 `qemu/config-5.10-qemu`）；文档引用同步更新。
- 未修复/遗留：`sprdwl_enable_miracast`/`sprdwl_set_miracast`/`sprdwl_defrag_recover`
  与 `fm_rx_cback`/`fm_tx_cback` 在 4.14 源码树中无实现（原厂模块专有，保留）；
  mmdvfs 71 个函数未移植；pvrsrvkm 函数数差异来自 DDK 构建配置/源码分支；
  vendor init 仍尝试 insmod 原厂 4.14 模块；SPRD sysfrt/syst timer 无驱动；真机未验证。
- 产物（full29）：
  - `root/images/boot-5.10-full29.img` 36700160B，sha256 `c5ec4a7b…`
    （内 Image 31913992B，sha256 `6ccf74b6…`）
  - `root/images/5.10-sp9863a-1h10-full29.dtb` 100224B，sha256 `f950ad27…`
  - `root/images/5.10-dtb-p31-full29.img` 8388608B，sha256 `49013707…`
  - `root/images/vendor-5.10-full29.img` 419430400B，sha256 `6a59e9de…`
    （FEC roots=2；pvrsrvkm ko 仍为 `a76ca405…`，vermagic 匹配）
  - `qemu/config-5.10-qemu` = `.config`（sha256 `d1413c43…`，配置项与 full28 相同）
- QEMU 回归：`Image-5.10-qemu` 更新为 `6ccf74b6…`；`./boot-auto.sh` 日志
  logs/boot-full29.out 在 106.45s 出现 `sys.boot_completed=1`，surfaceflinger/
  system_server/com.android.systemui 存活，`pvrsrvkm` 正常 insmod（probe 无 DT 节点
  返回 INVALID_DEVICE），无 Call trace/BUG/panic；本次快照的 BOOT_COUNT 读取早于
  置位时刻，属 QEMU 启动时长波动。

## 第二十七轮：补齐剩余驱动/软件缺口与配置对齐，full30

按 `docs/history/drivers-5.10-audit.md` 剩余缺口逐项补齐（原厂 `.ko` 反汇编 + 4.14 源码移植），全部编入内核并完成 QEMU 回归：

- **WCN**：从原厂 `sprdwl_ng.ko` 反汇编还原 `sprdwl_enable_miracast`
  （命令 0x52 / `WIFI_CMD_MIRACAST=82`，1 字节 payload）、`sprdwl_set_miracast`
  （`SPRDWLGETSSID`/0x89f2 ioctl，16 字节 `android_wifi_priv_cmd`，type==5 取 +4 u32）、
  `sprdwl_defrag_recover`（按 `sta_lut_index` 清 `skb_list`，新增 spinlock）；
  补齐 `sprdwl_ioctl`、`sprdwl_cfg80211_set_rekey`、`sprdwl_report_disconnection`
  调用点。
- **FM**：从原厂 `sprd_fm.ko` 还原 `fm_rx_cback`/`fm_tx_cback` 并 `EXPORT_SYMBOL_GPL`
  （`__crc` `75ce25ed`/`f948aec6` 与原厂一致），补进 `fmdrv_main.c`。
- **mmdvfs**：4.14 `r1p0` 21 个源文件移植到 `drivers/misc/sprd_camera/mmdvfs/`
  （`CONFIG_SPRD_MMDVFS=y`），适配 5.10 devfreq 强制 OPP、`scaling_min/max_freq`、
  `get_cur_freq` 输出；原厂 W527 DTB/DTBO 无 `sprd,hwdvfs-*` 节点，原厂 `mmdvfs.ko`
  本来也不会 probe。
- **devfreq / DVFS**：`drivers/devfreq/apsys` 10 对象（DPU/VSP/VDSP/sharkl5 表）、
  `DEVFREQ_GOV_SPRD_SCENE`、`DEVFREQ_SPRD_AUTO_DFS`、`SPRD_APSYS_DVFS_DEVFREQ`、
  `SPRD_HW_DEVICE_DVFS_CP` 移植并启用（DFS 动态建 OPP 后注册 devfreq，修正原错误
  `kfree`/DT match 表名）；DTS 补 `apsys-dvfs`/`scene-frequency`/`dvfs_pubcp`/
  `dvfs_wtlcp`。
- **DMC / Modem / PMIC**：`SPRD_DMC_DRV`（proc_ops 适配）、`SPRD_IQ`（修
  `sprd_iq_remove` 反了的 vbase 判空并停 `iq_thread`）、`SPRD_SIP_FW`、
  `SPRD_PMIC_SYSCON` 移植并启用；DTS 补 `dmc-mpu`（原始数组）/`dmc-controller`/
  `sprd-iq`。
- **SIP SMC 跨平台保护**：`sprd_sip_svc_init` 仅当根 compatible 以 `sprd,` 开头时执行
  `arm_smccc_smc`，QEMU virt 无 EL3 不再触发 undefined instruction panic。
- **USB gadget**：4.14 `f_mtp`/`f_ptp`/`f_vserial` 与 `f_serial` gser 定制、configfs
  `bcdDevice=0xffff`/`acc_disconnect`、composite OS string 回退移植；`USB_CONFIGFS`
  全套（含 UEVENT/SERIAL/F_FS/RNDIS/MASS_STORAGE/F_ACC/AUDIO_SRC/MIDI/MTP/PTP/VSERIAL）
  开启；`firmware/tools/make_vendor_510.sh` 自动删除 vendor rc 中除 `pvrsrvkm.ko` 外的原厂
  4.14 ko `insmod` 行（7 个 rc，保留 `vendor_configs_file` xattr）。
- **USB offload**：MUSB `musb_offload_*`/urb_enqueue 判定/`hc_driver` 回调/`hcd.h`
  字段与 `sound/usb` 展讯定制（card.c kcontrols、endpoint start/stop `offload_config`、
  pcm find_format sync 过滤、usbaudio.h 字段）移植；`CONFIG_USB_SPRD_OFFLOAD=y`、
  `SND_USB_AUDIO=y`。
- **IMS bridge**：`net/ims_bridge` 7 对象移植（per-net proc、5.10 nf_conntrack API、
  `flowi*_to_flowi_common`、const 修复）；原厂 `esp4.c` 的 `imsbr_esp_update_esphs` 与
  ESP 输出 seq 同步移植并加 `esp.h` 声明；启用 `SPRD_IMS_BRIDGE(+TEST)` 与
  XFRM/ESP/AH/IPCOMP（IPv4/IPv6）。
- **调试/产测**：`SPRD_AUTOTEST`（core/gpio/pinctrl/otg）、`SPRD_SYSDUMP`+
  `SPRD_MINI_SYSDUMP`、`SPRD_MODEM_DEBUG`+`SPRD_MIPI_LOG_R5P0`（debug_log
  core/sysfs/serdes/sharkl5）；sysdump 适配 5.10 时间 API/proc_ops/`shash_desc`，其
  `crash_notes` 改名 `sprd_crash_notes` 避开 5.10 kexec 全局符号。
- **SPRD_MEM_OVERLAY_CHECK**：`mm/memblock.c` 向 reserved 添加时与已有 reserved 重叠即
  panic（depends ARCH_SPRD default y），开关两态编译通过。
- **配置对齐**：SELinux 默认、`HARDENED_USERCOPY`、`PANIC_ON_OOPS`/
  `PANIC_TIMEOUT=5`/`BOOTPARAM_SOFTLOCKUP_PANIC`、`DM_CRYPT`/`DM_DEFAULT_KEY`、
  `EXFAT_FS`、`GPIO_SYSFS`/`INPUT_UINPUT`/`HIDRAW`、IPv6 netfilter 全套、
  BRIDGE/VETH/MACVLAN/tc、crypto 算法/USER_API 内建、`CFG80211_CERTIFICATION_ONUS=y` +
  `CFG80211_REQUIRE_SIGNED_REGDB=n`。
- **QEMU panic 修复**：开启 `PANIC_ON_OOPS` 后暴露 `sprd_sensor_file_open` →
  `sprd_cam_pw_on` → `check_drv_init` 在无 camera 电源域节点（QEMU）时解引用 NULL
  `pw_info`；修 `check_drv_init` 提前返回并给 `sprd_cam_domain_disable` 补 `-ENODEV`
  返回，重编后 QEMU 正常；`sysdump` 的 panic notifier 在该次 panic 日志中也实际触发
  （`dump_die_cb`）。
- **TRUSTY_FIQ**：确认原厂 4.14 也未编译（`drivers/trusty/Makefile` 无 fiq 对象、
  原厂 Image/System.map 中 0 符号），Kconfig 残留不算功能缺口。
- **阶段产物（full30）**：
  - `root/images/boot-5.10-full30.img` 36700160B，sha256 `b729b0f4…`
    （内 Image 33087496B，sha256 `34ec0488…`）
  - `root/images/5.10-sp9863a-1h10-full30.dtb` 102485B，sha256 `995548bf…`
  - `root/images/5.10-dtb-p31-full30.img` 8388608B，sha256 `4ab399ad…`
  - `root/images/vendor-5.10-full30.img` 419430400B，sha256 `a2e37f8c…`
    （FEC roots=2；pvrsrvkm ko 1856328B sha256 `4bab9b42…`，parm 仅
    `gPVRPowerAlawysOn`/`gPVRDebugLevel`）
  - `qemu/config-5.10-qemu` sha256 `679a67ec…`
  - `patches/kernel-5.10.patch` 15MB / 1099 文件
- **QEMU 回归**：`Image-5.10-qemu` = `34ec0488…`、`config-5.10-qemu` = `679a67ec…`；
  `./boot-auto.sh logs/boot-full30-final3.out` 结果 `BOOT_COUNT=1 UPTIME=101.12`，
  `surfaceflinger`/`system_server` 存活，0 Oops/panic；`pvrsrvkm` 正常加载（QEMU 无 GPU
  节点报 `PVRSRV_ERROR_INVALID_DEVICE` 属预期）；启动中 SwiftShader 致 surfaceflinger
  在 97s 重启一次（已知噪音），不影响 `sys.boot_completed=1`。

## 第二十八轮：遗留项清零，full31

- **pvrsrvkm 对齐原厂**：`build-pvrsrvkm.sh` 启用 `FEATURE_PVR_DVFS=1`，编译
  `pvr_dvfs_device.c`（`devfreq_target`/`devfreq_cur_freq`/`devfreq_get_dev_status`/
  `InitDVFS`，5.10 字段改 `scaling_min_freq/scaling_max_freq`）；`pvr_debug.c` 删除
  `gPVRPowerAlawysOn` 的 `module_param`，modinfo 仅剩 `gPVRDebugLevel` 与原厂一致；
  内核对齐原厂 tracing 配置（`FTRACE/TRACING/EVENT_TRACING/TRACEPOINTS/
  ENABLE_DEFAULT_TRACERS=y`，关闭 KPROBES/UPROBES），`sprd_init.c` 的
  `CREATE_TRACE_POINTS` 编出原厂同名 `sprd_gpu_devfreq` tracepoint（13 符号，多出
  新 tracepoint API 的 `__traceiter_*`/`__SCK__`）；新 ko 1,964,760B sha256 `6de12052…`。
  剩余差异为原厂 527/idh 分支旧 bridge/rgxray 调试桥、`PVR_RI_DEBUG` 旧命名、
  `PDVFSProcessCoreClkRateChange` 旧接口，属源码分支差异，不影响 GPU/devfreq 功能。
- **FM**：`fmdrv_main.c` 开启 `#define FM_DUMP_DATA`，`fm_rx_cback`/`fm_tx_cback` 的
  dump_buf 路径与原厂模块一致。
- **f_vserial**：`CONFIG_SPRD_IQ=y` 后 `in_iqmode()` 分支已编入，vmlinux 符号含
  `in_iqmode`/`kernel_vser_register_callback`/`vser_iq_write`。
- **DTS 补全**：
  - `dpu-dvfs`（`sprd,hwdvfs-dpu-sharkl5`）、`vsp-dvfs`（`sprd,hwdvfs-vsp-sharkl5`），
    OPP 与 work/idle 参数按 4.14 sharkl5 公版表；
  - 7 个 camera IP 节点（isp/cpp/jpg/fd/mtx/dcam-if/dcam-axi，含 sharkl5
    `sprd,dvfs-work-index-def` 与 OPP）与 `mmsys-dvfs`（`sprd,topdvfs_controller =
    <&topdvfs_controller>`，可选 sys dvfs 属性显式 0）；
  - `aon_sysfrt: timer@32040000`（`sprd,sysfrt-timer`）与 `aon_systimer:
    timer@322e0000`（`sprd,syst-timer`）；两节点在原厂 4.14 也无驱动匹配，仅 DT 描述。
- **阶段产物（full31）**：
  - `root/images/boot-5.10-full31.img` 36700160B，sha256 `902ccea6…`
    （Image 36276232B sha256 `ee6b85e2…`）
  - `root/images/5.10-sp9863a-1h10-full31.dtb` 104316B，sha256 `3612e573…`
  - `root/images/5.10-dtb-p31-full31.img` 8388608B，sha256 `30407029…`
  - `root/images/vendor-5.10-full31.img` 419430400B，sha256 `d3e80ab5…`
    （FEC roots=2；pvrsrvkm ko 1964760B sha256 `6de12052…`）
  - `qemu/config-5.10-qemu` sha256 `693f5d58…`
  - `patches/kernel-5.10.patch` 更新（DTS + FM_DUMP_DATA）
- **QEMU 回归**：`Image-5.10-qemu` = `ee6b85e2…`、`config-5.10-qemu` = `693f5d58…`；
  `./boot-auto.sh logs/boot-full31.out` 结果 `BOOT_COUNT=1 UPTIME=101.11`，
  `surfaceflinger`/`system_server` 存活，0 Oops/panic；`pvrsrvkm` 正常加载（QEMU 无 GPU
  节点报 `PVRSRV_ERROR_INVALID_DEVICE` 属预期）；SwiftShader 致 surfaceflinger 在 94s
  重启一次（已知噪音），不影响 `sys.boot_completed=1`。

## 第二十九轮：深度审计修复，full32

- **pinctrl 重复驱动修复**：发现 5.10 同时编译 `pinctrl-sprd-sc9860.c` 与
  `pinctrl-sprd-sharkl5.c`（同名 `sprd-pinctrl`），sc9860 先注册导致真机匹配的
  sharkl5 驱动被拒（QEMU 日志 `Driver 'sprd-pinctrl' is already registered`）。
  对齐原厂 4.14 关闭 `CONFIG_PINCTRL_SPRD_SC9860`；进一步确认 5.10 hidden
  `PINCTRL_SPRD` 只被 SC9860 select，导致 SHARKL5 被 Kconfig 静默移除（空归档），
  已将 `PINCTRL_SPRD_SHARKL5` 改为 `select PINCTRL_SPRD`，vmlinux 确认 sharkl5
  pinctrl 编入、无 sc9860。
- **regulatory.db 内嵌**：原厂 4.14 用 `CFG80211_INTERNAL_REGDB`，5.10 无该选项导致
  `regulatory.db failed with error -2`。加入 `firmware/regulatory.db` +
  `CONFIG_EXTRA_FIRMWARE="regulatory.db"`/`EXTRA_FIRMWARE_DIR="firmware"` 内嵌
  （vmlinux `_fw_regulatory_db_bin` 确认）；顶层 `firmware/tools/regulatory.db` 留档。
- **AUTOTEST_OTG 关闭**：原厂 n，关闭后不再打印 `failed to find otg node.`。
- **配置对齐与容量**：补齐 `DM_VERITY_VERIFY_ROOTHASH_SIG`、`NLS_UTF8`、
  `IPV6_MULTIPLE_TABLES`、`UHID`、`BRIDGE_NETFILTER`、diag、PM wakelocks、核心
  netfilter xt/conntrack helper 等原厂=y 项；后续从 152 项差异中再补齐
  `ZRAM/ZSMALLOC/ZBUD`、`IP_ADVANCED_ROUTER/IP_MULTIPLE_TABLES`（策略路由）、
  `IPV6_SUBTREES`、`SW_SYNC`、`SOFTLOCKUP_DETECTOR`/`DETECT_HUNG_TASK`、
  `ARMV8_DEPRECATED/SWP_EMULATION`、`NETFILTER_XT_MATCH_QUOTA2`、`DM_UEVENT`、
  `RELAY`、`ENCRYPTED_KEYS`、`NL80211_TESTMODE`、`IP_NF_ARPFILTER`/`ARP_MANGLE`、
  `IPV6_ROUTE_INFO`、`QUOTA2_LOG`、`CONNSECMARK`、`SPI_BITBANG` 等。因 -O2 全功能
  Image 37.30MB 超出 35MiB boot 分区，对齐原厂启用 `CONFIG_CC_OPTIMIZE_FOR_SIZE=y`
  （-Os）并恢复 `MEDIA_SUPPORT`、`L2TP/PPP/PPPOE`、arptables/security 表、冷门
  xt/helper 等原厂项；最终 Image 35,248,136B，boot AVB 通过（余量 ~1.45MB）。
- **pvrsrvkm 重编**：配置变更后按新 `Module.symvers` 重编且继承 -Os，ko
  1,888,640B sha256 `e35d4fd8…`。
- **阶段产物（full32）**：
  - `root/images/boot-5.10-full32.img` 36700160B，sha256 `5d7f25f2…`
    （Image 35248136B `5b1968ec…`）
  - `root/images/5.10-sp9863a-1h10-full32.dtb` 104340B，sha256 `b9faa43a…`（fstab data 加 `formattable`，GSI 首启可自动格式化 userdata）
  - `root/images/5.10-dtb-p31-full32.img` 8388608B，sha256 `dfe8c74a…`
  - `root/images/vendor-5.10-full32.img` 419430400B，sha256 `8b20d23b…`
    （FEC roots=2；pvrsrvkm ko 1888640B sha256 `e35d4fd8…`）
  - `qemu/config-5.10-qemu` sha256 `8476d4f9…`
  - `firmware/tools/regulatory.db` 4492B sha256 `31b14900eb290e98…`
  - `patches/kernel-5.10.patch` 1101 文件 / 16MB（含二进制 regulatory.db，与本地分支
    `w527-full32` commit `d93a26be5` 一致，干净基线 `git apply --check` 通过）
- **QEMU 回归**：`Image-5.10-qemu` = `5b1968ec…`、`config-5.10-qemu` = `8476d4f9…`；
  `./boot-auto.sh logs/boot-full32-final2.out` 结果 `BOOT_COUNT=1 UPTIME=101.52`，
  `surfaceflinger`/`system_server`/`com.android.systemui` 三进程存活，0 Oops/panic；
  `Error: Driver 'sprd-pinctrl' is already registered`、`failed to find otg node`、
  `regulatory.db failed` 均 0 条；`pvrsrvkm` 正常加载（QEMU 无 GPU 节点报
  `PVRSRV_ERROR_INVALID_DEVICE` 属预期）。

## 第三十轮：真机首次完整启动（5.10 + Android 12 GSI）

2026-12-20 02:47 真机首次到达 `sys.boot_completed=1`。

- **启动路线**：full32 的 `sp9863a` DTS + p31 dtb 容器（让 UEFI 合并原厂 dtbo）刷入后
  停在 U-Boot logo、无 USB；改用 UEFI 引导（`boot-uefi-s16b.img`，sha256
  `3a1fad10…`）+ cache 分区 FAT150（`Image.efi` + 原厂运行时 FDT `uws6152.dtb`），
  cmdline 为原厂串加 `init=/init root=/dev/mmcblk0p33 rootfstype=ext4 ro rootwait
  androidboot.hardware=uws6152_1h10_go androidboot.selinux=permissive ... panic=0
  oops=panic`。最终内核 v34：`Image` sha256 `d866e9b5…`，
  `kernel-5.10` 分支 `w527-full32` commit `2e2df130f`（基线 `9536d991b`），
  `patches/kernel-5.10.patch` 1118 文件 / 16MB 同步重导。
- **内核 v31–v34 修复**：
  - GICv3 只分配 8 个 SGI，Trusty `IPI_TRUSTY_SMC`（13）在 5.10 没有 irq domain，
    keymaster/TIPC 全部挂死。`irq-gic-v3.c` 改为分配全部 16 个 SGI 并导出
    `gic_get_sgi_virq()`，`trusty-irq.c` 直接取 SGI 13 的 virq；`/proc/interrupts`
    出现 `GICv3 13 Edge trusty` 后 keymaster 秒过。
  - ION 移植缺 `dma_buf_attachment->dev` 初始化（4.14 用
    `buffer->dev->dev.this_device`），`dma_sync_sg_for_device(NULL)` 直接空指针；
    另外 EFI stub 把 framebuffer reserved 区（0x9ec39000，carveout_fb heap id 3）
    标成 `MEMBLOCK_NOMAP`，线性映射 `pmd=0`，`dma_sync_sg` 踩空导致 system_server
    期间 Oops/panic。`ion.c` 补 `attachment->dev`，新增
    `ion_sg_table_is_mapped()`（`memblock_is_map_memory(sg_dma_address(sgl))`，
    `memblock_is_memory` 对 NOMAP 也返回 true 不能用）保护 begin/end/alloc 的
    `dma_sync_sg`；依赖 `CONFIG_ARCH_KEEP_MEMBLOCK=y`。
  - eMMC cache flush 在真机报 -110：`mmc.c` 禁用 cache（`if (0 && ...)`）。
  - MUSB/UDC/configfs 诊断与空子设备/`ret < 0` 判失败修复。
- **FBE 与分区**：
  - `/vendor/etc/fstab.uws6152_1h10_go` 用真实 FBE（`fileencryption=aes-256-xts`），
    `/cache` 加 `nofail`。`/cache` 是 UEFI 的 FAT，ext4 mount 失败会使
    `fs_mgr_mount_all` 返回 `FS_MGR_MNTALL_FAIL`，init 跳过
    `FscryptInstallKeyring()`，vold 报 `Unable to find device keyring`。
  - userdata 必须 `make_f2fs -O encrypt`，否则 f2fs 无 encryption feature，
    `FS_IOC_ADD_ENCRYPTION_KEY` 报 `EOPNOTSUPP`；5.10 上 eMMC discard 会卡死
    `make_f2fs`，格式化要 `-t 0`。
  - 刷机流程：FDL2 回 4.14 + 清 userdata/misc → 4.14 adb root → 格式化 userdata
    → 写 cache（FAT150，`Image.efi` + `uws6152.dtb`）和 boot（`boot-uefi-s16b.img`）
    → `sync; reboot` 进 5.10。5.10 下软件 `reboot` 会卡，恢复只能手动断电。
- **vendor 软件栈**（直接沿用本目录 QEMU 方案）：
  - SwiftShader EGL 三库放到 `/vendor/lib64/egl`，`hwcomposer.qemu`、`gralloc.qemu`、
    `android.hardware.graphics.mapper@3.0-impl-ranchu` 放 `/vendor/lib64/hw`，
    `qemu-allocator`、`composer@2.3-service`、`audio.service`、`health@2.1-service`
    放 `/vendor/bin/hw`；`w527-graphics.rc` 在 early-init 设
    `ro.hardware.egl=swiftshader / hwcomposer=qemu / gralloc=qemu /
    ro.zygote.disable_gl_preload=true`，zygote-start 拉起各 HAL（seclabel
    `u:r:shell:s0`）。
  - `/vendor/default.prop` 设 `ro.vndk.version=32`，从系统 v28/v32 vndk 与 AOSP 12
    补 ~150 个库（含 111 个 v28-only 旧 HIDL 库，`libhidltransport`/`libhidlmemory`
    用 AOSP 12 版）；manifest 精简为 graphics allocator3.0 / composer2.3 /
    mapper3.0 + keymaster3.0 + audio6.0 / audio.effect6.0 + health2.1；旧 SPRD ION
    图形模块与 sensors/configstore/gatekeeper 旧 rc 移走。
  - `vdc` wrapper `/vendor/etc/vdc-wrap.sh` 只把 `cryptfs enablefilecrypto` 和
    `cryptfs init_user0` 转发给 `/vendor/etc/vdc-real`（跳过 checkpoint/
    keymaster earlyBootEnded）；`fsverity_init` 用 `/vendor/etc/fsverity-noop` bind
    覆盖；odsign.* props 在 vendor usb rc 的 on init 预设；`/dev/mmcblk0rpmb`
    字符设备软链+ueventd 条目+storageproxyd 改用该路径。
- **system_server SIGSEGV 根因**：`qemu/mapper-qemu/dummy_mapper.cpp` 的 `lock()`
  把 `accessRegion.top/left` 偏移加进了返回给 Skia 的 data 指针，Skia 又按自身坐标
  偏移，写越界到 memfd 映射之外（`android.ui` 线程 SEGV_ACCERR）。改为返回整块
  buffer 基址后重编 `mapper@3.0-impl-ranchu.so`（sha256 `61b17dbd…`），
  system_server 不再重启。
- **真机验证**：uptime ~360s 时 `sys.boot_completed=1`、`dev.bootcomplete=1`、
  `ro.crypto.state=encrypted`/`ro.crypto.type=file`，`surfaceflinger`、`system_server`、
  `com.android.systemui`、`com.android.launcher3`、`zygote64`/`zygote` 存活，
  dmesg `Oops`/`Kernel panic` 0 条。可启动镜像备份
  `/mnt/usb/data/W527-root/backup-20261220/`：`boot-uefi-s16b.img`（sha256
  `3a1fad10…`）、`cache-fat150-t55.img`（sha256 `222e6c45…`）、
  `vendor-5.10-booted.img`（sha256 `c8f12eca…`）。

### 真机显示输出（2026-12-20 追加）

启动完成后屏幕停在 fbcon 的内核日志，HWC 之前只空转不输出画面。改为把
SurfaceFlinger 的 client target 直接写到真机 EFI VGA framebuffer：

- `qemu/hwc-qemu/dummy_hwc2.c`：`hwc_open` 探测 `/dev/graphics/fb0`
  （真机 412x502/32bpp/stride 1648，`/proc/fb` 为 `EFI VGA`），成功则按 fb 尺寸
  上报显示（DPI 240000、vsync 30fps）并 mmap；没有 fb0（QEMU virt）时保持
  1024x768/160dpi/5fps 的空转 dummy。`validateDisplay` /
  `getChangedCompositionTypes` 维护 layer 表（上限 512）并把所有 layer 强制改为
  `HWC2_COMPOSITION_CLIENT`，否则 SF 默认走 device composition、不生成 client
  target。`setClientTarget` 等 acquire fence（poll sync_file）、关闭 fd 并 mmap
  qemu-allocator handle 的 memfd；`presentDisplay` 把 client target 转成 XRGB8888
  写 fb0（RGBA/RGBX 交换 R/B，BGRA 直通，尺寸不一致时最近邻缩放，alpha 置 0xFF）；
  `setLayerBuffer`/`setOutputBuffer` 关闭 HWC2 传入的 fence。
- 解绑 fbcon：`w527-graphics.rc` 增加 `on early-fs` 的
  `write /sys/class/vtconsole/vtcon1/bind 0`，避免内核日志与光标闪烁覆盖画面。
- 屏幕超时默认 30s，SF `Setting power mode 0` 后 fb0 不再更新，看起来像黑屏；
  已设 `settings put system screen_off_timeout 2147483647`。
- VINTF：`/vendor/etc/vintf/manifest.xml` 补 `android.hardware.power@1.2`、
  `android.hardware.drm@1.3`、`android.hardware.gatekeeper@1.0`、
  `android.hardware.media.omx@1.0`，加 `<kernel target-level="6"/>` 与
  `<sepolicy><version>32.0</version></sepolicy>`（device manifest 里是
  `<version>`，写成 `<sepolicy-version>` 会让 libvintf 解析失败并报
  `Device Manifest? DOES NOT EXIST`）。`vintf` 检查中 Device HAL Manifest 与 FCM
  已 GOOD，只剩 Android 12 FCM 6 的内核配置要求（30 项 GKI config）；内核 v35
  按 matrix6 补齐配置后 `sys.boot_completed` 启动不再弹
  「您的设备内部出现了问题」。
- 画面验证方式：`cat /dev/graphics/fb0`（412x502x4）转 PNG；`screencap` 在此配置
  下返回全黑，不可用。
- 花屏修复：`setClientTarget` 等 acquireFence 原来只 poll 100ms，SwiftShader 软件渲染
  超过 100ms 时读到半成品 client target，静止画面会保留固定条纹花屏；改为循环 poll
  直到 signaled（5 秒兜底），重编 `hwcomposer.qemu.so`（sha256 `9841d134…`）。
- v35 验证（Image sha256 `6974f199…`，内核 `#45`）：开机后自动显示系统界面（fb0
  抓到 Launcher，不再停在 fbcon 日志），`vtconsole/vtcon1/bind=0`、`screen_off_timeout`
  保持 `2147483647`，`sys.boot_completed=1`，`vintf` 的 Device/Framework Manifest、
  Device HAL Manifest <-> FCM、Runtime info <-> FCM 全部 GOOD（CheckDeprecation 仅
  提示未声明 Shipping FCM Version），logcat 无 `Vendor interface is incompatible` 与
  `Build fingerprint is not consistent`，无错误弹窗（首次启动有 Android 12 全屏模式
  提示条，点「知道了」消失）。
- 软件 reboot 修复（v36，Image sha256 `37df29b1…`，cache 镜像 sha256
  `7c0603cb…`，`kernel-5.10` commit `cd8a38da5`）：5.10 的 `machine_restart()` 在
  UEFI 启动时先调 `efi_reboot()`，s16b 固件的 ResetSystem 会卡死在固件里；改为先
  `do_kernel_restart()` 走 spi-sprd-adi 的 PMIC watchdog restart handler（与 4.14
  相同），没有平台 handler 时才回退 `efi_reboot()`。
- **reboot 最终修复（v37/v38，Image sha256 `da8f3ea4…`，cache-v38 sha256
  `e4bd3fad…`，`kernel-5.10` commit `beb5128b4`）**：PMIC watchdog 是 warm reset，
  复位后 MUSB 控制器/PHY 会残留（内核里 UDC `state=configured`、adbd running，
  但主机不枚举；有时启动卡在更早），用户态强制重绑 UDC 无效。v37 尝试用 reboot
  notifier 设置 RTC alarm 后在 `machine_restart()` 调 `pm_power_off()`，但
  `rtc_class_open/rtc_read_time` + `device_shutdown` 之后写 PMIC 未生效；v38 改为：
  `rtc-sc27xx.c` 导出 `sprd_rtc_set_poweron_alarm(delta_secs)`（直接读硬件 TIME
  计数器 + 写 normal alarm `SPRD_RTC_ALARM` + `SPRD_RTC_INT_EN` +
  `SPRD_RTC_POWEROFF_ALM_FLAG`，normal alarm 才能从 PMIC 掉电状态上电），
  `sc27xx-poweroff.c` 的 reboot notifier（`SYS_RESTART`，在 `device_shutdown`
  之前 SPI/regmap 完好时）设置 +5s alarm 后**立即** `sc27xx_poweroff_do_poweroff()`
  （SLP_CTRL/PWR_PD_HW）完成 PMIC 断电，RTC alarm 5 秒后自动重新上电完成真冷启动；
  未设 alarm（sysrq 等）或失败时回退原 WDT 路径。真机连续两次 `adb reboot` 通过：
  断电约 5s 后（中间短暂出现 `1782:4d00 bcdDevice=24.16`）重新枚举
  `18d1:4ee7 bcdDevice=5.10`，冷启动到 `sys.boot_completed=1`、USB/adb/桌面/VINTF
  全部正常，无 Oops。

### 真机最终可用状态（2026-12-20 16:20）

真机 5.10.245 #46 + Android 12 GSI 完整启动并显示桌面：`sys.boot_completed=1`、
`ro.crypto.state=encrypted`/`ro.crypto.type=file`，VINTF 全 GOOD，surfaceflinger/
system_server/SystemUI/Launcher3 存活，无 Oops；fb0 抓到正常桌面（壁纸/搜索栏/图库/
电话/状态栏），`vtcon1=0`。本轮排查中定位的启动问题：

- **vdc-wrap.sh 的 SELinux label 是这次进 recovery 的根因**：`autodebug deploy` 曾把
  所有文件 chcon 成 `u:object_r:vendor_configs_file:s0`，把
  `/vendor/etc/vdc-wrap.sh` 从 `u:object_r:vdc_exec:s0` 改错。5.10 走到 `installkey
  /data` 时 init 的 `ExecVdcRebootOnFailure` 调用 `/system/bin/vdc --wait cryptfs
  enablefilecrypto`（bind 自 vdc-wrap）失败，init 执行 `reboot_into_recovery`（写
  misc `--prompt_and_wipe_data`）并在 `late-fs` 后立即 `reboot recovery`（屏幕停在
  `W527INIT_late_fs` 后）。恢复 755 + `chcon u:object_r:vdc_exec:s0` 后首次启动成功；
  `ls -i /system/bin/vdc /vendor/etc/vdc-wrap.sh` 应同 inode（501 字节）。
  deploy 的权限映射已修（`.sh`/`fsverity-noop` 755，default.prop/build.prop 600），
  注意不要覆盖 vdc-wrap 的 label。
- **eMMC 裸写持久化**：4.14 下 `adb push`/`fsync`/`BLKFLSBUF` 写裸块设备不会向 eMMC
  发 FLUSH CACHE，断电即丢；编了静态 `mmcflush`（`MMC_IOC_CMD` CMD6 FLUSH_CACHE，
  rc=0）与 `blkflush`，写完 userdata/boot 后调用。
- **userdata 首次 FBE**：fstab `/data` 不能加 `formattable`——5.10 fs_mgr 自动
  `make_f2fs -g android` 带 discard，5.10 sdhci-sprd eMMC discard 超时 -110 刷屏卡死；
  需 4.14 下 `make_f2fs -f -t 0 -O encrypt` + mmcflush 成干净空盘，再由 5.10 首启
  初始化（`w527usbfix.sh` 首启检测 `/data/system` 不存在时不写 `/data`）。
- **4.14 系统里改写 boot 不持久**：4.14 系统内 adb 写 boot-uefi 后重启仍回 4.14；
  切 5.10 一律 FDL 直接 `w boot boot-uefi-s16b.img; w cache cache-v36.img;
  w misc zero1m.img; reset`（不动 userdata）。
- 调试用的 `w527logkmsg` 与提前 `start logd` 已从 vendor 移除；保留
  `w527usbfix.sh`（boot_completed 后解绑 fbcon、首启不写 /data、USB 恢复兜底）。
  最终 vendor 备份 `/mnt/usb/data/W527-root/backup-20261220/vendor-5.10-booted.img`
  （sha256 `97727baf…`）。

## 第三十一轮：4.14 zdc-kernel 驱动同步收口 + 显示 modeset 修复（2026-12-24）

目标：对照 4.14 `zdc-kernel`（#92，`a9a6ccc8c` + 工作树驱动改动）补齐 5.10 剩余驱动
缺口，先不做真机验证；内核分支 `w527-full32` commit `c3ae69308`，
`patches/kernel-5.10.patch` 1125 文件 / 15.99 MB（sha256 `89c0c3e8…`）。

- **从 4.14 同步的最新驱动改动**：
  - `drivers/misc/hx3918.c`（752→1370 行）：`hrs_init` 校准 LED 电流（0x28=0x40 等）、
    按 `tyhx_hrs_alg` 反汇编复刻的 vendor 频域心率（200 样本窗 110-bin 滑动 DFT、
    差分器、相位滞后窗相减、谐波保护）与血氧模式 FIFO 分组解析。
  - `drivers/iio/accel/da217.c`：计步输入改 `EV_ABS ABS_X`（原 EV_REL 导致 HAL
    步数恒 0）、方向/步数上报整理。
  - `drivers/input/touchscreen/hynitron/*` 与 `drivers/input/misc/dw_hyn.c`：
    `HYN_GESTURE_EN=1`、`gesture_2click` 字段与 sysfs、cst92xx 仅在
    `gesture_is_enable` 时识别手势帧。
  - `drivers/misc/madev.c`：write 只缓存命令，read 时才做 SPI 传输；去掉调试打印。
  - `drivers/misc/sprdwcn/platform/{loopcheck,wcn_boot}.c`：loopcheck ACK 瞬断重试 3 次；
    `marlin_suspend` 停 loopcheck、`marlin_resume` 在 WCN 上电时恢复（CP2 休眠期间
    loopcheck 假超时会 assert 并永久关闭 WiFi）。
- **补齐 4.14 有而 5.10 缺的驱动**（4.14 `.config` 启用项）：
  - `i2c-sprd-hw.c`（`CONFIG_I2C_SPRD_HW=y`，sharkl5 hardware-channel I2C，对应 DTS i2c5）
  - `sc2703-regulator.c` + `sc2703-lcd-regulator.c`（`CONFIG_REGULATOR_SC2703=y`，
    含 `include/linux/mfd/sc2703/sc2703-disp.h`；5.10 API 适配：`config->ena_gpiod`
    代替 4.14 的 `ena_gpio*` 字段）
  - `fan54015-charger.c`（`CONFIG_CHARGER_FAN54015=y`；补 `reg_val` 初始化消除警告）
  - 配置补齐：`CONFIG_DRM_SPRD_GSP=y`（5.10 源码已有，真机配置此前关闭）、
    `CONFIG_HID_KEYTOUCH=y`、`CONFIG_HID_MULTITOUCH=y`（5.10 上游驱动已有）
- **显示真实面板路径修复**：
  - `i2c-sprd.c`：`runtime_suspend` 关时钟后，空闲/spurious 中断进入 `sprd_i2c_isr`
    读 `I2C_STATUS` 会触发 synchronous external abort（真机 v65 panic 根因）。
    新增 `is_suspended`/`xfer_active` 标志，ISR/thread 在最前面判断，不触碰寄存器
    直接 `IRQ_NONE`；`runtime_suspend` 先置位再清 `I2C_EN|I2C_INT_EN` 后关时钟，
    `runtime_resume` 先开时钟 + `sprd_i2c_enable` 再清位；xfer 超时清 START/IRQ。
  - `sprd_dsi.c`：删除 `sprd_dsi_encoder_enable()` 的 `static bool is_enabled = true`
    首次跳过，首次 `SETCRTC` 即完整执行 DSI resume、panel prepare/enable 与
    `sprd_dpu_run`。
- **配置与构建**：
  - `realdevice/kernel-5.10.config` sha256 `51101620…`、
    `qemu/config-5.10-qemu` sha256 `da1891fd…`（新增上述 6 项，另 olddefconfig 补齐
    `# CONFIG_MMC_SPRD_SDHCR11 is not set`；真机配置该项为 y）。
  - W527 Image sha256 `eabbde0a…`（30532096 B），`uws6152-1h10-go.dtb` sha256
    `0c89e2a3…`；未打包真机 cache 镜像（真机仍 4.14）。
  - `qemu/Image-5.10-qemu` sha256 `b1aec3df…`（qemu 配置编译，含全部新驱动）。
- **QEMU 回归**：`./boot-auto.sh` 结果 `BOOT_COUNT=1 UPTIME=101.58`，
  `surfaceflinger`（pid 493）、`system_server`（pid 1294，重启 zygote 后的新实例）、
  `com.android.systemui`（pid 1414）存活；约 80s 时 zygote 出现一次已知的 SwiftShader
  JIT 噪音重启（v28 起已有记录），boot_completed 保持 1；无新增 panic/Oops。

## 已知问题与下一步

- 显示真实面板 DRM/DSI 路径的代码修复待真机验证：`echo 1 >
  /sys/module/sprd_drm/parameters/bringup` 后 `SETCRTC` 的完整 modeset + panel
  初始化；`bringup` 默认仍为 0，不影响当前 SwiftShader/fb0 启动路线。
- 真机 5.10 当前验证过的运行状态（v38）：SwiftShader 软件渲染 + HWC qemu 写 fb0，
  AGDSP/WiFi/蓝牙/legacy audio HAL 已接通（听感未验证），触摸/传感器/按键/振动/充电
  probe 正常；`com.android.bluetooth` 与 `vendor.sprd.hardware.combined` 因无对应
  硬件/旧库混用 crash loop 无碍启动。
- bootanimation 切 GLES 引擎后启动约 2s 即 signal 11（SwiftShader 4.1 JIT 崩溃），
  oneshot 服务崩了不影响 `sys.boot_completed=1`。
- 旧 full32 镜像（`boot-5.10-full32.img`、`5.10-dtb-p31-full32.img`、
  `vendor-5.10-full32.img`）保留在 `root/images/` 作主机侧产物；真机启动已不依赖
  p31 dtb 路线。4.14 原厂/当前内核备份仍在 `backup-20261218/`。
- 4.14 ZDC 中未移植到 5.10 的项目均为调试/非硬件项：`bigfill.c`/`psdump.c`
  （4.14 侧抓 5.10 ramoops 黑匣子的临时工具）、`SPRD_MEM_OVERLAY_CHECK`（mm 重叠
  检查，真机配置未开）、`soc/sprd/debug/*`/`sprd_ptm.c`/`sprd_memdisk.c`（4.14
  `.config` 未启用）；`sharkl5-efuse` 节点在 5.10 DTS 禁用，校准走已启用的
  `sprd_cache_efuse`。
- 主机侧已完成深度审计修复（pinctrl 重复驱动、regulatory.db 内嵌、AUTOTEST_OTG、
  pinctrl/策略路由/ZRAM/SW_SYNC/AVCONFIG 对齐、-Os 对齐原厂、boot 分区容量、补丁覆盖）；
  剩余为 pvrsrvkm 原厂分支源码差异（不影响功能）与真机硬件/DVFS/USB offload/IMS
  运行时验收。boot 分区余量约 1.6MB。
