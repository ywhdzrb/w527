# 5.10 内核移植补丁

`kernel-5.10.patch` 是相对 AOSP common `android13-5.10` 基线的完整改动补丁（16 MB，1119 个文件，含二进制 firmware/regulatory.db；含 5.10 MUSB 展讯移植、boot-5.10-audit 修复、full28 驱动补齐、full29 PMIC/ADI 等变体修复、full30 剩余驱动/软件缺口补齐、full31 遗留清零、full32 深度审计修复，以及 2026-12-20 真机首次启动修复：GICv3 16 SGI / Trusty IPI 13 映射、ION `attachment->dev` 初始化与 NOMAP carveout 跳过 `dma_sync_sg`、eMMC cache 禁用、MUSB/UDC 修复、`machine_restart()` 优先走平台 restart handler、RTC normal alarm + sc27xx PMIC poweroff 冷重启），包含新增的展讯 BSP 驱动与 5.10 API 适配。真机最终内核 `.config` 见 `realdevice/kernel-5.10.config`，不包含在补丁内。

## 基线

- 仓库：AOSP common kernel（android13-5.10 分支）
- 基线提交：`9536d991bb596a507f46aafe6b5f64fe9e599e78`
- 未包含：`.orig` 备份文件、供应商 PDF 文档、编译产物与镜像
- 本地 `kernel-5.10` 已在分支 `w527-full32`（最新 commit `beb5128b4`，基于上述基线，前序提交 `cd8a38da5`、`2e2df130f`、`d93a26be5`）提交同一组源码改动；重新导出：`git -C kernel-5.10 diff --binary 9536d991b w527-full32 > patches/kernel-5.10.patch`。`.config` 与 `qemu/config-5.10-qemu` 保留。

## 应用

```bash
git clone --branch android13-5.10 <aosp-common-kernel> kernel-5.10
cd kernel-5.10
git checkout 9536d991bb596a507f46aafe6b5f64fe9e599e78
git apply ../patches/kernel-5.10.patch
```

配置文件使用 `qemu/config-5.10-qemu`（唯一维护配置，历史 `config-5.10-w527-full*` 快照已清理）：

```bash
cp ../qemu/config-5.10-qemu .config
make ARCH=arm64 LLVM=1 olddefconfig
make ARCH=arm64 LLVM=1 -j16 Image
make ARCH=arm64 LLVM=1 -j16 sprd/sp9863a-1h10.dtb
```

## 打包与镜像

```bash
# boot：原厂 boot 头 + Image + AVB（boot key）
bash fw-re/tools/make_boot.sh kernel-5.10/arch/arm64/boot/Image root/images/boot-5.10-full32.img
# p31 dtb：SPRD dt_table(FDT@0x800, 0x20000 区) + AVB hash footer（boot key，partition_name=dtb）
bash fw-re/tools/make_dtb_p31.sh kernel-5.10/arch/arm64/boot/dts/sprd/sp9863a-1h10.dtb root/images/5.10-dtb-p31-full32.img
# GPU ko：内核开启 CONFIG_MODVERSIONS 后需重新生成 Module.symvers 并重编 pvrsrvkm.ko
cp kernel-5.10/vmlinux.symvers kernel-5.10/Module.symvers
(cd gpu-rogue && bash build-pvrsrvkm.sh)
# pvrsrvkm.ko 去除调试段（完整未剥离产物在 out/...-unstripped.ko）
aarch64-linux-gnu-strip --strip-debug -o gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko \
  gpu-rogue/driver/binary_sharkl5_android_release/target_aarch64/kbuild/pvrsrvkm.ko
# vendor：替换 pvrsrvkm.ko + rgx 固件、清理原厂 4.14 ko 的 insmod 行，保留 SELinux xattr，vendor key 重签 hashtree+FEC
PATH=/path/to/fec:$PATH bash fw-re/tools/make_vendor_510.sh
```

- 现有 full32 产物哈希见 `qemu/README.md` 第二十九轮；真机 5.10 实际启动用 UEFI boot（`boot-uefi-s16b.img`）+ cache FAT150（`Image.efi` + 原厂运行时 FDT），可启动的 boot/cache/vendor 已备份到 `/mnt/usb/data/W527-root/backup-20261220/`，细节见第三十轮（镜像均为本地生成，不入库）。
- `fec` 工具可用 AOSP `external/fec` + `fw-re/tools/fec_tool.c` 构建（脚本注释有命令），
  编码结果已验证与 stock FEC 数据逐字节一致；宿主无 `fec` 时脚本会退化为
  `--do_not_generate_fec`。
- QEMU 回归见 `qemu/README.md`（`./boot-auto.sh`）。
