# W527 从新机到永久 root 的原理

> **状态说明（2026-12-25）**：本文记录的 `/mboot/selinux` 与 vendor-init Magisk 路线是
> 2026-11 原厂 Android 9 上实现永久 root 的历史原理；从 2026-12-12 起日常系统改为
> 内核级 **ReSukiSU（KernelSU）+ Vector 2.2**（Magisk 路线停用，作为原理/应急参考保留）。
> 当前方案见文末第 11 节与 `README.md`；5.10 + Android 12 GSI 移植已在真机启动
> （2026-12-20，UEFI 路线），2026-12-24 驱动收口、未集成 KSU，真机验证暂停，设备现运行
> 4.14 #105（含 KVM，2026-12-30 由 #104 升级）（见 `docs/history/qemu-log.md` 第三十一轮）。

本文记录 BiDeZhi W527（展讯 UWS6152，Android 9）从原厂新机到永久 root 的完整原理。
不是操作流水账，重点解释每一步“为什么能成立”，以及哪些路走不通、为什么走不通。

## 1. 设备与启动链

### 1.1 硬件与固件

- 机型：BiDeZhi `CD_Watch_A`，华强北 W527 系列
- SoC：展讯 UWS6152（ARM64，PowerVR Rogue GE8322 GPU）
- 系统：Android 9，内核 4.14.98
- 固件：`DW_W527_FW15_V30_BDZ_S55D_J0_GB_CN_ZX_W4.0T_4.4V_256X32B_CN_410X502_V01_20260923_1810`
- 分区布局（关键）：

  ```text
  boot      /dev/block/mmcblk0p30   内核 + cmdline
  dtb       /dev/block/mmcblk0p31   设备树
  system    /dev/block/mmcblk0p33   Android 根文件系统
  vendor    /dev/block/mmcblk0p37   vendor 镜像
  product   /dev/block/mmcblk0p38   product 镜像
  ```

### 1.2 启动链

```text
上电
  → BROM（SoC 内部只读引导）
  → FDL1（下载模式第一阶段）
  → FDL2（下载模式第二阶段，可读写分区）
  → U-Boot 2015.07
  → Linux 4.14.98（当前为带 ReSukiSU 的 4.14.98-ywhdzrb 自定义内核）
  → /init（在 system 分区根目录）
  → Android
```

两个关键事实：

1. **BROM/FDL2 是最高优先级的入口**。设备断电后按住侧键、贴四点线，SoC 进入 BROM；主机通过
   `spd_dump` 加载 FDL1/FDL2，之后可以按分区名读写 eMMC。这条链路不经过 Android、不经过
   U-Boot，也不受 Android 的 AVB/dm-verity 限制，是备份和救砖的基础。
2. **这是 system-as-root 布局**。内核 cmdline 里是
   `root=/dev/mmcblk0p33 rootfstype=ext4 init=/init`，U-Boot 会把 `root=` 重写为 system 分区；
   `/init` 直接在 system 根目录。boot 分区里没有可用的 initramfs/ramdisk。

## 2. 为什么常规 root 方案全部失败

先列结论，再解释原因。

| 方案 | 结果 | 原因 |
| --- | --- | --- |
| Magisk patch boot | 卡品牌 logo | boot 无 ramdisk，magiskinit 无法接管 init |
| 用 magiskinit 替换 `/init` | bootloop | magiskinit 不是这个 system-as-root 布局的 init |
| KernelSU 编译内核 | 启动失败/wipe | 公开源码 2026-06 与固件 2026-09 的内核/dtb 不匹配 |
| APatch | 不可用 | 内核缺 `CONFIG_KPROBES` |
| ZygiskNext | 不可用 | 需要 Magisk >= 26402，且依赖 boot 级 Magisk |
| POC（GSP 漏洞） | 临时 root | 运行时内核漏洞，重启失效，命中率不稳定 |

### 2.1 Magisk boot patch 的死因

Magisk 的正常启动模型是：

