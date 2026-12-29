# W527 改造全程记录

> **状态说明（2026-12-25）**：本文时间线截至 2026-12 上旬（Magisk + LSPosed 阶段）。
> 2026-12-12 起日常 root/模块框架已切换为 **ReSukiSU（KernelSU）+ Vector 2.2**，
> 12-13～12-17 完成驱动补齐与 **Linux 5.10 + Android 12 GSI** 移植（full28 QEMU 启动）；
> 12-20 5.10 真机启动到桌面，12-24 驱动收口，12-25 设备刷回 4.14 #103（含 KVM）。
> 后续阶段见文末第 12 节、`docs/history/qemu-log.md` 第三十/三十一轮与 `docs/history/boot-5.10-audit.md`。

从固件逆向到日常可用，按时间顺序记录做了什么、为什么这么做、哪里走错了。
固件层面的结论细节见 [firmware.md](../reference/firmware.md) 与同目录其他文档，本文侧重**过程与教训**。

## 0. 设备与目标

| 项 | 内容 |
| --- | --- |
| 设备 | BiDeZhi `CD_Watch_A`（型号串 `uws6152_1h10_go`），Unisoc UWS6152 |
| 系统 | Android 9（PPR1.180610.011），system-as-root，无 ramdisk |
| 屏幕 | 408x502，density 200 |
| 序列号 | `<设备序列号>` |
| 初始目标 | root → 装第三方应用 → 当日常设备用 |

整条路线可以分成六个阶段，前三个阶段都在和引导链搏斗，后三个阶段才是真正的"用起来"。

## 1. 阶段一：固件逆向（2026-10-31 至 11-01）

### 1.1 做法

1. 用 BROM（`1782:4d00`）+ `spd_dump` 全量备份 41 个分区到
   `/mnt/usb/data/W527-root/partitions/`。
2. 解析分区表、U-Boot 容器、AVB 描述符，定位签名体系。
3. dump 内核 config、dts、HAL 列表，确认驱动都是开源的。

### 1.2 关键结论

- **U-Boot 不能碰**：DHTB 容器 + RSA-2048，私钥不在手上。
- **AVB 私钥齐全**：`boot`/`system`/`vendor`/`product`/`vbmeta` 的 RSA-4096 私钥都在
  `tools/keys/`，重签能启动（实测）。
- **没有 ramdisk**：`boot.img` 的 `ramdisk_size=0`，内核直接把 system 分区当根挂载，
  执行 `/init`。这是后面所有"boot 级方案"失败的物理原因。
- **运行时没有 dm-verity**：system 的 hashtree 只在 vbmeta 里，内核 cmdline 没有 `dm=`，
  改 system 内容能启动。

### 1.3 教训

> 先确认校验层，再改内容。这次是先改了再发现签名，白绕一圈。

## 2. 阶段二：boot 级 root 全线失败

目标是拿到"真正的"boot 级 root（Magisk 的 magiskinit 作为 init 第一阶段）。
四条路都试过，全部失败，原因各不相同：

| 尝试 | 结果 | 原因 |
| --- | --- | --- |
| boot.img 加最小 ramdisk | bootloop | `CONFIG_DEVTMPFS=n`，ramdisk 里没有 `/dev` 节点 |
| `/init` 换成 magiskinit | bootloop | legacy SAR 布局（`/.backup/init`）不被识别 |
| `/init` 换 shell / 静态 ELF wrapper | bootloop | shell 版 sysdump 显示 init exit 127，exec 失败 |
| 改 U-Boot bootargs | 完全不启动 | DHTB 签名覆盖整个镜像，改一字节即拒 |

另外 GSI 路线也试过（AOSP 9 v102），能到 adbd，但系统服务全部拒启：

- 根因一：`busybox cp` 不保留 SELinux xattr，全变成 `system_file`，init 拒绝域转换。
- 根因二：stock init 是 Android 8.1 风格（`INIT_SECOND_STAGE` + `execv("/init")`），
  和 Android 9 GSI 的 rc 不兼容。
- 第二次启动直接进 recovery，无 sysdump，未定位。

**事故**：这次失败后设备进了 recovery，误操作恢复出厂设置清空了 `/data`
（个人数据无备份）。系统/vendor 未受影响，但 Magisk 模块、应用数据全丢，
后续用 `work/lsposed_riru_modules.tar.gz` 和 busybox 手工重建。

