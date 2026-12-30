# W527 华强北手表 root 记录

> **文档状态（2026-12-29 更新）**

- **当前日常方案（2026-12-12 起）**：4.14 自定义内核 + **BakaSU（原 ReSukiSU，KernelSU）**，
  Xposed 模块由 **Vector 2.2**（JingMatrix 的 LSPosed fork）+ **Zygisk Next 1.5.3** 加载。
  旧的 Magisk 26.4 + Riru/LSPosed 路线已停用，下文 2026-11 的 Magisk 章节保留为历史记录与
  应急参考；当前方案见下一节。
- **5.10 + Android 12 GSI 移植（未完工，真机验证暂停）**：真机已能在 UEFI 路线启动到
  桌面（2026-12-20，v38），2026-12-24 驱动移植收口（见 `docs/history/qemu-log.md` 第三十一轮），
  **未集成 KSU**；2026-12-25 设备已刷回 4.14 KSU 内核 #103（KVM），2026-12-29 用新版
  KernelSU 编出 #104 并远程刷入（BakaSU main 177b0144），5.10 镜像与配置保留在备份目录（见 `docs/guides/realdevice-5.10.md`）。
- 本仓库包含公开的 AVB 签名私钥（`root/tools/keys/`），不包含分区备份镜像与 APK；环境变量与外部路径
  约定见 [environment.md](../guides/environment.md)。

## 当前方案（2026-12）：BakaSU（原 ReSukiSU，KernelSU）+ Vector 2.2

2026-12-12 起日常系统 root 改为**内核级 KernelSU**，不再依赖 vendor init 的 Magisk 服务；
同时用 Vector 2.2 取代旧 LSPosed Riru 方案：

- **内核**：`zdc-kernel`（ZeroDreamCat UWS6152 4.14.98）+ **BakaSU（原 ReSukiSU）main
  `177b0144`**（内核 #104 起；版本串 `v4.2.0-rc3-177b0144@BakaSU`）
  （`CONFIG_KSU=y`，`su` 域 `u:r:ksu:s0`），GCC 4.9 工具链；内核名改为
  `4.14.98-ywhdzrb`（`EXTRAVERSION` 清空 + `CONFIG_LOCALVERSION="-ywhdzrb"`）。
  boot 用 `firmware/tools/make_boot.sh` 重签（公钥仍 `rsa4096_boot.pem`）后刷入 `mmcblk0p30`；
  本地镜像：当前运行 `root/images/boot-root-414-105.img`（#105，eta6947 输入限流保持 EN_ILIM_2；
  2026-12-30 通过 WatchRemote 远程刷入）、上一版 `boot-root-414-104.img`（#104，KernelSU 升到
  BakaSU main 177b0144）、`boot-root-414-103.img`（#103，含 KVM 与 ext4 sysfs 幂等修复）、KVM 首次验证版 `boot-root-414-101.img` 与 12-12 首个
  自编内核 `boot-ywhdzrb.img`；`boot-drv*.img` 等逐日迭代镜像已随工作区整理清理。
- **Magisk 停用**：从 vendor init 删除 `magisk_boot`/`magisk_late` 服务并删掉 `/sbin` 下
  magisk 软链；`/system/bin/su` 保留。下文 Magisk 26.4 路线不再使用。
- **Xposed/模块框架**：**Vector 2.2**（包名 `org.matrix.vector.manager`，配置文件仍用
  `/data/adb/lspd/config/modules_config.db`）+ **Zygisk Next 1.5.3**。旧 LSPosed 1.9.2 移到
  `/data/adb/modules-disabled/zygisk_lsposed`（其 daemon 在 Android 9 报
  `ClassNotFoundException: android.os.IServiceCallback$Stub`）。IMEFix/F9 熄屏/NoSwipe/
  WebPFix 等模块在 Vector 中启用。要点：
  - Vector 的 `zygisk/armeabi-v7a.so` 会导致 Android 9 注入失败，删掉只留
    `arm64-v8a.so`；Zygisk Next 注入失败会生成 `/data/adb/modules/zygisksu/disable`
    与 `/data/adb/zygisksu/.abort_msg`，排查时先删再重启。
  - 改模块 scope/状态用 `/data/adb/lspd/cli` 后重启，不要手动拷 DB（会丢 WAL）；
  - system_server hook 的 scope 必须包含 `system` 与 `system_server`（只写 `android`
    不触发）。