```text
boot 分区 ramdisk 里的 magiskinit 先启动
  → 挂载 tmpfs、准备 /sbin
  → 再 exec 真正的 /system/bin/init
  → magiskd 常驻
```

这台设备的 boot 分区只有内核和 cmdline，没有 ramdisk。把 Magisk 的 ramdisk 塞进去后，
内核仍然会去执行 system 分区里的 `/init`，magiskinit 没有机会接管。于是设备停在品牌 logo，
adbd 也不起来。换 Magisk 21.4/26.4/29 结果一样，因为问题不在 Magisk 版本，而在启动布局。

### 2.2 KernelSU 的死因

KernelSU 需要与设备内核完全匹配的源码/配置/设备树。公开的 UWS6152 源码是 2026-06 的 BSP，
设备固件是 2026-09；用这份源码编译出的 `Image` 和 `ums312-1h10.dtb` 写入后设备起不来。
展讯 BSP 的私有补丁、校验参数、硬件描述与公开源码有实质差异，不是改几个 config 能解决的。

### 2.3 POC 为什么只是临时 root

设备上的 `Sprd eazy su`（`com.ex.ss`）利用展讯 GSP 驱动的物理内存读写漏洞：

1. 申请 GPU/ION 缓冲区；
2. 通过驱动读取物理内存，扫描内核里的特征结构；
3. patch 内核函数/数据，拿到 root；
4. 以 root 执行 `magisk-poc.sh`，启动 Magisk 21.4。

它依赖内核内存布局，命中率大约 1/2 到 1/3；同一个启动周期内重试无效，只能重启再试。
重启后内核恢复原样，root 消失。它适合“拿到一次 root 去做持久化”，不适合日常使用。

## 3. 第一个突破口：`/mboot/selinux`

### 3.1 问题

POC 拿到的 root 在 Enforcing 下无法写 `/sbin`，因为：

```text
POC root → 需要写 /sbin → 需要 remount / rw
         → 需要 SELinux 允许 mount
         → 需要 permissive
```

而常规的 permissive 入口都不可用：

- 修改 boot.img cmdline 加 `androidboot.selinux=permissive`：写入正确，但 U-Boot 会用
  `fdt_chosen_bootargs_replace` 重写 chosen 节点的 bootargs，内核最终收到的 cmdline 里没有这个参数。
- 修改 dtb 的 bootargs：设备直接起不来。dtb 的字符串表、结构和 U-Boot 的校验/改写逻辑
  强相关，不是简单替换一段字符串就能改的。

### 3.2 逆向 `/init` 发现的后门

把 system 根目录的 `/init`（2MB，AArch64，静态链接）拉出来反编译，可以看到展讯私有逻辑：

```c
fd = open("/mboot/selinux", O_RDONLY);
if (fd >= 0) {
    read(fd, &c, 1);
    security_setenforce(c == '1');
} else {
    /* 文件不存在时按原逻辑处理，默认 Enforcing */
}
```

这段逻辑不属于 AOSP 标准 init，是展讯 BSP 加的。它的含义非常直接：

- `/mboot/selinux` 存在且首字节是 `'1'` → Enforcing
- 存在且首字节不是 `'1'` → Permissive
- 不存在 → 走默认逻辑（Enforcing）

而且它在 init 早期执行，早于 Android 框架、早于 zygote，不依赖 boot cmdline，也不依赖 dtb。

### 3.3 落地

在 system 根目录创建：

```sh
mkdir -p /mboot
printf 0 > /mboot/selinux
chmod 644 /mboot/selinux
```

重启后 `getenforce` 直接是 `Permissive`。`/mboot` 在 system 分区，只要不恢复原版 system，
这个开关就一直有效。这一步把“每次启动都要靠漏洞关 SELinux”变成了“开机天然 permissive”。

> 注意：这是该固件 init 的私有行为，不是所有展讯设备都有。换机型/换固件必须先反编译
> 对应 `/init` 确认，不能直接套用。

## 4. 第二个突破口：vendor init 服务

### 4.1 为什么选 vendor

Android init 在启动时会解析：

