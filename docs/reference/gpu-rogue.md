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

- Linux 5.10 内核树（默认 `kernel-5.10`，可用 `KERNEL_5_10` 覆盖）
- `clang` / `aarch64-linux-gnu-` 工具链
- `build-env/fake-jdk`（脚本替身）与 `build-env/fake-android` 目录结构
  （空目录不会随仓库分发，构建前按需 `mkdir -p`）
- 5.10 树上已生成 `Module.symvers`（开启 `CONFIG_MODVERSIONS=y` 后需重新拷贝
  `kernel-5.10/vmlinux.symvers` 到 `kernel-5.10/Module.symvers`）
- 产物构建后需 `aarch64-linux-gnu-strip --strip-debug`；full32 产物：
  `out/pvrsrvkm-1.11@5471373-5.10.245.ko` 1,964,760B，sha256 `6de12052…`，
  vermagic `5.10.245-g9536d991bb59-dirty SMP preempt mod_unload modversions aarch64`
- `pvr_debug.c` 去掉 `gPVRCurFreq` 与 `gPVRPowerAlawysOn` 的 `module_param`（保留变量与
  sysfs），modinfo 仅剩 `gPVRDebugLevel`，与原厂 stock `pvrsrvkm.ko` 一致
- 构建启用 `FEATURE_PVR_DVFS=1`（`build-pvrsrvkm.sh`），编译 `pvr_dvfs_device.c` 的
  PVR_DVFS devfreq/OPP 接口（`devfreq_target`/`devfreq_cur_freq`/`devfreq_get_dev_status`/
  `InitDVFS`）；`pvr_dvfs_device.c` 按 5.10 改用 `scaling_min_freq/scaling_max_freq`
- 依赖内核 5.10 tracing 配置（`FTRACE/TRACING/EVENT_TRACING/TRACEPOINTS/
  ENABLE_DEFAULT_TRACERS=y`）才能生成原厂同名 `sprd_gpu_devfreq` tracepoint
  （`sprd_init.c` 已有 `CREATE_TRACE_POINTS` + `sprd_trace.h`）

```bash
cd kernel-5.10 && cp vmlinux.symvers Module.symvers
cd ../drivers/gpu-rogue && bash build-pvrsrvkm.sh
aarch64-linux-gnu-strip --strip-debug -o out/pvrsrvkm-1.11@5471373-5.10.245.ko \
  driver/binary_sharkl5_android_release/target_aarch64/kbuild/pvrsrvkm.ko
# 产物：out/pvrsrvkm-1.11@5471373-5.10.245.ko
```

固件文件 `rgx.fw.22.102.54.38`（118,784B）与 `rgx.sh.22.102.54.38`（404,192B）
放入 `firmware/` 后，用 `firmware/tools/make_vendor_510.sh` 打入 vendor 镜像
（`/lib/modules/pvrsrvkm.ko` 与 `/firmware/rgx.*`）；QEMU full32 已验证 ko 可
insmod（无 DT 节点时 probe 返回 `PVRSRV_ERROR_INVALID_DEVICE`，属预期）。
