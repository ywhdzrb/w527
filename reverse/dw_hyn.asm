
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085d600c <dw_hyn_dev_init>:
ffffff80085d600c: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff80085d6010: f0007682     	adrp	x2, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085d6014: 900034a1     	adrp	x1, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d6018: 9113a042     	add	x2, x2, #0x4e8
ffffff80085d601c: 910003fd     	mov	x29, sp
ffffff80085d6020: d2800000     	mov	x0, #0x0        // =0
ffffff80085d6024: 910c0c21     	add	x1, x1, #0x303
ffffff80085d6028: 91006042     	add	x2, x2, #0x18
ffffff80085d602c: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085d6030: f90013f5     	str	x21, [sp, #0x20]
ffffff80085d6034: 97fbf8e3     	bl	0xffffff80084d43c0 <__class_create>
ffffff80085d6038: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085d603c: aa0003f3     	mov	x19, x0
ffffff80085d6040: 54000089     	b.ls	0xffffff80085d6050 <dw_hyn_dev_init+0x44>
ffffff80085d6044: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d6048: 910c2400     	add	x0, x0, #0x309
ffffff80085d604c: 97ecb3d6     	bl	0xffffff8008102fa4 <printk>
ffffff80085d6050: b0003484     	adrp	x4, 0xffffff8008c67000 <num_spec.56927+0x1d63a8>
ffffff80085d6054: aa1303e0     	mov	x0, x19
ffffff80085d6058: d2800001     	mov	x1, #0x0        // =0
ffffff80085d605c: 52800002     	mov	w2, #0x0        // =0
ffffff80085d6060: d2800003     	mov	x3, #0x0        // =0
ffffff80085d6064: 910d7c84     	add	x4, x4, #0x35f
ffffff80085d6068: 97fbe86c     	bl	0xffffff80084d0218 <device_create>
ffffff80085d606c: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085d6070: aa0003f4     	mov	x20, x0
ffffff80085d6074: 54000089     	b.ls	0xffffff80085d6084 <dw_hyn_dev_init+0x78>
ffffff80085d6078: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d607c: 910ca400     	add	x0, x0, #0x329
ffffff80085d6080: 97ecb3c9     	bl	0xffffff8008102fa4 <printk>
ffffff80085d6084: b00055d3     	adrp	x19, 0xffffff800908f000 <mouse_button_map+0x38>
ffffff80085d6088: aa1403e0     	mov	x0, x20
ffffff80085d608c: 911cc275     	add	x21, x19, #0x730
ffffff80085d6090: 9103a2a1     	add	x1, x21, #0xe8
ffffff80085d6094: 97fbdd07     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085d6098: 36f800a0     	tbz	w0, #0x1f, 0xffffff80085d60ac <dw_hyn_dev_init+0xa0>
ffffff80085d609c: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d60a0: f94076a1     	ldr	x1, [x21, #0xe8]
ffffff80085d60a4: 910d3c00     	add	x0, x0, #0x34f
ffffff80085d60a8: 97ecb3bf     	bl	0xffffff8008102fa4 <printk>
ffffff80085d60ac: 911cc275     	add	x21, x19, #0x730
ffffff80085d60b0: aa1403e0     	mov	x0, x20
ffffff80085d60b4: 910422a1     	add	x1, x21, #0x108
ffffff80085d60b8: 97fbdcfe     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085d60bc: 36f800a0     	tbz	w0, #0x1f, 0xffffff80085d60d0 <dw_hyn_dev_init+0xc4>
ffffff80085d60c0: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d60c4: f94086a1     	ldr	x1, [x21, #0x108]
ffffff80085d60c8: 910d3c00     	add	x0, x0, #0x34f
ffffff80085d60cc: 97ecb3b6     	bl	0xffffff8008102fa4 <printk>
ffffff80085d60d0: 911cc273     	add	x19, x19, #0x730
ffffff80085d60d4: aa1403e0     	mov	x0, x20
ffffff80085d60d8: 9104a261     	add	x1, x19, #0x128
ffffff80085d60dc: 97fbdcf5     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085d60e0: 36f800a0     	tbz	w0, #0x1f, 0xffffff80085d60f4 <dw_hyn_dev_init+0xe8>
ffffff80085d60e4: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d60e8: f9409661     	ldr	x1, [x19, #0x128]
ffffff80085d60ec: 910d3c00     	add	x0, x0, #0x34f
ffffff80085d60f0: 97ecb3ad     	bl	0xffffff8008102fa4 <printk>
ffffff80085d60f4: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085d60f8: f94013f5     	ldr	x21, [sp, #0x20]
ffffff80085d60fc: a8c37bfd     	ldp	x29, x30, [sp], #0x30
ffffff80085d6100: d65f03c0     	ret

ffffff80085d6104 <hyn_resum>:
ffffff80085d6104: a9bb7bfd     	stp	x29, x30, [sp, #-0x50]!
ffffff80085d6108: 910003fd     	mov	x29, sp
ffffff80085d610c: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085d6110: d0002094     	adrp	x20, 0xffffff80089e8000 <xpad_table+0x210>
ffffff80085d6114: f90023f9     	str	x25, [sp, #0x40]
ffffff80085d6118: f0007693     	adrp	x19, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085d611c: 900034b9     	adrp	x25, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d6120: 912aa281     	add	x1, x20, #0xaa8
ffffff80085d6124: 9103c720     	add	x0, x25, #0xf1
ffffff80085d6128: 91042021     	add	x1, x1, #0x108
ffffff80085d612c: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085d6130: a90363f7     	stp	x23, x24, [sp, #0x30]
ffffff80085d6134: f9427675     	ldr	x21, [x19, #0x4e8]
ffffff80085d6138: 97ecb39b     	bl	0xffffff8008102fa4 <printk>
ffffff80085d613c: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d6140: aa1403f8     	mov	x24, x20
ffffff80085d6144: 394de800     	ldrb	w0, [x0, #0x37a]
ffffff80085d6148: 350000a0     	cbnz	w0, 0xffffff80085d615c <hyn_resum+0x58>
ffffff80085d614c: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d6150: 910dc800     	add	x0, x0, #0x372
ffffff80085d6154: 97ecb394     	bl	0xffffff8008102fa4 <printk>
ffffff80085d6158: 14000059     	b	0xffffff80085d62bc <hyn_resum+0x1b8>
ffffff80085d615c: 910302b6     	add	x22, x21, #0xc0
ffffff80085d6160: f94016c0     	ldr	x0, [x22, #0x28]
ffffff80085d6164: b4000060     	cbz	x0, 0xffffff80085d6170 <hyn_resum+0x6c>
ffffff80085d6168: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085d616c: 54000a29     	b.ls	0xffffff80085d62b0 <hyn_resum+0x1ac>
ffffff80085d6170: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d6174: 52800021     	mov	w1, #0x1        // =1
ffffff80085d6178: 9113a277     	add	x23, x19, #0x4e8
ffffff80085d617c: 940004d6     	bl	0xffffff80085d74d4 <hyn_power_source_ctrl>
ffffff80085d6180: f9400ae0     	ldr	x0, [x23, #0x10]
ffffff80085d6184: f9400c00     	ldr	x0, [x0, #0x18]
ffffff80085d6188: d63f0000     	blr	x0
ffffff80085d618c: f9427674     	ldr	x20, [x19, #0x4e8]
ffffff80085d6190: 394da680     	ldrb	w0, [x20, #0x369]
ffffff80085d6194: 340000c0     	cbz	w0, 0xffffff80085d61ac <hyn_resum+0xa8>
ffffff80085d6198: f9400ae0     	ldr	x0, [x23, #0x10]
ffffff80085d619c: f9402001     	ldr	x1, [x0, #0x40]
ffffff80085d61a0: 52800020     	mov	w0, #0x1        // =1
ffffff80085d61a4: d63f0020     	blr	x1
ffffff80085d61a8: 14000016     	b	0xffffff80085d6200 <hyn_resum+0xfc>
ffffff80085d61ac: 394dae80     	ldrb	w0, [x20, #0x36b]
ffffff80085d61b0: 34000280     	cbz	w0, 0xffffff80085d6200 <hyn_resum+0xfc>
ffffff80085d61b4: 912aa318     	add	x24, x24, #0xaa8
ffffff80085d61b8: 97ffff41     	bl	0xffffff80085d5ebc <hyn_eic_irq_disable>
ffffff80085d61bc: 91046314     	add	x20, x24, #0x118
ffffff80085d61c0: 9103c720     	add	x0, x25, #0xf1
ffffff80085d61c4: aa1403e1     	mov	x1, x20
ffffff80085d61c8: 97ecb377     	bl	0xffffff8008102fa4 <printk>
ffffff80085d61cc: f0007680     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085d61d0: f9427401     	ldr	x1, [x0, #0x4e8]
ffffff80085d61d4: f941c020     	ldr	x0, [x1, #0x380]
ffffff80085d61d8: b4000140     	cbz	x0, 0xffffff80085d6200 <hyn_resum+0xfc>
ffffff80085d61dc: f941c821     	ldr	x1, [x1, #0x390]
ffffff80085d61e0: b4000101     	cbz	x1, 0xffffff80085d6200 <hyn_resum+0xfc>
ffffff80085d61e4: 97f8b645     	bl	0xffffff8008403af8 <pinctrl_select_state>
ffffff80085d61e8: 2a0003e2     	mov	w2, w0
ffffff80085d61ec: 36f800a2     	tbz	w2, #0x1f, 0xffffff80085d6200 <hyn_resum+0xfc>
ffffff80085d61f0: 900034a0     	adrp	x0, 0xffffff8008c6a000 <num_spec.56927+0x1d93a8>
ffffff80085d61f4: aa1403e1     	mov	x1, x20
ffffff80085d61f8: 910e4400     	add	x0, x0, #0x391
ffffff80085d61fc: 97ecb36a     	bl	0xffffff8008102fa4 <printk>
ffffff80085d6200: f9427661     	ldr	x1, [x19, #0x4e8]
ffffff80085d6204: 9113a260     	add	x0, x19, #0x4e8
ffffff80085d6208: 394de021     	ldrb	w1, [x1, #0x378]
ffffff80085d620c: 340000c1     	cbz	w1, 0xffffff80085d6224 <hyn_resum+0x120>
ffffff80085d6210: f9400800     	ldr	x0, [x0, #0x10]
ffffff80085d6214: 52800021     	mov	w1, #0x1        // =1
ffffff80085d6218: f9401802     	ldr	x2, [x0, #0x30]
ffffff80085d621c: 52800260     	mov	w0, #0x13       // =19
ffffff80085d6220: d63f0040     	blr	x2
ffffff80085d6224: f9427661     	ldr	x1, [x19, #0x4e8]
ffffff80085d6228: 9113a260     	add	x0, x19, #0x4e8
ffffff80085d622c: 394de421     	ldrb	w1, [x1, #0x379]
ffffff80085d6230: 340000c1     	cbz	w1, 0xffffff80085d6248 <hyn_resum+0x144>
ffffff80085d6234: f9400800     	ldr	x0, [x0, #0x10]
ffffff80085d6238: 52800021     	mov	w1, #0x1        // =1
ffffff80085d623c: f9401802     	ldr	x2, [x0, #0x30]
ffffff80085d6240: 52800220     	mov	w0, #0x11       // =17
ffffff80085d6244: d63f0040     	blr	x2
ffffff80085d6248: 910602b5     	add	x21, x21, #0x180
ffffff80085d624c: b94006a0     	ldr	w0, [x21, #0x4]
ffffff80085d6250: 36080120     	tbz	w0, #0x1, 0xffffff80085d6274 <hyn_resum+0x170>
ffffff80085d6254: 394022a2     	ldrb	w2, [x21, #0x8]
ffffff80085d6258: 52800021     	mov	w1, #0x1        // =1
ffffff80085d625c: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d6260: 52800003     	mov	w3, #0x0        // =0
ffffff80085d6264: 91008042     	add	x2, x2, #0x20
ffffff80085d6268: f9400c00     	ldr	x0, [x0, #0x18]
ffffff80085d626c: b8627ac2     	ldr	w2, [x22, x2, lsl #2]
ffffff80085d6270: 97ffc883     	bl	0xffffff80085c847c <input_event>
ffffff80085d6274: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d6278: 97fffd53     	bl	0xffffff80085d57c4 <release_all_finger>
ffffff80085d627c: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d6280: 52800001     	mov	w1, #0x0        // =0
ffffff80085d6284: 52800002     	mov	w2, #0x0        // =0
ffffff80085d6288: 52800003     	mov	w3, #0x0        // =0
ffffff80085d628c: f9400c00     	ldr	x0, [x0, #0x18]
ffffff80085d6290: 97ffc87b     	bl	0xffffff80085c847c <input_event>
ffffff80085d6294: b90006bf     	str	wzr, [x21, #0x4]
ffffff80085d6298: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d629c: 52800021     	mov	w1, #0x1        // =1
ffffff80085d62a0: 940004c9     	bl	0xffffff80085d75c4 <hyn_irq_set>
ffffff80085d62a4: f9427660     	ldr	x0, [x19, #0x4e8]
ffffff80085d62a8: 390de81f     	strb	wzr, [x0, #0x37a]
ffffff80085d62ac: 14000004     	b	0xffffff80085d62bc <hyn_resum+0x1b8>
ffffff80085d62b0: f9401ac1     	ldr	x1, [x22, #0x30]
ffffff80085d62b4: 97f8b611     	bl	0xffffff8008403af8 <pinctrl_select_state>
ffffff80085d62b8: 17ffffae     	b	0xffffff80085d6170 <hyn_resum+0x6c>
ffffff80085d62bc: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085d62c0: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085d62c4: a94363f7     	ldp	x23, x24, [sp, #0x30]
ffffff80085d62c8: f94023f9     	ldr	x25, [sp, #0x40]
ffffff80085d62cc: a8c57bfd     	ldp	x29, x30, [sp], #0x50
ffffff80085d62d0: d65f03c0     	ret