```text
/init.rc
  import /init.${ro.hardware}.rc
  import /vendor/etc/init/hw/init.${ro.hardware}.rc
  ...
```

这台设备的 `ro.hardware = uws6152_1h10_go`，对应文件是：

```text
/vendor/etc/init/hw/init.uws6152_1h10_go.rc
```

vendor 分区只有 400MB，system 有 4.9GB。改 vendor 的代价、风险和刷写时间都远小于改 system；
而且 init 明确 import 这个文件，加一个 service 就会被解析。

### 4.2 加什么服务

在 vendor rc 末尾加：

```ini
service magisk_boot /system/bin/sh /vendor/etc/init/hw/magisk_boot.sh
    class late_start
    user root
    group root
    oneshot
    disabled
    seclabel u:r:shell:s0

on property:sys.boot_completed=1
    start magisk_boot
```

几个字段不是随手写的：

- `disabled`：不让它在 `class_start late_start` 时自动启动；否则可能早于 `/data` 挂载完成。
- `on property:sys.boot_completed=1`：等系统完全启动、`/data` 可用后再启动脚本。
- `oneshot`：脚本执行完就退出，init 不负责重启它；真正的常驻进程是脚本拉起的 `magiskd`。
- `user root` / `group root`：脚本和 magiskd 以 root 运行。
- `seclabel u:r:shell:s0`：见下一节，这是必须的。

### 4.3 为什么 permissive 下还要 `seclabel`

这是升级过程中最容易踩的坑。即使 `getenforce` 是 `Permissive`，init 在
`Service::Start` 里仍会做 SELinux 域转换检查：

```text
Could not ctl.start for service magisk_boot:
File /system/bin/sh(labeled "u:object_r:shell_exec:s0")
has incorrect label or no domain transition from u:r:init:s0
```

也就是说：

- init 的域是 `u:r:init:s0`
- `/system/bin/sh` 的标签是 `shell_exec`
- 策略里没有 `init` → `shell` 的域转换
- permissive 只忽略“运行时的访问拒绝”，不忽略 init 启动服务时的域转换检查

解决办法是给 service 显式指定一个合法的域：

```ini
seclabel u:r:shell:s0
```

这与系统里现成的 `console-ft` 服务一致（`/vendor/etc/init/factorytest.rc`），
证明 `u:r:shell:s0` 是 init 能接受的。

## 5. 第三个问题：Magisk 26.4 的 `get_magisk_tmp()`

### 5.1 现象

Magisk 26.4 的 `magisk --post-fs-data` 在普通目录里运行，只打印：

```text
Start daemon on magisk tmpfs
```

然后退出，`magiskd` 不起来。

### 5.2 源码原因

Magisk 26.4 的 `native/src/core/utils.cpp` 里：

```c
const char *get_magisk_tmp() {
    static const char *path = nullptr;
    if (path == nullptr) {
        if (access("/debug_ramdisk/" INTLROOT, F_OK) == 0)
            path = "/debug_ramdisk";
        else if (access("/sbin/" INTLROOT, F_OK) == 0)
            path = "/sbin";
        else
            path = "";
    }
    return path;
}
```

`native/src/core/daemon.rs` 里：

```rust
let mut buf = cstr::buf::new::<64>();
if cstr!("/proc/self/exe").read_link(&mut buf).is_err()
    || !buf.starts_with(get_magisk_tmp().as_str())
{
    return log_err!("Start daemon on magisk tmpfs");
}
```

关键点：

1. `get_magisk_tmp()` **不读 `MAGISKTMP` 环境变量**。
2. 它只认 `/debug_ramdisk/.magisk` 或 `/sbin/.magisk`。
3. 它要求 `/proc/self/exe` 的路径以该目录开头。
4. 所以从 `/data/local/tmp/magisk` 启动，哪怕 `MAGISKTMP` 设得再对，也会失败。

### 5.3 解决

创建 `/debug_ramdisk/.magisk`，把 26.4 二进制放到 `/debug_ramdisk`，从
`/debug_ramdisk/magisk` 启动。这样：