- **KSU 模块**：`/data/adb/modules/`，如 `w527-dark-mode`（action.sh 切换 `cmd uimode night`，
  开机恢复）等；`w527-tuning`（`modules/ksu-tuning/`）的灭屏降频守护 2026-12-22 已废弃（设备端已
  disable，勿再启用）；管理器是 ReSukiSU
  （`com.resukisu.resukisu`）。禁用模块不能用目录 `.disabled` 后缀，要在模块内建 `disable`
  文件或移出 `modules/`。
- **其他当前状态**：GMS/Play Store 已修（MindTheGapps 9 + 解压 GMS 原生 .so）、CMFA 代理、
  App 数据恢复、输入法 Extract 模式全屏编辑、F9 短按熄屏（IMEFix hook；另有 `modules/f9/` 纯
  shell 手势引擎）、自定义表盘与远程控制正常；详见 `docs/guides/customization.md`、`docs/guides/watchface.md`、`docs/guides/remote-control.md`。
- **验证**：`su -c id` 返回 `uid=0(root)`；ReSukiSU 管理器可见授权与模块；
  `getprop init.svc.*` 不再依赖 `magisk_boot`。
- **5.10 移植**：`kernel-5.10` 当前未集成 KSU，仅真机启动验证与 QEMU 回归；
  SELinux 暂时用 bootargs `androidboot.selinux=permissive` 调试。

## 设备信息

| 项目 | 值 |
| --- | --- |
| 型号 | CD_Watch_A / BiDeZhi |
| 平台 | Unisoc UWS6152，内核 4.14.98，Android 9 |
| 固件 | DW_W527_FW15_V30_BDZ_S55D_J0_GB_CN_ZX_W4.0T_4.4V_256X32B_CN_410X502_V01_20260923_1810 |
| boot | /dev/block/mmcblk0p30（35MB） |
| system | /dev/block/mmcblk0p33（ext4，5GB） |
| bootloader | U-Boot（uboot 分区 mmcblk0p9），AVB 校验，flash.locked=1 |

启动方式：U-Boot 会动态改写 dtb 的 `root=`，实际 cmdline 为
`root=/dev/mmcblk0p33 rootfstype=ext4`，即 **system 分区直接作为根**，`init=/init`。

## 历史方案结论（2026-11-01，Magisk 26.4）

> 以下为 2026-11 的 Magisk 路线记录，2026-12 起已被上一节的 ReSukiSU + Vector 方案取代。

**当时永久 root 已实现（2026-11-01），采用 Magisk 26.4**，不再依赖 POC：

- SELinux 永久 permissive：system 根目录的 `/mboot/selinux` 首字节为 `0`，
  展讯 init 启动时直接 `security_setenforce(0)`，与 boot/dtb 无关。
- 开机自启：vendor 的 `init.uws6152_1h10_go.rc` 增加 `magisk_boot` 服务，
  `sys.boot_completed=1` 时以 root 执行 `magisk_boot.sh`，启动 Magisk 26.4。
  服务必须显式写 `seclabel u:r:shell:s0`——permissive 下 init 仍会检查域转换。
- Magisk 26.4 的 `get_magisk_tmp()` 不读 `MAGISKTMP` 环境变量，只认
  `/debug_ramdisk/.magisk` 或 `/sbin/.magisk`；脚本把 26.4 放到 `/debug_ramdisk`
  并创建该目录，daemon 就能在正确路径下启动。
- 实测重启、`am force-stop com.ex.ss`、`am force-stop com.topjohnwu.magisk`、
  `am kill-all` 后 `su -c id` 仍返回 `uid=0(root)`，`magisk -v` 为
  `26.4:MAGISK:R`，`magiskd` 的 PPID=1、cgroup 为根 cgroup。