> 教训：动 boot/内核前先备份 userdata，至少导出 `/data/app` 列表和关键数据。

## 3. 阶段三：vendor-init Magisk（历史方案，2026-12 起被 KSU 取代）

boot 级走不通，改用 **vendor 分区里的 init 服务**在开机后拉起 Magisk。

### 3.1 原理

`/vendor/etc/init/hw/init.uws6152_1h10_go.rc` 末尾加一个服务：

```text
service magisk_boot /system/bin/sh /vendor/etc/init/hw/magisk_boot.sh
    class late_start
    user root
    oneshot
    disabled
    seclabel u:r:shell:s0

on property:sys.boot_completed=1
    start magisk_boot
```

脚本做的事：remount `/` 为可写 → 建 `/debug_ramdisk/.magisk` → 把 26.4 的
`magisk`/`magisk32`/`magiskinit`/`magiskpolicy`/`magiskboot` 复制过去 →
在 `/sbin` 建软链 → 跑 `magisk --post-fs-data` → 失败则回退 21.4 → magiskd 写
`/acct/cgroup.procs`。

### 3.2 两个关键坑

**坑一：SELinux 域转换**。permissive 下 init 仍然检查 `init → shell` 的域转换，
`/system/bin/sh` 的标签是 `shell_exec`，没有对应转换规则就起不来。
解法是服务里显式 `seclabel u:r:shell:s0`（照抄 `console` 服务的写法）。

**坑二：Magisk 26.4 的 `get_magisk_tmp`**。它不读 `MAGISKTMP` 环境变量，
只认 `/debug_ramdisk/.magisk` 或 `/sbin/.magisk`，而且要求可执行文件路径以该目录开头，
否则报 "Start daemon on magisk tmpfs" 直接退出。所以必须把二进制放在
`/debug_ramdisk` 下启动，不能放别处再软链。

### 3.3 结果

重启后 `magiskd` 的 PPID 是 1、在 cgroup 根、`su -c id` 返回 uid=0，
`getenforce` 是 Permissive（`/mboot/selinux=0` 这个 Unisoc 私有入口控制的）。

## 4. 阶段四：LSPosed

- Magisk 26.4 + **Riru core 26.1.7** + **LSPosed Riru 1.9.2 (7024)**，`zygisk=0`。
- 官方 Zygisk 版 LSPosed（1.9.2 / 1.8.6）会让 vendor zygote 重启循环，
  只有 Riru 版能用。
- `rirud` 必须在 zygote 之前启动：`magisk_boot.sh` 在 `--post-fs-data` 之后
  用绝对路径 `/data/adb/magisk/busybox unshare` 拉起它。

**天花板（2026-11 时点）**：LSPosed v2.x（API 102）能起 `lspd` 但 bridge 无响应，
需要 boot 级 Magisk 或逆 vendor zygote 才能突破；当时停在 API 100（2026-12 已由
Vector 2.2 + Zygisk Next 突破，见文末第 12 节）。

## 5. 阶段五：日常化

### 5.1 装了什么

| 应用 | 包名 | 说明 |
| --- | --- | --- |
| 哔哩终端 3.1.2-Qx | `com.RobinNotBad.BiliClient` | 第三方 B 站客户端，已登录 |
| Re:哔哩终端 1.2.5 | `com.RobinNotBad.BiliClient.re` | 备用 |
| Via 7.3.3 | `mark.via` | 轻量浏览器，2.6MB，手表上很好用 |
| APKPure 3.20.81 | `com.apkpure.aegon` | 应用商店 |
| MT Manager 2.26.8 | `bin.mt.plus` | 文件管理 |
| 网易云音乐手表版 3.0.39 | `com.netease.cloudmusic.watch` | 见第 6 节 |
| FlClash 0.9.2 | `com.follow.clash` | 订阅已导入，VPN 模式不可用（见 5.4） |
| ClashMetaForAndroid 2.11.36 | `com.github.metacubex.clash.meta` | 同上 |

WebView 是原厂 `com.android.webview` 138.0.7204.181，已经是最新。装 Google 版会报
`INSTALL_FAILED_CONFLICTING_PROVIDER`（provider 名被占用），不用折腾。

### 5.2 哔哩终端登录：直接注入 SharedPreferences

不想在小屏上敲 cookie，走 root 直接写：