```text
get_magisk_tmp() = /debug_ramdisk
/proc/self/exe   = /debug_ramdisk/magisk
starts_with      = true
```

`MAGISKTMP` 不需要设置。

同时保留 `/sbin` 的兼容软链：

```text
/sbin/magisk       -> /debug_ramdisk/magisk
/sbin/su           -> /debug_ramdisk/magisk
/sbin/magiskinit   -> /debug_ramdisk/magiskinit
/sbin/magiskpolicy -> /debug_ramdisk/magiskpolicy
/sbin/magisk32     -> /debug_ramdisk/magisk32
```

## 6. 开机脚本的完整流程

`/vendor/etc/init/hw/magisk_boot.sh` 的核心逻辑：

```sh
#!/system/bin/sh
LOG=/data/local/tmp/magisk_boot.log
exec >>"$LOG" 2>&1

mount -o rw,remount /

# 26.4 的 get_magisk_tmp() 只认 /debug_ramdisk/.magisk 或 /sbin/.magisk
mkdir -p /debug_ramdisk/.magisk

# vendor 里的 26.4 二进制
cp -f /vendor/etc/init/hw/m26/magisk       /debug_ramdisk/magisk
cp -f /vendor/etc/init/hw/m26/magisk32     /debug_ramdisk/magisk32
cp -f /vendor/etc/init/hw/m26/magiskinit   /debug_ramdisk/magiskinit
cp -f /vendor/etc/init/hw/m26/magiskpolicy /debug_ramdisk/magiskpolicy
cp -f /vendor/etc/init/hw/m26/magiskboot   /debug_ramdisk/magiskboot
chmod 755 /debug_ramdisk/magisk /debug_ramdisk/magisk32 \
          /debug_ramdisk/magiskinit /debug_ramdisk/magiskpolicy \
          /debug_ramdisk/magiskboot

ln -sf /debug_ramdisk/magisk       /sbin/magisk
ln -sf /debug_ramdisk/magisk       /sbin/su
ln -sf /debug_ramdisk/magiskpolicy /sbin/magiskpolicy
ln -sf /debug_ramdisk/magiskinit   /sbin/magiskinit
ln -sf /debug_ramdisk/magisk32     /sbin/magisk32
export PATH=/sbin:/system/bin:/system/xbin

/debug_ramdisk/magisk --post-fs-data

# 自检：26.4 的 su 不可用就回退 21.4
if ! /debug_ramdisk/magisk su -c id >/dev/null 2>&1; then
    for p in $(pidof magiskd); do kill -9 "$p" 2>/dev/null; done
    mkdir -p /sbin/.magisk
    cp -f /vendor/etc/init/hw/magiskinit_214 /sbin/magiskinit
    chmod 755 /sbin/magiskinit
    ln -sf magiskinit /sbin/magisk
    ln -sf magiskinit /sbin/su
    ln -sf magiskinit /sbin/magiskpolicy
    /sbin/magisk --post-fs-data
fi

# 关键：把 magiskd 移出 app 的 cpuacct cgroup
for p in $(pidof magiskd); do
    echo "$p" > /acct/cgroup.procs 2>/dev/null
done
```

### 6.1 为什么要把 magiskd 移出 cgroup

Android 的 `force-stop` 不只按进程号杀，还会按 **cpuacct cgroup** 整组杀：

```text
/acct/uid_<appuid>/pid_<pid>/
```

从 app 进程 fork 出来的 magiskd 会继承这个 cgroup。即使 `setsid` 改了会话、PPID 变成 1，
`am force-stop` 仍然能按 cgroup 把整组杀掉。表现就是：

```text
su: No daemon is currently running!
```

把 magiskd 的 PID 写入根 cgroup：

```sh
echo <pid> > /acct/cgroup.procs
```

之后它的 cgroup 变成 `cpuacct:/`，清理键的 force-stop 就找不到它了。

这台设备的 magiskd 由 init 服务启动，本来就在 init 的根 cgroup；脚本里仍然显式迁移一次，
是为了覆盖 fallback/异常路径，保证行为一致。