历史（Magisk 阶段）vendor 完整镜像：`$W527_BACKUP/work/vendor_boot/vendor_264.img`
（sha256 `9f6d2cb5206d0ae362a90675a1aa20c5b6929bf664c3c77be5b53ed43efb1b66`）；
KSU 阶段已删掉其中的 magisk 服务，原版 vendor 在 `$W527_BACKUP/partitions/vendor.bin`。
21.4 版本的 vendor 镜像是 `vendor_fix2.bin`；原版在 `$W527_BACKUP/partitions/vendor.bin`。

**LSPosed 已适配（Riru 路线）**：Riru core 26.1.7 + LSPosed Riru 1.9.2，
LSPosed Manager 显示“已激活 1.9.2 (7024) - Riru”。Magisk 自带 Zygisk 已关闭：
Zygisk 核心本身能工作，但 LSPosed 的 zygisk 库会把这台 vendor zygote 打进重启循环，
详见下文“LSPosed / Riru 适配”。

POC 临时 root 仍保留作应急（清后台不掉，重启失效），但不是日常 root 的来源。

## 目录结构

项目在 `root/`，分区备份单独放在 USB：

| 位置 | 内容 |
| --- | --- |
| `$W527_BACKUP/partitions/` | 41 个分区备份，约 5.9GB，含 boot、recovery、system、vendor、product、cache、校准与基带 |
| `images/` | 原版/4.14 备份（`boot.img`、`boot-ywhdzrb.img`、`boot-root-414-101.img`、`boot-root-414-103.img`、`boot-root-414-104.img`、`boot_backup_414.img`、`dtb_backup_414.img`、`logo.orig.bin`、`logo-mihoyo.bmp`、`logo-w527*.bin/.bmp`）、5.10 full32 四件套与 `tailscale.apk`（本地，不入库；旧 full*/boot-drv*/12-21～25 试验镜像已清理） |
| `root/tools/` | 改好的 spd_dump、fdl1/fdl2、splloader.img、SPRD 签名工具与私钥、Magisk APK、POC APK |
| `logs/` | FDL2 分区表 XML、内核配置、完整操作日志 |
| `notes/` | 解包出来的 dtb 与 kernel |

## 备份说明

- 共 41 个分区（42 个分区中只缺 userdata）。
- `system` 分区是 **rw 挂载**（根文件系统），系统运行中持续写入，所以块级备份是某一时刻的快照，
  连续两次读出的 sha256 会不同，属正常现象。已验证 `e2fsck -fn system.bin` 无错误，可直接用于恢复。
- `vendor`、`product` 是 ro 挂载，两次读取哈希一致。
- `userdata`（23GB，已用 12GB）未备份，属用户数据，恢复时可清空重来；如需备份建议用 `adb` 做 tar，
  不用块级镜像。
- 恢复后如需校验：`boot.bin` 的 sha256 应为 `1a44cdee...74c823`，`vendor.bin` 应为 `0fc73d5c...fcb5a1`。

## 救砖方法（FDL2 写入）

前提：四点线接触稳定，BROM 在无通信约 15 秒后会被看门狗复位。

1. 手表长按电源 10 秒强制断电，按住侧键，贴四点线。
2. 用改好的 `spd_dump` 连接（源码已改：`keep_charge` 默认 0、`send_file` 块大小 128）：

   ```bash
   spd_dump --wait 300 fdl fdl/fdl1-sign.bin 0x5500 \
            fdl fdl/fdl2-sign.bin 0x9efffe00 \
            exec w boot /path/to/boot.img reset
   ```

3. 出现 `Write Part Done: boot` 后自动重启。

只读备份示例：

```bash
spd_dump --wait 300 fdl fdl/fdl1-sign.bin 0x5500 \
         fdl fdl/fdl2-sign.bin 0x9efffe00 \
         exec path Backup read_parts /path/to/backup_list.xml reset
```

## 关键校验值

