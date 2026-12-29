#include <linux/module.h>
#include <linux/of_device.h>
#include <linux/of_address.h>
#include <linux/of_gpio.h>
#include <linux/kernel.h>
#include <linux/init.h>
#include <linux/slab.h>
#include <linux/jiffies.h>
#include <linux/i2c.h>
#include <linux/i2c-dev.h>
#include <linux/miscdevice.h>
#include <linux/mutex.h>
#include <linux/mm.h>
#include <linux/fs.h>
#include <linux/delay.h>
#include <linux/sysctl.h>
#include <linux/regulator/consumer.h>
#include <linux/input.h>
#include <linux/regmap.h>
#include <asm/uaccess.h>
#include <linux/device.h>
#include <linux/gpio.h>
#include <linux/err.h>
#include <linux/errno.h>
#include <linux/input-polldev.h>
#include <linux/workqueue.h>
#include <linux/irq.h>
#include <linux/interrupt.h>
#include <linux/wakelock.h>
#include <linux/hrtimer.h>
#include <linux/kthread.h>
#include <linux/sched/rt.h>
#include "och1973.h"

static struct och1973_data *t_och1973 = NULL;

static int och1973_i2c_read(uint8_t reg, uint8_t len, uint8_t *data)
{
	int err;

	err = i2c_smbus_read_i2c_block_data(t_och1973->client, reg, len, data);
	if (err < 0) {
		OCH_ERR("%s: i2c_smbus_read_i2c_block_data failed.", __func__);
		return err;
	}

	return 0;
}

static int och1973_i2c_write(uint8_t reg, uint8_t len, uint8_t *data)
{
	int err;

	err = i2c_smbus_write_i2c_block_data(t_och1973->client, reg, len, data);
	if (err < 0) {
		OCH_ERR("%s: i2c_smbus_read_i2c_block_data failed.", __func__);
		return err;
	}

	return 0;
}

static void och1973_powerdown_mode(void)
{
	uint8_t data_temp,now_value;

	OCH_INFO("%s\n",__func__);
	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &now_value);
	data_temp = (now_value & 0xF0) | 0x00;
	data_temp |= OCH1973_VALUE_STANDBY_MODE;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);
}

static void och1973_measurement_mode(uint8_t mode)
{
	uint8_t data_temp,now_value;

	OCH_INFO("%s\n",__func__);
	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &now_value);
	data_temp = (now_value & 0xF0) | 0x00;
	data_temp |= mode;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);
}

static void och1973_set_sdr_mode(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit6) | bit6;
	else
		dataTemp = nowValue & ~bit6;

	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &dataTemp);
}

static void och1973_set_smr_mode(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit5) | bit5;
	else
		dataTemp = nowValue & ~bit5;

	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &dataTemp);
}

static void och1973_set_angle_mode(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit7) | bit7;
	else
		dataTemp = nowValue & ~bit7;

	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &dataTemp);
}

static void och1973_en_burst(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit6) | bit6;
	else
		dataTemp = nowValue & ~bit6;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_swbutt(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit5) | bit5;
	else
		dataTemp = nowValue & ~bit5;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_burstod(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit4) | bit4;
	else
		dataTemp = nowValue & ~bit4;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_swa1(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit3) | bit3;
	else
		dataTemp = nowValue & ~bit3;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_butt(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit2) | bit2;
	else
		dataTemp = nowValue & ~bit2;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_odint(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit1) | bit1;
	else
		dataTemp = nowValue & ~bit1;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_errz(bool flage)
{
	uint8_t dataTemp,nowValue;
	och1973_i2c_read(OCH1973_REG_CNTL1, 1, &nowValue);

	if(flage)
		dataTemp = (nowValue & ~bit0) | bit0;
	else
		dataTemp = nowValue & ~bit0;

	och1973_i2c_write(OCH1973_REG_CNTL1, 1, &dataTemp);
}

static void och1973_en_errxy(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit7) | bit7;
	else
		now_value[1] = now_value[1] & ~bit7;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swx1(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit1) | bit1;
	else
		now_value[1] = now_value[1] & ~bit1;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swx2(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit2) | bit2;
	else
		now_value[1] = now_value[1] & ~bit2;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swy1(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit3) | bit3;
	else
		now_value[1] = now_value[1] & ~bit3;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swy2(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit4) | bit4;
	else
		now_value[1] = now_value[1] & ~bit4;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swz1(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit5) | bit5;
	else
		now_value[1] = now_value[1] & ~bit5;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_swz2(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit6) | bit6;
	else
		now_value[1] = now_value[1] & ~bit6;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_drdy(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[1] = (now_value[1] & ~bit0) | bit0;
	else
		now_value[1] = now_value[1] & ~bit0;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_en_erradc(bool flage)
{
	uint8_t now_value[2];

	och1973_i2c_read(OCH1973_REG_CNTL1, 2, now_value);
	if(flage)
		now_value[0] = (now_value[0] & ~bit7) | bit7;
	else
		now_value[0] = now_value[0] & ~bit7;

	och1973_i2c_write(OCH1973_REG_CNTL1, 2, now_value);
}

static void och1973_reset(void)
{
	uint8_t dataTemp = bit0;

	och1973_i2c_write(OCH1973_REG_SRST, 1, &dataTemp);
	mdelay(50);
}

static uint8_t och1973_check_drdy(void)
{
	uint8_t drdy_flag[2];

	och1973_i2c_read(OCH1973_REG_STATUS1, 2, drdy_flag);

	return ((drdy_flag[1] & bit0) == bit0);	
}

static void och1973_set_threshold_x1(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_X1, 4, value);
}

