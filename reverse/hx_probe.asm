
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085ef8d0 <hx3918_i2c_probe>:
ffffff80085ef8d0: a9bb7bfd     	stp	x29, x30, [sp, #-0x50]!
ffffff80085ef8d4: 910003fd     	mov	x29, sp
ffffff80085ef8d8: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085ef8dc: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085ef8e0: aa0003f4     	mov	x20, x0
ffffff80085ef8e4: d00075d5     	adrp	x21, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085ef8e8: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef8ec: 9127c2b3     	add	x19, x21, #0x9f0
ffffff80085ef8f0: 91214400     	add	x0, x0, #0x851
ffffff80085ef8f4: a90363f7     	stp	x23, x24, [sp, #0x30]
ffffff80085ef8f8: 97ec4dab     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef8fc: f9002a7f     	str	xzr, [x19, #0x50]
ffffff80085ef900: a9007e7f     	stp	xzr, xzr, [x19]
ffffff80085ef904: f9413280     	ldr	x0, [x20, #0x260]
ffffff80085ef908: a9017e7f     	stp	xzr, xzr, [x19, #0x10]
ffffff80085ef90c: a9027e7f     	stp	xzr, xzr, [x19, #0x20]
ffffff80085ef910: a9037e7f     	stp	xzr, xzr, [x19, #0x30]
ffffff80085ef914: a9047e7f     	stp	xzr, xzr, [x19, #0x40]
ffffff80085ef918: f904fab4     	str	x20, [x21, #0x9f0]
ffffff80085ef91c: b50000e0     	cbnz	x0, 0xffffff80085ef938 <hx3918_i2c_probe+0x68>
ffffff80085ef920: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef924: 9121a400     	add	x0, x0, #0x869
ffffff80085ef928: 97ec4d9f     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef92c: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef930: 91220800     	add	x0, x0, #0x882
ffffff80085ef934: 1400001b     	b	0xffffff80085ef9a0 <hx3918_i2c_probe+0xd0>
ffffff80085ef938: f00033e1     	adrp	x1, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef93c: 52800002     	mov	w2, #0x0        // =0
ffffff80085ef940: 91229821     	add	x1, x1, #0x8a6
ffffff80085ef944: d2800003     	mov	x3, #0x0        // =0
ffffff80085ef948: 97f87e4d     	bl	0xffffff800840f27c <of_get_named_gpio_flags>
ffffff80085ef94c: 2a0003e1     	mov	w1, w0
ffffff80085ef950: 36f800c1     	tbz	w1, #0x1f, 0xffffff80085ef968 <hx3918_i2c_probe+0x98>
ffffff80085ef954: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef958: f90027a1     	str	x1, [x29, #0x48]
ffffff80085ef95c: 9122d000     	add	x0, x0, #0x8b4
ffffff80085ef960: 97ec4d91     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef964: f94027a1     	ldr	x1, [x29, #0x48]
ffffff80085ef968: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef96c: f00033f4     	adrp	x20, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef970: 91238000     	add	x0, x0, #0x8e0
ffffff80085ef974: 9127c2b3     	add	x19, x21, #0x9f0
ffffff80085ef978: 9123e694     	add	x20, x20, #0x8f9
ffffff80085ef97c: 97ec4d8a     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef980: 91008260     	add	x0, x19, #0x20
ffffff80085ef984: 52800001     	mov	w1, #0x0        // =0
ffffff80085ef988: 52800022     	mov	w2, #0x1        // =1
ffffff80085ef98c: aa1403e3     	mov	x3, x20
ffffff80085ef990: 97f03ea5     	bl	0xffffff80081ff424 <alloc_chrdev_region>
ffffff80085ef994: 340000a0     	cbz	w0, 0xffffff80085ef9a8 <hx3918_i2c_probe+0xd8>
ffffff80085ef998: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef99c: 91242800     	add	x0, x0, #0x90a
ffffff80085ef9a0: 97ec4d81     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef9a4: 140000e7     	b	0xffffff80085efd40 <hx3918_i2c_probe+0x470>
ffffff80085ef9a8: 97f03f5f     	bl	0xffffff80081ff724 <cdev_alloc>
ffffff80085ef9ac: f9000e60     	str	x0, [x19, #0x18]
ffffff80085ef9b0: b50000a0     	cbnz	x0, 0xffffff80085ef9c4 <hx3918_i2c_probe+0xf4>
ffffff80085ef9b4: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef9b8: 9124c800     	add	x0, x0, #0x932
ffffff80085ef9bc: 97ec4d7a     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef9c0: 140000dc     	b	0xffffff80085efd30 <hx3918_i2c_probe+0x460>
ffffff80085ef9c4: b0005501     	adrp	x1, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ef9c8: 910f8021     	add	x1, x1, #0x3e0
ffffff80085ef9cc: 9103a021     	add	x1, x1, #0xe8
ffffff80085ef9d0: 97f03fa0     	bl	0xffffff80081ff850 <cdev_init>
ffffff80085ef9d4: f9400e60     	ldr	x0, [x19, #0x18]
ffffff80085ef9d8: 52800022     	mov	w2, #0x1        // =1
ffffff80085ef9dc: b9402261     	ldr	w1, [x19, #0x20]
ffffff80085ef9e0: f900201f     	str	xzr, [x0, #0x40]
ffffff80085ef9e4: 97f03ef3     	bl	0xffffff80081ff5b0 <cdev_add>
ffffff80085ef9e8: 2a0003f7     	mov	w23, w0
ffffff80085ef9ec: 340000a0     	cbz	w0, 0xffffff80085efa00 <hx3918_i2c_probe+0x130>
ffffff80085ef9f0: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085ef9f4: 91258000     	add	x0, x0, #0x960
ffffff80085ef9f8: 97ec4d6b     	bl	0xffffff8008102fa4 <printk>
ffffff80085ef9fc: 140000ca     	b	0xffffff80085efd24 <hx3918_i2c_probe+0x454>
ffffff80085efa00: f00033e1     	adrp	x1, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efa04: d2800000     	mov	x0, #0x0        // =0
ffffff80085efa08: 91263021     	add	x1, x1, #0x98c
ffffff80085efa0c: 91058262     	add	x2, x19, #0x160
ffffff80085efa10: 97fb926c     	bl	0xffffff80084d43c0 <__class_create>
ffffff80085efa14: f9000a60     	str	x0, [x19, #0x10]
ffffff80085efa18: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085efa1c: aa0003e1     	mov	x1, x0
ffffff80085efa20: 540000a9     	b.ls	0xffffff80085efa34 <hx3918_i2c_probe+0x164>
ffffff80085efa24: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efa28: 91264800     	add	x0, x0, #0x992
ffffff80085efa2c: 97ec4d5e     	bl	0xffffff8008102fa4 <printk>
ffffff80085efa30: 140000ba     	b	0xffffff80085efd18 <hx3918_i2c_probe+0x448>
ffffff80085efa34: b9402262     	ldr	w2, [x19, #0x20]
ffffff80085efa38: aa1403e4     	mov	x4, x20
ffffff80085efa3c: d2800001     	mov	x1, #0x0        // =0
ffffff80085efa40: d2800003     	mov	x3, #0x0        // =0
ffffff80085efa44: 97fb81f5     	bl	0xffffff80084d0218 <device_create>
ffffff80085efa48: f9001660     	str	x0, [x19, #0x28]
ffffff80085efa4c: f9004c13     	str	x19, [x0, #0x98]
ffffff80085efa50: aa0003f4     	mov	x20, x0
ffffff80085efa54: b40015a0     	cbz	x0, 0xffffff80085efd08 <hx3918_i2c_probe+0x438>
ffffff80085efa58: d00075c0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efa5c: d0002176     	adrp	x22, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085efa60: b901627f     	str	wzr, [x19, #0x160]
ffffff80085efa64: 528000e1     	mov	w1, #0x7        // =7
ffffff80085efa68: b901667f     	str	wzr, [x19, #0x164]
ffffff80085efa6c: 913b82d6     	add	x22, x22, #0xee0
ffffff80085efa70: 393dc01f     	strb	wzr, [x0, #0xf70]
ffffff80085efa74: d00075c0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efa78: b9016a7f     	str	wzr, [x19, #0x168]
ffffff80085efa7c: d2800013     	mov	x19, #0x0       // =0
ffffff80085efa80: 393fe01f     	strb	wzr, [x0, #0xff8]
ffffff80085efa84: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efa88: 91270000     	add	x0, x0, #0x9c0
ffffff80085efa8c: 97ec4d46     	bl	0xffffff8008102fa4 <printk>
ffffff80085efa90: 910362c0     	add	x0, x22, #0xd8
ffffff80085efa94: f8606a78     	ldr	x24, [x19, x0]
ffffff80085efa98: aa1403e0     	mov	x0, x20
ffffff80085efa9c: aa1803e1     	mov	x1, x24
ffffff80085efaa0: 97fb7684     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085efaa4: 2a0003e2     	mov	w2, w0
ffffff80085efaa8: 340000c0     	cbz	w0, 0xffffff80085efac0 <hx3918_i2c_probe+0x1f0>
ffffff80085efaac: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efab0: f9400301     	ldr	x1, [x24]
ffffff80085efab4: 91284000     	add	x0, x0, #0xa10
ffffff80085efab8: 97ec4d3b     	bl	0xffffff8008102fa4 <printk>
ffffff80085efabc: 14000004     	b	0xffffff80085efacc <hx3918_i2c_probe+0x1fc>
ffffff80085efac0: 91002273     	add	x19, x19, #0x8
ffffff80085efac4: f100e27f     	cmp	x19, #0x38
ffffff80085efac8: 54fffe41     	b.ne	0xffffff80085efa90 <hx3918_i2c_probe+0x1c0>
ffffff80085efacc: d0002176     	adrp	x22, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085efad0: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efad4: 913b82d6     	add	x22, x22, #0xee0
ffffff80085efad8: 52806062     	mov	w2, #0x303      // =771
ffffff80085efadc: 910442d6     	add	x22, x22, #0x110
ffffff80085efae0: 9128e800     	add	x0, x0, #0xa3a
ffffff80085efae4: aa1603e1     	mov	x1, x22
ffffff80085efae8: 97ec4d2f     	bl	0xffffff8008102fa4 <printk>
ffffff80085efaec: 97ff577a     	bl	0xffffff80085c58d4 <input_allocate_device>
ffffff80085efaf0: aa0003f4     	mov	x20, x0
ffffff80085efaf4: b50000c0     	cbnz	x0, 0xffffff80085efb0c <hx3918_i2c_probe+0x23c>
ffffff80085efaf8: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efafc: aa1603e1     	mov	x1, x22
ffffff80085efb00: 91295400     	add	x0, x0, #0xa55
ffffff80085efb04: 528060c2     	mov	w2, #0x306      // =774
ffffff80085efb08: 1400003a     	b	0xffffff80085efbf0 <hx3918_i2c_probe+0x320>
ffffff80085efb0c: 52800301     	mov	w1, #0x18       // =24
ffffff80085efb10: 79003001     	strh	w1, [x0, #0x18]
ffffff80085efb14: f9401401     	ldr	x1, [x0, #0x28]
ffffff80085efb18: 52b00002     	mov	w2, #-0x80000000 // =-2147483648
ffffff80085efb1c: 12b00003     	mov	w3, #0x7fffffff // =2147483647
ffffff80085efb20: 52800004     	mov	w4, #0x0        // =0
ffffff80085efb24: b27d0021     	orr	x1, x1, #0x8
ffffff80085efb28: 52800005     	mov	w5, #0x0        // =0
ffffff80085efb2c: f9001401     	str	x1, [x0, #0x28]
ffffff80085efb30: 52800061     	mov	w1, #0x3        // =3
ffffff80085efb34: 9127c2b3     	add	x19, x21, #0x9f0
ffffff80085efb38: 97ff5b89     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085efb3c: aa1403e0     	mov	x0, x20
ffffff80085efb40: 52800081     	mov	w1, #0x4        // =4
ffffff80085efb44: 52b00002     	mov	w2, #-0x80000000 // =-2147483648
ffffff80085efb48: 12b00003     	mov	w3, #0x7fffffff // =2147483647
ffffff80085efb4c: 52800004     	mov	w4, #0x0        // =0
ffffff80085efb50: 52800005     	mov	w5, #0x0        // =0
ffffff80085efb54: 97ff5b82     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085efb58: 12b00003     	mov	w3, #0x7fffffff // =2147483647
ffffff80085efb5c: 52800004     	mov	w4, #0x0        // =0
ffffff80085efb60: 52800005     	mov	w5, #0x0        // =0
ffffff80085efb64: aa1403e0     	mov	x0, x20
ffffff80085efb68: 528000a1     	mov	w1, #0x5        // =5
ffffff80085efb6c: 52b00002     	mov	w2, #-0x80000000 // =-2147483648
ffffff80085efb70: 97ff5b7b     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085efb74: aa1403e0     	mov	x0, x20
ffffff80085efb78: 52800041     	mov	w1, #0x2        // =2
ffffff80085efb7c: 52800002     	mov	w2, #0x0        // =0
ffffff80085efb80: 97ff5ba3     	bl	0xffffff80085c6a0c <input_set_capability>
ffffff80085efb84: aa1403e0     	mov	x0, x20
ffffff80085efb88: 52800041     	mov	w1, #0x2        // =2
ffffff80085efb8c: 52800022     	mov	w2, #0x1        // =1
ffffff80085efb90: 97ff5b9f     	bl	0xffffff80085c6a0c <input_set_capability>
ffffff80085efb94: 52800041     	mov	w1, #0x2        // =2
ffffff80085efb98: aa1403e0     	mov	x0, x20
ffffff80085efb9c: 2a0103e2     	mov	w2, w1
ffffff80085efba0: 97ff5b9b     	bl	0xffffff80085c6a0c <input_set_capability>
ffffff80085efba4: f9015e93     	str	x19, [x20, #0x2b8]
ffffff80085efba8: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efbac: 912a1400     	add	x0, x0, #0xa85
ffffff80085efbb0: f9000280     	str	x0, [x20]
ffffff80085efbb4: 90000000     	adrp	x0, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efbb8: 910ba000     	add	x0, x0, #0x2e8
ffffff80085efbbc: f900e680     	str	x0, [x20, #0x1c8]
ffffff80085efbc0: 90000000     	adrp	x0, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efbc4: 910af000     	add	x0, x0, #0x2bc
ffffff80085efbc8: f900ea80     	str	x0, [x20, #0x1d0]
ffffff80085efbcc: aa1403e0     	mov	x0, x20
ffffff80085efbd0: 97ff5a19     	bl	0xffffff80085c6434 <input_register_device>
ffffff80085efbd4: 36f80120     	tbz	w0, #0x1f, 0xffffff80085efbf8 <hx3918_i2c_probe+0x328>
ffffff80085efbd8: aa1403e0     	mov	x0, x20
ffffff80085efbdc: 97ff58e1     	bl	0xffffff80085c5f60 <input_free_device>
ffffff80085efbe0: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efbe4: aa1603e1     	mov	x1, x22
ffffff80085efbe8: 912a3000     	add	x0, x0, #0xa8c
ffffff80085efbec: 528063a2     	mov	w2, #0x31d      // =797
ffffff80085efbf0: 97ec4ced     	bl	0xffffff8008102fa4 <printk>
ffffff80085efbf4: 14000045     	b	0xffffff80085efd08 <hx3918_i2c_probe+0x438>
ffffff80085efbf8: f9000674     	str	x20, [x19, #0x8]
ffffff80085efbfc: f00033e1     	adrp	x1, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efc00: 9105c274     	add	x20, x19, #0x170
ffffff80085efc04: 9100c260     	add	x0, x19, #0x30
ffffff80085efc08: aa1403e2     	mov	x2, x20
ffffff80085efc0c: 912adc21     	add	x1, x1, #0xab7
ffffff80085efc10: 91016276     	add	x22, x19, #0x58
ffffff80085efc14: 91036274     	add	x20, x19, #0xd8
ffffff80085efc18: 97ec26c0     	bl	0xffffff80080f9718 <__mutex_init>
ffffff80085efc1c: 52800021     	mov	w1, #0x1        // =1
ffffff80085efc20: aa1603e0     	mov	x0, x22
ffffff80085efc24: 2a0103e2     	mov	w2, w1
ffffff80085efc28: 91026276     	add	x22, x19, #0x98
ffffff80085efc2c: 97eca7c7     	bl	0xffffff8008119b48 <hrtimer_init>
ffffff80085efc30: b0000000     	adrp	x0, 0xffffff80085f0000 <blood_enable_store+0x70>
ffffff80085efc34: 52800021     	mov	w1, #0x1        // =1
ffffff80085efc38: 9104e000     	add	x0, x0, #0x138
ffffff80085efc3c: 2a0103e2     	mov	w2, w1
ffffff80085efc40: f9004260     	str	x0, [x19, #0x80]
ffffff80085efc44: aa1603e0     	mov	x0, x22
ffffff80085efc48: 97eca7c0     	bl	0xffffff8008119b48 <hrtimer_init>
ffffff80085efc4c: 90000000     	adrp	x0, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efc50: 91066262     	add	x2, x19, #0x198
ffffff80085efc54: 9138f000     	add	x0, x0, #0xe3c
ffffff80085efc58: f9006260     	str	x0, [x19, #0xc0]
ffffff80085efc5c: 9105e260     	add	x0, x19, #0x178
ffffff80085efc60: f900be60     	str	x0, [x19, #0x178]
ffffff80085efc64: f900c260     	str	x0, [x19, #0x180]
ffffff80085efc68: 90000000     	adrp	x0, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efc6c: 9115a000     	add	x0, x0, #0x568
ffffff80085efc70: f900ce62     	str	x2, [x19, #0x198]
ffffff80085efc74: f900c660     	str	x0, [x19, #0x188]
ffffff80085efc78: 91038260     	add	x0, x19, #0xe0
ffffff80085efc7c: f900d262     	str	x2, [x19, #0x1a0]
ffffff80085efc80: 90000002     	adrp	x2, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efc84: f9007260     	str	x0, [x19, #0xe0]
ffffff80085efc88: b27b7be1     	mov	x1, #0xfffffffe0 // =68719476704
ffffff80085efc8c: f9007660     	str	x0, [x19, #0xe8]
ffffff80085efc90: 90000000     	adrp	x0, 0xffffff80085ef000 <as1509_polling_work+0xd8>
ffffff80085efc94: 91154042     	add	x2, x2, #0x550
ffffff80085efc98: 91146000     	add	x0, x0, #0x518
ffffff80085efc9c: f900ba61     	str	x1, [x19, #0x170]
ffffff80085efca0: d2800003     	mov	x3, #0x0        // =0
ffffff80085efca4: f900ca61     	str	x1, [x19, #0x190]
ffffff80085efca8: f900d662     	str	x2, [x19, #0x1a8]
ffffff80085efcac: d2800002     	mov	x2, #0x0        // =0
ffffff80085efcb0: f9006e61     	str	x1, [x19, #0xd8]
ffffff80085efcb4: 52a00401     	mov	w1, #0x200000   // =2097152
ffffff80085efcb8: f9007a60     	str	x0, [x19, #0xf0]
ffffff80085efcbc: 9103e260     	add	x0, x19, #0xf8
ffffff80085efcc0: 97eca297     	bl	0xffffff800811871c <init_timer_key>
ffffff80085efcc4: f9002294     	str	x20, [x20, #0x40]
ffffff80085efcc8: d0ffd680     	adrp	x0, 0xffffff80080c1000 <insert_work>
ffffff80085efccc: 91153000     	add	x0, x0, #0x54c
ffffff80085efcd0: f9008a60     	str	x0, [x19, #0x110]
ffffff80085efcd4: 94000243     	bl	0xffffff80085f05e0 <hx3918_chip_check>
ffffff80085efcd8: 53001c00     	uxtb	w0, w0
ffffff80085efcdc: 7100041f     	cmp	w0, #0x1
ffffff80085efce0: 540000a1     	b.ne	0xffffff80085efcf4 <hx3918_i2c_probe+0x424>
ffffff80085efce4: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efce8: 912b3400     	add	x0, x0, #0xacd
ffffff80085efcec: 97ec4cae     	bl	0xffffff8008102fa4 <printk>
ffffff80085efcf0: 14000015     	b	0xffffff80085efd44 <hx3918_i2c_probe+0x474>
ffffff80085efcf4: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efcf8: b900527f     	str	wzr, [x19, #0x50]
ffffff80085efcfc: 912b9c00     	add	x0, x0, #0xae7
ffffff80085efd00: b900567f     	str	wzr, [x19, #0x54]
ffffff80085efd04: 97ec4ca8     	bl	0xffffff8008102fa4 <printk>
ffffff80085efd08: 9127c2a1     	add	x1, x21, #0x9f0
ffffff80085efd0c: f9400820     	ldr	x0, [x1, #0x10]
ffffff80085efd10: b9402021     	ldr	w1, [x1, #0x20]
ffffff80085efd14: 97fb7be7     	bl	0xffffff80084cecb0 <device_destroy>
ffffff80085efd18: 9127c2a0     	add	x0, x21, #0x9f0
ffffff80085efd1c: f9400800     	ldr	x0, [x0, #0x10]
ffffff80085efd20: 97fb8ff4     	bl	0xffffff80084d3cf0 <class_destroy>
ffffff80085efd24: 9127c2a0     	add	x0, x21, #0x9f0
ffffff80085efd28: f9400c00     	ldr	x0, [x0, #0x18]
ffffff80085efd2c: 97f03e39     	bl	0xffffff80081ff610 <cdev_del>
ffffff80085efd30: 9127c2b5     	add	x21, x21, #0x9f0
ffffff80085efd34: 52800021     	mov	w1, #0x1        // =1
ffffff80085efd38: b94022a0     	ldr	w0, [x21, #0x20]
ffffff80085efd3c: 97f03cfd     	bl	0xffffff80081ff130 <unregister_chrdev_region>
ffffff80085efd40: 12800017     	mov	w23, #-0x1      // =-1
ffffff80085efd44: 2a1703e0     	mov	w0, w23
ffffff80085efd48: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085efd4c: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085efd50: a94363f7     	ldp	x23, x24, [sp, #0x30]
ffffff80085efd54: a8c57bfd     	ldp	x29, x30, [sp], #0x50
ffffff80085efd58: d65f03c0     	ret

ffffff80085efd5c <hx3918_test_store>:
ffffff80085efd5c: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085efd60: 910003fd     	mov	x29, sp
ffffff80085efd64: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085efd68: aa0303f3     	mov	x19, x3
ffffff80085efd6c: 39400040     	ldrb	w0, [x2]
ffffff80085efd70: 5100c001     	sub	w1, w0, #0x30
ffffff80085efd74: 53001c21     	uxtb	w1, w1
ffffff80085efd78: 7100043f     	cmp	w1, #0x1
ffffff80085efd7c: 54000589     	b.ls	0xffffff80085efe2c <hx3918_test_store+0xd0>
ffffff80085efd80: 7100041f     	cmp	w0, #0x1
ffffff80085efd84: 54000549     	b.ls	0xffffff80085efe2c <hx3918_test_store+0xd0>
ffffff80085efd88: 7100c81f     	cmp	w0, #0x32
ffffff80085efd8c: 54000060     	b.eq	0xffffff80085efd98 <hx3918_test_store+0x3c>
ffffff80085efd90: 7100081f     	cmp	w0, #0x2
ffffff80085efd94: 54000061     	b.ne	0xffffff80085efda0 <hx3918_test_store+0x44>
ffffff80085efd98: 94000212     	bl	0xffffff80085f05e0 <hx3918_chip_check>
ffffff80085efd9c: 14000024     	b	0xffffff80085efe2c <hx3918_test_store+0xd0>
ffffff80085efda0: 7100cc1f     	cmp	w0, #0x33
ffffff80085efda4: 54000060     	b.eq	0xffffff80085efdb0 <hx3918_test_store+0x54>
ffffff80085efda8: 71000c1f     	cmp	w0, #0x3
ffffff80085efdac: 54000221     	b.ne	0xffffff80085efdf0 <hx3918_test_store+0x94>
ffffff80085efdb0: d00075c6     	adrp	x6, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efdb4: d00075c3     	adrp	x3, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efdb8: 9127c0c6     	add	x6, x6, #0x9f0
ffffff80085efdbc: d00075c4     	adrp	x4, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efdc0: d0002161     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085efdc4: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efdc8: 913b8021     	add	x1, x1, #0xee0
ffffff80085efdcc: 397dc063     	ldrb	w3, [x3, #0xf70]
ffffff80085efdd0: b94164c5     	ldr	w5, [x6, #0x164]
ffffff80085efdd4: 9104a021     	add	x1, x1, #0x128
ffffff80085efdd8: 397fe084     	ldrb	w4, [x4, #0xff8]
ffffff80085efddc: 52801be2     	mov	w2, #0xdf       // =223
ffffff80085efde0: b94168c6     	ldr	w6, [x6, #0x168]
ffffff80085efde4: 912c0000     	add	x0, x0, #0xb00
ffffff80085efde8: 97ec4c6f     	bl	0xffffff8008102fa4 <printk>
ffffff80085efdec: 14000010     	b	0xffffff80085efe2c <hx3918_test_store+0xd0>
ffffff80085efdf0: 7100d01f     	cmp	w0, #0x34
ffffff80085efdf4: 54000060     	b.eq	0xffffff80085efe00 <hx3918_test_store+0xa4>
ffffff80085efdf8: 7100101f     	cmp	w0, #0x4
ffffff80085efdfc: 54000181     	b.ne	0xffffff80085efe2c <hx3918_test_store+0xd0>
ffffff80085efe00: d0002161     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085efe04: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efe08: 913b8021     	add	x1, x1, #0xee0
ffffff80085efe0c: 52800002     	mov	w2, #0x0        // =0
ffffff80085efe10: 91050021     	add	x1, x1, #0x140
ffffff80085efe14: 912d6c00     	add	x0, x0, #0xb5b
ffffff80085efe18: 97ec4c63     	bl	0xffffff8008102fa4 <printk>
ffffff80085efe1c: d00075c0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efe20: b90a441f     	str	wzr, [x0, #0xa44]
ffffff80085efe24: 94000d69     	bl	0xffffff80085f33c8 <hx3918_spo2_disable>
ffffff80085efe28: 94000987     	bl	0xffffff80085f2444 <hx3918_hrs_disable>
ffffff80085efe2c: aa1303e0     	mov	x0, x19
ffffff80085efe30: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085efe34: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085efe38: d65f03c0     	ret

ffffff80085efe3c <hx3918_spo2_timer_func>:
ffffff80085efe3c: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085efe40: d0004fe1     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085efe44: 52800080     	mov	w0, #0x4        // =4
ffffff80085efe48: 910003fd     	mov	x29, sp
ffffff80085efe4c: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085efe50: d00075d3     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efe54: 9127c273     	add	x19, x19, #0x9f0
ffffff80085efe58: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085efe5c: 91064262     	add	x2, x19, #0x190
ffffff80085efe60: 97eb458a     	bl	0xffffff80080c1488 <queue_work_on>
ffffff80085efe64: d28b4001     	mov	x1, #0x5a00     // =23040
ffffff80085efe68: 91026260     	add	x0, x19, #0x98
ffffff80085efe6c: f2a04c41     	movk	x1, #0x262, lsl #16
ffffff80085efe70: d2800002     	mov	x2, #0x0        // =0
ffffff80085efe74: 52800023     	mov	w3, #0x1        // =1
ffffff80085efe78: 97eca91a     	bl	0xffffff800811a2e0 <hrtimer_start_range_ns>
ffffff80085efe7c: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085efe80: 52800000     	mov	w0, #0x0        // =0
ffffff80085efe84: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085efe88: d65f03c0     	ret

ffffff80085efe8c <heartrate_enable_store>:
ffffff80085efe8c: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085efe90: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085efe94: 910003fd     	mov	x29, sp
ffffff80085efe98: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085efe9c: d00075d3     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085efea0: d0002174     	adrp	x20, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085efea4: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085efea8: aa0303f6     	mov	x22, x3
ffffff80085efeac: 9127c263     	add	x3, x19, #0x9f0
ffffff80085efeb0: a90363f7     	stp	x23, x24, [sp, #0x30]
ffffff80085efeb4: aa0203f5     	mov	x21, x2
ffffff80085efeb8: 913b8281     	add	x1, x20, #0xee0
ffffff80085efebc: 39400042     	ldrb	w2, [x2]
ffffff80085efec0: 912da400     	add	x0, x0, #0xb69
ffffff80085efec4: b9415863     	ldr	w3, [x3, #0x158]
ffffff80085efec8: 91056021     	add	x1, x1, #0x158
ffffff80085efecc: 97ec4c36     	bl	0xffffff8008102fa4 <printk>
ffffff80085efed0: 394002a0     	ldrb	w0, [x21]
ffffff80085efed4: 7100041f     	cmp	w0, #0x1
ffffff80085efed8: 54000060     	b.eq	0xffffff80085efee4 <heartrate_enable_store+0x58>
ffffff80085efedc: 7100c41f     	cmp	w0, #0x31
ffffff80085efee0: 54000201     	b.ne	0xffffff80085eff20 <heartrate_enable_store+0x94>
ffffff80085efee4: 9127c277     	add	x23, x19, #0x9f0
ffffff80085efee8: b9415ae0     	ldr	w0, [x23, #0x158]
ffffff80085efeec: 35000360     	cbnz	w0, 0xffffff80085eff58 <heartrate_enable_store+0xcc>
ffffff80085efef0: b0005500     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085efef4: 52800038     	mov	w24, #0x1       // =1
ffffff80085efef8: 913b8281     	add	x1, x20, #0xee0
ffffff80085efefc: 9105c021     	add	x1, x1, #0x170
ffffff80085eff00: b905b818     	str	w24, [x0, #0x5b8]
ffffff80085eff04: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085eff08: 912e6400     	add	x0, x0, #0xb99
ffffff80085eff0c: 97ec4c26     	bl	0xffffff8008102fa4 <printk>
ffffff80085eff10: 52800000     	mov	w0, #0x0        // =0
ffffff80085eff14: 94000324     	bl	0xffffff80085f0ba4 <hx3918_init>
ffffff80085eff18: b9015af8     	str	w24, [x23, #0x158]
ffffff80085eff1c: 1400000f     	b	0xffffff80085eff58 <heartrate_enable_store+0xcc>
ffffff80085eff20: 34000060     	cbz	w0, 0xffffff80085eff2c <heartrate_enable_store+0xa0>
ffffff80085eff24: 7100c01f     	cmp	w0, #0x30
ffffff80085eff28: 54000181     	b.ne	0xffffff80085eff58 <heartrate_enable_store+0xcc>
ffffff80085eff2c: 9127c260     	add	x0, x19, #0x9f0
ffffff80085eff30: b9415801     	ldr	w1, [x0, #0x158]
ffffff80085eff34: 7100043f     	cmp	w1, #0x1
ffffff80085eff38: 54000101     	b.ne	0xffffff80085eff58 <heartrate_enable_store+0xcc>
ffffff80085eff3c: b901581f     	str	wzr, [x0, #0x158]
ffffff80085eff40: 913b8281     	add	x1, x20, #0xee0
ffffff80085eff44: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085eff48: 9105c021     	add	x1, x1, #0x170
ffffff80085eff4c: 912ee400     	add	x0, x0, #0xbb9
ffffff80085eff50: 97ec4c15     	bl	0xffffff8008102fa4 <printk>
ffffff80085eff54: 9400093c     	bl	0xffffff80085f2444 <hx3918_hrs_disable>
ffffff80085eff58: 9127c273     	add	x19, x19, #0x9f0
ffffff80085eff5c: 394002a3     	ldrb	w3, [x21]
ffffff80085eff60: 913b8281     	add	x1, x20, #0xee0
ffffff80085eff64: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085eff68: 91056021     	add	x1, x1, #0x158
ffffff80085eff6c: 912f6800     	add	x0, x0, #0xbda
ffffff80085eff70: b9415a62     	ldr	w2, [x19, #0x158]
ffffff80085eff74: 97ec4c0c     	bl	0xffffff8008102fa4 <printk>
ffffff80085eff78: aa1603e0     	mov	x0, x22
ffffff80085eff7c: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085eff80: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085eff84: a94363f7     	ldp	x23, x24, [sp, #0x30]
ffffff80085eff88: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085eff8c: d65f03c0     	ret

ffffff80085eff90 <blood_enable_store>:
ffffff80085eff90: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085eff94: d0002161     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085eff98: f00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085eff9c: 910003fd     	mov	x29, sp
ffffff80085effa0: 913b8021     	add	x1, x1, #0xee0
ffffff80085effa4: 91302000     	add	x0, x0, #0xc08
ffffff80085effa8: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085effac: 91062021     	add	x1, x1, #0x188
ffffff80085effb0: aa0203f3     	mov	x19, x2
ffffff80085effb4: 52802d42     	mov	w2, #0x16a      // =362
ffffff80085effb8: aa0303f4     	mov	x20, x3
ffffff80085effbc: 97ec4bfa     	bl	0xffffff8008102fa4 <printk>
ffffff80085effc0: 39400260     	ldrb	w0, [x19]
ffffff80085effc4: 7100041f     	cmp	w0, #0x1
ffffff80085effc8: 54000060     	b.eq	0xffffff80085effd4 <blood_enable_store+0x44>
ffffff80085effcc: 7100c41f     	cmp	w0, #0x31
ffffff80085effd0: 540001a1     	b.ne	0xffffff80085f0004 <blood_enable_store+0x74>
ffffff80085effd4: d00075d3     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085effd8: 9127c273     	add	x19, x19, #0x9f0
ffffff80085effdc: b9415260     	ldr	w0, [x19, #0x150]
ffffff80085effe0: 35000260     	cbnz	w0, 0xffffff80085f002c <blood_enable_store+0x9c>
ffffff80085effe4: b0005500     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085effe8: 52800041     	mov	w1, #0x2        // =2
ffffff80085effec: b905b801     	str	w1, [x0, #0x5b8]
ffffff80085efff0: 52800000     	mov	w0, #0x0        // =0
ffffff80085efff4: 940002ec     	bl	0xffffff80085f0ba4 <hx3918_init>
ffffff80085efff8: 52800020     	mov	w0, #0x1        // =1
ffffff80085efffc: b9015260     	str	w0, [x19, #0x150]
ffffff80085f0000: 1400000b     	b	0xffffff80085f002c <blood_enable_store+0x9c>
ffffff80085f0004: 34000060     	cbz	w0, 0xffffff80085f0010 <blood_enable_store+0x80>
ffffff80085f0008: 7100c01f     	cmp	w0, #0x30
ffffff80085f000c: 54000101     	b.ne	0xffffff80085f002c <blood_enable_store+0x9c>
ffffff80085f0010: b00075c0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085f0014: 9127c000     	add	x0, x0, #0x9f0
ffffff80085f0018: b9415001     	ldr	w1, [x0, #0x150]
ffffff80085f001c: 7100043f     	cmp	w1, #0x1
ffffff80085f0020: 54000061     	b.ne	0xffffff80085f002c <blood_enable_store+0x9c>
ffffff80085f0024: b901501f     	str	wzr, [x0, #0x150]
ffffff80085f0028: 94000907     	bl	0xffffff80085f2444 <hx3918_hrs_disable>
ffffff80085f002c: aa1403e0     	mov	x0, x20
ffffff80085f0030: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085f0034: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085f0038: d65f03c0     	ret

ffffff80085f003c <spo2_enable_store>:
ffffff80085f003c: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085f0040: d00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085f0044: 910003fd     	mov	x29, sp
ffffff80085f0048: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085f004c: b00075d3     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085f0050: f9001bf7     	str	x23, [sp, #0x30]
ffffff80085f0054: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085f0058: aa0303f6     	mov	x22, x3
ffffff80085f005c: 9127c263     	add	x3, x19, #0x9f0
ffffff80085f0060: b0002174     	adrp	x20, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085f0064: aa0203f5     	mov	x21, x2
ffffff80085f0068: 913b8281     	add	x1, x20, #0xee0
ffffff80085f006c: 39400042     	ldrb	w2, [x2]
ffffff80085f0070: b9415463     	ldr	w3, [x3, #0x154]
ffffff80085f0074: 91307c00     	add	x0, x0, #0xc1f
ffffff80085f0078: 91068021     	add	x1, x1, #0x1a0
ffffff80085f007c: 97ec4bca     	bl	0xffffff8008102fa4 <printk>
ffffff80085f0080: 394002a0     	ldrb	w0, [x21]
ffffff80085f0084: 7100041f     	cmp	w0, #0x1
ffffff80085f0088: 54000060     	b.eq	0xffffff80085f0094 <spo2_enable_store+0x58>
ffffff80085f008c: 7100c41f     	cmp	w0, #0x31
ffffff80085f0090: 540001c1     	b.ne	0xffffff80085f00c8 <spo2_enable_store+0x8c>
ffffff80085f0094: 9127c277     	add	x23, x19, #0x9f0
ffffff80085f0098: b94156e0     	ldr	w0, [x23, #0x154]
ffffff80085f009c: 35000320     	cbnz	w0, 0xffffff80085f0100 <spo2_enable_store+0xc4>
ffffff80085f00a0: 913b8281     	add	x1, x20, #0xee0
ffffff80085f00a4: d00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085f00a8: 9106e021     	add	x1, x1, #0x1b8
ffffff80085f00ac: 91312800     	add	x0, x0, #0xc4a
ffffff80085f00b0: 97ec4bbd     	bl	0xffffff8008102fa4 <printk>
ffffff80085f00b4: 52800020     	mov	w0, #0x1        // =1
ffffff80085f00b8: 940002bb     	bl	0xffffff80085f0ba4 <hx3918_init>
ffffff80085f00bc: 52800020     	mov	w0, #0x1        // =1
ffffff80085f00c0: b90156e0     	str	w0, [x23, #0x154]
ffffff80085f00c4: 1400000f     	b	0xffffff80085f0100 <spo2_enable_store+0xc4>
ffffff80085f00c8: 34000060     	cbz	w0, 0xffffff80085f00d4 <spo2_enable_store+0x98>
ffffff80085f00cc: 7100c01f     	cmp	w0, #0x30
ffffff80085f00d0: 54000181     	b.ne	0xffffff80085f0100 <spo2_enable_store+0xc4>
ffffff80085f00d4: 9127c260     	add	x0, x19, #0x9f0
ffffff80085f00d8: b9415401     	ldr	w1, [x0, #0x154]
ffffff80085f00dc: 7100043f     	cmp	w1, #0x1
ffffff80085f00e0: 54000101     	b.ne	0xffffff80085f0100 <spo2_enable_store+0xc4>
ffffff80085f00e4: b901541f     	str	wzr, [x0, #0x154]
ffffff80085f00e8: 913b8281     	add	x1, x20, #0xee0
ffffff80085f00ec: d00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085f00f0: 9106e021     	add	x1, x1, #0x1b8
ffffff80085f00f4: 91318800     	add	x0, x0, #0xc62
ffffff80085f00f8: 97ec4bab     	bl	0xffffff8008102fa4 <printk>
ffffff80085f00fc: 94000cb3     	bl	0xffffff80085f33c8 <hx3918_spo2_disable>
ffffff80085f0100: 9127c273     	add	x19, x19, #0x9f0
ffffff80085f0104: 394002a3     	ldrb	w3, [x21]
ffffff80085f0108: 913b8281     	add	x1, x20, #0xee0
ffffff80085f010c: d00033e0     	adrp	x0, 0xffffff8008c6e000 <num_spec.56927+0x1dd3a8>
ffffff80085f0110: 91068021     	add	x1, x1, #0x1a0
ffffff80085f0114: 9131ec00     	add	x0, x0, #0xc7b
ffffff80085f0118: b9415662     	ldr	w2, [x19, #0x154]
ffffff80085f011c: 97ec4ba2     	bl	0xffffff8008102fa4 <printk>
ffffff80085f0120: f9401bf7     	ldr	x23, [sp, #0x30]
ffffff80085f0124: aa1603e0     	mov	x0, x22
ffffff80085f0128: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085f012c: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085f0130: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085f0134: d65f03c0     	ret

ffffff80085f0138 <hx3918_hearterate_timer_func>:
ffffff80085f0138: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085f013c: b0004fe1     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085f0140: 52800080     	mov	w0, #0x4        // =4
ffffff80085f0144: 910003fd     	mov	x29, sp
ffffff80085f0148: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085f014c: b00075d3     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085f0150: 9127c273     	add	x19, x19, #0x9f0
ffffff80085f0154: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085f0158: 9105c262     	add	x2, x19, #0x170
ffffff80085f015c: 97eb44cb     	bl	0xffffff80080c1488 <queue_work_on>
ffffff80085f0160: d29a0001     	mov	x1, #0xd000     // =53248
ffffff80085f0164: 91016260     	add	x0, x19, #0x58
ffffff80085f0168: f2a26241     	movk	x1, #0x1312, lsl #16
ffffff80085f016c: d2800002     	mov	x2, #0x0        // =0
ffffff80085f0170: 52800023     	mov	w3, #0x1        // =1
ffffff80085f0174: 97eca85b     	bl	0xffffff800811a2e0 <hrtimer_start_range_ns>
ffffff80085f0178: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085f017c: 52800000     	mov	w0, #0x0        // =0
ffffff80085f0180: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085f0184: d65f03c0     	ret