```text
原版 boot.img      1a44cdee2d83f928b1ac27f1235bd537bc342934e83ab030a39c315abd74c823
Magisk 29 镜像     595ae5ece647268458bcc5d55a7c798fcb13556143ae945c7045aadc0e12dfc2（=boot 分区读回值）
Magisk 21.4 镜像   31f794920a069305f9c704a768210b5cbaeac54e30be5292f3392e59d8fab737
boot AVB 公钥 sha1 ea410c1b46cdb2e40e526880ff383f083bd615d5（与 root/tools/keys/rsa4096_boot.pem 匹配）
```

## root 工具 app

`app/` 是重新实现的临时 root 工具，替代原版 POC APK：

- 深色卡片 UI：root 状态、一键执行、实时日志
- 解压 assets 时修正权限（`magiskinit` 755），修复原版 `126` 退出问题
- 把 `magiskinit64` 落地为 `magiskinit`（脚本依赖此文件名）
- `magisk-poc.sh` 改为检测到已安装 Magisk 就跳过，不再每次卸载重装
- `libpoc.so` 扫描窗口从 `0x80FE0000~0x814D7FFF` 扩到 `0x80000000~0x81FFFFFF`，提高命中率

构建（需要 Android SDK，设置 `ANDROID_SDK_ROOT`，见 [environment.md](../guides/environment.md)）：

```bash
cd root/app && ./build.sh
```

产物 `app-signed.apk`，安装后点“获取 ROOT”即可。

## SELinux 永久 permissive（/mboot/selinux）

boot cmdline 里的 `androidboot.selinux=permissive` 会被 U-Boot 覆盖，改 dtb 又起不来，
两条路都不通。实际可用的是展讯在 init 里加的私有入口：

```c
fd = open("/mboot/selinux", O_RDONLY);
if (fd >= 0) {
    read(fd, &c, 1);
    security_setenforce(c == '1');   // 首字节 '1'=enforcing，其他=permissive
}
```

设备上执行（需要一次 root）：

```sh
mkdir -p /mboot
printf 0 > /mboot/selinux
chmod 644 /mboot/selinux
```

重启后 `getenforce` 即为 `Permissive`，与 boot/dtb 无关。`/mboot` 在 system 根分区，
只要不恢复原版 system 就一直有效。

## 历史：Magisk 永久 root 实现（2026-11-01）

### vendor 开机服务

`/vendor/etc/init/hw/init.uws6152_1h10_go.rc` 末尾：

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

脚本 `/vendor/etc/init/hw/magisk_boot.sh` 的流程：

1. remount `/` rw，创建 `/debug_ramdisk/.magisk`；
2. 把 `/vendor/etc/init/hw/m26/` 下的 26.4 二进制复制到 `/debug_ramdisk`；
3. 在 `/sbin` 建 `magisk`/`su`/`magiskpolicy`/`magiskinit`/`magisk32` 软链；
4. 执行 `/debug_ramdisk/magisk --post-fs-data` 启动 26.4 daemon；
5. 用 `su -c id` 自检，失败则杀 daemon，改用 vendor 里的
   `magiskinit_214` 回退到 21.4；
6. 把 magiskd 移到 `/acct/cgroup.procs`。

### Magisk 26.4 升级

- 二进制在 `/vendor/etc/init/hw/m26/`（`magisk`、`magisk32`、`magiskinit`、
  `magiskpolicy`、`magiskboot`）。
