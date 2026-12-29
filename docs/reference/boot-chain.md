# 引导链与 Android 用户态

> **状态说明（2026-12-25）**：本文的 2026-11 试验（Magisk vendor-init、init wrapper、
> GSI 合并等）是历史记录。当前日常系统为 4.14 自定义内核 + ReSukiSU（KernelSU）+
> Vector 2.2（见 `docs/reference/root-4.14.md` 与 `docs/reference/root-principle.md` 第 11 节）；5.10 + Android 12 GSI
> 的 p31 启动链：U-Boot → p31 SPRD dt_table+AVB → 无 ramdisk boot Image →
> DTB `/firmware/android/fstab` 首阶段挂载 system/vendor/product/data → GSI system-as-root；
> 真机实际走 UEFI 路线（`boot-uefi-s16b.img` + cache `Image.efi`/原厂运行时 FDT，
> 2026-12-20 v38）。详见 `docs/history/qemu-log.md` 第三十/三十一轮与 `docs/history/boot-5.10-audit.md` 顶部修复状态。

## 1. 从 BROM 到 system

```text
BROM (1782:4d00)
  → SPL
  → U-Boot (uboot 分区, DHTB + RSA-2048)
  → boot.img (ANDROID! v1, kernel-only, AVB hash)
  → kernel 4.14.98
  → 以 system 分区为根（cmdline root=/dev/mmcblk0p33 rootfstype=ext4 ro）
  → /init（stock，静态 ELF，Android 8.1 风格）
  → init.rc + vendor rc + /system/etc/init/*.rc
```

关键 cmdline（U-Boot 传入）：

```text
earlycon=sprd_serial,0x70100000,115200n8 console=ttyS1,115200n8
init=/init root=/dev/mmcblk0p33 rootfstype=ext4 ro rootwait
androidboot.hardware=uws6152_1h10_go androidboot.serialno=...
androidboot.verifiedbootstate=green androidboot.flash.locked=1
lcd_id=ID5300 lcd_name=lcd_co5300_mipi_410x502_qc_hd lcd_size=502x408
pixel_clock=13800000
```

## 2. boot.img 结构（v1）

| 字段 | 值 |
| --- | --- |
| page_size | 2048 |
| kernel_size | 17,381,384（原厂） |
| kernel_addr | 0x8000 |
| ramdisk_size | **0** |
| second_size | 0 |
| tags_addr | 0x100 |
| header_version | 1 |
| os_version | 0x1200014b（Android 9） |
| cmdline | `console=ttyS1,115200n8 buildvariant=user` |
| recovery_dtbo_size | 0 |
| dtb_size | 0 |
| 尾部 | AVB footer（hash descriptor，boot 密钥） |

**没有 ramdisk** 是最重要的限制：内核把 system 分区直接当根文件系统，
执行 `/init`。标准 GSI（依赖 boot ramdisk 里的 init 来挂载 /system）不能直接刷。

recovery 分区（p3，40MiB）是同一个内核 + 6,265,613 字节的 gzip ramdisk，
解包后里面有 `/init`（和 system 的 `/init` 同一个二进制，BuildID 962caa...）、
`/sbin/recovery`、`recovery.fstab`、`init.rc`（挂 tmpfs/configfs/functionfs）。
说明这台设备**支持 ramdisk**；自定义 boot 可以复用这个 init 或写一个更小的
C init（见 `firmware/tools/initramfs/init.c`）。

## 3. stock init 的行为

`/init` 是 2,079,096 字节静态 ELF，字符串包含 `INIT_SECOND_STAGE`、
`execv("/init")`、`init second stage started!`——这是 Android 8.1 的
“同一二进制二次执行”方式，不是 Android 9 的 `second_stage` argv 方式。

流程：

1. 内核执行 `/init`；
2. 第一阶段挂载 fstab、设置属性，`setenv INIT_SECOND_STAGE=1`，
   `execv("/init", argv)`；
3. 第二阶段解析 `/init.rc`，导入：
   - `/init.environ.rc`
   - `/init.usb.rc`
   - `/init.${ro.hardware}.rc`
   - `/vendor/etc/init/hw/init.${ro.hardware}.rc`
   - `/init.usb.configfs.rc`
   - `/init.${ro.zygote}.rc`（zygote 定义）
4. 自动扫描 `/system/etc/init/*.rc`（system 服务）和 `/vendor/etc/init/*.rc`。

