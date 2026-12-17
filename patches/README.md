# 5.10 内核移植补丁

`kernel-5.10.patch` 是相对 AOSP common `android13-5.10` 基线的完整改动补丁（约 14 MB，965 个文件；含 5.10 MUSB 展讯移植、boot-5.10-audit 修复与 full28 剩余驱动补齐），包含新增的展讯 BSP 驱动与 5.10 API 适配。

## 基线

- 仓库：AOSP common kernel（android13-5.10 分支）
- 基线提交：`9536d991bb596a507f46aafe6b5f64fe9e599e78`
- 未包含：`.orig` 备份文件、供应商 PDF 文档、编译产物与镜像

## 应用

```bash
git clone --branch android13-5.10 <aosp-common-kernel> kernel-5.10
cd kernel-5.10
git checkout 9536d991bb596a507f46aafe6b5f64fe9e599e78
git apply ../patches/kernel-5.10.patch
```

配置文件使用 `qemu/config-5.10-w527-full28`（与 `qemu/config-5.10-qemu` 内容一致）：

```bash
cp ../qemu/config-5.10-w527-full28 .config
make ARCH=arm64 LLVM=1 olddefconfig
make ARCH=arm64 LLVM=1 -j16 Image
make ARCH=arm64 LLVM=1 -j16 sprd/sp9863a-1h10.dtb
```

打包与 QEMU 验证见 `fw-re/tools/make_boot.sh` 与 `qemu/README.md`。