- 21.4 的 `magiskinit` 保留为 `/vendor/etc/init/hw/magiskinit_214` 作 fallback。
- **Manager 兼容性问题（2026-11-01）**：官方 Magisk Manager 26.4 在这台机器上
  会卡在启动图。原因是 `AppContext` 固定设置 `Shell.FLAG_MOUNT_MASTER`，
  libsu 先执行 `su --mount-master`；我们的 daemon 由 vendor init 启动，不是
  boot 级 magiskinit，没有 mount-master 命名空间，su 客户端会卡在
  `unix_stream_read_generic`，Manager 永远等不到 root shell。
  - 试过把 APK 里的 `--mount-master` 字符串改成非法参数、强制 libsu 回退到
    普通 `su`，Manager 仍然在 root shell 握手阶段等待。
  - 进一步验证：以 app UID 直接执行 `/system/bin/su --mount-master -c id`
    完全正常，说明 daemon 的 mount-master 支持没问题；`/sbin` 755、策略预载
    并重启、`/system/xbin/su`、关闭 `hardwareAccelerated` 走软件渲染，官方
    Manager 仍卡 splash。`MainActivity` 的 `mDrawState=DRAW_PENDING`、主线程
    idle、没有 su 子进程，属于 Manager 自身 UI/附加设置流程与这个 Android 9
    vendor ROM 不兼容，不是 root 或 mount-master 的问题。
  - 现装的是 POC 自带的 Magisk Manager 8.0.7（`app/base.apk` 里的
    `assets/magisk-manager.apk`），能打开并显示 26.4 daemon，但会显示
    “Maged by KoCleo / 临时提权专用”的警告条，功能有限。
  - `/sbin` 目录必须是 755，否则 app UID 连 `/sbin/su` 都无法穿过；
    `/sbin/su` 用包装脚本对 `--mount-master` 直接返回失败，迫使 libsu 回退。
- 如果要用完整的官方 Manager，需要 daemon 真正支持 mount-master，或者退回
  Magisk 21.4（POC Manager 与该版本配套）。
- 26.4 的 daemon 路径是 `/debug_ramdisk`，`magisk --path` 会显示该目录；
  `/sbin` 只放软链兼容旧路径。
- 不要用 `magisk --sqlite "pragma table_info(policies)"` 这类内部查询，实测会让
  26.4 daemon 退出一次；查看/修改超级用户策略用 Manager 的“超级用户”界面。
  `magisk --sqlite "select * from policies"` 可以正常返回，但没必要。

### 历史：LSPosed / Riru 适配（2026-11-01，已被 Vector 2.2 取代）

官方 LSPosed Zygisk 包（v1.9.2 和 v1.8.6 都试过）在这台机器上会让 **zygote 重启循环**：
zygote 起不来、system_server 不出现，只有 surfaceflinger 和 daemon。隔离测试确认：

- Magisk 自带 Zygisk 只开核心、不装 LSPosed → 设备正常启动，说明 Zygisk 核心没问题。
- 加上 LSPosed zygisk 模块 → zygote 崩，说明是 LSPosed 的 zygisk 库与这个 Android 9
  vendor zygote 不兼容。

可用的替代是 **Riru 路线**：

```text
Riru core v26.1.7
LSPosed Riru v1.9.2 (module id: riru_lsposed)
```

要点：

- Magisk 设置 `zygisk=0`（关闭自带 Zygisk），避免与 Riru 冲突。
- Riru 的 `rirud` 必须 **在 zygote 启动之前** 运行；Riru 模块自己的 `post-fs-data.sh`
  在 boot 阶段不可靠（zygote 日志会报 `rirud connect fails`），所以 vendor 的
  `magisk_boot.sh` 在 `magisk --post-fs-data` 之后显式启动 rirud：

  ```sh
  /data/adb/magisk/busybox unshare -m sh -c     "/system/bin/app_process -Djava.class.path=rirud.apk /system/bin      --nice-name=rirud riru.Daemon $(magisk -V) $(magisk --path) ..."
  ```

- Riru/LSPosed 模块脚本里的裸 `unshare` 改成
  `/data/adb/magisk/busybox unshare`，否则 Magisk 的 boot 环境里找不到。
- `magisk_late` 服务在 `sys.boot_completed=1` 跑 `magisk --service` 和
  `--boot-complete`，让 Riru/LSPosed 的 service 脚本执行。
- LSPosed Manager 从模块里的 `manager.apk` 安装；界面显示
  “已激活 1.9.2 (7024) - Riru”。
- 备份：`$W527_BACKUP/work/vendor_boot/vendor_264_riru.img`
  （sha256 `f237ca89d6d25ebaec4378f27552f9994bb64d7093b0c72d42c234505455f96f`），
  模块包 `$W527_BACKUP/work/lsposed_riru_modules.tar.gz`
  （sha256 `2290bc5c5fdc472d4aa781f90d8aa2c685d2bb6ea44812f464dc2f60e01c2620`）。
