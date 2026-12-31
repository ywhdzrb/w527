# 打包、刷机与恢复

所有命令在仓库根目录执行。签名私钥随仓库公开，位于 `root/tools/keys/`（与本项目设备 `vbmeta` 匹配）。外置备份目录（`$W527_BACKUP`）、内核源码树（`zdc-kernel/`、`kernel-5.10/`）与 Android SDK/NDK、工具链等外部依赖见 [environment.md](environment.md)。

## 打包镜像

工具在 `firmware/tools/`，产物默认写入 `root/images/`（不入库）：

```bash
# 4.14 日常内核 boot：原厂 boot 头 + Image + AVB（boot key）
bash firmware/tools/make_boot.sh zdc-kernel/arch/arm64/boot/Image root/images/boot-root-414-new.img

# 5.10 boot（原厂 boot 头 + Image + AVB，boot key）
bash firmware/tools/make_boot.sh kernel-5.10/arch/arm64/boot/Image root/images/boot-5.10-full32.img

# 5.10 p31 dtb：SPRD dt_table（FDT@0x800，0x20000 区）+ AVB hash footer（boot key，partition_name=dtb）
bash firmware/tools/make_dtb_p31.sh kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb root/images/5.10-dtb-p31-full32.img

# 5.10 vendor：替换 pvrsrvkm.ko 与 rgx 固件、清理原厂 4.14 ko 的 insmod、保留 SELinux xattr，vendor key 重签 hashtree+FEC
# 依赖 drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko 与 drivers/gpu-rogue/firmware/rgx.*
PATH=<fec 工具目录>:$PATH bash firmware/tools/make_vendor_510.sh

# system 整盘重签（换 system 镜像时用）
bash firmware/tools/sign_system.sh <system.img> <out.img>
```

GPU 内核模块的编译方法见 [gpu-rogue.md](../reference/gpu-rogue.md)；完整打包细节与历史哈希见 [firmware.md](../reference/firmware.md) 第 8.4 节与 [kernel.md](../reference/kernel.md)。

## 刷入

### FDL2（离线 / 救砖，无需 adb）

工具在 `root/tools/`，设备进入 BROM（`1782:4d00`）后：

```bash
python3 root/tools/spd_linux_long.py --wait 600 --cmd "w <分区名> <镜像>;reset"
```

- 实测约 11 MB/s；大分区（system 4.9G）必须用 `spd_linux_long.py`（deadline 3600s），普通 `spd_linux.py` 的 deadline 为 `wait+120`，会在写完前被 SIGTERM。
- 写 boot 的最小组合：`w boot root/images/boot-root-414-104.img; w misc root/images/zero1m.img; reset`（5.10 切机同理由 `w boot` + `w cache` + `w misc` 组成）。
- 自动重试等 BROM 的封装：`firmware/tools/restore_boot.sh <boot.img>`、`firmware/tools/restore_system.sh <system.img>`。

### 设备内 root dd（4.14 日常系统，adb 在线）

```bash
adb push root/images/boot-root-414-104.img /data/local/tmp/
adb shell 'su -c "dd if=/data/local/tmp/boot-root-414-104.img of=/dev/block/mmcblk0p30 bs=4096; sync"'
adb shell 'su -c "sha256sum /dev/block/mmcblk0p30"'   # 读回校验
adb reboot
```

boot 分区 35MB（`/dev/block/mmcblk0p30`）；写入前确认 sha256，读回一致后再重启。

### WatchRemote 远程刷机（无 USB）

本机临时 HTTP 提供镜像 → 手表 Termux 的 curl 下载到 `/data/local/tmp/` → `sha256sum` 校验 → `su -c dd` 写 boot → 读回校验 → `reboot` → 等 WatchRemote 自动重连后 `uname -a` 验证。2026-12-29 刷 #104 时实际走过这条路径。

远程控制的使用见 [remote-control.md](remote-control.md)。

### 5.10 真机（UEFI 路线）

5.10 真机实际走 UEFI 启动（不是 p31 dtb 路线）：

- boot 分区写入 `boot-uefi-s16b.img`（备份在 `$W527_BACKUP/backup-20261220/`）
- cache 分区 FAT150 内含 `Image.efi`（= `kernel-5.10/arch/arm64/boot/Image`）、原厂运行时 FDT `uws6152.dtb`、`startup.nsh`、`simpleinit.uefi.cfg`
- 在线更新内核：挂载 `/dev/block/by-name/cache` 为 vfat rw，替换 `Image.efi`，`sync`、`umount`，再重启
- cache 整镜像可 `mcopy -o Image.efi ::/Image.efi` 后经 FDL 写入

完整说明见 [realdevice-5.10.md](realdevice-5.10.md)。

## 备份与恢复

| 素材 | 位置 |
| --- | --- |
| 原厂全分区备份（41 个） | `$W527_BACKUP/partitions/` |
| 4.14 原厂 boot / dtb | `root/images/boot.img`、`boot_backup_414.img`、`dtb_backup_414.img` |
| 4.14 当前与历史内核 | `root/images/boot-root-414-104/103/101.img`、`boot-ywhdzrb.img` |
| 5.10 可启动快照 | `$W527_BACKUP/backup-20261220/`（`cache-v62-full.img`、`vendor-5.10-wcn-final.img` 等） |
| userdata 备份 | `backup-20261218/userdata-mmclk0p42.img` |
| 增量备份（2027-01-01） | `backup-20270101/`（12-18 起 `/data` 变更 tar、system 增量、`boot-root-414-105.img`） |

恢复流程与 FDL 参数细节见 [firmware.md](../reference/firmware.md) 第 8 节、[partitions.md](../reference/partitions.md) 与 [realdevice-5.10.md](realdevice-5.10.md)。

## 红线

- 不改 `uboot` / `trustos` / `sml`（DHTB 签名，改一字节即不开机）
- 不重新用 `dtc` 编译 dtb 写回
- 动 boot 或内核前必须备份并确认 FDL2 恢复链路可用
