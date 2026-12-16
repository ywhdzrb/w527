#!/usr/bin/env python3
"""W527 暗色自定义表盘生成器。

按 dw launcher 的 DialConf 格式生成资源：
  - res/bg/bg.png                背景 410x502
  - res/time.png                 时/分数字 10 格 + 秒数字
  - res/date.png 等             日期数字
  - res/lunar.png               农历 16 字
  - res/power/normal_N.png      电量档位电池
  - res/power/charge_N.png      充电档位电池
所有图采用 4 倍超采样后缩小，保证小字抗锯齿干净。
"""

import os
import math
from PIL import Image, ImageDraw, ImageFont

W, H = 410, 502
SS = 4  # 超采样倍数

FONT_NUM = "/usr/share/fonts/adobe-source-han-sans/SourceHanSansCN-Medium.otf"
FONT_CN = "/usr/share/fonts/adobe-source-han-sans/SourceHanSansCN-Regular.otf"
FONT_CN_BOLD = "/usr/share/fonts/adobe-source-han-sans/SourceHanSansCN-Medium.otf"

# 配色
C_TIME = (232, 232, 232, 255)
C_SEC = (130, 130, 130, 255)
C_DATE = (120, 120, 120, 255)
C_WEEK = (120, 120, 120, 255)
C_LUNAR = (135, 135, 135, 255)
C_HEALTH = (128, 128, 128, 255)
C_UNIT = (88, 88, 88, 255)
C_BATT = (180, 180, 180, 255)
C_BATT_SIGN = (110, 110, 110, 255)
C_BATT_FRAME = (70, 70, 70, 255)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")


def font(path, size):
    return ImageFont.truetype(path, size * SS)


def fit_font(path, chars, max_w, max_h, start=200):
    """在给定盒子里找最大可容纳字号。"""
    size = start
    while size > 6:
        f = font(path, size)
        tmp = ImageDraw.Draw(Image.new("L", (10, 10)))
        boxes = [tmp.textbbox((0, 0), c, font=f) for c in chars if c]
        if not boxes:
            return f, size
        w = max(b[2] - b[0] for b in boxes)
        h = max(b[3] - b[1] for b in boxes)
        if w <= max_w * SS and h <= max_h * SS:
            return f, size
        size -= 1
    return font(path, 6), 6


