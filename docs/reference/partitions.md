# 分区表与镜像布局

## GPT（42 个分区）

从设备 `mmcblk0` 前 64 扇区解析，扇区 512 字节，GPT 条目从 LBA 2 开始。

| # | 名称 | 起始扇区 | 结束扇区 | 大小 | 说明 |
| --- | --- | --- | --- | --- | --- |
| p1 | prodnv | 2048 | 22527 | 10 MiB | 产品 NV |
| p2 | miscdata | 22528 | 24575 | 1 MiB | 杂项数据 |
| p3 | recovery | 24576 | 106495 | 40 MiB | recovery（含 ramdisk，可参考） |
| p4 | misc | 106496 | 108543 | 1 MiB | bootloader message |
| p5 | trustos | 108544 | 120831 | 6 MiB | TrustOS |
| p6 | trustos_bak | 120832 | 133119 | 6 MiB | TrustOS 备份 |
| p7 | sml | 133120 | 135167 | 1 MiB | SML |
| p8 | sml_bak | 135168 | 137215 | 1 MiB | SML 备份 |
| p9 | uboot | 137216 | 139263 | 1 MiB | **U-Boot（DHTB）** |
| p10 | uboot_bak | 139264 | 141311 | 1 MiB | U-Boot 备份 |
| p11 | uboot_log | 141312 | 149503 | 4 MiB | U-Boot 日志 |
| p12 | logo | 149504 | 155647 | 3 MiB | 开机 logo |
| p13 | fbootlogo | 155648 | 161791 | 3 MiB | fastboot logo |
| p14 | l_fixnv1 | 161792 | 165887 | 2 MiB | 模组固定 NV |
| p15 | l_fixnv2 | 165888 | 169983 | 2 MiB | 模组固定 NV 备份 |
| p16 | l_runtimenv1 | 169984 | 174079 | 2 MiB | 模组运行时 NV |
| p17 | l_runtimenv2 | 174080 | 178175 | 2 MiB | 模组运行时 NV 备份 |
| p18 | gnssmodem | 178176 | 180223 | 1 MiB | GNSS 模组 |
| p19 | wcnmodem | 180224 | 200703 | 10 MiB | WiFi/BT 固件 |
| p20 | persist | 200704 | 204799 | 2 MiB | persist（传感器校准等） |
| p21 | l_modem | 204800 | 255999 | 25 MiB | 通信模组 |
| p22 | l_deltanv | 256000 | 258047 | 1 MiB | 模组增量 NV |
| p23 | l_gdsp | 258048 | 278527 | 10 MiB | GDSP |
| p24 | l_ldsp | 278528 | 319487 | 20 MiB | LDSP |
| p25 | l_agdsp | 319488 | 331775 | 6 MiB | AGDSP |
| p26 | l_cdsp | 331776 | 333823 | 1 MiB | CDSP |
| p27 | pm_sys | 333824 | 335871 | 1 MiB | PM 系统 |
| p28 | teecfg | 335872 | 337919 | 1 MiB | TEE 配置 |
| p29 | teecfg_bak | 337920 | 339967 | 1 MiB | TEE 配置备份 |
| p30 | boot | 339968 | 411647 | 35 MiB | **boot（ANDROID! v1，AVB）** |
| p31 | dtb | 411648 | 428031 | 8 MiB | 主设备树（SPRD 容器，FDT@0x800） |
| p32 | dtbo | 428032 | 444415 | 8 MiB | overlay（FDT@0x40） |
| p33 | system | 444416 | 10684415 | 5000 MiB | **system（ext4，根文件系统）** |
| p34 | cache | 10684416 | 10991615 | 150 MiB | cache |
| p35 | customer | 10991616 | 11001855 | 5 MiB | 客户分区 |
| p36 | customex | 11001856 | 11022335 | 10 MiB | 客户扩展 |
| p37 | vendor | 11022336 | 11841535 | 400 MiB | **vendor（HAL/固件/rc）** |
| p38 | product | 11841536 | 12046335 | 100 MiB | product |
| p39 | vbmeta | 12046336 | 12048383 | 1 MiB | **顶层 vbmeta** |
| p40 | vbmeta_bak | 12048384 | 12050431 | 1 MiB | vbmeta 备份 |
| p41 | sysdumpdb | 12050432 | 12070911 | 10 MiB | 内核崩溃记录 |
| p42 | userdata | 12070912 | 61071326 | 23.9 GiB | userdata（FBE） |

块设备映射：p1–p7 是 179:0–6，p8 之后是动态主设备号（p33 = 259:25）。
`/dev/block/by-name/<名字>` 是 udev 风格的符号链接。

## 5.10 镜像对应分区（full28）

- p30 boot：`firmware/tools/make_boot.sh` 生成（原厂 boot 头 + 5.10 Image + boot key AVB hash footer）。
- p31 dtb：**必须**用 `firmware/tools/make_dtb_p31.sh` 生成 SPRD dt_table 容器
  （FDT@0x800、0x20000 区）+ AVB hash footer（`partition_name=dtb`、8MiB、boot key），
  裸 FDT 不会被 U-Boot `load_fixup_dt_img()` 接受。
- p37 vendor：`firmware/tools/make_vendor_510.sh` 生成（替换 5.10 pvrsrvkm.ko、部署
  `/firmware/rgx.fw/rgx.sh`、保留 SELinux xattr、vendor key 重签 hashtree+FEC roots=2）。
- p33 system：Android 12 GSI（重签 system key），由 U-Boot 改写 bootargs `root=`
  指向实际 system 分区；p39 顶层 vbmeta 链公钥不变时无需重签。
- 详细签名见 `signing.md` 第 6 节，产物哈希见 `docs/history/qemu-log.md` 第二十九～三十一轮。

## 备份

`/mnt/usb/data/W527-root/partitions/` 下有全部 41 个分区的 dd 镜像
（userdata 未备份）。恢复用 FDL2：

```bash
cd ~/ldwj/w527/root/tools
python3 spd_linux_long.py --wait 600 --cmd "w <分区名> <镜像>;reset"
```

大分区（system 4.9G）必须用 `spd_linux_long.py`（deadline 3600）；
普通 `spd_linux.py` 的 deadline 是 `wait+120`，会在写完前被杀。
日志写入 `/tmp/spd_linux.log` 前先清空，避免旧的 `Write Part Done` 误判。