- **不要同时开** Magisk Zygisk 和 Riru LSPosed；要切回 Zygisk 版 LSPosed，先把
  `riru-core`/`riru_lsposed` 加 `disable` 文件、再改 `zygisk=1`，否则可能再次
  zygote 重启循环。

#### API 102 的情况（2026-11-01）

LSPosed 1.9.2 的 API 是 **100**；API 102 是 LSPosed v2.x（v2.0.3/2.2.1）的
libxposed API。尝试过程：

- v2.0.3/v2.2.1 要求 Magisk 26403+；把 daemon 升级到 Magisk 27.0。
- v2.0.3 能正常启动（zygote/system_server 不崩），lspd 也能起来，但一直报
  `no response from bridge`，Manager 显示“未安装”。
- 换 Zygisk Next 1.5.2：`/data/adb/zygisksu/modules_info` 里能看到
  `zygisk_lsposed` 的 64/32 库已加载，但 lspd 仍然 `no response from bridge`。
- 在 Magisk 27 上回 Riru LSPosed 1.9.2 也不稳定，lspd 会报
  `system server died`；已恢复 Magisk 26.4 + Riru LSPosed 1.9.2。

结论：**API 102 需要 boot 级 Magisk/Zygisk bridge**（magiskinit/ramdisk 接管），
当前 vendor init 启动的 magiskd 只能把模块库加载进 zygote，但 bridge 握手不成功。
这不是 license 问题（sign_tool 返回 Skipped），也不是 SELinux permissive 问题。
要走 API 102，需要继续把 Magisk 做成 boot 级，或逆 vendor zygote/Zygisk 注入。

当前保留的是稳定可用的 **API 100**。

#### Boot 级 ramdisk 尝试（2026-11-01，失败）

内核 `CONFIG_BLK_DEV_INITRD=y`，但 **`CONFIG_DEVTMPFS` 未开启**，
`mmcblk0p33` 的实际设备号是 **259:25**（不是常见的 179:33）。

- 第一次最小 ramdisk 因 `mknod 179:33` 错误，挂载 system 失败，重启循环；
- 修正为动态读取 `/sys/class/block/mmcblk0p33/dev` 后，最小 init（busybox
  mount + `switch_root`/`chroot`）仍然无限重启；
- U-Boot 里的 `load_sd_ramdisk` 是按**分区大小表**找 ramdisk（FUN_00002528），
  不是直接读 boot.img header 的 ramdisk；`_boot_load_kernel_ramdisk_image`
  字符串也没有代码交叉引用。结论：**当前 U-Boot/boot.img 的 ramdisk 交接不可靠**，
  继续写 boot 只会反复变砖。

### system `/init` 替换尝试（2026-11-01，仍失败）

按 Magisk legacy SAR 的正式布局又试了一次：

- 原 `/init` 备份到 `/.backup/init`（Magisk 的 `backup_init()` 路径）；
- `/init` 替换为 Magisk 27 的 `magiskinit`；
- vendor 的 26.4 脚本加 `/sbin/magisk -v | grep 27` 保护，检测到 boot 级就跳过。

结果：仍然无限重启。

又补试了两种 `/init` 形式：

- shell wrapper（`exec /init.real`）：bootloop；内核 `CONFIG_BINFMT_SCRIPT=y`，所以不是脚本格式问题；
- 静态 ELF C wrapper（NDK 编译，`execve("/init.real", {"/init"}, envp)`）：bootloop，
  设备还进过一次 fastboot；fastboot 刷 system 被 `Flashing Lock Flag is locked` 拒绝，
  最终仍用 FDL2 写回 4.9G system。

结论：真实 init 无法从 `/init.real` 交接；boot 级只剩改 U-Boot，未做。恢复方式：FDL2 写回当前 system 完整镜像
`$W527_BACKUP/partitions/system_current_20261101.img`
（4.9G，sha256 `9b5ff4e28f5868501d1ff4a042b215ef9ec8433e2e37025c2443a76e8f4dbe2c`），
恢复后 `/init` 回到原版 hash `31c319...`。

注意：

