# W527 自定义表盘（暗夜 99001）

> 状态（2026-12-25）：表盘方案仅在 4.14 / Android 9 日常系统验证；5.10 + Android 12 GSI
> 已真机启动过但验证暂停（设备当前运行 4.14 #104），表盘/launcher 适配仍未在 5.10 上验证。

手表：BiDeZhi CD_Watch_A / UWS6152 / Android 9 / 410x502 圆屏。
表盘框架：`com.dw.launcher`（DwLauncher3）。

## 表盘格式

### 目录结构

```text
/system/dw_config/dial/<id>/
├── DialConf.xml      表盘配置（反射解析：标签名 = ClockConfig 字段名）
├── thumb.png         预览图 410x502
├── res/
│   ├── bg/bg.png     背景 410x502
│   ├── time.png      时分数字：10 字符横排（0-9），每个字符宽 = 图宽/10
│   ├── sec.png       秒数字：同规格
│   ├── time_splt.png 时分分隔符（"："），宽度自定，高度与数字图一致
│   ├── date.png      日期数字（0-9 横排）
│   ├── month_num.png 月数字（0-9 横排）
│   ├── day_num.png   日数字（0-9 横排）
│   ├── year_splt.png / month_splt.png / day_splt.png  年月日分隔符
│   ├── week_num.png  7 组横排（周日..周六），每组宽 = 图宽/7
│   ├── lunar.png     农历 16 字：一二三四五六七八九十初廿正冬腊月
│   ├── power_num.png 电量数字（0-9 横排）
│   ├── power_sign.png 电量百分号
│   ├── power/normal_N.png  电量档位图（N=0..10）
│   ├── power/charge_N.png  充电档位图（N=0..10，充电时轮播）
│   ├── step.png / kcal.png / km.png       健康图标
│   ├── step_num.png / kcal_num.png / km_num.png  健康数字（0-9 横排）
│   ├── step_end.png / kcal_end.png / km_end.png  单位图（步/千卡/公里）
│   └── km_comma.png  路程小数点
└── en/               英文资源（可选，没有则用 res）
```

### DialConf.xml 关键字段

| 字段 | 含义 |
| --- | --- |
| `<id>` | 表盘 id，必须与目录名一致 |
| `<dialtype>` | 0 数字钟 / 1 指针 / 2 两者 |
| `<bg_type>` | 0 静态背景（res/bg/bg.png） |
| `<time_x>` `<time_y>` | 时:分起点；分钟自动接在小时+分隔符之后 |
| `<show_sec>` `<need_reset_sec>` `<reset_sec_x/y>` | 秒开关与独立位置 |
| `<date_src>` `<date_x/y>` | 日期数字图与起点 |
| `<show_year>` `<year_digits_type>` | 年开关；0=四位，1=两位 |
| `<data_month_num>` `<data_day_num>` | 月/日数字图 |
| `<week_num_src>` `<week_x/y>` | 星期图（7 组，按星期索引） |
| `<show_lunar>` `<lunar_src>` `<lunar_x/y>` | 农历 |
| `<show_power>` | 0 无 / 1 多图电量 / 2 多图+充电动画 |
| `<power_x/y>` | 电池图标位置 |
| `<show_charge>` | 1 = 充电时用 charge_N 图（轮播） |
| `<show_power_num>` `<power_num_src>` `<power_sign_src>` | 数字电量 + % |
| `<show_step/kcal/km>` 及 `_num_x/y` `_end_src` | 步数/热量/路程 |

日期绘制顺序：年 + year_splt + 月 + month_splt + 日 + day_splt，从 date_x/date_y 开始横排。

### 数据来源（launcher 加载机制）

1. `t_clock_config` 表（launcher.db）是渲染权威，字段在**首次扫描目录时**从 XML 生成。
2. 启动时 `queryAllFromAssets(0, 0)`（fromAssets=0 且 level=0）非空 → **不再扫描目录**。
3. 为空时才扫描 `/system/dw_config/dial/`，逐个 `loadConfig` + `INSERT OR REPLACE`。
4. **扫描循环是整体 try/catch：任何一个目录的 XML 解析抛异常，其后所有目录全部丢失。**
5. `watchConfig.json` 的 410x502 `watchfaceList` 决定选择器里的预置表盘列表。
6. 当前表盘 = `launcher_preference.xml` 的 `CLOCK_PREFER` + `dial_from_source`（本地=1001）。

## 暗夜表盘（99001）

设计：纯黑渐变背景 + 中心青绿光雾；大号时分 69x120/字；绿色秒 26x44/字；
灰色日期 17x30/字；7 组星期 60px/组；农历 24px/字；健康三行 15x28/字；
电池 24x34（充电绿底白闪电、档位红/琥珀/绿）。

| 元素 | 位置 |
| --- | --- |
| 电池 + 数字 | power (165,36)，数字 (192,40) |
| 时间 | (48,100)，2 位 + 冒号 38 + 2 位 = 314 宽 |
| 秒 | (179,228) |
| 日期 | (96,300)，年+点+月+点+日 = 148 宽 |
| 星期 | (256,300) 单组 |
| 农历 | (157,337) 4 字居中 |
| 步数/热量/路程 | y=368/396/424，数字 x=168 |

### 生成与部署

```bash
cd ~/ldwj/w527/tools/watchface
python3 gen.py        # 生成图片资源到 out/res
python3 preview.py    # 合成预览 out/preview.png
python3 make_dial.py  # 生成 out/dial/DialConf.xml + thumb.png
bash deploy.sh        # 推送并重启 launcher
```

### 修改布局/开关后必须同步数据库

渲染读 DB 行，不读 XML。改了 XML 后两种方式二选一：

- 懒人法：清空 `t_clock_config` 后重启（`deploy.sh --rescan`），launcher 重扫目录重建全部行。
- 精细法：手工 `UPDATE` 99001 行对应字段（需要 sqlite3 和 DB 推送）。

### 部署脚本用法

```bash
bash deploy.sh            # 只更新资源（不改 DB）
bash deploy.sh --rescan   # 清空表触发重扫（改了 XML 配置后）
```

## 坑

- **20140（福蛇相伴）的 DialConf.xml 会让扫描中断**：已移到 `/data/local/tmp/dial20140_bak`。
  不要放回 `/system/dw_config/dial/`，否则清空数据库时 99001 会加载失败。
- **`CLOCK_PREFER` 的写入顺序**：必须先写 pref 再 `am force-stop com.dw.launcher`。
  反了会被旧进程的内存缓存覆盖。
- **日期末尾多余的 "."**：`day_splt.png` 存在就会被画，不需要就删掉文件。
- **数字图宽度规则**：图宽必须是字符数整数倍，每个字符等宽居中。
- **/system 只读**：每次写文件前 `mount -o rw,remount /`，写后 `restorecon`。
- **改图后 launcher 有 Bitmap 缓存**：改资源必须 force-stop（或重启）才生效。
- **DB 里 `date_day_splt_src` 等字段是路径**：资源文件缺失时 loadDrawable 返回 null，不绘制（不会崩）。

## 文件

- `gen.py` 资源生成器（PIL，4 倍超采样）
- `preview.py` 预览合成
- `make_dial.py` XML 生成（20206 模板替换字段）
- `deploy.sh` 部署脚本
- `out/` 生成产物
- `work/` 逆向分析产物（DialConf 模板、反编译源码、launcher.db 备份等）