## 7. 历史方案最终启动链（Magisk 26.4）

```text
上电
  → BROM → FDL1 → FDL2（只在刷机/救砖时）
  → U-Boot
  → Linux 4.14.98
  → /init
       ├─ 读 /mboot/selinux = '0' → security_setenforce(0) → Permissive
       ├─ 解析 /init.rc
       ├─ import /vendor/etc/init/hw/init.uws6152_1h10_go.rc
       └─ 注册 magisk_boot 服务（seclabel u:r:shell:s0）
  → sys.boot_completed=1
  → start magisk_boot
  → /vendor/etc/init/hw/magisk_boot.sh
       ├─ remount / rw
       ├─ 准备 /debug_ramdisk/.magisk
       ├─ 复制 Magisk 26.4 二进制
       ├─ 建 /sbin 软链
       ├─ /debug_ramdisk/magisk --post-fs-data
       ├─ su 自检，失败回退 21.4
       └─ magiskd 移到 /acct/cgroup.procs
  → magiskd（PPID=1）
  → su / Magisk Manager / 模块
```

最终状态：

```text
getenforce                 Permissive
magisk -v                  26.4:MAGISK:R
magisk --path              /debug_ramdisk
su -c id                   uid=0(root)
ps -A | grep magiskd       PPID=1
am force-stop ...          root 仍在
```

## 8. 从新机复现的步骤

> 前提：确认是同一机型/同一代固件；不同固件不要直接套用镜像。所有分区写入前必须备份。

### 8.1 备份

1. 断电，按住侧键，贴四点线进 BROM。
2. 用 `spd_dump`/`spd_linux.py` 读出全部分区，至少包括
   `boot`、`dtb`、`system`、`vendor`、`product`、`userdata`。
3. 对备份做哈希校验；`system.bin` 用 `e2fsck -fn` 验证。

### 8.2 拿到一次 root

两种方式：

- POC `com.ex.ss`：点一次，命中后拿到 root；命中率不稳定，重启再试。
- 或者离线改 system，把 `/mboot/selinux` 直接写进 system 镜像，再 FDL2 刷入。

### 8.3 永久 permissive

在 root 下：

```sh
mkdir -p /mboot
printf 0 > /mboot/selinux
chmod 644 /mboot/selinux
```

重启，确认 `getenforce` 为 `Permissive`。

### 8.4 写 vendor 服务

需要准备：

```text
/vendor/etc/init/hw/init.uws6152_1h10_go.rc   追加 magisk_boot service
/vendor/etc/init/hw/magisk_boot.sh             启动脚本
/vendor/etc/init/hw/m26/                       26.4 二进制
/vendor/etc/init/hw/magiskinit_214             21.4 fallback
```

有 root 时可以在线改：

```sh
mount -o rw,remount /vendor
cp ...
mount -o ro,remount /vendor
```

没有 root 时，用 `debugfs` 离线编辑 vendor 镜像，再 FDL2 刷 `vendor` 分区。

### 8.5 验证

重启后依次检查：

```sh
getenforce
getprop init.svc.magisk_boot
su -c id
magisk -v
magisk --path
ps -A | grep magiskd
```

再做清理键/force-stop 测试，确认 `su` 不掉。

### 8.6 回滚

- 26.4 有问题：vendor 脚本会自动回退 21.4（`magiskinit_214`）。
- vendor 整体有问题：FDL2 刷回 `$W527_BACKUP/partitions/vendor.bin`。
- system 有问题：FDL2 刷回 `$W527_BACKUP/partitions/system.bin`。
- 只要 BROM 还能进，设备就能救回来。

## 9. 风险与边界

1. **这不是通用方案**。`/mboot/selinux` 是该固件 init 的私有逻辑；换机型/换固件必须先确认。
2. **AVB/dm-verity**：这台设备实测修改 system/vendor 后仍能启动（`verifiedbootstate=green`），
   但不保证所有固件都这样。写分区前先备份、先验证。
3. **系统更新会覆盖**：OTA/恢复出厂会清掉 `/mboot/selinux`、vendor 服务和 `/debug_ramdisk`，
   需要重新做。