```bash
# /data/data/com.RobinNotBad.BiliClient/shared_prefs/default.xml
<string name="cookies">SESSDATA=...; bili_jct=...; DedeUserID=...</string>
<string name="csrf">bili_jct 的值</string>
<long name="mid" value="1330651949" />
<string name="refresh_token"></string>
<boolean name="setup" value="true" />
```

注意 `mid` 是 `long` 类型，写成 string 会 ClassCastException。
文件 owner 必须改成应用 uid，权限 660。

顺带一提：这个 App 的启动页会卡在"欢迎使用 哔哩终端"不动，
原因是它在等存储权限弹窗，而弹窗没弹出来。手动 `pm grant` 存储权限后就正常了。

### 5.3 联网大坑：全部应用突然没网

**症状**：后装应用全部卡加载，TCP 停在 `SYN_SENT`；系统自带浏览器和 adb shell
的 `ping`/`nc` 完全正常。

排查过程走了很多弯路，记录如下：

1. 先怀疑 DNS —— 排除，`api.bilibili.com` 解析正常。
2. 再怀疑 IPv6 —— 抓到浏览器 SYN 发往运营商 IPv6 地址后卡住，关掉 IPv6 后仍失败。
3. 抓 `iptables` —— `filter`/`mangle`/`nat` 全表干净，没有任何按 UID 的 DROP/REJECT。
4. 用 `tcpdump -i wlan0` 抓包 —— **应用发出的 443 SYN 在网卡上一包都没有**，
   而同时间 shell 发同样目标能收到 SYN-ACK。
5. 看到 mark 差异（应用 `0x65`、shell `0xc0065`），一度认为是 per-UID 网络权限位，
   往 `/data/system/whiteAppList.xml` 里加包名 —— **这是误判**。

**真正的结论**：`/data/system/whiteAppList.xml` 本来是空的，往里加包名对能否联网没有影响。
实测不在名单里的 Via 装完直接能上网。真正起作用的是**重启**。

**根因**：反复 `am force-stop` 正在跑 VPN 的 FlClash / ClashMetaForAndroid，
它们带着 tun 被强杀，留下了指向已消失 `tun0` 的路由表/规则，把后续新启动进程的
流量带进死路。重启能清干净。

**教训**：

- 看到"应用全都没网、浏览器却正常"，先重启，不要急着改配置。
- 停 VPN 要走应用自己的 UI，不要 `force-stop`。
- 每次"改配置 + 重启"都会把两个变量混在一起，看起来像配置生效了，其实是重启生效的。
  这是我这次最大的判断失误。

### 5.4 VPN 为什么不可用

FlClash 和 ClashMetaForAndroid 都能起 `tun0`、拿到 `172.19.0.1/30`，
但核心自己的出站连接全部失败：

```text
[DNS Server] Exchange ;www.bing.com. IN A failed:
write udp <本机局域网IP>:32781-><DNS服务器>:53: write: operation not permitted
```

`VpnService.protect()` 设置的 socket 被厂商拦掉（EPERM），核心的 DNS 和代理连接
都出不去。试过删 `bw_mangle_POSTROUTING` 里清 `0x100000` 标志位的规则、
删 BPF 规则，都不管用。这是系统层的限制，不是配置问题。

两个 App 留着当摆设，没用起来。

### 5.5 清理预装

159 个包里挑出 15 个消费类推广应用，用 `pm uninstall --user 0` 删掉
（可逆，`pm install-existing --user 0 <包名>` 恢复）：

```text
com.baidu.homework      com.baidu.appsearch        com.baidu.netdisk.watch
com.ss.android.ugc.aweme  com.kugou.android.watch.lite  com.fzbosun.watch.migumusic
com.ophone.reader.ui    cn.cmvideo.lot.play        com.tencent.qqlite
com.tencent.wxpay.watch com.eg.android.AlipayGphone com.xnm.alipaysafe
com.moon.applestylewatch.fitness  com.example.redpacket  com.divo.clear
```

保留：微信、儿童微信、搜狗输入法（默认输入法，删了没键盘）、表盘市场、
天气、视频通话、OTA 等手表功能组件。

## 6. 阶段六：网易云音乐封面

### 6.1 现象

歌能放、能搜、歌词正常，**所有封面空白**。

### 6.2 第一个包是坏的

`wyyyysbb_183762.apk` 装不上：

