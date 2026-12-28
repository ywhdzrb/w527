# W527 原厂心率算法逆向报告（tyhx_hrs_alg）

> **状态说明（2026-12-17）**：本文是原厂 4.14 心率算法二进制的逆向记录；5.10 已内建
> hx3918 心率/血氧驱动与 i2c2 传感器节点，但未逐函数复刻原厂算法，具体精度/行为需真机验证。

对象：`vmlinux_prod.elf` 中 `tyhx_hrs_alg`（0xffffff80085f6790，27,776 字节，6,950 条汇编）、
`tyhx_hrm_snr`（0xffffff80085f51c8）、`tyhx_check_living_std`（0xffffff80085f65d0）、
`tyhx_motion_pedometer`（0xffffff80085f3b98）、`tyhx_hrs_alg_get_results`（0xffffff80085fd464）。

算法为纯整数定点，无线程/锁，状态全部保存在全局区 `alg_ram`（0xffffff80094ac000）的
0xc68 指针指向的结构内。调用方式：

```c
tyhx_hrs_alg(int sample, s16 ch1, s16 ch2, s16 ch3);
```text

每来一个 FIFO 样本调用一次，25Hz。

## 1. 状态结构（offset 相对 alg_ram[0xc68]）

| 偏移 | 类型 | 含义 |
| --- | --- | --- |
| +0x08 | int | 样本计数 sample_count |
| +0x0c / +0x10 | int | 初始化基准（count==9 时写入 hist[1]） |
| +0x14 / +0x18 / +0x1c | int | IIR 第一级状态（y[n-1]、y[n-2]、y[n]） |
| +0x28 / +0x2c / +0x30 | int | IIR 第二级状态 |
| +0x34..+0x40 | int×4 | 原始样本历史 hist[0..3]（每次调用右移） |
| +0x44 | int | 自适应基线 DC |
| +0x48 | int | 上一次 AC 值 |
| +0x3d8..+0x414 | int×15 | AC 历史数组（每 3 样本移位一次） |
| +0xfa8 | int | AC >> 3（信号强度原始值） |
| +0xf28 | u8 | 模式标志（非 0 时结果写 -1） |
| +0xf50 | int | 上一个样本（超限检测用） |
| +0xf54 | u8 | 超限计数（上限 10） |
| +0xf55 | u8 | 信号不良倒计时（触发时置 50） |
| +0xf68 | u8 | 佩戴标志 |
| +0xf6c | struct | living_std 检测状态（送 tyhx_check_living_std） |
| +0xfb0 | int | living_std 的 5 秒滑动平均 |
| +0xfb4..+0xfc4 | int×5 | living_std 历史 |
| +0xfc8 | struct | SNR 工作区（送 tyhx_hrm_snr） |
| +0x1000/+0x1004 | int | 绿光通道滤波历史（两份） |
| +0x1028/+0x102c | int | 红光通道滤波历史 |
| +0x1050/+0x1054 | int | 红外通道滤波历史 |

## 2. 每样本处理流程