4. **Magisk Manager**：26.4 首次启动可能提示“需要修复运行环境”，点取消；它想 patch
   boot/ramdisk，和当前方案冲突。不要点“确定”。
5. **内部 sqlite**：`magisk --sqlite "pragma..."` 实测会让 26.4 daemon 退出一次；查看策略
   用 Manager 的“超级用户”界面。
6. **Zygisk**：当前显示“否”；Android 9 + 这种非 boot 级 Magisk 环境下，Zygisk/模块
   兼容性有限，需要单独验证。
7. **recovery 没有 ADB**：`adb reboot recovery` 后设备不枚举，只能长按电源退出；
   BROM 才是可靠的救砖入口。

## 10. 历史方案一句话总结

用展讯 init 的 `/mboot/selinux` 私有钩子把 SELinux 永久设为 permissive；用 vendor init
服务在 `sys.boot_completed` 时以 root 启动 `/debug_ramdisk` 下的 Magisk 26.4 daemon；
再把 daemon 移到根 cgroup 逃过清理键的 force-stop；所有分区修改都有 FDL2 备份可回滚。

## 11. 当前方案（2026-12 起）：KernelSU（BakaSU，原 ReSukiSU）+ Vector 2.2

2026-12-12 起不再使用 Magisk vendor 服务，改为内核级 **BakaSU（原 ReSukiSU）main `177b0144`**
（内核 #104 起，版本串 `v4.2.0-rc3-177b0144@BakaSU`；ZeroDreamCat UWS6152 4.14.98 树
`zdc-kernel`，`CONFIG_KSU=y`）：

- 原理：KSU 直接编进内核（`su` 域 `u:r:ksu:s0`），通过内核侧系统调用表/manual hook
  处理 root 授权与 `su`，不依赖 boot ramdisk，因此绕过了本文第 2 节里“无 ramdisk 导致
  Magisk 无法接管”的障碍；boot 只负责加载带 KSU 的 `Image`（`uname -r` 为
  `4.14.98-ywhdzrb`），用 `firmware/tools/make_boot.sh` 重签后刷 `mmcblk0p30`。
- 本地镜像：设备当前运行 `root/images/boot-root-414-105.img`（#105，eta6947 输入限流保持
  EN_ILIM_2；2026-12-30 远程刷入），上一版 `boot-root-414-104.img`（#104，升级 KernelSU 到
  BakaSU main 177b0144）、`boot-root-414-103.img`（#103，含 KVM 与 ext4 sysfs 幂等修复），历史保留 `boot-ywhdzrb.img` 与 `boot-root-414-101.img`；逐日迭代的
  `boot-drv*.img` 已清理。Magisk vendor 服务与 `/sbin` 软链已删除，
  仅保留 `/system/bin/su` 兼容。
- SELinux：`/system` 中的 `/mboot/selinux=0` 仍保留（原厂 Android 9 的 init 私有
  permissive 入口）；5.10 GSI 调试阶段改用 bootargs `androidboot.selinux=permissive`。
- Xposed：Vector 2.2（JingMatrix LSPosed fork，`org.matrix.vector.manager`）+
  Zygisk Next 1.5.3；旧 LSPosed 1.9.2 移到 `modules-disabled`。Vector 在 Android 9
  需要删掉 `zygisk/armeabi-v7a.so` 只留 arm64 库；模块 scope 修改走 `/data/adb/lspd/cli`
  并重启。
- KSU 模块：`/data/adb/modules/`（如 `w527-dark-mode`、`w527-tuning`），管理器
  `com.resukisu.resukisu`；禁用模块用模块内 `disable` 文件而不是 `.disabled` 后缀。
- 5.10 + Android 12 GSI：`kernel-5.10` 目前未集成 KSU；真机 UEFI 启动（v38）、
  12-24 驱动收口与 QEMU 回归见 `docs/history/qemu-log.md` 第三十/三十一轮；设备 12-25 已刷回
  4.14 #103（KVM），5.10 真机验证暂停。