根 rc 定义的 8 个服务：`ueventd`、`adbd`、`console`、`customex`、
`fingerprintd`、`flash_recovery`、`zygote`、`zygote_secondary`。

system 的服务（servicemanager、surfaceflinger、netd、installd、媒体等）
来自 `/system/etc/init/*.rc`——换 system 时这些 rc 跟着换。

## 4. SELinux 与服务启动

- 策略：`/system/etc/selinux`（plat）+ `/vendor/etc/selinux`（vendor）；
- `/mboot/selinux=0` → init 加载策略后转 permissive（Unisoc 私有 hook）；
- **permissive 也检查服务可执行文件的标签与 init 域转换**：
  换 /system 后如果文件全是 `system_file`，init 会拒绝启动服务
  （`File /system/bin/app_process64(labeled "u:object_r:system_file:s0")
  has incorrect label or no domain transition`）。
- 修复：用与原厂 vendor 配套的策略跑 `restorecon -R /system`
  （GSI 是 userdebug 时可以直接 `adb root`，不需要 Magisk）。

## 5. 数据与 fstab

- fstab 在 `/vendor/etc/fstab.*`：
  - userdata：ext4/f2fs，`fileencryption=aes-256-xts`（FBE），`quota`；
  - cache：ext4；
  - prodnv/customer：挂到 `/mnt/vendor`、`/mnt/customer`；
  - system 不在 fstab（内核 root 参数直接挂）。
- `/data` 是 FBE；恢复出厂/换 system 大版本时可能要求格式化，
  个人数据没有备份就会丢（2026-11-01 已发生过一次）。
- `/mboot` 是 Unisoc 的私有分区（init 读 `/mboot/selinux`）。

## 6. 历史：Magisk 的 vendor-init 方案（现已被 ReSukiSU 取代）

vendor rc 增加：

```text
service magisk_boot /system/bin/sh /vendor/etc/init/hw/magisk_boot.sh
    class late_start
    user root
    group root
    oneshot
    disabled
    seclabel u:r:shell:s0

on post-fs-data
    start magisk_boot
```

`magisk_boot.sh`：remount /、把 26.4 复制到 `/debug_ramdisk`、建 `/sbin` 链接、
跑 `magisk --post-fs-data`、用 `/data/adb/magisk/busybox unshare` 启动 `rirud`。
`magisk_late.sh` 在 `sys.boot_completed=1` 跑 `--service`/`--boot-complete`。

限制：不是真正的 boot 级（magiskinit 没接管 init），Zygisk bridge 不完整，
当时 LSPosed 只能用 Riru 1.9.2（API 100）；2026-12 已改用 Vector 2.2 +
Zygisk Next 1.5.3 解决模块注入，不再需要 Magisk。

## 7. 换 system 的两种启动方式

### 7.1 保留 stock init（方案 B）

- 保留根分区的 `init`、`init.rc`、`sbin` 等，只替换 `/system`；
- stock init（8.1 风格）解析 GSI（9.0）的 rc，存在兼容性风险；
- 必须修 SELinux 标签；
- 2026-11-01 实测到 adbd + vendor 服务，框架未起，第二次启动进 recovery。

### 7.2 自定义 boot（方案 A，推荐）

- 自定义内核 + ramdisk（或 `CONFIG_INITRAMFS_SOURCE` 内置 initramfs）；
- ramdisk 里的 init 负责挂载 system/vendor/product/data 并启动标准 Android init；
- boot 用 `rsa4096_boot.pem` 重签（已验证 U-Boot 接受）；
- 不再受 stock init 的 8.1 行为限制，可以跑标准 GSI 或 AOSP。

#### 实测结论（2026-11-01）：initramfs/ramdisk 路线在本机不可行

- U-Boot **会**加载 boot.img 的 ramdisk（AVB 重签后，ramdisk 里的 init 确实执行了，
  misc 阶段码和 dmesg 都能看到）。
- 但 4.14 内核的 `pivot_root` 在 `fs/namespace.c` 里有：
  `if (!mnt_has_parent(root_mnt)) goto out4;` —— initramfs 的 rootfs 是“无父”的根挂载，
  直接返回 **EINVAL（22）**。
- 先 `chroot` 到一个 tmpfs（有父挂载）再 pivot，pivot 本身能成功，但
  **mount namespace 的根仍然是 rootfs**，system 分区只是挂到了 `/mnt`。
  ART（`jni_internal.cc:616`）用 namespace 路径做白名单检查，看到
  `/mnt/system/...` 就 abort，zygote/system_server 起不来。
