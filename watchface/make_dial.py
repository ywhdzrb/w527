#!/usr/bin/env python3
"""生成自定义表盘 DialConf.xml 并打包成可部署目录。

改造 20206 模板：只替换需要的标签，其余保持默认。
"""

import os
import re
import shutil

BASE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.join(BASE, "work")
OUT = os.path.join(BASE, "out")

DIAL_ID = "99001"

# 标签 -> 新值
VALUES = {
    "id": DIAL_ID,
    "name": "暗夜",
    "name_en": "Night",
    "dialtype": "0",
    "bg_type": "0",
    "time_hour_src": "res/time.png",
    "time_min_src": "res/time.png",
    "time_sec_src": "res/sec.png",
    "time_splt_src": "res/time_splt.png",
    "time_x": "48",
    "time_y": "105",
    "need_reset_min": "0",
    "show_sec": "1",
    "need_reset_sec": "1",
    "reset_sec_x": "179",
    "reset_sec_y": "240",
    "show_am_or_pm": "0",
    "date_src": "res/date.png",
    "date_x": "129",
    "date_y": "300",
    "date_year_splt_src": "res/year_splt.png",
    "date_month_splt_src": "res/month_splt.png",
    "date_day_splt_src": "res/day_splt.png",
    "show_year": "1",
    "year_digits_type": "0",
    "show_month": "1",
    "month_type": "0",
    "data_month_num": "res/month_num.png",
    "need_reset_month": "0",
    "show_day": "1",
    "need_reset_day": "0",
    "data_day_num": "res/day_num.png",
    "week_num_src": "res/week_num.png",
    "week_x": "256",
    "week_y": "300",
    "show_lunar": "1",
    "lunar_src": "res/lunar.png",
    "lunar_x": "157",
    "lunar_y": "337",
    "show_power": "1",
    "power_x": "165",
    "power_y": "36",
    "show_charge": "1",
    "show_power_num": "1",
    "power_num_src": "res/power_num.png",
    "power_sign_src": "res/power_sign.png",
    "power_show_type": "0",
    "power_num_x": "192",
    "power_num_y": "40",
    "show_heart": "0",
    "show_step": "1",
    "step_src": "res/step.png",
    "step_x": "140",
    "step_y": "372",
    "step_num_src": "res/step_num.png",
    "step_num_type": "0",
    "step_show_type": "0",
    "step_num_x": "170",
    "step_num_y": "382",
    "step_end_src": "res/step_end.png",
    "show_kcal": "1",
    "kcal_src": "res/kcal.png",
    "kcal_x": "140",
    "kcal_y": "400",
    "kcal_num_src": "res/kcal_num.png",
    "kcal_num_type": "0",
    "kcal_show_type": "0",
    "kcal_num_x": "170",
    "kcal_num_y": "412",
    "kcal_end_src": "res/kcal_end.png",
    "show_km": "1",
    "km_src": "res/km.png",
    "km_x": "140",
    "km_y": "428",
    "km_num_src": "res/km_num.png",
    "km_comma_src": "res/km_comma.png",
    "km_num_type": "0",
    "km_show_type": "0",
    "km_num_x": "170",
    "km_num_y": "442",
    "km_end_src": "res/km_end.png",
    "show_btn_call": "0",
    "show_btn_sms": "0",
    "show_step_progress": "0",
    "show_kcal_progress": "0",
    "show_km_progress": "0",
    "show_weather": "0",
    "show_temperature": "0",
    "show_diagram": "0",
    "support_scale": "1",
}


def main():
    with open(os.path.join(WORK, "dial_template.xml"), encoding="utf-8") as f:
        xml = f.read()

    for tag, val in VALUES.items():
        pattern = r"<%s>.*?</%s>" % (tag, tag)
        new = "<%s>%s</%s>" % (tag, val, tag)
        xml, n = re.subn(pattern, new, xml)
        if n == 0:
            print("警告：模板缺少标签", tag)
        elif n > 1:
            print("注意：标签出现多次", tag, n)

    # 输出目录
    dial_dir = os.path.join(OUT, "dial")
    if os.path.isdir(dial_dir):
        shutil.rmtree(dial_dir)
    shutil.copytree(os.path.join(OUT, "res"), os.path.join(dial_dir, "res"))
    with open(os.path.join(dial_dir, "DialConf.xml"), "w", encoding="utf-8") as f:
        f.write(xml)

    # 缩略图用预览图
    shutil.copyfile(os.path.join(OUT, "preview.png"), os.path.join(dial_dir, "thumb.png"))

    print("表盘目录 ->", dial_dir)
    for root, _, files in os.walk(dial_dir):
        print(" ", os.path.relpath(root, dial_dir), len(files), "个文件")


if __name__ == "__main__":
    main()