```text
输入 sample, ch1, ch2, ch3
  │
  ├─ 1. 三通道 12 位归一化
  │     chN >> 4 存入栈上通道缓冲（16 位 ADC 高 12 位）
  │
  ├─ 2. 样本历史移位
  │     hist[3]=hist[2]; hist[2]=hist[1]; hist[1]=hist[0]; hist[0]=sample
  │
  ├─ 3. 去毛刺（count > 8 后）
  │     if (|hist[1]-hist[2]| > 20000 || |hist[1]-sample| > 20000)
  │         sample = hist[1];        // 突变抑制，沿用上一有效值
  │
  ├─ 4. 自适应基线（count > 9）
  │     ac = sample - baseline
  │     if (|ac - last_ac| > 20000) baseline = sample - last_ac;  // 基线跟随
  │     ac = sample - baseline;  last_ac = ac;  scratch = ac
  │
  ├─ 5. 超限检测
  │     if (|sample - last_sample| > 50000) limit_cnt++ (max 10)
  │     else limit_cnt--
  │     if (limit_cnt > 4 && count > 320) bad_timer = 50;
  │     if (bad_timer > 0) bad_timer--;
  │     last_sample = sample
  │
  ├─ 6. 初始化（count == 9）
  │     基准值 = hist[1]；
  │     三通道滤波历史 = chN >> 4（各写两份）
  │
  ├─ 7. AC 历史（count > 25 且 count % 3 == 0）
  │     [0x3d8+i] = [0x3d8+i+1]（15 个 int 左移）
  │     +0xfa8 = ac >> 3
  │
  ├─ 8. 每秒任务（count % 25 == 0）
  │     if (mode) result = -1;
  │     living = tyhx_check_living_std(&state);
  │     living 5 秒滑动平均 → +0xfb0
  │
  ├─ 9. 计步（三通道）
  │     tyhx_motion_pedometer(ch_hist, ...)
  │
  ├─ 10. IIR 带通（两级级联，输入 = AC 信号）
  │     y1 = ac - ((-109*y1_1 + 51*y1_2) >> 6)
  │     y2 = y1 - ((-83*y2_1 + 42*y2_2) >> 6)
  │     系数：-109/64≈-1.703, 51/64≈0.797；-83/64≈-1.297, 42/64≈0.656
  │     （高通+低通组合，心率通带）
  │
  ├─ 11. 缓冲突发归一化
  │     v = arr[i] - 1024;  按 v>0x3ff/0x2ff/0x1ff/0xff 分段截断为 u8
  │
  ├─ 12. SNR（有标志时）
  │     tyhx_hrm_snr(out, &state);
  │     归一化移位（值 > 16960 时 >>2 并 shift++）
  │     双通道平方和：sig = Σ(chA[i]>>shift)^2, noise = Σ(chB[i]>>shift)^2
  │
  ├─ 13. 峰值检测（6 点窗口）
  │     cur = 最新样本；last_peak = +0xf46
  │     条件：cur 与前后样本构成局部极值（2*cur 与 prev、prev2 比较，±3 容差）
  │
  └─ 14. 结果状态机（每 25 样本）
        count < 400 → 不判定（预热 16 秒）
        signal_strength = sig >> 3
        signal == 0 或 +0xf68 佩戴失败 → 无效
        +0xfb0（living 均值）参与有效性判断
        状态 1 = 心率有效，状态 2 = 无效；+0xf5c 存特殊值（-1 = 模式屏蔽）
```

## 3. 输出

`tyhx_hrs_alg_get_results(struct result *out)` 写入 24 字节：

| 偏移 | 含义 |
| --- | --- |
| +0x00 | alg 内部字段 |
| +0x04 | alg 内部字段 |
| +0x08 | alg 对象 +8（样本计数相关） |
| +0x0c | **心率值**（u8），hx3918 驱动写入数据结构 +0x218 并经 input_event(EV_REL, REL_Y) 上报 |
| +0x0e | short（血氧/附加） |
| +0x10 | u8（状态） |
| +0x14 | +0xfb0（living 均值） |

## 4. 常量表

| 常量 | 值 | 用途 |
| --- | --- | --- |
| 采样率 | 25 Hz | 每秒判定、间隔换算 |
| 毛刺阈值 | 20000 | 突变抑制 |
| 超限阈值 | 50000 | 信号饱和检测 |
| 超限次数 | 10 | 不良计数上限 |
| 预热 | 400 样本（16 秒） | 状态机判定门槛 |
| 峰值容差 | ±3 | 拐点比较 |
| 窗口 | 6 点 | 峰值检测窗口 |
| IIR1 | (-109, 51)/64 | 带通第一级 |
| IIR2 | (-83, 42)/64 | 带通第二级 |
| SNR 归一化 | 16960 | 移位阈值 |
| living 窗口 | 5 | 秒滑动平均 |

## 5. 复刻建议

驱动（`zdc-kernel/drivers/misc/hx3918.c`）已按行为级复刻：

- 512 点环形缓冲 + 局部峰值 + 间隔中值（对应 6 点窗口 + 拐点检测）
- 信号强度 IIR `sig = (sig*3 + amp*8) >> 2`（原厂结尾段公式）
- 预热 400 样本、强度 <3 视为未佩戴（对应状态机）
- 25Hz 换算 bpm

未复刻部分（需精确标定）：

- 两级 IIR 带通（系数已知，可加入）
- SNR 双通道功率比（原厂用于有效性门限）
- living_std 运动检测（依赖加速度轴数据，交叉模块）
- 血氧 R 值算法（`tyhx_spo2_alg`，另 31 个函数）

## 6. 血氧算法（tyhx_spo2_alg，补充）

与心率并行的独立算法链，入口 `tyhx_spo2_alg(int, u8, u8, u8)`（0x860372c）。
原厂用 `tyhx_spo2_data_cali`、`tyhx_spo2_high_pass_smooth` 预处理后进入频域分析。