static void och1973_set_threshold_x2(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_X2, 4, value);
}

static void och1973_set_threshold_y1(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_Y1, 4, value);
}

static void och1973_set_threshold_y2(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_Y2, 4, value);
}

static void och1973_set_threshold_z1(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_Z1, 4, value);
}

static void och1973_set_threshold_z2(uint8_t *value)
{
	och1973_i2c_write(OCH1973_REG_THRE_Z2, 4, value);
}

static void och1973_get_x_data(void)
{
	uint8_t och1973_x_data_array[4] = {0};

	och1973_i2c_read(OCH1973_REG_DATAX, 4, och1973_x_data_array);
	t_och1973->x_data = (int16_t)(((uint16_t)och1973_x_data_array[2]<<8) | (uint16_t)och1973_x_data_array[3]);

}

static void och1973_get_y_data(void)
{
	uint8_t och1973_y_data_array[4] = {0};

	och1973_i2c_read(OCH1973_REG_DATAY, 4, och1973_y_data_array);
	t_och1973->y_data = (int16_t)(((uint16_t)och1973_y_data_array[2]<<8) | (uint16_t)och1973_y_data_array[3]);

}

static void och1973_get_z_data(void)
{
	uint8_t och1973_z_data_array[4] = {0};

	och1973_i2c_read(OCH1973_REG_DATAZ, 4, och1973_z_data_array);
	t_och1973->z_data = (int16_t)(((uint16_t)och1973_z_data_array[2]<<8) | (uint16_t)och1973_z_data_array[3]);
}

static void och1973_get_xy_data(void)
{
	uint8_t och1973_xy_data_array[6] = {0};

	och1973_i2c_read(OCH1973_REG_DATAX_Y, 6, och1973_xy_data_array);
	t_och1973->x_data = (int16_t)(((uint16_t)och1973_xy_data_array[4]<<8) | (uint16_t)och1973_xy_data_array[5]);
	t_och1973->y_data = (int16_t)(((uint16_t)och1973_xy_data_array[2]<<8) | (uint16_t)och1973_xy_data_array[3]);

}

static void och1973_get_xz_data(void)
{
	uint8_t och1973_xz_data_array[6] = {0};

	och1973_i2c_read(OCH1973_REG_DATAX_Z, 6, och1973_xz_data_array);
	t_och1973->x_data = (int16_t)(((uint16_t)och1973_xz_data_array[4]<<8) | (uint16_t)och1973_xz_data_array[5]);
	t_och1973->z_data = (int16_t)(((uint16_t)och1973_xz_data_array[2]<<8) | (uint16_t)och1973_xz_data_array[3]);

}

static void och1973_get_yz_data(void)
{
	uint8_t och1973_yz_data_array[6] = {0};

	och1973_i2c_read(OCH1973_REG_DATAY_Z, 6, och1973_yz_data_array);
	t_och1973->y_data = (int16_t)(((uint16_t)och1973_yz_data_array[4]<<8) | (uint16_t)och1973_yz_data_array[5]);
	t_och1973->z_data = (int16_t)(((uint16_t)och1973_yz_data_array[2]<<8) | (uint16_t)och1973_yz_data_array[3]);

}

static void och1973_get_xyz_data(void)
{
	uint8_t och1973_xyz_data_array[8] = {0};

	och1973_i2c_read(OCH1973_REG_DATAX_Y_Z, 8, och1973_xyz_data_array);
	t_och1973->x_data = (int16_t)(((uint16_t)och1973_xyz_data_array[6]<<8) | (uint16_t)och1973_xyz_data_array[7]);
	t_och1973->y_data = (int16_t)(((uint16_t)och1973_xyz_data_array[4]<<8) | (uint16_t)och1973_xyz_data_array[5]);
	t_och1973->z_data = (int16_t)(((uint16_t)och1973_xyz_data_array[2]<<8) | (uint16_t)och1973_xyz_data_array[3]);

}

static void och1973_get_angle(void)
{
	uint8_t och1973_angle[3] = {0};

	och1973_i2c_read(OCH1973_REG_DATAXH, 3, och1973_angle);
}

static void och1973_en_open_axis(bool flage)
{
	if(strcmp(t_och1973->open_axis, "x1") == 0){
		och1973_en_swx1(flage);
	}else if(strcmp(t_och1973->open_axis, "y1") == 0){
		och1973_en_swy1(flage);
	}else if(strcmp(t_och1973->open_axis, "z1") == 0){
		och1973_en_swz1(flage);
	}
}