```text
INSTALL_PARSE_FAILED_NO_CERTIFICATES:
SHA-256 digest of contents did not verify
```

解包检查发现 `classes2/3/4.dex` 全部 `bad CRC`，且 dex 头声明的长度比实际内容长
（分别少 9 / 28 / 62 字节）——文件被截断了，不是签名问题，只能重下。

### 6.3 根因：APK 里缺 WebP 解码库

换了两份包（3.0.32 和 OPPO之家的 3.0.39）都报同一个错：

```text
onRequestFailure: Could not find 'libstatic-webp.so'.
Looked for: [arm64-v8a, armeabi-v7a, armeabi], but only found: []
```

APK 里的 so 一个不缺地数了一遍（3.0.32 是 34 个，3.0.39 是 68 个含两套 ABI），
两份都没有 `libstatic-webp.so`；系统分区也没有。
而图片 URL 自己带 `type=webp`：

```text
http://music.163.com/.../109951173517637623.jpg?imageView=1&&type=webp&quality=80
```

Fresco 解 WebP 时固定走 native，库不在就全盘失败。

### 6.4 补库为什么不行

从 Maven 的 `com.facebook.fresco:webpsupport` 拿对应 ABI 的 so，塞进
`/data/app/.firmware/lib/arm64`，结果：

| 版本 | App | 结果 |
| --- | --- | --- |
| 2.6.0 (armv7) | 3.0.32 | SIGSEGV |
| 3.1.0 (armv7) | 3.0.32 | SIGSEGV |
| 3.4.0 (arm64) | 3.0.39 | SIGABRT |

最后的 abort message 说明问题：

```text
JNI DETECTED ERROR IN APPLICATION: java_class == null
```

网易封装了一层 `NovaImageLoader`，so 和 Java 层是配套编的，公开的 Fresco 库
类名对得上、内部签名对不上。这条路走不通。

### 6.5 LSPosed hook 解决

反编译 `WebpBitmapFactoryImpl` 找到死结：

```java
public Bitmap decodeStreamDirectly(InputStream is, Rect rect, Options opts) {
    return hookDecodeStream(is, rect, opts, true);   // 写死 true，必走 native
}
```

写一个 Xposed 模块，把入口换成系统解码：

```java
XposedHelpers.findAndHookMethod(clazz, "decodeStreamDirectly",
        InputStream.class, Rect.class, BitmapFactory.Options.class,
        new XC_MethodHook() {
            @Override
            protected void beforeHookedMethod(MethodHookParam param) {
                param.setResult(BitmapFactory.decodeStream(
                        (InputStream) param.args[0],
                        (Rect) param.args[1],
                        (BitmapFactory.Options) param.args[2]));
            }
        });
```

Android 4.2+ 系统自带静态 WebP 解码，绕开缺失的 native 库即可。

### 6.6 模块开发踩的坑

**坑一：编译期 stub 的返回类型必须和真实 API 一致。**

`XposedHelpers.findAndHookMethod` 返回 `XC_MethodHook.Unhook`，我第一次写成 `void`，
运行时直接：

```text
NoSuchMethodError: No static method findAndHookMethod(...)V
in class LrJ/q/oxH/hNbq/AfdEEShs/XposedHelpers
```

那个混淆类名是 LSPosed 自己的实现（它会把模块里的 Xposed API 引用重定向过去），
差点被误导成"App 内置了 Xposed 副本"。

**坑二：模块 APK 一变，LSPosed 不会立刻重新加载。**

重装模块后目标 App 启动时没有注入日志，必须重启设备才生效。

**坑三：光有 `assets/xposed_init` 不够。**

第一次打包只放了 `assets/xposed_init`，LSPosed 模块列表里看不到。
补上标准的 meta-data 才被识别：

```xml
<meta-data android:name="xposedmodule" android:value="true" />
<meta-data android:name="xposeddescription" android:value="..." />
<meta-data android:name="xposedminversion" android:value="82" />
```

### 6.7 结果

播放键背后的圆形区域从纯黑变成专辑封面，日志里 `libstatic-webp.so` 相关报错归零。

## 7. 走过的弯路汇总

按"踩坑 → 教训"的形式列一遍，这些比结论更有参考价值。