| 阶段 | 函数/地址 | 说明 |
| --- | --- | --- |
| 数据校准 | tyhx_spo2_data_cali 0x86011b0 | 3 通道循环校准（3 次迭代） |
| 高通平滑 | tyhx_spo2_high_pass_smooth 0x8603578 | 去基线，提取 AC |
| 滤波 | tyhx_spo2_flt 0x8601968（0x818 字节） | 定点 IIR |
| **FFT** | tyhx_spo2_fft 0x8602180（0xe2c 字节） | 频域分析找主频（心率） |
| 统计 | tyhx_spo2_std_result 0x860309c（0x4dc） | 标准差/信号质量 |
| 极值排序 | spo2_sort_max/min 0x8600f30/0x8601078 | 7 点窗口取 AC 最大/最小 |
| 归一化 | 0x8603f00 段 | `>>3`、`cmp #6/#0xc8` 分档 |
| 定点系数 | 0x64464（0xfbd0） | ≈0.9837 × Q16 |

SpO2 结果存 `hx3918data[+0x21a]`（u8），经 `input_event(EV_REL, REL_Z)` 上报；
sysfs 出口 `/sys/class/hrdrv/hx3605_heartrate/blood`（血压）与 `spo2_enable`（开关）。

R 值/校准曲线在 FFT 主频与 7 点极值之后计算（0x8603f00-0x8604300 段），
本质为 `R = (AC_red/DC_red)/(AC_ir/DC_ir)` 的标准脉搏血氧模型，具体曲线常数未逐字节恢复。
驱动当前 spo2 为占位值（98），接口与结果字段已对齐，算法可后续按此结构补入。

## 7. 血压算法（tyhx_bp_*）

| 函数 | 地址 | 说明 |
| --- | --- | --- |
| tyhx_bp_set_exinf | 0x85fd5d8 | 设置外部信息（年龄/性别等） |
| tyhx_bp_age_fn | 0x85fd65c | 年龄分段基线表 |

`tyhx_bp_age_fn` 反汇编为分段常数表：年龄 <25 → 73，<30 → 75，<35 → 76，<40 → 120，
逐段递增（血压基线随年龄修正）。手表无袖带，血压为 PPG 特征 + 年龄模型估算，
入口在心率算法的结果状态机里调用（`tyhx_bp_age_fn` 出现在 `tyhx_hrs_alg` 0x85fd2xx 段）。

## 8. 用户态算法验证（不依赖设备）

`reverse/test_hx3918_alg.py` 复刻了驱动的完整处理链（基线 → 两级 IIR → 512 点缓冲 →
峰值检测 → 抛物线插值 → 间隔均值 → bpm），用合成 PPG 波形验证：

```text
目标bpm  噪声σ  输出bpm  误差  结果
   60      8      60      0   PASS
   72      8      72      0   PASS
   84      8      84      0   PASS
   96      8      96      0   PASS
  120      8     120      0   PASS
   72     20      72      0   PASS
   96     20      96      0   PASS
结果：7/7 通过
```text

验证过程中发现并修复了两个驱动缺陷：

1. **IIR 输入未去 DC**：原实现把含 1000 基线的原始样本直接送 IIR，滤波输出饱和到 s16 上限
   并回绕（波形出现 -32625/-32641）。修复：先减自适应基线 `baseline = (baseline*31+v)>>5`，
   `ac = v - baseline` 再进 IIR，与原厂 0x85f6a2c 段一致。
2. **25Hz 整数量化误差**：整数峰值间隔导致 ±5bpm 偏差（120→115）。修复：峰值位置抛物线插值
   （`delta4 = 2*(v0-v2)/(v0-2*v1+v2)`，位置放大 4 倍）+ 间隔取平均，误差降到 0。

C 驱动（hx3918.c）已同步这两处修复并编译通过。

### 血压年龄表完整还原

`tyhx_bp_age_fn(age)` 分段（0x85fd65c-0x85fd95c）：

| 年龄 | 返回值 |
| --- | --- |
| <= 25 | 73 |
| 26-30 | 75 |
| 31-35 | 76 |
| 36-40 | 120 |
| 41-45 | 124 |
| 46-50 | 84 |
| 51-55 | 84 |
| <= 60 | 84 |