static void och1973_en_rotate_axis(bool flage)
{
	if(strcmp(t_och1973->rotate_axis, "x2") == 0){
		och1973_en_swx2(flage);
	}else if(strcmp(t_och1973->rotate_axis, "y2") == 0){
		och1973_en_swy2(flage);
	}else if(strcmp(t_och1973->rotate_axis, "z2") == 0){
		och1973_en_swz2(flage);
	}
}

static void och1973_set_open_axis_threshold(void)
{
	uint8_t value[4] = {0};

	value[0] = (uint8_t)(((uint16_t)t_och1973->open_bop >> 8) & 0xff);
	value[1] = (uint8_t)(((uint16_t)t_och1973->open_bop) & 0xff);
	value[2] = (uint8_t)(((uint16_t)t_och1973->open_brp >> 8) & 0xff);
	value[3] = (uint8_t)(((uint16_t)t_och1973->open_brp) & 0xff);
	OCH_INFO("%s: open_bop:%d open_brp:%d\n", __func__, t_och1973->open_bop, t_och1973->open_brp);

	if(strcmp(t_och1973->open_axis, "x1") == 0){
		och1973_set_threshold_x1(value);
	}else if(strcmp(t_och1973->open_axis, "y1") == 0){
		och1973_set_threshold_y1(value);
	}else if(strcmp(t_och1973->open_axis, "z1") == 0){
		och1973_set_threshold_z1(value);
	}
}

static void och1973_set_rotate_axis_threshold(void)
{
	uint8_t value[4] = {0};

	value[0] = (uint8_t)(((uint16_t)t_och1973->rotate_bop >> 8) & 0xff);
	value[1] = (uint8_t)(((uint16_t)t_och1973->rotate_bop) & 0xff);
	value[2] = (uint8_t)(((uint16_t)t_och1973->rotate_brp >> 8) & 0xff);
	value[3] = (uint8_t)(((uint16_t)t_och1973->rotate_brp) & 0xff);
	OCH_INFO("%s: rotate_bop:%d rotate_brp:%d\n", __func__, t_och1973->rotate_bop, t_och1973->rotate_brp);

	if(strcmp(t_och1973->rotate_axis, "x2") == 0){
		och1973_set_threshold_x2(value);
	}else if(strcmp(t_och1973->rotate_axis, "y2") == 0){
		och1973_set_threshold_y2(value);
	}else if(strcmp(t_och1973->rotate_axis, "z2") == 0){
		och1973_set_threshold_z2(value);
	}
}

static void och1973_init(struct och1973_data *och1973)
{
	uint8_t data_temp,now_value;

	och1973_reset();

	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &now_value);
	data_temp = (now_value & 0xF0) | 0x00;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);
	data_temp |= OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);

	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &now_value);
	data_temp = now_value & ~bit4;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);

	och1973_i2c_read(OCH1973_REG_CNTL2, 1, &now_value);
	data_temp = (now_value & ~bit5) | bit5;
	och1973_i2c_write(OCH1973_REG_CNTL2, 1, &data_temp);

	och1973_en_swx1(false);
	och1973_en_swx2(false);
	och1973_en_swy1(false);
	och1973_en_swy2(false);
	och1973_en_swz1(false);
	och1973_en_swz2(false);
	och1973_en_odint(true);
	och1973_en_drdy(false);
	och1973_en_burst(false);
	och1973_en_swbutt(false);
	och1973_en_burstod(false);
	och1973_en_swa1(false);
	och1973_en_butt(false);
	och1973_en_errz(false);
	och1973_en_errxy(false);
	och1973_en_erradc(false);
	och1973_set_sdr_mode(false);
	och1973_set_smr_mode(false);
	och1973_set_angle_mode(false);
	och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
	och1973_set_open_axis_threshold();
	och1973_set_rotate_axis_threshold();
}

static void och1973_work_func(struct work_struct *work)
{
	struct och1973_data *och1973 = container_of((struct delayed_work *)work, struct och1973_data, work);

	if(och1973_check_drdy()==1){//data is ready
		och1973_get_xyz_data();
		input_report_rel(och1973->input, REL_X, och1973->x_data);
		input_report_rel(och1973->input, REL_Y, och1973->y_data); 
		input_report_rel(och1973->input, REL_Z, och1973->z_data);
		input_sync(och1973->input);
		OCH_INFO("%s start  ###############\n", __func__);
		OCH_INFO("Xdata: %d \n", och1973->x_data);
		OCH_INFO("Ydata: %d \n", och1973->y_data);
		OCH_INFO("Zdata: %d \n", och1973->z_data);
		OCH_INFO("%s end  #################\n", __func__);
	}

	schedule_delayed_work(&och1973->work, msecs_to_jiffies(och1973->delay));
}