| 弯路 | 教训 |
| --- | --- |
| 把"重启修好"误判成"白名单生效" | 一次只改一个变量；能重启先重启 |
| 反复 force-stop 带 tun 的 VPN 应用 | 停 VPN 走 UI，否则污染 per-UID 路由 |
| 给 App 补官方 Fresco 的 so | 定制封装的 so 和 Java 层是配套的，补不了 |
| 自己写 Xposed stub 时猜返回类型 | stub 必须和真实 API 签名逐字一致 |
| 改了 `stay_on_while_plugged_in` 忘恢复 | 调试用的全局设置要记账，收尾时清 |
| 动 boot 前没备份 userdata | 恢复出厂会清空 `/data`，无法找回 |
| 用 `tcpdump -c 60` 抓包被 DNS 噪音填满 | 抓包一定带精确 filter |

## 8. 这套系统的分析方法

排查 Android 设备网络/框架问题，按这个顺序走，能少绕很多：

1. **分层确认**：shell 能通吗？系统应用能通吗？只有后装应用不通吗？
2. **抓包定位丢在哪一层**：`tcpdump -i <iface> "<精确 filter>"`，
   看 SYN 有没有出去、SYN-ACK 有没有回来。
3. **看 iptables 三张表**：`filter`/`mangle`/`nat`，注意 `owner` 匹配和 mark。
4. **看 mark**：`iptables ... -j LOG --log-uid` 能同时打出 uid 和 fwmark。
5. **看应用日志**：很多 App 把错误吞了，但 `logcat` 里通常有原始异常。
6. **对比实验**：同一目标，shell 和应用各发一次，差异就是线索。
7. **不要相信单一证据**：我这次就是被 mark 的数值差异带偏了，
   实际那只是 VPN 保护位的正常差异。

## 9. 产物与路径

| 内容 | 路径 |
| --- | --- |
| 固件逆向文档 | `~/ldwj/w527/firmware/`（README + docs/） |
| 全分区备份 | `/mnt/usb/data/W527-root/partitions/` |
| 当前 system 镜像 | `partitions/system_current_20261101.img`（4.9G） |
| AVB 私钥 | `~/ldwj/w527/root/tools/keys/rsa4096_*.pem` |
| FDL2 工具 | `~/ldwj/w527/root/tools/spd_linux.py`、`spd_linux_long.py` |
| 内核源码 | `~/ldwj/w527/kernel` |
| 网易云封面修复模块 | `~/ldwj/w527/modules/xposed-webpfix/`（源码 + `build.sh` + 已签名 APK） |
| 踩坑库 | `~/.config/opencode/gotchas.md`（77 条本机记录） |

## 10. 日常维护手册

```bash
# 装新应用后如果没网：先重启设备，再查是不是 VPN 残留
adb reboot

# 停 VPN（一定要走 UI，不要 force-stop）
# FlClash：仪表盘 → 暂停按钮
# CMFA：主页大按钮

# 授权运行时权限
adb shell pm grant <包名> android.permission.WRITE_EXTERNAL_STORAGE

# 卸载预装（可逆）
adb shell pm uninstall --user 0 <包名>
adb shell pm install-existing --user 0 <包名>

# 恢复 system（最坏情况）
python3 ~/ldwj/w527/root/tools/spd_linux_long.py --wait 3600 \
  --cmd "w system /mnt/usb/data/W527-root/partitions/system_current_20261101.img;reset"
```

**不要做**：

- 不要改 `uboot`/`trustos`/`sml`（DHTB 签名，没钥匙，改一字节就不开机）。
- 不要 `force-stop` 正在跑 VPN 的应用。
- 不要在没备份 userdata 的情况下动 boot 或内核。
- 不要把调试用的全局设置（充电常亮、代理、hosts）留在设备上。

## 11. 还能往哪走

1. **VPN**：需要 root 级方案，比如把 mihomo 核心作为系统守护进程跑，
   配全局 HTTP 代理绕过 `protect()` 的限制。属于重改造。
2. **LSPosed API 102**：需要 boot 级 Magisk 或逆 vendor zygote，成本高。
3. **boot 级 Magisk**：内核打开 `CONFIG_DEVTMPFS` 后重试最小 ramdisk，
   配合 AVB 重签（签名已验证可用）。这是唯一没彻底堵死的路。

## 12. 阶段十二：KSU + Vector 与 5.10 移植（2026-12-12 起，补充）

