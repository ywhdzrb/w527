# 5.10 移植工作区

> 历史记录：本目录是早期逐个搬驱动的草稿/落地文件，最终集成以 `patches/kernel-5.10.patch` 为准；当前 full28 状态见 `docs/history/qemu-log.md` 第24/25轮。

从 `~/ldwj/zdc-kernel`（4.14 展讯 BSP）搬驱动的落地文件。每个文件都是**可以直接换进 5.10 树**的完整版本，不是补丁片段。

## 已完成

| 文件 | 来源 | 说明 |
| --- | --- | --- |
| `dw_hyn.c` | `drivers/input/misc/dw_hyn.c` | 补了消费者接口、输入校验、drvdata 化，零 API 阻断 |

## dw_hyn.c 接进触摸驱动的三行改动

原版把 `gesture_mode` / `gesture_2click` 存成模块 static，**全树无人读取**，设置 App 写入后只打印日志，双击手势实际不生效。

现在 `dw_hyn.c` 导出了三个符号，触摸驱动 `hyn_core.c` 只要加三处：

```c
/* 1. 文件头声明 */
extern void dw_hyn_register_callback(void (*cb)(int mode, int two_click));
extern int  dw_hyn_get_gesture_mode(void);
extern int  dw_hyn_get_gesture_2click(void);

/* 2. 在 hyn_core.c 里加回调实现 */
static void hyn_gesture_apply(int mode, int two_click)
{
    /* 这两个字段名按当前 hyn_ts_data 实际成员改 */
    hyn_data->gesture_mode   = mode;
    hyn_data->gesture_2click = two_click;
}

/* 3. probe 末尾注册，并把当前值同步一次 */
dw_hyn_register_callback(hyn_gesture_apply);
hyn_gesture_apply(dw_hyn_get_gesture_mode(), dw_hyn_get_gesture_2click());
```

注意 `dw_hyn.c` 是独立 module，加载顺序要保证触摸驱动 probe 时它已经在。
如果两个都编进内核（`=y`），`module_init` 的先后由链接顺序决定，靠不住；
建议在 `hyn_core.c` 的 probe 里用 `request_module("dw_hyn")` 或直接把
`dw_hyn.c` 编进同一个模块。

## 下一步候选（按难度）

1. `map_user.c` —— 顺手把任意物理内存映射加上白名单，见 `docs/history/porting-4.14-to-5.10.md`
2. `as1509.c` —— 只有 `of_get_named_gpio` 需要复核
3. `da217.c` —— 已经是稳定 API，基本零改动