- `spd_linux.py` 的 deadline 是 `wait+120`，写 4.9G 会在中途被 SIGTERM；
  大分区必须用 `root/tools/spd_linux_long.py`（deadline 3600）。
- `/tmp/spd_linux.log` 是累积日志，`Write Part Done: system` 可能来自旧记录；
  重写前要换新日志，避免误判。

### U-Boot bootargs 修改尝试（2026-11-01，最后的 boot 级尝试，失败）

U-Boot 镜像（`uboot` 分区，1MB）是 **DHTB 签名格式**（文件头 `44 48 54 42`，
偏移 0x30 是镜像长度 0x8bf80）。bootargs 里只有一处 `init=/init`（文件偏移 `0x655b4`）：

```text
bootargs=mem=512M loglevel=7 console=ttyS0,115200n8 init=/init mtdparts=...
```

改成等长的 `init=/iw`（后补两个空格保持长度），系统侧放一个静态 ELF `/iw`（`execve("/init")`）后写回：

- 设备**完全无反应**（无 ADB、无 USB 枚举），连 U-Boot 都没进；
- 说明 DHTB 签名校验覆盖了整个 U-Boot 镜像，改一个字节即被拒绝；
- FDL2 写回原版 `$W527_BACKUP/partitions/uboot.bin` 恢复，hash `52afcb6b9c7fb9ab21ae691c71aa8ffb763be862620635e3392a665b8a7b0e04`；
  重启后 cmdline 回到 `init=/init`，系统正常。

结论：**boot 级三条路全部堵死**，U-Boot 要改必须先拿到签名私钥，不可能。

```text
boot.img ramdisk        ✗ 交接不可靠（U-Boot 按分区大小表找 ramdisk）
system /init = magiskinit ✗ bootloop（legacy SAR 布局也不认）
system /init wrapper    ✗ bootloop（shell 与静态 ELF 都失败）
U-Boot bootargs 补丁    ✗ DHTB 签名校验拒绝，设备不启动
fastboot flash system   ✗ Flashing Lock Flag is locked
```

2026-11 当时稳定状态：vendor-init Magisk 26.4 + Riru LSPosed 1.9.2（API 100），
root 与 LSPosed 都随开机自动恢复。

### init 的 SELinux 域检查

即使 SELinux 是 permissive，init 启动服务时仍会检查 `/system/bin/sh` 的
`shell_exec` 标签有没有从 `init` 域的转换规则，没有就报：

```text
Could not ctl.start for service magisk_boot: File /system/bin/sh(labeled "u:object_r:shell_exec:s0")
has incorrect label or no domain transition from u:r:init:s0
```

加 `seclabel u:r:shell:s0` 即可（与现成的 `console-ft` 服务一致）。

### 验证步骤

```sh
su -c id                 # uid=0(root)
magisk -v                # 26.4:MAGISK:R
magisk --path            # /debug_ramdisk
ps -A | grep magiskd
am force-stop com.ex.ss
am force-stop com.topjohnwu.magisk
am kill-all
su -c id                 # 仍然 uid=0
```

重启后 `getprop init.svc.magisk_boot` 为 `stopped`（oneshot 已完成），
`magiskd` 的 PPID 是 1，cgroup 全是根 cgroup。

### 残留问题

- 官方 Magisk Manager 26.4 会卡在 splash（libsu 的 `su --mount-master` 与
  非 boot 级 daemon 不兼容）；当前用 POC Manager 8.0.7 代替，功能有限。
- POC Manager 会显示“临时提权专用”警告条，部分按钮在手表小屏上不好点。
- POC 在 permissive 启动下扫描命中率很低，已不需要；保留作 fallback。
- recovery 没有 ADB，`adb reboot recovery` 会卡住，只能长按电源退出。

## POC setsid 版（清后台不掉 root，应急用）

`magisk-poc.sh` 里启动 magiskd 的三条命令前加了 `setsid`，让 magiskd 的父进程变成
init（PID 1），脱离 POC app 的进程树：

```sh
setsid magisk --post-fs-data
setsid magisk --service
setsid magisk --boot-complete
```

