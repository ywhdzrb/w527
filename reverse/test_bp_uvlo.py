#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
W527 逆向算法附加验证：血压年龄表 + cm UVLO 逻辑
====================================================
对应逆向结论：
  tyhx_bp_age_fn（0x85fd65c）：年龄分段基线 73/75/76/120/124/84
  cm_uvlo_check_work（0x8620580）：电压 <7.663V 且电量 <=4% -> orderly_poweroff
"""

import sys


def bp_age_fn(age):
    """原厂 tyhx_bp_age_fn 分段表（反汇编 0x85fd65c-0x85fd95c）"""
    if age <= 25:
        return 73
    if age <= 30:
        return 75
    if age <= 35:
        return 76
    if age <= 40:
        return 120
    if age <= 45:
        return 124
    if age <= 50:
        return 84   # 46-50
    if age <= 55:
        return 84   # 51-55
    if age <= 60:
        return 84   # 56-60
    return 84


def test_bp_age():
    # 边界用例：每段起点/终点
    cases = [
        (20, 73), (25, 73), (26, 75), (30, 75),
        (31, 76), (35, 76), (36, 120), (40, 120),
        (41, 124), (45, 124), (46, 84), (50, 84),
        (55, 84), (60, 84), (65, 84),
    ]
    ok = 0
    print("血压年龄表验证：")
    for age, expect in cases:
        got = bp_age_fn(age)
        passed = got == expect
        ok += 1 if passed else 0
        print(f"  年龄 {age:>2} -> {got:>3}（期望 {expect:>3}） {'PASS' if passed else 'FAIL'}")
    print(f"  结果：{ok}/{len(cases)} 通过\n")
    return ok == len(cases)


UVLO_THRESHOLD_UV = 7663000      # 7.663V（反汇编 0x1def = 7663 mV）
CAP_THRESHOLD = 4                # 电量 <= 4% 触发关机


def uvlo_check(uV, cap):
    """返回 'poweroff' / 'recheck' / 'ok'，对应原厂分支"""
    if uV < UVLO_THRESHOLD_UV:
        if cap <= CAP_THRESHOLD:
            return 'poweroff'
        return 'recheck'
    return 'ok'


def test_uvlo():
    cases = [
        (8000000, 50, 'ok'),
        (7663000, 50, 'ok'),
        (7662999, 50, 'recheck'),
        (7000000, 10, 'recheck'),
        (7000000, 4, 'poweroff'),
        (6500000, 1, 'poweroff'),
        (8000000, 3, 'ok'),      # 电压正常时低电量不强制关机
    ]
    ok = 0
    print("cm UVLO 逻辑验证：")
    for uV, cap, expect in cases:
        got = uvlo_check(uV, cap)
        passed = got == expect
        ok += 1 if passed else 0
        print(f"  {uV/1e6:.3f}V {cap:>3}% -> {got:<8}（期望 {expect:<8}） {'PASS' if passed else 'FAIL'}")
    print(f"  结果：{ok}/{len(cases)} 通过")
    return ok == len(cases)


def main():
    a = test_bp_age()
    b = test_uvlo()
    print(f"\n总计：{'全部通过' if a and b else '存在失败'}")
    return 0 if a and b else 1


if __name__ == "__main__":
    sys.exit(main())