- **ReSukiSU（KernelSU）取代 Magisk**：`~/ldwj/zdc-kernel`（4.14.98）编入
  ReSukiSU v4.2.0-rc3（`CONFIG_KSU=y`，内核名 `4.14.98-ywhdzrb`），boot 用
  `make_boot.sh` 重签刷入 `mmcblk0p30`；删除 vendor 的 magisk_boot/magisk_late 服务。
- **Vector 2.2 + Zygisk Next 1.5.3 取代 LSPosed Riru**：旧 LSPosed 1.9.2 移到
  `modules-disabled`；Vector 需删 32 位 zygisk 库只留 arm64-v8a；IMEFix/F9 熄屏/
  NoSwipe/WebPFix 等模块在 Vector 中运行。
- **系统/驱动补齐**：GMS/Play Store 修复（MindTheGapps 9 + GMS .so 解压）、CMFA 代理、
  暗色模式模块、输入法 Extract 模式全屏编辑、F9 短按熄屏、触摸/传感器/指纹/亮度驱动、
  自定义表盘与 WatchRemote 远程控制。
- **Linux 5.10 + Android 12 GSI 移植**：从 full1 到 full28，完成 4.14 展讯驱动移植
  （相机/GPU rogue/cpufreq/thermal/充电等）、MUSB/SETH/SIPX/CPROC 等；按
  `docs/history/boot-5.10-audit.md` 修复 bootargs、p31 dtb 容器+AVB、firmware/android fstab、
  f2fs/fscrypt 配置、4 核 CPU 拓扑、reserved-memory、显示/传感器/PMIC 节点、MODVERSIONS、
  vendor 镜像（pvrsrvkm+rgx 固件+FEC）等。full28 已在 QEMU virt 启动到
  `sys.boot_completed=1`。详见 `docs/history/qemu-log.md` 第三十/三十一轮。
- **真机首次完整启动（2026-12-20）**：改用 UEFI boot（`boot-uefi-s16b.img`）+
  cache FAT150（`Image.efi` + 原厂运行时 FDT）引导 5.10 v34，真机达到
  `sys.boot_completed=1`、FBE `/data` 正常、system_server/SystemUI/Launcher3 存活。
  关键修复：GICv3 分配 16 SGI 修 Trusty IPI 13（keymaster 不再挂死）、ION
  `attachment->dev` 初始化 + NOMAP carveout 跳过 `dma_sync_sg`、eMMC cache 禁用、
  fstab `/cache nofail` + `make_f2fs -O encrypt`、vendor 换 QEMU 软件图形/音频/健康
  HAL（SwiftShader 1024x768）、mapper-qemu `lock()` 返回基址（修 system_server
  SIGSEGV）。硬件驱动（面板 DRM/触摸/传感器/音频路由/蓝牙/WiFi）尚未启用；可启动镜像
  备份在 `/mnt/usb/data/W527-root/backup-20261220/`。
- **12-20 v35～v38 与驱动收尾**：补齐 GKI config（v35）、平台 restart handler（v36）、
  PMIC poweroff + RTC normal alarm 冷重启（v37/v38，`adb reboot` 连续验证）、AGDSP 自启、
  WCN WiFi/蓝牙、legacy audio HAL 与真实面板 DRM 驱动（`sprd_drm.bringup=1` 注册
  card0，SETCRTC 仍 panic 未修）。5.10 移植 12-20 晚暂停，快照在
  `/mnt/usb/data/W527-root/backup-20261220/`。
- **12-24 5.10 驱动收口**：同步 4.14 zdc-kernel 驱动（hx3918 频域心率、da217 EV_ABS 计步、
  hynitron 手势、dw_hyn、madev、WCN loopcheck）、补 `i2c-sprd-hw`/`sc2703`/`fan54015`、
  修 `i2c-sprd` runtime PM 与 `sprd_dsi` 首次 enable（待真机验证），见
  `docs/history/qemu-log.md` 第三十一轮。
- **4.14 回归与维护（12-21～25）**：设备刷回 4.14（#66→…→#103）；新增纯 shell F9 手势
  引擎（`modules/f9/`）；hx3918 频域心率算法（110-bin DFT）；4.14 启用 KVM（#101，ABI 兼容修复
  `task_struct`/`mm_struct` 布局以兼容原厂 vendor 模块）；`ext4_unregister_sysfs` 幂等
  （#103，修 KernelSU nuke-ext4-sysfs 后的关机 UAF oops）。详见根 `README.md` 与
  `docs/reference/kernel.md`。