但 setsid 还不够：magiskd 从 app 进程 fork 时会继承 app 的 cpuacct cgroup
（`/acct/uid_<appuid>/pid_<pid>`），Android 的 `force-stop` 会按这个 cgroup 整组杀。
脚本里已加上把 magiskd 移到 `/acct/cgroup.procs` 的步骤：

```sh
for p in $(pidof magiskd); do echo "$p" > /acct/cgroup.procs; done
```

实测 `am force-stop com.ex.ss` + `am force-stop com.topjohnwu.magisk` 后 `su` 仍可用。

效果：

- 正常清后台（最近任务清理 / `am kill` / 清理键的 force-stop）→ root 保持
- 重启 → root 失效，需重新点一次 POC（或等 vendor 开机服务）
- 安装包：`app/poc_setsid.apk`

## 踩坑记录

- 教程工具包（2025-06 的 fdl1）在 2026-09 固件上会返回 `0x8B`（FDL1 的 HDLC checksum 校验失败）。
  根因是 `KEEP_CHARGE` 命令被固件拒绝后设备不再应答；关闭 keep_charge 并缩小传输块即可进入 FDL2。
- BROM 的 udev 权限：`SUBSYSTEM=="usb", ATTR{idVendor}=="1782", MODE="0666"`。
- 写入/读取前务必确认四点线接触，掉线会中断并让设备停在异常 USB 状态，需要重新断电。

### 历史：GSI 尝试（2026-11-01，能到 adbd，框架未起；5.10 GSI 移植见 docs/history/qemu-log.md）

镜像：AOSP 9.0 v102 arm64-aonly（phhusson，`system-arm64-aonly-vanilla-nosu.img.xz`，
419MB，解压后 sparse 1.4G / raw 2.0G），存在 `$W527_BACKUP/gsi/`。

关键结构：这个 GSI 的镜像根就是 `/system` 的内容（`bin`、`etc`、`framework`…），
**没有 `/init`**——它依赖设备的 boot ramdisk 提供 init。本机 boot.img 的
`ramdisk_size=0`，内核直接把 system 分区挂到 `/` 再执行 `/init`，所以不能直接刷。
做法是保留原厂 root 引导文件（`/init`、`/init.rc`、`/sbin` 等），把 `/system`
整棵树换成 GSI。

合并流程（on-device，私有 mount namespace）：

- Magisk 的 1468 个 `/system` bind mount 是全局的，直接写会写到 tmpfs；
  用静态 `umount_system`（`unshare(CLONE_NEWNS)` + 从 `/proc/self/mountinfo`
  收集 `/system` 下挂载点、按深度倒序 `umount2(MNT_DETACH)`）露出真实分区；
- `busybox cp -a` 复制 GSI 树（1.3G），保留原厂 `SELinux` 策略目录。

第一次启动：内核、adbd、vendor 服务都起来了，`ro.build.flavor` 已是
`treble_arm64_avN-userdebug`，但 zygote/servicemanager/surfaceflinger 全部没起。
根因是 **busybox cp 不保留 SELinux xattr**，所有 GSI 文件都是
`u:object_r:system_file:s0`，init 找不到 `init → zygote_exec` 的域转换，
**即使 permissive 也拒绝启动服务**（日志：`File /system/bin/app_process64(labeled
"u:object_r:system_file:s0") has incorrect label or no domain transition`）。

GSI 是 userdebug，`adb root` 可以直接拿 root shell（不需要 Magisk）。用原厂策略跑
`restorecon -R /system`（0.5 秒）后标签恢复正确（app_process64→zygote_exec、
servicemanager→servicemanager_exec、sh→shell_exec、surfaceflinger→surfaceflinger_exec）。

第二次启动直接进了 recovery（无 ADB、sysdump 没有新记录），具体卡点未知。
已用 FDL2 写回 `system_current_20261101.img` 恢复原厂系统，root/LSPosed 均正常。

结论：GSI 引导链路（内核 → init → adbd → vendor 服务）可行，但框架启动还差一层；
继续调需要每次失败都走一次 BROM + 4.9G 恢复，成本高。