static void och1973_irq_work_fun(struct work_struct *work)
{
	int16_t open_data = 0;
	int16_t rotate_data = 0;
	int16_t control_data = 0;
	unsigned int trigger = irqd_get_trigger_type(irq_get_irq_data(t_och1973->irq_number));

	mutex_lock(&t_och1973->irq_mutex);

	if (device_may_wakeup(&t_och1973->client->dev)) {
		pm_relax(&t_och1973->client->dev);
	}
	OCH_INFO("%s start  @@@@@@@@@@@@@@@@@@@\n", __func__);
	OCH_INFO("Xdata: %d \n", t_och1973->x_data);
	OCH_INFO("Ydata: %d \n", t_och1973->y_data);
	OCH_INFO("Zdata: %d \n", t_och1973->z_data);
	OCH_INFO("%s end  @@@@@@@@@@@@@@@@@@@@\n", __func__);

	if(strcmp(t_och1973->open_axis, "x1") == 0){
		open_data = t_och1973->x_data;
	}else if(strcmp(t_och1973->open_axis, "y1") == 0){
		open_data = t_och1973->y_data;
	}else if(strcmp(t_och1973->open_axis, "z1") == 0){
		open_data = t_och1973->z_data;
	}

	if(strcmp(t_och1973->rotate_axis, "x2") == 0){
		rotate_data = t_och1973->x_data;
	}else if(strcmp(t_och1973->rotate_axis, "y2") == 0){
		rotate_data = t_och1973->y_data;
	}else if(strcmp(t_och1973->rotate_axis, "z2") == 0){
		rotate_data = t_och1973->z_data;
	}

	if(strcmp(t_och1973->control_axis, "x") == 0){
		control_data = t_och1973->x_data;
	}else if(strcmp(t_och1973->control_axis, "y") == 0){
		control_data = t_och1973->y_data;
	}else if(strcmp(t_och1973->control_axis, "z") == 0){
		control_data = t_och1973->z_data;
	}

	if((rotate_data < t_och1973->rotate_bop) && (open_data < t_och1973->open_brp)){
		if(control_data > t_och1973->control_data){
			input_report_key(t_och1973->input, t_och1973->front, 1);
			input_report_key(t_och1973->input, t_och1973->front, 0);
		}else {
			input_report_key(t_och1973->input, t_och1973->back, 1);
			input_report_key(t_och1973->input, t_och1973->back, 0);
		}
		input_sync(t_och1973->input);
	}else if((open_data < t_och1973->open_brp) && (rotate_data > t_och1973->rotate_brp)){
		//och1973_en_rotate_axis(true);
		if((t_och1973->wakeup)&&(t_och1973->open_flage)){
			t_och1973->open_flage = false;
			input_report_key(t_och1973->input, t_och1973->open, 1);
			input_report_key(t_och1973->input, t_och1973->open, 0);
			input_sync(t_och1973->input);
		}
	}else if ((open_data > t_och1973->open_bop)){
		//och1973_en_rotate_axis(false);
		if(t_och1973->wakeup){
			t_och1973->open_flage = true;
			input_report_key(t_och1973->input, t_och1973->close, 1);
			input_report_key(t_och1973->input, t_och1973->close, 0);
			input_sync(t_och1973->input);
			if(t_och1973->normal_mode){
				input_report_key(t_och1973->input, t_och1973->back, 1);
				input_report_key(t_och1973->input, t_och1973->back, 0);
				input_sync(t_och1973->input);
			}
		}
	}

	if(gpio_get_value(t_och1973->irq_gpio)){
		trigger &= ~IRQF_TRIGGER_HIGH;
		trigger |= IRQF_TRIGGER_LOW;
	} else {
		trigger &= ~IRQF_TRIGGER_LOW;
		trigger |= IRQF_TRIGGER_HIGH;
	}
	irq_set_irq_type(t_och1973->irq_number, trigger | IRQF_ONESHOT);
	enable_irq(t_och1973->irq_number);

	mutex_unlock(&t_och1973->irq_mutex);
}

static irqreturn_t och1973_handle_fun(int irq, void *desc)
{
	disable_irq_nosync(irq);
	wake_lock_timeout(&t_och1973->time_lock,5*HZ);
	if (device_may_wakeup(&t_och1973->client->dev)) {
		pm_stay_awake(&t_och1973->client->dev);
	}
	
	och1973_get_xyz_data();
	och1973_get_angle();
	schedule_work(&t_och1973->irq_work);

	return IRQ_HANDLED;
}

static ssize_t och1973_enable_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	return sprintf(buf, "%d\n", t_och1973->enable);
}

static ssize_t och1973_enable_store(struct device *dev,
		struct device_attribute *attr,
		const char *buf, size_t count)
{
	unsigned int enable = simple_strtoul(buf, NULL, 10);

	OCH_INFO("#######enable=%d\n", enable);
	if (enable == 1){
		t_och1973->wakeup = true;
		device_init_wakeup(&t_och1973->client->dev, true);
		och1973_en_open_axis(true);
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
	}else if(enable == 2){
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
		schedule_delayed_work(&t_och1973->work, msecs_to_jiffies(t_och1973->delay));
	}else if(enable == 3){
		och1973_en_open_axis(true);
		schedule_delayed_work(&t_och1973->work, msecs_to_jiffies(t_och1973->delay));
	}else if(enable == 4){
		t_och1973->normal_mode = false;
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_6_500HZ);
	}else if(enable == 5){
		t_och1973->normal_mode = true;
		if(t_och1973->wakeup)
			och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
		else
			och1973_powerdown_mode();
	}else{
		t_och1973->wakeup = false;
		device_init_wakeup(&t_och1973->client->dev, false);
		och1973_en_open_axis(false);
		och1973_powerdown_mode();
		cancel_delayed_work_sync(&t_och1973->work);
	}
	t_och1973->enable = enable;

	return count;
}