def draw_chars(path, text, cell_w, cell_h, fpath, color, tracking=0):
    """把每个字符画进等宽格子，水平垂直居中。"""
    im = Image.new("RGBA", (cell_w * len(text) * SS, cell_h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f, _ = fit_font(fpath, text, cell_w - tracking, cell_h - 2)
    for i, ch in enumerate(text):
        cx = i * cell_w * SS + (cell_w * SS) // 2
        cy = (cell_h * SS) // 2
        d.text((cx, cy), ch, font=f, fill=color, anchor="mm")
    im = im.resize((cell_w * len(text), cell_h), Image.LANCZOS)
    im.save(path)


def draw_bg(path):
    Image.new("RGB", (W, H), (4, 4, 5)).save(path)


def draw_colon(path, cell_w, cell_h, color):
    im = Image.new("RGBA", (cell_w * SS, cell_h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = int(cell_w * SS * 0.16)
    x = cell_w * SS // 2
    d.ellipse([x - r, int(cell_h * SS * 0.34) - r, x + r, int(cell_h * SS * 0.34) + r], fill=color)
    d.ellipse([x - r, int(cell_h * SS * 0.66) - r, x + r, int(cell_h * SS * 0.66) + r], fill=color)
    im.resize((cell_w, cell_h), Image.LANCZOS).save(path)


def draw_battery(path, idx, charging=False):
    """24x34 电池图标，idx=0..10 电量档位。"""
    w, h = 24, 34
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    s = SS
    # 外框
    d.rounded_rectangle([2 * s, 6 * s, 21 * s, 32 * s], radius=4 * s,
                        outline=C_BATT_FRAME, width=int(1.6 * s))
    # 顶部触点
    d.rounded_rectangle([9 * s, 1 * s, 14 * s, 6 * s], radius=2 * s, fill=C_BATT_FRAME)

    # 只保留低电量红色提示，其余灰白
    if idx <= 2:
        fill_col = (224, 90, 90, 255)
    else:
        fill_col = (210, 210, 210, 255)

    # 内部填充
    inner_top, inner_bot = 9 * s, 29.5 * s
    inner_h = inner_bot - inner_top
    if charging:
        # 充电时统一满格，不随轮播帧跳动
        d.rounded_rectangle([5 * s, inner_top, 18 * s, inner_bot], radius=2 * s,
                            fill=(225, 225, 225, 255))
        # 小闪电居中
        bolt = [(12.5 * s, 13 * s), (9 * s, 20 * s), (11.5 * s, 20 * s),
                (10 * s, 26 * s), (14.5 * s, 18 * s), (12 * s, 18 * s)]
        d.polygon(bolt, fill=(20, 20, 22, 255))
    elif idx > 0:
        fh = inner_h * (idx / 10.0)
        d.rounded_rectangle([5 * s, inner_bot - fh, 18 * s, inner_bot], radius=2 * s, fill=fill_col)

    im.resize((w, h), Image.LANCZOS).save(path)


def draw_icon_step(path):
    """20x20 脚印。"""
    s = SS
    im = Image.new("RGBA", (20 * s, 20 * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    col = (110, 231, 183, 220)
    d.ellipse([6 * s, 8 * s, 13 * s, 17 * s], fill=col)
    d.ellipse([3 * s, 3 * s, 6 * s, 7 * s], fill=col)
    d.ellipse([7 * s, 2 * s, 10 * s, 6 * s], fill=col)
    d.ellipse([11 * s, 3 * s, 14 * s, 7 * s], fill=col)
    im.resize((20, 20), Image.LANCZOS).save(path)


def draw_icon_kcal(path):
    """20x20 火焰。"""
    s = SS
    im = Image.new("RGBA", (20 * s, 20 * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    col = (251, 146, 60, 230)
    d.polygon([(10 * s, 1 * s), (15 * s, 9 * s), (17 * s, 14 * s),
               (14 * s, 18 * s), (6 * s, 18 * s), (3 * s, 14 * s),
               (5 * s, 9 * s), (8 * s, 12 * s), (8 * s, 6 * s)], fill=col)
    im.resize((20, 20), Image.LANCZOS).save(path)


def draw_icon_km(path):
    """20x20 定位针。"""
    s = SS
    im = Image.new("RGBA", (20 * s, 20 * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    col = (147, 197, 253, 230)
    d.ellipse([4 * s, 1 * s, 16 * s, 13 * s], fill=col)
    d.polygon([(6 * s, 10 * s), (14 * s, 10 * s), (10 * s, 19 * s)], fill=col)
    d.ellipse([7.5 * s, 4.5 * s, 12.5 * s, 9.5 * s], fill=(9, 10, 14, 255))
    im.resize((20, 20), Image.LANCZOS).save(path)


def main():
    res = os.path.join(OUT, "res")
    bgdir = os.path.join(res, "bg")
    powdir = os.path.join(res, "power")
    # 清空旧产物，避免残留已被移除的资源
    import shutil
    if os.path.isdir(res):
        shutil.rmtree(res)
    for p in (res, bgdir, powdir):
        os.makedirs(p, exist_ok=True)

    # 背景
    draw_bg(os.path.join(bgdir, "bg.png"))

    # 时间：盒 69x120，白色
    draw_chars(os.path.join(res, "time.png"), "0123456789", 69, 120, FONT_NUM, C_TIME)
    # 秒：盒 26x44，薄荷绿
    draw_chars(os.path.join(res, "sec.png"), "0123456789", 26, 44, FONT_NUM, C_SEC)
    # 冒号
    draw_colon(os.path.join(res, "time_splt.png"), 38, 120, C_TIME)

    # 日期数字 17x30 灰（日期/月/日共用同一规格）
    draw_chars(os.path.join(res, "date.png"), "0123456789", 17, 30, FONT_NUM, C_DATE)
    draw_chars(os.path.join(res, "month_num.png"), "0123456789", 17, 30, FONT_NUM, C_DATE)
    draw_chars(os.path.join(res, "day_num.png"), "0123456789", 17, 30, FONT_NUM, C_DATE)

    # 日期分隔符 "."（只生成年/月，日之后不画）
    for name in ("year_splt", "month_splt"):
        draw_chars(os.path.join(res, name + ".png"), ".", 8, 30, FONT_NUM, C_DATE)

    # 星期不显示：全透明占位图（避免 null 绘制风险）
    Image.new("RGBA", (60 * 7, 34), (0, 0, 0, 0)).save(os.path.join(res, "week_num.png"))

    # 农历 16 字 24px
    draw_chars(os.path.join(res, "lunar.png"), "一二三四五六七八九十初廿正冬腊月", 24, 24, FONT_CN, C_LUNAR)

    # 电量数字 15x28 + % 号
    draw_chars(os.path.join(res, "power_num.png"), "0123456789", 15, 28, FONT_NUM, C_BATT)
    draw_chars(os.path.join(res, "power_sign.png"), "%", 14, 28, FONT_NUM, C_BATT_SIGN)

    # 电池档位
    for i in range(11):
        draw_battery(os.path.join(powdir, "normal_%d.png" % i), i, charging=False)
        draw_battery(os.path.join(powdir, "charge_%d.png" % i), i, charging=True)

    # 健康三指标数字 15x28
    draw_chars(os.path.join(res, "step_num.png"), "0123456789", 15, 28, FONT_NUM, C_HEALTH)
    draw_chars(os.path.join(res, "kcal_num.png"), "0123456789", 15, 28, FONT_NUM, C_HEALTH)
    draw_chars(os.path.join(res, "km_num.png"), "0123456789", 15, 28, FONT_NUM, C_HEALTH)
    draw_chars(os.path.join(res, "km_comma.png"), ".", 8, 28, FONT_NUM, C_HEALTH)

    # 单位
    draw_chars(os.path.join(res, "step_end.png"), "步", 28, 28, FONT_CN, C_UNIT)
    draw_chars(os.path.join(res, "kcal_end.png"), "千卡", 27, 28, FONT_CN, C_UNIT)
    draw_chars(os.path.join(res, "km_end.png"), "公里", 27, 28, FONT_CN, C_UNIT)

    # 图标不显示：透明占位
    for name in ("step", "kcal", "km"):
        Image.new("RGBA", (20, 20), (0, 0, 0, 0)).save(os.path.join(res, name + ".png"))

    print("资源生成完毕 ->", res)
    for root, _, files in os.walk(res):
        print(" ", root, len(files), "个文件")


if __name__ == "__main__":
    main()