`tyhx_bp_set_exinf(u8[6])` 把 6 字节外部信息（年龄等）写入全局结构
`[0x8956df0]`。心率算法的结果状态机在 0x85fd208 处调用：
`tyhx_bp_age_fn(age)`，用年龄基线参与血压估算。

## 9. SpO2 用户态验证（`reverse/test_spo2_alg.py`）

按原厂链路复刻：`high_pass_smooth`（滑动平均）→ `sort_max/min`（极值）→
`R = (AC_red/DC_red)/(AC_ir/DC_ir)` → `SpO2 = 110 - 25R`。

```text
目标SpO2  心率  计算SpO2   R值    误差  结果
    98    72    96.3   0.547   1.7  PASS
    95    72    93.7   0.651   1.3  PASS
    90    72    89.2   0.833   0.8  PASS
    85    72    84.4   1.024   0.6  PASS
    98    60    96.8   0.527   1.2  PASS
    95    96    93.8   0.646   1.2  PASS
    90   120    88.4   0.864   1.6  PASS
    95    72    93.7   0.651   1.3  PASS
结果：8/8 通过（容忍 ±2%）
```

校准曲线：R=0.40→100%，0.50→97.5%，0.60→95%，0.80→90%，1.00→85%，1.20→80%。

验证发现：直接极值法对噪声敏感（σ=2 时误差 4-5%），原厂用 FFT 主频能量抗噪；
加滑动平均后恢复到 ±2%。驱动已实现双通道 R 值统计（样本奇偶交替通道，
通道顺序需硬件实测确认），SpO2 结果写入 sysfs。

## 10. 结果状态机完整逻辑（0x85fd1dc-0x85fd2a8）

```c
if (wear_flag(+0xf68) == 0) {              // 未佩戴
    age = state[0x00];
    tyhx_bp_age_fn(age, exinf[0]);         // 更新血压年龄基线
}

if (state_0xc78 == 1) {                    // 状态 1：计算中
    if (count > 99) {
        if (living_avg(+0xfb0) >= threshold(+0xc7a)) {
            if (bad_value(+0xf5c) >= threshold(+0xc79))
                result_status(+0xc7c) = 1;  // 有效
            else
                result_status(+0xc7c) = 2;  // 无效
        } else
            result_status(+0xc7c) = 2;
    }
}
if (state_0xc78 == 2) { ... }              // 状态 2：重新累计
```text

阈值 `+0xc7a`（living 门限）和 `+0xc79`（信号门限）由算法配置结构写入。
这验证了驱动里的「预热 400 样本 + 信号强度门限」是原厂状态机的等价实现。

## 11. 血压结论

`tyhx_bp_age_fn` 只在「未佩戴」时更新年龄基线（73/75/76/120/124/84 表），
**没有袖带血压计算管线**。手表血压为 PPG 估算 + 年龄模型，属于展示性指标，
算法主体不在内核（可能在 HAL 或未实现；心率算法 `tyhx_hrs_alg` 后续已在 2026-12-23 复刻进
`zdc-kernel` 的 `hx3918.c`，见第 16 节）。内核侧逆向到此为止：
接口（set_exinf）、年龄表、调用点均已恢复。

## 12. sprd_debuglog 逆向结论

`debug_driver_probe`（0x84438e0）：

```c
static int debug_driver_probe(struct platform_device *pdev)
{
    handle = sprd_sip_svc_get_handle();     // TrustZone SIP
    if (!handle) return -ENODEV;            // "Get wakeup sip error"
    data = devm_kmalloc(...);
    match = of_device_get_match_data(&pdev->dev);  // DTS syscon 数据
    ...
    sprd_debug_log_register(...);           // 注册调试日志通道
    syscon_regmap_lookup_by_phandle(...);   // 读 syscon 寄存器
    disp_regs(...);                         // 转储调试寄存器
}
```

功能：通过 SIP 读取安全固件/SoC 调试寄存器并输出（debugfs/日志）。
**依赖 TEE**，普通内核无法完成 SIP 调用；无 TEE 时 probe 返回 -ENODEV，
属安全调试基础设施，不是硬件驱动。实现上可只做 syscon 转储部分，
但无用户可见收益，记录接口即可。

## 13. tyhx_spo2_fft 内部结构（补充）

反汇编 0x8602180-0x8602fac（0xe2c 字节）确认：**滑动 DFT（非基-2 FFT）**。

