# 签名体系：DHTB 与 AVB

> 注意：AVB 签名私钥随仓库公开，位于 `root/tools/keys/`（与本项目设备 `vbmeta` 公钥匹配）。给其他设备重签时需自备匹配密钥。

这台设备有两套互不相关的签名：

1. **U-Boot / TrustOS / SML：Unisoc DHTB + RSA-2048**，私钥不在手上，不能改；
2. **boot / system / vendor / product / dtbo / recovery：Android AVB + RSA-4096**，
   私钥全部在手，可以重签。

## 1. U-Boot 的 DHTB 结构（实测）

`uboot.bin`（1 MiB 分区）布局：

| 偏移 | 内容 |
| --- | --- |
| 0x0 | `DHTB` 魔数 + 头（0x40 字节），0x30 处 = payload size `0x8bf80` |
| 0x40–0x8bf80 | U-Boot 负载（含内嵌 DTB、字符串、`init=/init` 等 bootargs） |
| 0x8bf80–0x8c180 | 内嵌 DTB 尾部/填充 |
| 0x8c180 | security header：payload size 0x8bf80、sig size 0x200、cert offset 0x8c1e0、cert size 0x254 |
| 0x8c1e0 | cert：ver=1、bits=0x800（2048）、exp=0x10001（大端）、RSA-2048 模数 |
| 0x8c30c | 32 字节 cert key id（U-Boot 日志里的 `7728e30f...`） |
| 0x8c434 | 512 字节签名区（实测改动即拒绝启动） |

DHTB 的 RSA-2048 公钥与 `root/tools/keys/rsa4096_*.pem` 不是同一套。
实测把 bootargs 的 `init=/init` 改成等长 `init=/iw` 后，设备完全不启动
（BROM 都进不去，只能 FDL2 写回）。**结论：不要修改 uboot/trustos/sml。**

## 2. AVB 链与密钥

顶层 `vbmeta` 分区是 AVB0 镜像，包含到各分区的 **chain partition descriptor**：

```text
vbmeta (rsa4096_vbmeta.pem, sha1 2597c218...)
├── boot      chain key ea410c1b...  → rsa4096_boot.pem
├── system    chain key e2c66ff8...  → rsa4096_system.pem
├── vendor    chain key 9885bf5b...  → rsa4096_vendor.pem
├── product   chain key 766a9579...  → rsa4096_product.pem
├── recovery  chain key d9093b9a...  → rsa4096_recovery.pem
├── dtbo/dtb  chain key ea410c1b...  → 同 boot 密钥
├── l_modem/l_ldsp/l_gdsp/pm_sys/l_agdsp/l_cdsp
│             chain key e93e7d91...  → rsa4096_modem.pem（部分）
└── ...
```

用 `avbtool extract_public_key` 从 pem 算出的 sha1 与链描述符完全一致
（2026-11-01 校验）。

### boot 分区

- 标准 Android boot image v1：`ANDROID!` 头 + kernel（17,381,384 字节），
  **ramdisk_size=0**，无 second、无 recovery_dtbo、无内嵌 dtb；
- 尾部 AVB footer：`Original image size 17,385,472`、`VBMeta offset 17,387,520`；
- descriptor 是 **Hash descriptor**（整镜像 SHA256），密钥 `rsa4096_boot.pem`。

### system 分区

- ext4，4.8GiB 文件系统（分区 5000MiB）；
- 尾部 `AVBf` footer + **Hashtree descriptor**（dm-verity 根、FEC），
  密钥 `rsa4096_system.pem`；
- 运行时 **没有 dm-verity**：内核 cmdline 没有 `dm=`，`/` 是 `/dev/root` ext4
  直接挂载；改文件、加文件都能启动。hashtree 只在 vbmeta 里，没有消费者。

## 3. 重签 boot（已实测可启动）

```bash
cd root
head -c 17385472 images/boot.img > /tmp/boot_head.img   # 去掉尾部 AVB
avbtool add_hash_footer \
  --image /tmp/boot_head.img \
  --partition_size 36700160 \
  --partition_name boot \
  --key root/tools/keys/rsa4096_boot.pem \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"
# 产物 36,700,160 字节；info_image 公钥 sha1 应为 ea410c1b...
```

2026-11-01 实测：内容不变、只换 salt 和签名，写回 boot 后设备正常启动，
root/LSPosed 全在。**这证明 U-Boot 的 AVB 校验接受我们签的 boot。**

自动化脚本：`firmware/tools/make_boot.sh <kernel-Image> <out.img>`
（原厂头 + 自定义 kernel + 补齐页 + avbtool 重签）。

## 4. 重签 system（换整盘时用）

```bash
avbtool add_hashtree_footer \
  --image system.img \
  --partition_size 5242880000 \
  --partition_name system \
  --key root/tools/keys/rsa4096_system.pem \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"
```

说明：

- 当前没有 dm-verity，hashtree 的内容不影响启动；但 U-Boot 的链校验要求
  分区的 vbmeta 签名与顶层 vbmeta 的 chain key 一致，所以换整盘时要重签。
- 如果只是原地改 `/system` 里的文件（不重写分区尾部），原 vbmeta/footer
  保持原样即可启动（已验证）。
- `add_hashtree_footer` 默认生成 FEC；不需要可以加 `--do_not_generate_fec`。

## 5. 校验与排错

```bash
# 看 AVB 信息
avbtool info_image --image boot.img
avbtool info_image --image vbmeta.bin
# 看公钥指纹
avbtool extract_public_key --key rsa4096_boot.pem --output /tmp/pub.bin
sha1sum /tmp/pub.bin
```

如果刷了未重签的 boot：U-Boot 的 AVB 校验会失败，表现为不启动/回退
fastboot/recovery（视 bootloader 策略）；恢复用 FDL2 写回 `boot.bin`（35MiB）。

## 6. 5.10 镜像重签（p31 dtb / vendor，full28 已验证）

- **p31 dtb**：先做 SPRD dt_table 容器（magic 0x44525053、version 1、entry offset=0x800、size=0x20000，FDT 放 0x800，总 Original image size=133120），再：

```bash
avbtool add_hash_footer --image /tmp/dtb.img \
  --partition_size 8388608 --partition_name dtb \
  --key root/tools/keys/rsa4096_boot.pem --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"
```

脚本：`firmware/tools/make_dtb_p31.sh <dtb> <out.img>`（AVB0 位于 0x21000、AVBf 在 0x7fffc0）。

- **vendor**：替换 `/lib/modules/pvrsrvkm.ko`（5.10 + MODVERSIONS 重编）与
  `/firmware/rgx.fw.22.102.54.38`、`/firmware/rgx.sh.22.102.54.38`（5.10 DDK 固件），
  保留 `u:object_r:vendor_file:s0` xattr/root:root 0644，再用 vendor key 重做 hashtree + FEC：

```bash
avbtool add_hashtree_footer --image vendor_data.img \
  --partition_size 419430400 --partition_name vendor \
  --key root/tools/keys/rsa4096_vendor.pem --algorithm SHA256_RSA4096 \
  --hash_algorithm sha1 --fec_num_roots 2 --salt "$(openssl rand -hex 32)"
```

脚本：`firmware/tools/make_vendor_510.sh`（自动处理 debugfs/e2fsck/xattr/重签）。链描述符公钥不变，
顶层 vbmeta 不需要重签。宿主没有 `fec` 工具时脚本会退化为 `--do_not_generate_fec`；
可用 `firmware/tools/fec_tool.c` 编译最小 `fec`（同原厂 FEC 数据逐字节一致）。
