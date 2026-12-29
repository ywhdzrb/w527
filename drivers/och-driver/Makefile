#
# Makefile for och1970 sensor driver.
#
ccflags-y += -Wno-unused-result
ccflags-y += -Wno-unused-function
obj-$(CONFIG_SENSORS_OCH1973) += och1973.o

#obj-m +=och1973.o
#PWD :=$(shell pwd)
#PWD_SDK :=$(shell echo $(PWD) | grep -o -e "/home.*kernel")
#LINUX_KERNEL_PATH :=$(PWD_SDK)/../out/target/product/sl8541e_1h10/obj/KERNEL/
#CROSS_COMPILE_PATH :=$(PWD_SDK)/../prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9/bin/aarch64-linux-android-
#all:
#	make ARCH=arm64 -C $(LINUX_KERNEL_PATH) M=$(PWD) CROSS_COMPILE=$(CROSS_COMPILE_PATH) modules
#clean:
#	make ARCH=arm64 -C $(LINUX_KERNEL_PATH) M=$(PWD) clean