- `mount --bind /newroot /`、`mount --move /newroot /` 都不能改变 namespace 根
  （root path 被固定在旧 root mount 上），chroot 也跟不过去。

因此：**这台内核不能用 initramfs 方式接管启动**。自定义系统只能走
“原厂 boot（无 ramdisk）+ 原厂 init + 改 /system”或“改 system 的 /init”。

#### `/init` wrapper 实测（2026-11-01）

- 原厂 boot（无 ramdisk）+ system 的 `/init` 换成静态 ELF wrapper，
  原 init 备份为 `/init.real`，二者都打 `init_exec` 标签。
- wrapper 在 misc(p4=179:4) 0x80000 写阶段码，然后 `execve("/init.real")`。
- 结果：阶段码为 **`W0-START`**，没有 `W1-EXECFAIL-*` ——
  wrapper 确实执行了，且 exec 真 init 成功；但设备最终进 **fastboot**。
- 清空 sysdump 后重试，sysdump 仍为空（sysdump 驱动可能要求原始头部，
  零化后不再记录），拿不到真 init 的退出码/backtrace。

#### `/init` wrapper 已跑通（2026-11-01，最终）

经过四轮诊断，wrapper 现在**完全透明**，系统正常启动、Riru/LSPosed 正常：

```text
boot_completed=1  zygote running  system_server + 桌面
magiskd/lspd/rirud 正常  su=uid:0  LSPosed 1.9.2 已激活
```

关键坑（都已修复，代码在 `firmware/tools/initwrap/initwrap6.c`）：

1. **不要提前挂载 /cache**：init 自己要在 post-fs-data 挂 /cache，
   发现被占用会无限 `umount /cache` 重试，最后 `kill all`，系统崩溃进 fastboot。
2. **argv 必须原样传递**：`/sbin/ueventd`、`/sbin/watchdogd` 都是 `/init` 的
   符号链接，wrapper 必须 `execve("/init.real", argv, envp)`；
   自己改 argv 会让 ueventd 变成第二个 init，/dev 没人建，启动挂死。
3. **块设备 fd 必须 O_CLOEXEC**：wrapper 打开 misc 的 fd 如果被 init 继承，
   zygote fork 时 ART 检查 fd 会 `JNI FatalError: Unsupported st_mode 24960`
   （块设备 st_mode），zygote 无限 SIGABRT。
4. 调试日志：misc(p4=179:4) 裸写 8 个槽位（每个 64KB），
   子进程每 5 秒 dump 内核日志 + /proc/1/status/stack/wchan，
   不依赖任何文件系统。

#### magiskinit 集成尝试（2026-11-01，失败）

按上面的方案做了 v7：第一阶段 `/init` 交给 Magisk 27 的 magiskinit，
`/.backup/init` 放假 init，ueventd/watchdogd 继续走 `/init.real`。

结果：系统能跑到 142 秒（misc 日志里 init/watchdogd 还在），但 **USB/ADB
没有枚举**，无法确认 magiskinit 是否接管、也无法继续调试。misc 阶段码
（0x90000）为空，说明 `argv[0]=="/init"` 的判断可能不成立（内核传的
argv[0] 可能是 "init"），或者 magiskinit 破坏了 USB gadget。

结论：**无 ramdisk 的 legacy SAR 上，magiskinit 无法给出可用的 boot 级
环境**；U-Boot 的 ramdisk 交接不可靠、内核 initramfs 的 pivot_root 又被
parentless rootfs 限制堵死。当时（2026-11）认为 LSPosed v2（API 102）需要的
boot 级 Zygisk 在这条引导链上无法建立；2026-12 已用 Vector 2.2（LSPosed fork）+
Zygisk Next 1.5.3 在内核级 ReSukiSU 上跑通模块。

要继续接近 API 102（2026-11 时点的结论），只剩两条重路线：

1. 逆 vendor zygote / 移植 LSPosed v2 的 bridge（深）；
2. 完整 AOSP/LineageOS 设备树 bring-up（用 vendor blobs + 自定义 init）。

> **2026-12 更新**：上述两条都不再是当前路线——日常系统已用内核级 ReSukiSU（KernelSU）
> 解决无 ramdisk 的 root 问题，并用 Vector 2.2（LSPosed fork，API 102 兼容层）+
> Zygisk Next 1.5.3 在 Android 9 vendor zygote 上跑通模块注入；5.10 + Android 12 GSI
> 已在真机启动（2026-12-20，UEFI 路线，v38；2026-12-24 驱动收口）。
