// SPDX-License-Identifier: GPL-2.0-only
/*
 * DW 触摸定制节点（/sys/devices/virtual/dw-tp/device/）—— 5.10 移植版
 *
 * 与原 4.14 版的差别：
 *   1. 原版只把值存在本模块的 static 变量里，全树没有任何消费者，
 *      厂商设置 App 写进来只打印一行日志，双击手势实际不生效。
 *      这里补上 dw_hyn_register_callback()，触摸驱动注册后即可收到变更。
 *   2. store 对非法输入返回 -EINVAL（原版 return count，假装成功）。
 *   3. 去掉 buf[0] == 1 这种死代码（sysfs 传进来的是 ASCII），改用 kstrtoint。
 *   4. 状态放进 device 的 drvdata 而不是模块 static，避免将来多实例串味。
 *   5. class_create / device_create 的错误判断沿用 IS_ERR，5.10 语义一致。
 *
 * 5.10 API 核对：
 *   class_create(owner, name)      —— 签名未变
 *   device_create(cls, parent, devt, drvdata, fmt, ...) —— 未变
 *   sysfs_create_group()           —— 未变
 *   DEVICE_ATTR_RW / _RO           —— 未变
 *   本文件没有定时器、没有时间 API、没有 access_ok，属于零阻断文件。
 */

#include <linux/module.h>
#include <linux/device.h>
#include <linux/kstrtox.h>
#include <linux/slab.h>
#include <linux/mutex.h>

struct dw_hyn_state {
	int gesture_mode;
	int gesture_2click;
	struct mutex lock;
	void (*notify)(int mode, int two_click);
};

static struct class *dw_tp_class;
static struct device *dw_tp_dev;
static struct dw_hyn_state *dw_state;

/**
 * dw_hyn_register_callback - 触摸驱动注册手势开关变更回调
 * @cb: 回调，参数为 (gesture_mode, gesture_2click)；传 NULL 表示注销
 *
 * 触摸驱动在 probe 里调用一次即可。回调在内核态、持有 spinlock 上下文之外
 * 的普通进程上下文执行（sysfs write 路径），不能睡眠。
 */
void dw_hyn_register_callback(void (*cb)(int mode, int two_click))
{
	if (!dw_state)
		return;
	mutex_lock(&dw_state->lock);
	dw_state->notify = cb;
	mutex_unlock(&dw_state->lock);
}
EXPORT_SYMBOL_GPL(dw_hyn_register_callback);

int dw_hyn_get_gesture_mode(void)
{
	return dw_state ? READ_ONCE(dw_state->gesture_mode) : 0;
}
EXPORT_SYMBOL_GPL(dw_hyn_get_gesture_mode);

int dw_hyn_get_gesture_2click(void)
{
	return dw_state ? READ_ONCE(dw_state->gesture_2click) : 0;
}
EXPORT_SYMBOL_GPL(dw_hyn_get_gesture_2click);

static ssize_t hyn_gesture_mode_show(struct device *dev,
				     struct device_attribute *attr, char *buf)
{
	struct dw_hyn_state *st = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%d\n", st->gesture_mode);
}

static ssize_t hyn_gesture_mode_store(struct device *dev,
				      struct device_attribute *attr,
				      const char *buf, size_t count)
{
	struct dw_hyn_state *st = dev_get_drvdata(dev);
	int val;

	if (kstrtoint(buf, 0, &val))
		return -EINVAL;
	if (val != 0 && val != 1)
		return -EINVAL;

	mutex_lock(&st->lock);
	st->gesture_mode = val;
	if (st->notify)
		st->notify(st->gesture_mode, st->gesture_2click);
	mutex_unlock(&st->lock);

	dev_info(dev, "gesture_mode = %d\n", val);
	return count;
}
static DEVICE_ATTR_RW(hyn_gesture_mode);

static ssize_t hyn_gesture_2click_show(struct device *dev,
				       struct device_attribute *attr, char *buf)
{
	struct dw_hyn_state *st = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%d\n", st->gesture_2click);
}

static ssize_t hyn_gesture_2click_store(struct device *dev,
					struct device_attribute *attr,
					const char *buf, size_t count)
{
	struct dw_hyn_state *st = dev_get_drvdata(dev);
	int val;

	if (kstrtoint(buf, 0, &val))
		return -EINVAL;
	if (val != 0 && val != 1)
		return -EINVAL;

	mutex_lock(&st->lock);
	st->gesture_2click = val;
	if (st->notify)
		st->notify(st->gesture_mode, st->gesture_2click);
	mutex_unlock(&st->lock);

	dev_info(dev, "gesture_2click = %d\n", val);
	return count;
}
static DEVICE_ATTR_RW(hyn_gesture_2click);

static ssize_t tpname_show(struct device *dev,
			   struct device_attribute *attr, char *buf)
{
	return sysfs_emit(buf, "hyn_ts\n");
}
static DEVICE_ATTR_RO(tpname);

static struct attribute *dw_tp_attrs[] = {
	&dev_attr_hyn_gesture_mode.attr,
	&dev_attr_hyn_gesture_2click.attr,
	&dev_attr_tpname.attr,
	NULL,
};

static const struct attribute_group dw_tp_attr_group = {
	.attrs = dw_tp_attrs,
};

static int __init dw_hyn_dev_init(void)
{
	int ret;

	dw_state = kzalloc(sizeof(*dw_state), GFP_KERNEL);
	if (!dw_state)
		return -ENOMEM;
	mutex_init(&dw_state->lock);

	dw_tp_class = class_create(THIS_MODULE, "dw-tp");
	if (IS_ERR(dw_tp_class)) {
		ret = PTR_ERR(dw_tp_class);
		pr_err("dw-tp: class_create failed (%d)\n", ret);
		goto err_free;
	}

	/* drvdata 传进去，属性 show/store 直接取，不碰模块全局 */
	dw_tp_dev = device_create(dw_tp_class, NULL, 0, dw_state, "device");
	if (IS_ERR(dw_tp_dev)) {
		ret = PTR_ERR(dw_tp_dev);
		pr_err("dw-tp: device_create failed (%d)\n", ret);
		goto err_class;
	}

	ret = sysfs_create_group(&dw_tp_dev->kobj, &dw_tp_attr_group);
	if (ret) {
		pr_err("dw-tp: sysfs_create_group failed (%d)\n", ret);
		goto err_dev;
	}

	pr_info("dw-tp: device init done\n");
	return 0;

err_dev:
	device_destroy(dw_tp_class, 0);
err_class:
	class_destroy(dw_tp_class);
err_free:
	kfree(dw_state);
	dw_state = NULL;
	return ret;
}

static void __exit dw_hyn_dev_exit(void)
{
	sysfs_remove_group(&dw_tp_dev->kobj, &dw_tp_attr_group);
	device_destroy(dw_tp_class, 0);
	class_destroy(dw_tp_class);
	kfree(dw_state);
	dw_state = NULL;
}

module_init(dw_hyn_dev_init);
module_exit(dw_hyn_dev_exit);

MODULE_AUTHOR("tikva");
MODULE_DESCRIPTION("DW touch customized sysfs nodes (5.10 port)");
MODULE_LICENSE("GPL v2");