static ssize_t och1973_wakeup_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	return sprintf(buf, "%s\n", t_och1973->wakeup ? "true" : "false");
}

static ssize_t och1973_wakeup_store(struct device *dev,
		struct device_attribute *attr,
		const char *buf, size_t count)
{
	unsigned int wakeup = simple_strtoul(buf, NULL, 10);

	OCH_INFO("#######wakeup=%d\n", wakeup);
	if (wakeup == 1){
		t_och1973->wakeup = true;
	}else{
		t_och1973->wakeup = false;
	}
	device_init_wakeup(&t_och1973->client->dev, t_och1973->wakeup);

	return count;
}

static ssize_t show_chipinfo_value(struct device *dev,
		struct device_attribute *attr, char *buf){

		return sprintf(buf, "och1973");
}

static ssize_t och1973_thresholdx1_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_X1, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdx1_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_x1(threshold);
	}

	return count;
}

static ssize_t och1973_thresholdx2_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_X2, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdx2_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = (uint16_t)simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_x2(threshold);
	}

	return count;
}

static ssize_t och1973_thresholdy1_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_Y1, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdy1_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = (uint16_t)simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_y1(threshold);
	}

	return count;
}

static ssize_t och1973_thresholdy2_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_Y2, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdy2_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = (uint16_t)simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_y2(threshold);
	}

	return count;
}

static ssize_t och1973_thresholdz1_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_Z1, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdz1_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = (uint16_t)simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_z1(threshold);
	}

	return count;
}

static ssize_t och1973_thresholdz2_show(struct device *dev,
		struct device_attribute *attr, char *buf)
{
	uint8_t threshold[4];

	och1973_i2c_read(OCH1973_REG_THRE_Z2, 4, threshold);

	return sprintf(buf, "BOP:%d\nBRP:%d\n", (int16_t)(((uint16_t)threshold[0]<<8) | (uint16_t)threshold[1]), (int16_t)(((uint16_t)threshold[2]<<8) | (uint16_t)threshold[3]));
}

static ssize_t och1973_thresholdz2_store(struct device *dev,
		struct device_attribute *attr, const char *buf, size_t count)
{
	int i, j;
	uint8_t threshold[4];
	uint8_t bop_buf[100] = {0};
	uint8_t brp_buf[100] = {0};
	uint16_t bop_data = 0;
	uint16_t brp_data = 0;

	for(i = 0; i<100; i++){
		if(buf[i] == '\n'){
			memcpy(brp_buf, buf + j + 1, i-j);
			brp_data = (uint16_t)simple_strtol(brp_buf, NULL, 10);
			OCH_INFO("%s brp_data:%d\n", __func__, (int16_t)brp_data);
			break;
		}
		if(buf[i] == ' '){
			j = i;
			memcpy(bop_buf, buf, i);
			bop_data = (uint16_t)simple_strtol(bop_buf, NULL, 10);
			OCH_INFO("%s bop_data:%d\n", __func__, (int16_t)bop_data);
		}
	}
	if((0 < bop_data) && (bop_data < 0xffff) && (0 < brp_data) && (brp_data < 0xffff)){
		threshold[0] = (uint8_t)((bop_data & 0xff00) >> 8);
		threshold[1] = (uint8_t)(bop_data & 0xff);
		threshold[2] = (uint8_t)((brp_data & 0xff00) >> 8);
		threshold[3] = (uint8_t)(brp_data & 0xff);
		och1973_set_threshold_z2(threshold);
	}

	return count;
}

static DEVICE_ATTR(enable,		0644, och1973_enable_show, och1973_enable_store);
static DEVICE_ATTR(wakeup,		0644, och1973_wakeup_show, och1973_wakeup_store);
static DEVICE_ATTR(chipinfo,	0644, show_chipinfo_value, NULL);
static DEVICE_ATTR(thresholdx1,	0644, och1973_thresholdx1_show, och1973_thresholdx1_store);
static DEVICE_ATTR(thresholdx2,	0644, och1973_thresholdx2_show, och1973_thresholdx2_store);
static DEVICE_ATTR(thresholdy1,	0644, och1973_thresholdy1_show, och1973_thresholdy1_store);
static DEVICE_ATTR(thresholdy2,	0644, och1973_thresholdy2_show, och1973_thresholdy2_store);
static DEVICE_ATTR(thresholdz1,	0644, och1973_thresholdz1_show, och1973_thresholdz1_store);
static DEVICE_ATTR(thresholdz2,	0644, och1973_thresholdz2_show, och1973_thresholdz2_store);