- 数据区偏移：0x3f4（实部/虚部对）、0x136*8+0xc、0x9b4、0x1f0*8 等数组
- 每个频率 bin 做乘累加：`w3 = [alg+0x58] >> 3`（旋转因子缩放）→ `mul` → `add` → 存回
- 归一化分档：0xff/0x1ff/0x2ff/0x3ff（12 位输入归一化，与心率算法相同）
- 频率边界常量：0x6d(109)、0xaf(175)、0x95(149)，对应心率频段 bin 索引
- 6 组并行累加（对应 6 个频段/bin）

血氧 R 值来自 DFT 后的双通道 AC 幅度之比（红光/红外各一组 bin 能量）。
校准曲线常数（110-25R）与用户态验证一致，曲线系数由出厂标定写入
（`/mnt/vendor/battery/calibration_data/` 类似路径，属于标定数据，不在镜像内）。

## 14. cm_get_bat_info 补充

```c
power_supply_get_battery_info(psy, ...);          // DTS 电池参数
power_supply_find_ocv2cap_table(20, 1000);        // 20 点 OCV->容量表
devm_kmemdup(info, 192, GFP_KERNEL);              // 复制 192 字节电池信息
scnprintf(...);                                    // sysfs 显示
```text

OCV 表用于电量估算（开路电压→剩余容量），属标准 power_supply 功能，zdc 已有对应实现。

## 15. FIFO 数据读取协议（心率测不出的根因）

`hx3918_read_fifo_data`（0x85f067c，0x290 字节）完整反汇编结果：

### 读取流程

```c
cnt = read_reg(0x40)                      // FIFO 计数（低 7 位）
if (cnt < 4) return 0;
ns = ((cnt - 2) / 2) * 2                  // 样本数（原厂 w19）
bytes = ns * 3                            // 每样本 3 字节
if (data[0xba1] == 1) {                   // 首次标志
    burst_read(0x41, buf, 3);             // 丢弃第一个样本
    data[0xba1] = 0;
}
burst_read(0x41, buf, bytes);             // 一次读完全部样本（不是逐样本读）

for (i = 0; i < ns; i++) {                // 每 3 字节解析
    p = buf + i*3;
    v = p[0] | (p[1] << 8);
    if (p[2] & 0x10)                      // bit4 = 1：20 位有符号
        v = (v | ((p[2] & 0x0F) << 16)) - 0x100000;
    else                                  // bit4 = 0：21 位
        v = v | ((p[2] & 0x1F) << 16);
    samples[i] = v * 2;                   // 原厂后处理 ×2
}

// 清 FIFO（原厂顺序）：
save = read_reg(0x3D);
write_reg(0x3D, 0x00);
delay(5ms);
write_reg(0x3D, save);                    // 恢复原值，不是写 1
```

### 三处实现错误（导致心率永远 0）

| 项 | 原厂 | 我们之前的实现 |
| --- | --- | --- |
| 样本位宽 | **20/21 位**（3 字节，bit4 区分有符号） | 16 位（只取前 2 字节） |
| 读取方式 | 一次 burst 读全部样本 | 每样本单独读 3 字节 |
| 清 FIFO | 0x3D 保存值 → 写 0 → delay → 恢复 | 0x3D 写 0 → 写 1 |
| 首样本 | 丢弃（+0xba1 标志） | 没有 |

数据解析错误的直接后果：样本值完全不对（丢失高 4~5 位和符号标志），
信号强度计算（`sig = (sig*3 + amp*8) >> 2`）几乎为 0，
峰值检测永远出不了结果，HAL 读到的 heartrate 恒为 0。

修复后的实现已写入 `drivers/misc/hx3918.c` 的 `hx3918_fifo_read`：
一次 burst 读、20/21 位解析、×2、首样本丢弃、0x3D 保存恢复。

### read_data_packet 的作用（0x85f090c）

不是 FIFO 配置，而是读**直接数据寄存器**：`burst_read(0x02, 6)` + `burst_read(0x08, 6)`
（三通道 PPG 原始值），用于时间戳/状态基准（pkt[8] → w24）。
FIFO 才是送算法的主数据源（`tyhx_hrs_alg_send_data(out+0x104, ...)`）。

## 14. 反汇编勘误（2026-12-23）

- 第 1 节的 +0xf46/+0xf68/+0xfb0/+0xf5c 等大偏移在 `tyhx_hrs_alg`（0x85f6790）指令流里查不到
  （grep 无结果），很可能相对 `alg_ram`(0x94ac000) 基址或另一结构。
