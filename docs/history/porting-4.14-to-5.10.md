# 4.14 → 5.10 驱动移植阻断点清单

扫描对象：`~/ldwj/zdc-kernel` 里需要搬到 5.10 的展讯专有驱动。
扫描方式：`grep` 全量统计 + 逐条看行号，只记**会直接编译失败或语义静默变化**的点。

## 先说结论

移植的难点**不在这些 API 替换**，那些是机械活，一天能刷完。
真正的三堵墙按顺序是：

1. **看不见**：无串口，5.10 启动失败时 pstore 里 0 条日志，任何改动都无法验证
2. **5.10 树对这个 SoC 的支持只到"能启动到内核"**：显示/触摸/USB/WCN 驱动全无
3. **Android 9 用户态兼容层**：ashmem / ion / lowmemorykiller 在 5.10 已移除

下面的清单解决的是第 2 堵墙里的"语法层"，属于必要但不充分的工作。

## 一、硬编译错误（会直接 fail）

| API | 4.14 写法 | 5.10 要求 | 命中 |
| --- | --- | --- | --- |
| `init_timer()` | `init_timer(&t); t.function=...` | 已删除，改 `timer_setup(&t, cb, flags)` | 5 处 |
| `setup_timer()` | `setup_timer(&t, cb, data)` | 已删除，改 `timer_setup()` | 2 处 |
| `access_ok()` | `access_ok(VERIFY_READ, buf, len)` | 3 参数版已删除，改 `access_ok(buf, len)` | 9 处（`sprdwcn/platform/bufring.c`） |
| `do_gettimeofday()` | `do_gettimeofday(&tv)` | 5.6 已删除，改 `ktime_get_real_ts64(&ts)` | 7 处 |
| `getnstimeofday()` | `getnstimeofday(&ts)` | 5.6 已删除，改 `ktime_get_real_ts64()` | 22 处 |
| `ioremap_nocache()` | `ioremap_nocache(pa, size)` | 已删除，改 `ioremap()` | 11 处 |
| `ioremap_wc()` | 同名 | 5.10 仍可用（未删），但签名加 `__iomem` 修饰 | 2 处 |
| `get_user_pages()` | `get_user_pages(start, n, write, force, pages, vmas)` | 改 `get_user_pages_remote(mm, ...)` 或 `pin_user_pages()` | 3 处 |
| `create_proc_entry()` | 早已废弃 | 改 `proc_create()` + `proc_ops` | 6 处 |

## 二、静默语义变化（能编过但行为不同）

| 点 | 差异 | 影响 |
| --- | --- | --- |
| `struct file_operations` 的 `.mmap` | 4.14 用 `vma->vm_flags` 置位 `VM_IO` 等；5.10 需配合 `vmf_insert_pfn` / `remap_pfn_range`，且 `vm_ops->fault` 签名变化 | `map_user.c` 这类直接用 `vm_iomap_memory` 的还能编，但和 5.10 的 `VM_MIXEDMAP` 语义需要复核 |
| `drm_atomic_helper` | 5.10 把 `drm_atomic_helper_commit_tail` 拆成 `commit_tail`/`commit_work`，`drm_atomic_state` 的 `crtc_state` 访问宏改了 | 56 处调用，SPRD DRM 是最大工作量 |
| `class_create()` | 4.14 起已返回 `ERR_PTR`，但 vendor 代码普遍还在判 `== NULL` | `if (!cls)` 永远不成立，失败路径失效（`dw_hyn.c`、`da217.c` 都有） |
| `of_gpio.h` | 5.10 推荐 `gpiod_*`，`of_get_named_gpio` 仍在但不推荐 | `as1509.c` 用了老接口，能编但取号失败时返回值处理要复核 |
| `input_set_abs_params` | 未变 | — |
| `devm_input_allocate_device` | 未变 | — |

## 三、按驱动的工作量估计