static struct attribute *och1973_attributes[] = {
	&dev_attr_enable.attr,
	&dev_attr_wakeup.attr,
	&dev_attr_chipinfo.attr,
	&dev_attr_thresholdx1.attr,
	&dev_attr_thresholdx2.attr,
	&dev_attr_thresholdy1.attr,
	&dev_attr_thresholdy2.attr,
	&dev_attr_thresholdz1.attr,
	&dev_attr_thresholdz2.attr,
	NULL
};

static struct attribute_group och1973_attribute_grout = {
	.attrs = och1973_attributes
};

static int check_chip_id(struct och1973_data *och1973)
{
	uint8_t chip_id[2];

	och1973_i2c_read(OCH1973_REG_WIA, 2, chip_id);
	
	OCH_INFO("%s chip_id0: 0x%x chip_id1: 0x%x\n", __func__, chip_id[0], chip_id[1]);
	
	if ((chip_id[0] == 0x48)&&(chip_id[1] == 0xC0))
		return 0;
	else
		return -EIO;
}

#ifdef CONFIG_OF
static int och1973_parse_dt(struct och1973_data *och1973)
{
	unsigned int temp;
	const char *thr_buf;
	struct device_node *np = och1973->client->dev.of_node;

	if(of_property_read_string(np, "control-axis", &och1973->control_axis)){
		OCH_ERR("%s: Rotate axis is not set\n", __func__);
		return -1;
	}
	if(of_property_read_u32(np, "control-data", &temp))
		och1973->control_data = 0;
	else
		och1973->control_data = (int16_t)temp;

	OCH_INFO("%s: Control axis is %s\n", __func__, och1973->control_axis);
	OCH_INFO("%s: Control data is %d\n", __func__, och1973->control_data);

	if(of_property_read_string(np, "open-axis", &och1973->open_axis)){
		OCH_ERR("%s: Open axis is not set\n", __func__);
		return -1;
	}
	if(of_property_read_string(np, "rotate-axis", &och1973->rotate_axis)){
		OCH_ERR("%s: Rotate axis is not set\n", __func__);
		return -1;
	}
	OCH_INFO("%s: Open axis is %s\n", __func__, och1973->open_axis);
	OCH_INFO("%s: Rotate axis is %s\n", __func__, och1973->rotate_axis);

	if(of_property_read_string(np, "open-bop", &thr_buf)){
		OCH_ERR("%s: Get Open BOP is failed\n", __func__);
		return -1;
	}else{
		och1973->open_bop = (int16_t)simple_strtol(thr_buf, NULL, 10);
	}
	if(of_property_read_string(np, "open-brp", &thr_buf)){
		OCH_ERR("%s: Get Open BOP is failed\n", __func__);
		return -1;
	}else{
		och1973->open_brp = (int16_t)simple_strtol(thr_buf, NULL, 10);
	}

	if(of_property_read_string(np, "rotate-bop", &thr_buf)){
		OCH_ERR("%s: Get Rotate BOP is failed\n", __func__);
		return -1;
	}else{
		och1973->rotate_bop = (int16_t)simple_strtol(thr_buf, NULL, 10);
	}
	if(of_property_read_string(np, "rotate-brp", &thr_buf)){
		OCH_ERR("%s: Get Rotate BRP is failed\n", __func__);
		return -1;
	}else{
		och1973->rotate_brp = (int16_t)simple_strtol(thr_buf, NULL, 10);
	}

	OCH_INFO("%s: Open threshold is bop:%d brp:%d\n", __func__, och1973->open_bop, och1973->open_brp);
	OCH_INFO("%s: Rotate threshold is bop:%d brp:%d\n", __func__, och1973->rotate_bop, och1973->rotate_brp);

	och1973->irq_gpio = of_get_named_gpio(np, "irq-gpio", 0);
	if(gpio_is_valid(och1973->irq_gpio)){
		gpio_request(och1973->irq_gpio, "och1973-irq");
		gpio_direction_input(och1973->irq_gpio);
	}else{
		OCH_ERR("%s: irq-gpio not find !!!\n", __func__);
		return -1;
	}

	if(of_property_read_u32(np, "linux,open", &temp))
		och1973->open = KEY_F8;
	else
		och1973->open = temp;

	if(of_property_read_u32(np, "linux,close", &temp))
		och1973->close = KEY_F1;
	else
		och1973->close = temp;

	if(of_property_read_u32(np, "linux,back", &temp))
		och1973->back = KEY_F2;
	else
		och1973->back = temp;

	if(of_property_read_u32(np, "linux,front", &temp))
		och1973->front = KEY_F3;
	else
		och1973->front = temp;

	OCH_INFO("%s: Kopen:%d Kclose:%d  Kback:%d  Kfront:%d\n", __func__, och1973->open, och1973->close, och1973->back, och1973->front);

	return 0;
}
#endif