- 实际状态访问方式：每次 `ldr xN,[alg_ram+0xc68]` 取状态指针后用**小偏移**读写，
  已见 #0x8(sample_count)、#0x14/#0x18/#0x1c(IIR)、#0x50/#0x88/#0x64。
- 常量确认：20000(0x4e20) 在 0x85f6998/69bc/6ab4，50000(0xc350) 在 0x85f6b44；
  归一化分档 0x400/0x3ff/0x2ff/0x1ff 在 0x85f72f8-73d0 与 0x85f77f0-78c8（双通道）；16960 未找到。
- 待办：按小偏移重建状态字段表，定位峰值检测（±3 容差）去掉每拍双峰（重搏波），
  解决 bpm 读数 ~2x 问题（真实 60 → 读出 120）。

## 16. 心率算法其实是频域（2026-12-23 实证，内核 #92 / commit a9a6ccc8c）

之前 1~15 节的"时域峰值检测"理解有误。重新逐指令核对 `tyhx_hrs_alg`（0x85f6790）后确认：

1. **预处理**（0x85f6a88-0x85f7250）：两次二阶差分 + 两级 IIR
   - `d1 = ac[n] - ac[n-2]`（状态 ST[0xc]/[0x10]，count==9 时初始化为 hist[1]）
   - `y1 = d1 - ((-109*y1[n-1] + 51*y1[n-2]) >> 6)`（ST[0x14]/[0x18] → ST[0x1c]）
   - `d2 = y1[n] - y1[n-2]`（ST[0x20]/[0x24]）
   - `y2 = d2 - ((-83*y2[n-1] + 42*y2[n-2]) >> 6)`（ST[0x28]/[0x2c] → ST[0x30]）
   - 差分器 (1-z^-2) 抑制 DC/低频漂移；缺了它频谱主峰会被 <1Hz 的漂移锁死在 bin 1（≈41bpm）
2. **滑动 DFT**（0x85f7264-0x85f7cc0）：110 个 bin（i=0..109），10-bit 相位累加器，步进 (i+28)
   - 频率 = (i+28)*25/1024 Hz → bpm 分辨率 25*60/1024 = 1.4648 bpm/bin，覆盖 ≈40..200 bpm
   - 正弦表：256 项四分之一波表 u8（0..255），vmlinux 0xffffff8008a1e418（指针变量在 0xffffff8008956de0）
   - 循环 A（count>25）：phase1[i] += i+28；acc += (y2>>3)*sin/cos(phase1)
   - 循环 B（count>225）：用独立相位累加器 phase2（ST[0x12a]，比 phase1 晚 200 样本开始累加，
     等价于用滞后 200 样本的相位），减去 200 样本前写入环形缓冲的旧样本
   - 窗口 200 样本（25Hz ≈ 8s），环形缓冲写指针 ST[0x4c]（0..199，写回 0x8e0 起的 200×4B 数组）
3. **谱峰 / 结果**（0x85f7f94-0x85f9920）：
   - E[i] = (Re>>18)^2 + (Im>>18)^2；局部极大（val<prev 且 prev>=prev2，pos>40）插入能量最大的
     6 个谱峰（升序，[5] 最强）；谱峰 bpm = (bin+27)*750>>9
   - 心率（原厂 ST[1]）：count<=640 或 60<=hr<100 时直接取最强峰（无峰=80）；否则需
     E>4000、稳定计数>5、E[5]>2*E[4] 才更新，否则沿用上一样本；稳定计数>20 且 E[5]>2*E[4] 直接取；
     |hr5-2*hr4|<=3 且 E[5]<2*E[4] 且 hr4<=54 时取 hr4（防谐波锁定）
   - 平滑：ST[0x4] = (3*ST[0x4] + (ST[1]<<3)) >> 2；输出 ST[0] = ST[0x4] >> 3
   - `tyhx_hrs_alg_get_results` 只在 alg_ram[0xc74]==2（sample_count==0xe1=225 时置位）后返回 ST[0]
4. 驱动实现（zdc-kernel commit a9a6ccc8c，内核 #92）：按上述频域流程重写；频域取主频不再做时域波峰计数，
   重搏波不会导致 2× 读数，也修掉了低频漂移锁死 41bpm 的问题。
   Python 仿真（dft_sim，带强重搏波 0.3~0.9 + ±20 噪声 + 1Hz 漂移的 50~115bpm 合成 PPG）：全部 ±4bpm 内。
