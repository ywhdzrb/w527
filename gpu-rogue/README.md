# GPU 驱动（PowerVR Rogue DDK 1.11@5471373）

展讯 SharkL5（SC9863A，GE8322）PowerVR Rogue 内核驱动 `pvrsrvkm.ko` 源码，已移植到 Linux 5.10。

## 来源与许可

- 基线源码：GitHub `copslock/sprd_bsp_modules` 中的 sharkl5 DDK 1.11@5471373
- 固件 BVNC：22.102.54.38（`rgx.fw.22.102.54.38`、`rgx.sh.22.102.54.38`）
- 许可：`driver/` 内附 `MIT-COPYING` 与 `GPL-COPYING`，按原许可分发
- 本仓库不含预编译二进制、构建中间产物与固件镜像：
  - `driver/binary_sharkl5_android_release/`（上游预编译产物）
  - `out/`（本地构建输出）
  - `firmware/`（固件从 `knulli-cfw/ge8300-drivers` 同 BVNC 包获取，放到 `firmware/` 下）

## 5.10 适配

相对上游 DDK，为 AOSP android13-5.10 做了以下修改（涉及文件已包含在仓库源码中）：

- `ktime_get_raw_ts64` / `timespec64`
- `mmap_write_lock` / `mmap_write_unlock`
- `dma_sync_single_*` 在 device 为 NULL 时回退 `caches_clean_inval_pou`
- `vm_map_ram` 三参数调用
- `PVRDebugFSCreateFile` / `PVRDebugFSRemoveFile`
- `dma_buf_vmap` / `dma_buf_vunmap`
- `get_order` 参数修正
- `SUPPORT_DMA_FENCE=1`、`KERNEL_PATH=kernel4.14`（`driver/build/linux/sharkl5_android/Makefile`）
- `SysDevInit` 对无 `of_node` 的设备返回 `PVRSRV_ERROR_INVALID_DEVICE`

## 构建

依赖：

- Linux 5.10 内核树（默认 `../kernel-5.10`，可用 `KERNEL_5_10` 覆盖）
- `clang` / `aarch64-linux-gnu-` 工具链
- `build-env/fake-jdk`（脚本替身）与 `build-env/fake-android` 目录结构
  （空目录不会随仓库分发，构建前按需 `mkdir -p`）
- 5.10 树上已生成 `Module.symvers`（由 `vmlinux.symvers` 拷贝）

```bash
cd gpu-rogue
bash build-pvrsrvkm.sh
# 产物：out/pvrsrvkm-1.11@5471373-5.10.245.ko
```

固件放入 `firmware/` 后，与 ko 一起部署到设备 `/vendor/lib/modules` 与 `/vendor/firmware`，在内核启动后 `insmod`。