static int och1973_input_init(struct och1973_data *och1973)
{
	struct input_dev *dev = NULL;
	int err = -1;

	OCH_INFO("%s start\n", __func__);
	dev = input_allocate_device();
	if (!dev) {
		OCH_ERR("%s: can't allocate device!\n", __func__);
		return -ENOMEM;
	}

	dev->name = OCH1973_INPUT_NAME;
	dev->id.bustype = BUS_I2C;
	dev->evbit[0] = BIT_MASK(EV_REL);
	dev->relbit[0] = BIT_MASK(REL_X) | BIT_MASK(REL_Y) | BIT_MASK(REL_Z) | BIT_MASK(REL_MISC);
	__set_bit(KEY_F2, dev->keybit);
	__set_bit(KEY_F3, dev->keybit);
	__set_bit(KEY_F1, dev->keybit);
	__set_bit(KEY_F8, dev->keybit);
	__set_bit(och1973->close, dev->keybit);
	__set_bit(och1973->open, dev->keybit);
	__set_bit(och1973->back, dev->keybit);
	__set_bit(och1973->front, dev->keybit);
	set_bit(EV_KEY, dev->evbit);

	input_set_drvdata(dev, och1973);

	err = input_register_device(dev);	
	if (err < 0) {
		OCH_ERR("%s: can't register device!\n", __func__);
		input_free_device(dev);
		return err;
	}
	och1973->input = dev;

	OCH_INFO("%s successful\n", __func__);
	return 0;
}

static void och1973_input_deinit(struct och1973_data *och1973)
{
	struct input_dev *dev = och1973->input;

	OCH_INFO("%s \n", __func__);
	input_unregister_device(dev);	
	//input_free_device(dev);
}

static int och1973_open(struct inode *inode, struct file *file)
{
	int err = -1;

	err = nonseekable_open(inode, file);
	if (err < 0){
		OCH_ERR("%s: open fail!\n", __func__);
		return err;
	}

	return 0;
}

static int och1973_release(struct inode *inode, struct file *file)
{
	file->private_data = NULL;

	return 0;
}

static ssize_t och1973_read(struct file *file, char __user *user_buf, size_t count, loff_t *ppos)
{
	return count;
}
static ssize_t och1973_write(struct file *file, const char __user *userbuf, size_t count, loff_t *ppos)  
{
	char buf[10] = {0};

	copy_from_user(buf, userbuf, count);
	OCH_INFO("%s buf: %s\n", __func__, buf);
	if(strcmp(buf, "open") == 0){
		och1973_en_rotate_axis(true);
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_6_500HZ);
	}else if(strcmp(buf, "close") == 0){
		och1973_en_rotate_axis(false);
		if(t_och1973->wakeup)
			och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
		else
			och1973_powerdown_mode();
	}

	return count;
}

static int och1973_fasync(int fd, struct file *file, int on){
	OCH_ERR("%s\n", __func__);
    return fasync_helper(fd, file, on, &(t_och1973->och1973_async));
}

static const struct file_operations och1973_misc_fops = {
	.owner = THIS_MODULE,
	.open = och1973_open,
	.read = och1973_read, 
	.write = och1973_write, 
	.release = och1973_release,
	.fasync = och1973_fasync,

};

static struct miscdevice och1973_device = {
	.minor = MISC_DYNAMIC_MINOR,
	.name = "och1970",
	.fops = &och1973_misc_fops,
};

static int och1973_i2c_probe(struct i2c_client *client, const struct i2c_device_id *id)
{
	int err = -1;
	unsigned long irqflags;
	struct och1973_data *och1973 = NULL;

	OCH_INFO("%s start\n", __func__);

	/* check i2c function */
	if (!i2c_check_functionality(client->adapter, I2C_FUNC_I2C)) {
		OCH_ERR("%s: i2c function not support!\n", __func__);
		err = -ENODEV;
		goto exit;
	}
	/* setup private data */
	och1973 = kzalloc(sizeof(struct och1973_data), GFP_KERNEL);
	if (!och1973) {
		OCH_ERR("%s: can't allocate memory for och1973_data!\n", __func__);
		err = -ENOMEM;
		goto exit;
	}
	t_och1973 = och1973;
	och1973->normal_mode = true;
	och1973->open_flage = true;
	och1973->wakeup = true;
	och1973->client = client;

	i2c_set_clientdata(client, och1973);

#ifdef CONFIG_OF
	if(och1973->client->dev.of_node){
		if(och1973_parse_dt(och1973))
			goto exit;
	}
#endif

	mutex_init(&och1973->irq_mutex);
	
	if(check_chip_id(och1973)){
		OCH_ERR("%s: check chip id failed\n", __func__);
		goto exit1;
	}

	err = och1973_input_init(och1973);
	if (err < 0) {		
		OCH_ERR("input init fail!\n");
		goto exit1;
	}

	och1973->delay = 100;
	wake_lock_init(&och1973->time_lock, WAKE_LOCK_SUSPEND, "och1973-time");
	device_init_wakeup(&och1973->client->dev, och1973->wakeup);
	INIT_DELAYED_WORK(&och1973->work, och1973_work_func);
	INIT_WORK(&och1973->irq_work, och1973_irq_work_fun);
	och1973_init(och1973);
	if(gpio_is_valid(och1973->irq_gpio)){
		och1973->irq_number = gpio_to_irq(och1973->irq_gpio);
		irqflags = gpio_get_value(och1973->irq_gpio) ? IRQF_TRIGGER_LOW : IRQF_TRIGGER_HIGH;
		err = request_threaded_irq(och1973->irq_number, NULL, och1973_handle_fun, irqflags | IRQF_ONESHOT, "och1973-irq", NULL);//IRQF_TRIGGER_RISING
	}

	err = misc_register(&och1973_device);
	if (err) {
		OCH_ERR("%s: create register fail!\n", __func__);
		goto exit2;
	}

	err = sysfs_create_group(&och1973->input->dev.kobj, &och1973_attribute_grout);
	if(err < 0){
		OCH_ERR("%s:input create group fail!\n", __func__);
		goto exit3;
	}

	OCH_INFO("%s successful\n", __func__);
	return 0;
exit3:
	misc_deregister(&och1973_device);

exit2:
	wake_lock_destroy(&och1973->time_lock);
	free_irq(och1973->irq_number, NULL);
	och1973_input_deinit(och1973);
	cancel_work_sync(&och1973->irq_work);
	cancel_delayed_work_sync(&och1973->work);
exit1:
	mutex_destroy(&och1973->irq_mutex);
	gpio_free(och1973->irq_gpio);
	kfree(och1973);
exit:
	return err;
}