| 驱动 | 文件数 | 主要阻断 | 估计 |
| --- | --- | --- | --- |
| `drivers/input/misc/as1509.c` | 1 | 无硬阻断，`of_gpio` + `misc` + `workqueue` 都在 | 半天 |
| `drivers/input/misc/dw_hyn.c` | 1 | `class_create` 返回值判断 | 1 小时 |
| `drivers/misc/hx3918.c` | 1 | 同上 + IIO 若走 `iio_*` 需核对 | 半天 |
| `drivers/misc/madev.c` | 1 | SPI + misc，接口稳定 | 半天 |
| `drivers/misc/map_user.c` | 1 | `vm_iomap_memory` 语义 + 建议顺手加白名单 | 半天 |
| `drivers/iio/accel/da217.c` | 1 | 基本无阻断（我重写过，用的是稳定 API） | 2 小时 |
| `drivers/input/touchscreen/hynitron/` | ~15 | 定时器 + `proc` + `sysfs` | 2-3 天 |
| `drivers/misc/sprdwcn/sdio/` | ~10 | 时间 API 29 处 + `access_ok` | 3-5 天 |
| `drivers/usb/musb/`（sprd） | ~6 | 5.10 的 MUSB 框架改动大，且无 dwc3 替代方案 | 1 周 |
| `drivers/gpu/drm/sprd/` | ~60 | `drm_atomic_helper` 56 处 + dpu/dsi/dphy/gsp 四层 | 2-3 周 |
| Android 9 兼容层（ashmem/ion/lmk） | — | 5.10 已移除，需移植或改 memfd/dma-heap | 2-4 周 |

## 四、建议顺序

1. **先解决可见性**，否则后面全是盲改
2. 按上表从"1 小时"的往"周"的推，每移植一个就单独编译验证一次
3. `as1509` / `dw_hyn` / `da217` 这三个可以先做，它们不依赖 DRM 和 WCN，是练手同时也是真需求（摄像头位置、触摸手势、计步）
4. DRM 放最后，因为它是最大一块，且没有它系统也能起来（只是没显示）

## 五、扫描命令（可复现）

```bash
cd ~/ldwj/zdc-kernel
D="drivers/gpu/drm/sprd drivers/input/touchscreen/hynitron drivers/misc/sprdwcn \
   drivers/input/misc drivers/misc"
for pat in init_timer setup_timer proc_create ioremap_nocache ioremap_wc \
           get_user_pages access_ok do_gettimeofday getnstimeofday create_proc_entry; do
    printf "%-20s %s\n" "$pat" "$(grep -rn --include='*.c' --include='*.h' "$pat" $D | wc -l)"
done
```

## 完成状态（2026-12-17 full28；最新 full32 / 2026-12-24 收口）

本文最初是移植前的 API 阻断清单；当前状态已推进到 full32（`kernel-5.10` commit
`c3ae69308`，2026-12-24 驱动移植收口）：

- 上述 API 替换与主要驱动已全部移植并编进 `kernel-5.10`（补丁见 `patches/kernel-5.10.patch`，1125 个文件）。
- 追加适配：展讯 MUSB 私有扩展 backport 到 5.10 musb core；SETH/SIPX 的
  `dcache_inval_poc`/`timer_setup`/`ndo_tx_timeout(txqueue)`/`eth_random_addr`；
  SPRD_CPROC 的 `proc_ops`/`access_ok` 两参；charger-manager 4.14 完整版
  适配 `power_supply_desc.properties` 只读；thermal `thm_enable/reset_done`
  放进 `thermal_zone_params` 的 KABI 预留槽；legacy `PM_QOS_CPU_DMA_LATENCY`
  桥接到 5.10 `cpu_latency`；`CONFIG_MODVERSIONS=y` 并重编 `pvrsrvkm.ko`。
- 启动链审计（`docs/history/boot-5.10-audit.md`，针对 full26）中 P0 项已在 full27/full28
  修复：bootargs、p31 SPRD dt_table+AVB、firmware/android fstab、f2fs/fscrypt 配置、
  `/soc/ap-apb/sdio@71400000` 路径、4 核 3×A55+1×A75 拓扑、reserved-memory、
  显示/lcds/backlight/pinmux、USB 与传感器/PMIC 节点等。
- 已知遗留：SPRD `sysfrt/syst` timer 无 5.10 驱动节点；vendor init 仍尝试 insmod
  原厂 4.14 模块（vermagic 失败，但 5.10 内建驱动可替代）。后续真机验证与驱动收口见
  `docs/history/qemu-log.md` 第三十/三十一轮；2026-12-25 设备已刷回 4.14 #103（KVM），5.10 真机
  验证暂停。
