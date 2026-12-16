#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
W527 hx3918 血氧算法离线验证
================================
原厂 tyhx_spo2_alg 链路（反汇编提取）：
  data_cali（3 通道校准）→ high_pass_smooth（去基线）→ flt（定点 IIR）
  → fft（频域找主频）→ std_result（统计）→ sort_max/min（7 点极值）
  → R 值 → SpO2

本脚本按标准脉搏血氧模型复刻 R 值/校准曲线部分：
  R = (AC_red / DC_red) / (AC_ir / DC_ir)
  SpO2 = 110 - 25 * R
用合成双波长 PPG 波形验证不同 SpO2 下的往返计算。
"""

import math
import random
import sys

FS = 25  # 采样率 25Hz（原厂 tyhx 心率/血氧共用）


def spo2_from_r(r):
    """标准校准曲线：SpO2 = 110 - 25*R，限幅 70~100"""
    s = 110.0 - 25.0 * r
    return max(70.0, min(100.0, s))


def r_from_spo2(spo2):
    """反函数：R = (110 - SpO2) / 25"""
    return (110.0 - spo2) / 25.0


def synth_dual_ppg(seconds, bpm, spo2, noise=1.0, seed=1):
    """合成红光/红外双波长 PPG。
    给定目标 SpO2 → 反算 R → 设置两路 AC/DC 比例。
    红光 DC 较低、AC 比例较高；红外相反，符合真实吸收特性。"""
    random.seed(seed)
    n = int(seconds * FS)
    f = bpm / 60.0
    r_target = r_from_spo2(spo2)

    # 固定红外参数，按 R 反推红光 AC
    dc_ir = 2000.0
    ac_ir = 20.0                      # 红外 AC/DC = 0.01
    dc_red = 1200.0
    # R = (ac_red/dc_red) / (ac_ir/dc_ir)
    ac_red = r_target * dc_red * (ac_ir / dc_ir)

    red, ir = [], []
    for i in range(n):
        t = i / FS
        wave = math.sin(2 * math.pi * f * t)
        red.append(int(dc_red + ac_red * wave + random.gauss(0, noise)))
        ir.append(int(dc_ir + ac_ir * wave + random.gauss(0, noise)))
    return red, ir


def smooth(values, win=5):
    """滑动平均，模拟原厂 high_pass_smooth 的平滑+去噪"""
    out = []
    for i in range(len(values)):
        lo = max(0, i - win + 1)
        out.append(sum(values[lo:i + 1]) / (i - lo + 1))
    return out


def ac_dc(values):
    """去基线取 AC 幅度与 DC 均值。
    先平滑（对应 high_pass_smooth），再整段极值差的一半（对应 sort_max/min）。
    直接极值法对噪声敏感，原厂用 FFT 主频能量抗噪；此处用平滑近似。"""
    v = smooth(values)
    n = len(v)
    dc = sum(v) / n
    ac = (max(v) - min(v)) / 2.0
    return ac, dc


def compute_spo2(red, ir):
    ac_r, dc_r = ac_dc(red)
    ac_i, dc_i = ac_dc(ir)
    if dc_r <= 0 or dc_i <= 0 or ac_i <= 0:
        return None
    r = (ac_r / dc_r) / (ac_i / dc_i)
    return spo2_from_r(r), r


def main():
    cases = [
        (98, 72), (95, 72), (90, 72), (85, 72),
        (98, 60), (95, 96), (90, 120), (95, 72),
    ]
    print(f"{'目标SpO2':>9} {'心率':>5} {'计算SpO2':>9} {'R值':>7} {'误差':>6}  结果")
    ok = 0
    for spo2, bpm in cases:
        red, ir = synth_dual_ppg(20, bpm, spo2)
        got = compute_spo2(red, ir)
        if got is None:
            print(f"{spo2:>9} {bpm:>5} {'None':>9} {'-':>7} {'-':>6}  FAIL")
            continue
        s, r = got
        err = abs(s - spo2)
        passed = err <= 2.0
        ok += 1 if passed else 0
        print(f"{spo2:>9} {bpm:>5} {s:>9.1f} {r:>7.3f} {err:>6.1f}  {'PASS' if passed else 'FAIL'}")
    total = len(cases)
    print(f"\n结果：{ok}/{total} 通过（容忍 ±2%）")

    # 打印 R-SpO2 校准曲线采样点
    print("\nR-SpO2 校准曲线：")
    for r in (0.4, 0.5, 0.6, 0.7, 0.8, 1.0, 1.2):
        print(f"  R={r:.2f} -> SpO2={spo2_from_r(r):.1f}%")
    return 0 if ok == total else 1


if __name__ == "__main__":
    sys.exit(main())