static int och1973_i2c_remove(struct i2c_client *client)
{
	struct och1973_data *och1973 = i2c_get_clientdata(client);

	sysfs_remove_group(&och1973->input->dev.kobj, &och1973_attribute_grout);
	wake_lock_destroy(&och1973->time_lock);
	misc_deregister(&och1973_device);
	free_irq(och1973->irq_number, NULL);
	cancel_work_sync(&och1973->irq_work);
	cancel_delayed_work_sync(&och1973->work);
	och1973_input_deinit(och1973);
	mutex_destroy(&och1973->irq_mutex);
	gpio_free(och1973->irq_gpio);
	kfree(och1973);

	return 0;
}

static int och1973_resume(struct device *dev)
{
	struct och1973_data *och1973 = i2c_get_clientdata(to_i2c_client(dev));

	if (device_may_wakeup(&och1973->client->dev)) {
		OCH_INFO("%s: %d\n", __FUNCTION__, __LINE__);
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
		disable_irq_wake(och1973->irq_number);
	}else{
		och1973_powerdown_mode();
		enable_irq(och1973->irq_number);
	}
	return 0;
}

static int och1973_suspend(struct device *dev)
{
	struct och1973_data *och1973 = i2c_get_clientdata(to_i2c_client(dev));

	if (device_may_wakeup(&och1973->client->dev)) {
		OCH_INFO("%s: %d\n", __FUNCTION__, __LINE__);
		och1973_measurement_mode(OCH1973_VALUE_CONTINUOUS_MODE_1_5HZ);
		enable_irq_wake(och1973->irq_number);
	}else{
		disable_irq(och1973->irq_number);
		och1973_powerdown_mode();
	}
	return 0;
}

static SIMPLE_DEV_PM_OPS(och1973_pm_ops, och1973_suspend, och1973_resume);
			 
static const struct i2c_device_id och1973_id[] = {
	{OCH1973_I2C_NAME, 0},
	{ }
};
MODULE_DEVICE_TABLE(i2c, och1973_id);

static const struct of_device_id och1973_acc_of_match[] = {
       { .compatible = "magnetic,och1973", },
       { }
};
MODULE_DEVICE_TABLE(of, och1973_acc_of_match);

static struct i2c_driver och1973_driver = {
	.driver = {
		.name = OCH1973_I2C_NAME,
		.owner = THIS_MODULE,
		.of_match_table = och1973_acc_of_match,
		.pm = &och1973_pm_ops,
	},
	.probe    = och1973_i2c_probe,
	.remove   = och1973_i2c_remove,
	.id_table = och1973_id,
};

static int __init och1973_i2c_init(void)
{
	OCH_INFO("%s magnetic driver: init\n", OCH1973_I2C_NAME);

	return i2c_add_driver(&och1973_driver);
}

static void __exit och1973_i2c_exit(void)
{
	OCH_INFO("%s magnetic driver exit\n", OCH1973_I2C_NAME);

	i2c_del_driver(&och1973_driver);
}

module_init(och1973_i2c_init);
module_exit(och1973_i2c_exit);

MODULE_DESCRIPTION("och1973 magnetic driver");
MODULE_AUTHOR("HSC LXX");
MODULE_LICENSE("GPL");

//	och1973@0c{
//		compatible = "magnetic,och1973";
//		reg = <0x0c>;
//		irq-gpio = <&ap_gpio 55 0>;
//		open-bop = "9000";
//		open-brp = "8000";
//		rotate-bop = "300";
//		rotate-brp = "400";
//		open-axis = "y1";
//		rotate-axis = "y2";
//		control-axis = "z";
//		control-data = <0>;
//		status = "okay";
//	};
