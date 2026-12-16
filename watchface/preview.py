#!/usr/bin/env python3
"""按 DialConf 布局把生成资源拼成预览图，验证视觉与坐标。"""

import os
from PIL import Image

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
RES = os.path.join(BASE, "res")


def load(name):
    return Image.open(os.path.join(RES, name)).convert("RGBA")


def paste_num(img, name, text, x, y):
    """按 10 格数字图贴数字。"""
    src = load(name)
    cell_w = src.width // 10
    for i, ch in enumerate(text):
        if ch == ".":
            continue
        idx = int(ch)
        img.alpha_composite(src.crop((idx * cell_w, 0, (idx + 1) * cell_w, src.height)), (x, y))
        x += cell_w
    return x


def main():
    img = Image.open(os.path.join(RES, "bg/bg.png")).convert("RGBA")

    # 电池 85%
    img.alpha_composite(load("power/normal_8.png"), (165, 36))
    x = paste_num(img, "power_num.png", "85", 192, 40)
    img.alpha_composite(load("power_sign.png"), (x, 40))

    # 时间 23:59
    x = paste_num(img, "time.png", "23", 48, 105)
    img.alpha_composite(load("time_splt.png"), (x, 105))
    x += 38
    paste_num(img, "time.png", "59", x, 105)

    # 秒 42
    paste_num(img, "sec.png", "42", 179, 240)

    # 日期 2026.12.12
    x = paste_num(img, "date.png", "2026", 129, 300)
    img.alpha_composite(load("year_splt.png"), (x, 300))
    x += 8
    x = paste_num(img, "month_num.png", "12", x, 300)
    img.alpha_composite(load("month_splt.png"), (x, 300))
    x += 8
    paste_num(img, "day_num.png", "12", x, 300)


    # 农历 冬月初二
    lu = load("lunar.png")
    seg = lu.width // 16
    for i, idx in enumerate((13, 15, 10, 1)):
        img.alpha_composite(lu.crop((idx * seg, 0, (idx + 1) * seg, lu.height)), (157 + i * 24, 337))

    # 健康
    
    x = paste_num(img, "step_num.png", "8888", 170, 382)
    img.alpha_composite(load("step_end.png"), (x, 382))

    
    x = paste_num(img, "kcal_num.png", "320", 170, 412)
    img.alpha_composite(load("kcal_end.png"), (x, 412))

    
    km = load("km_num.png")
    cw = km.width // 10
    # 5.60
    img.alpha_composite(km.crop((5 * cw, 0, 6 * cw, km.height)), (170, 442))
    img.alpha_composite(load("km_comma.png"), (185, 442))
    img.alpha_composite(km.crop((6 * cw, 0, 7 * cw, km.height)), (193, 442))
    img.alpha_composite(km.crop((0 * cw, 0, 1 * cw, km.height)), (208, 442))
    img.alpha_composite(load("km_end.png"), (223, 442))

    img.convert("RGB").save(os.path.join(BASE, "preview.png"))
    print("预览 ->", os.path.join(BASE, "preview.png"))


if __name__ == "__main__":
    main()
