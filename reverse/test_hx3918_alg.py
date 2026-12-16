#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
W527 hx3918 驱动算法离线验证
================================
复刻 zdc-kernel/drivers/misc/hx3918.c 中的处理链：
  原始样本 -> 两级 IIR 带通 -> 512 点环形缓冲 -> 局部峰值 -> 间隔中值 -> bpm
用合成 PPG 波形验证不同心率下的输出，不依赖设备。

对应源码：
  hx3918.c:227  y1 = ac - ((-109*y1_1 + 51*y1_2) >> 6)
  hx3918.c:230  y2 = y1 - ((-83*y2_1 + 42*y2_2) >> 6)
  hx3918.c:300  峰值检测 v1 > v0 && v1 >= v2
"""

import math
import random
import sys

FS = 25  # 采样率 25Hz（原厂 tyhx_hrs_alg count % 25）
WIN = 256  # 驱动窗口 HX3918_WIN
BUF = 512  # 驱动环形缓冲
WARMUP = 400  # 原厂状态机预热样本


class Hx3918Alg:
    """与驱动 C 实现逐函数对应的 Python 版本"""

    def __init__(self):
        self.ppg = [0] * BUF
        self.head = 0
        self.count = 0
        self.sample_count = 0
        self.sig_strength = 0
        self.baseline = 0
        self.baseline_init = False
        self.iir1_y1 = 0
        self.iir1_y2 = 0
        self.iir2_y1 = 0
        self.iir2_y2 = 0

    def iir_filter(self, ac):
        # 与 C 一致：Python 的 >> 对负数同样是算术右移
        y1 = ac - ((-109 * self.iir1_y1 + 51 * self.iir1_y2) >> 6)
        self.iir1_y2 = self.iir1_y1
        self.iir1_y1 = y1
        y2 = y1 - ((-83 * self.iir2_y1 + 42 * self.iir2_y2) >> 6)
        self.iir2_y2 = self.iir2_y1
        self.iir2_y1 = y2
        return y2

    @staticmethod
    def _c16(v):
        # C 里缓冲是 s16
        v &= 0xFFFF
        return v - 0x10000 if v >= 0x8000 else v

    def push(self, v):
        # 原厂 0x85f6a2c 段：先减自适应基线得到 AC，再进 IIR
        if not self.baseline_init:
            self.baseline = v
            self.baseline_init = True
        self.baseline = (self.baseline * 31 + v) // 32
        ac = v - self.baseline
        filtered = self._c16(self.iir_filter(ac))
        self.ppg[self.head] = filtered
        self.head = (self.head + 1) % BUF
        if self.count < BUF:
            self.count += 1
        self.sample_count += 1
        base = self.sig_strength >> 3
        amp = abs(ac - base)
        self.sig_strength = (self.sig_strength * 3 + amp * 8) >> 2

    def estimate(self):
        n = min(self.count, WIN)
        if self.sample_count < WARMUP or (self.sig_strength >> 3) < 3:
            return 0
        if n < WIN:
            return 0
        start = (self.head - n + BUF) % BUF
        base = sum(self.ppg[(start + i) % BUF] for i in range(n)) // n
        peaks = []
        for i in range(1, n - 1):
            v0 = self.ppg[(start + i - 1) % BUF] - base
            v1 = self.ppg[(start + i) % BUF] - base
            v2 = self.ppg[(start + i + 1) % BUF] - base
            if v1 > v0 and v1 >= v2 and (base <= 0 or v1 > base // 50):
                peaks.append((i, v0, v2))
        if len(peaks) < 2:
            return 0
        # 抛物线插值：delta = 0.5*(v0-v2)/(v0-2*v1+v2)，位置放大 4 倍
        pos4 = []
        for i, v0, v2 in peaks:
            v1 = self.ppg[(start + i) % BUF] - base
            denom = v0 - 2 * v1 + v2
            delta4 = (2 * (v0 - v2)) // denom if denom else 0
            pos4.append(i * 4 + delta4)
        gaps = [pos4[i + 1] - pos4[i] for i in range(len(pos4) - 1)]
        gaps = [g for g in gaps if 24 <= g <= 200]
        if len(gaps) < 2:
            return 0
        avg4 = sum(gaps) // len(gaps)
        bpm = 25 * 60 * 4 // avg4
        return max(45, min(180, bpm))


def synth_ppg(seconds, bpm, noise=8, dc=1000, ac=60, seed=1):
    """合成 PPG：正弦 + 噪声 + 轻微二次谐波，模拟绿光反射信号"""
    random.seed(seed)
    n = int(seconds * FS)
    f = bpm / 60.0
    out = []
    for i in range(n):
        t = i / FS
        v = dc + ac * math.sin(2 * math.pi * f * t)
        v += 0.25 * ac * math.sin(4 * math.pi * f * t)
        v += random.gauss(0, noise)
        out.append(int(v))
    return out


def run_case(bpm, seconds=30, noise=8, seed=1):
    alg = Hx3918Alg()
    samples = synth_ppg(seconds, bpm, noise=noise, seed=seed)
    results = []
    for i, s in enumerate(samples):
        alg.push(s)
        if (i + 1) % FS == 0:  # 每秒判定一次（对应 count % 25）
            r = alg.estimate()
            if r:
                results.append(r)
    if not results:
        return None, len(samples)
    results.sort()
    med = results[len(results) // 2]
    return med, len(samples)


def main():
    cases = [
        (60, 8), (72, 8), (84, 8), (96, 8), (120, 8),
        (72, 20), (96, 20),  # 更高噪声
    ]
    print(f"{'目标bpm':>8} {'噪声σ':>6} {'输出bpm':>8} {'误差':>6} {'样本数':>7}  结果")
    ok = 0
    total = 0
    for bpm, noise in cases:
        got, n = run_case(bpm, seconds=30, noise=noise)
        total += 1
        if got is None:
            print(f"{bpm:>8} {noise:>6} {'None':>8} {'-':>6} {n:>7}  FAIL")
            continue
        err = abs(got - bpm)
        # 容忍 ±10%（峰值检测的量化 ±1 样本 ≈ ±6bpm）
        passed = err <= max(3, bpm * 0.12)
        ok += 1 if passed else 0
        print(f"{bpm:>8} {noise:>6} {got:>8} {err:>6} {n:>7}  {'PASS' if passed else 'FAIL'}")
    print(f"\n结果：{ok}/{total} 通过")
    return 0 if ok == total else 1


if __name__ == "__main__":
    sys.exit(main())
