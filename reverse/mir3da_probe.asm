
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085ea35c <mir3da_probe>:
ffffff80085ea35c: a9b87bfd     	stp	x29, x30, [sp, #-0x80]!
ffffff80085ea360: 910003fd     	mov	x29, sp
ffffff80085ea364: a90363f7     	stp	x23, x24, [sp, #0x30]
ffffff80085ea368: a9046bf9     	stp	x25, x26, [sp, #0x40]
ffffff80085ea36c: aa0003f8     	mov	x24, x0
ffffff80085ea370: f00075f9     	adrp	x25, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085ea374: f0005000     	adrp	x0, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085ea378: 3901dfbf     	strb	wzr, [x29, #0x77]
ffffff80085ea37c: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085ea380: 91160334     	add	x20, x25, #0x580
ffffff80085ea384: f90033a0     	str	x0, [x29, #0x60]
ffffff80085ea388: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085ea38c: a90573fb     	stp	x27, x28, [sp, #0x50]
ffffff80085ea390: f9478401     	ldr	x1, [x0, #0xf08]
ffffff80085ea394: 12800017     	mov	w23, #-0x1      // =-1
ffffff80085ea398: f9003fa1     	str	x1, [x29, #0x78]
ffffff80085ea39c: 394f0281     	ldrb	w1, [x20, #0x3c0]
ffffff80085ea3a0: 7100043f     	cmp	w1, #0x1
ffffff80085ea3a4: 54002f60     	b.eq	0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea3a8: f9400f00     	ldr	x0, [x24, #0x18]
ffffff80085ea3ac: f9400801     	ldr	x1, [x0, #0x10]
ffffff80085ea3b0: f9400821     	ldr	x1, [x1, #0x10]
ffffff80085ea3b4: d63f0020     	blr	x1
ffffff80085ea3b8: 12000016     	and	w22, w0, #0x1
ffffff80085ea3bc: 37000160     	tbnz	w0, #0x0, 0xffffff80085ea3e8 <mir3da_probe+0x8c>
ffffff80085ea3c0: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea3c4: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea3c8: 36000280     	tbz	w0, #0x0, 0xffffff80085ea418 <mir3da_probe+0xbc>
ffffff80085ea3cc: f0002181     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085ea3d0: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea3d4: 91146021     	add	x1, x1, #0x518
ffffff80085ea3d8: 9120d400     	add	x0, x0, #0x835
ffffff80085ea3dc: 91036021     	add	x1, x1, #0xd8
ffffff80085ea3e0: 97ec62f1     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea3e4: 1400000d     	b	0xffffff80085ea418 <mir3da_probe+0xbc>
ffffff80085ea3e8: b0005535     	adrp	x21, 0xffffff800908f000 <mouse_button_map+0x38>
ffffff80085ea3ec: 913622a0     	add	x0, x21, #0xd88
ffffff80085ea3f0: 91054000     	add	x0, x0, #0x150
ffffff80085ea3f4: 940005cf     	bl	0xffffff80085ebb30 <mir3da_install_general_ops>
ffffff80085ea3f8: 2a0003f7     	mov	w23, w0
ffffff80085ea3fc: 34000120     	cbz	w0, 0xffffff80085ea420 <mir3da_probe+0xc4>
ffffff80085ea400: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea404: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea408: 36000080     	tbz	w0, #0x0, 0xffffff80085ea418 <mir3da_probe+0xbc>
ffffff80085ea40c: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea410: 91217400     	add	x0, x0, #0x85d
ffffff80085ea414: 97ec62e4     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea418: 52800017     	mov	w23, #0x0       // =0
ffffff80085ea41c: 1400015d     	b	0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea420: 90005be0     	adrp	x0, 0xffffff8009166000 <iter.40910+0x2048>
ffffff80085ea424: 52901801     	mov	w1, #0x80c0     // =32960
ffffff80085ea428: 72a02801     	movk	w1, #0x140, lsl #16
ffffff80085ea42c: d2803702     	mov	x2, #0x1b8      // =440
ffffff80085ea430: f945a400     	ldr	x0, [x0, #0xb48]
ffffff80085ea434: 97eff175     	bl	0xffffff80081e6a08 <kmem_cache_alloc_trace>
ffffff80085ea438: aa0003f3     	mov	x19, x0
ffffff80085ea43c: b4000580     	cbz	x0, 0xffffff80085ea4ec <mir3da_probe+0x190>
ffffff80085ea440: 2a1603e1     	mov	w1, w22
ffffff80085ea444: 2a1603e2     	mov	w2, w22
ffffff80085ea448: 9101dfa3     	add	x3, x29, #0x77
ffffff80085ea44c: aa1803e0     	mov	x0, x24
ffffff80085ea450: f9000698     	str	x24, [x20, #0x8]
ffffff80085ea454: 97fffe22     	bl	0xffffff80085e9cdc <mir3da_i2c_read>
ffffff80085ea458: 2a0003e2     	mov	w2, w0
ffffff80085ea45c: 3941dfa1     	ldrb	w1, [x29, #0x77]
ffffff80085ea460: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea464: 9121f000     	add	x0, x0, #0x87c
ffffff80085ea468: 97ec62cf     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea46c: aa1803e0     	mov	x0, x24
ffffff80085ea470: 94000734     	bl	0xffffff80085ec140 <mir3da_core_init>
ffffff80085ea474: 36f80120     	tbz	w0, #0x1f, 0xffffff80085ea498 <mir3da_probe+0x13c>
ffffff80085ea478: d0005521     	adrp	x1, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea47c: 2a0003f7     	mov	w23, w0
ffffff80085ea480: b9418821     	ldr	w1, [x1, #0x188]
ffffff80085ea484: 36002861     	tbz	w1, #0x0, 0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea488: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea48c: 91226400     	add	x0, x0, #0x899
ffffff80085ea490: 97ec62c5     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea494: 1400013f     	b	0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea498: 528000c0     	mov	w0, #0x6        // =6
ffffff80085ea49c: b9058320     	str	w0, [x25, #0x580]
ffffff80085ea4a0: aa1303e0     	mov	x0, x19
ffffff80085ea4a4: f0003401     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea4a8: 910f2282     	add	x2, x20, #0x3c8
ffffff80085ea4ac: 9122d821     	add	x1, x1, #0x8b6
ffffff80085ea4b0: f9005f13     	str	x19, [x24, #0xb8]
ffffff80085ea4b4: f8020418     	str	x24, [x0], #0x20
ffffff80085ea4b8: 97ec3c98     	bl	0xffffff80080f9718 <__mutex_init>
ffffff80085ea4bc: b9000e7f     	str	wzr, [x19, #0xc]
ffffff80085ea4c0: 52800640     	mov	w0, #0x32       // =50
ffffff80085ea4c4: b9000a60     	str	w0, [x19, #0x8]
ffffff80085ea4c8: 97ff6d03     	bl	0xffffff80085c58d4 <input_allocate_device>
ffffff80085ea4cc: aa0003f4     	mov	x20, x0
ffffff80085ea4d0: b5000120     	cbnz	x0, 0xffffff80085ea4f4 <mir3da_probe+0x198>
ffffff80085ea4d4: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea4d8: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea4dc: 36000080     	tbz	w0, #0x0, 0xffffff80085ea4ec <mir3da_probe+0x190>
ffffff80085ea4e0: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea4e4: 91233000     	add	x0, x0, #0x8cc
ffffff80085ea4e8: 97ec62af     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea4ec: 12800177     	mov	w23, #-0xc      // =-12
ffffff80085ea4f0: 14000128     	b	0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea4f4: f0003401     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea4f8: 1280ffe2     	mov	w2, #-0x800     // =-2048
ffffff80085ea4fc: 9123c021     	add	x1, x1, #0x8f0
ffffff80085ea500: 52810003     	mov	w3, #0x800      // =2048
ffffff80085ea504: f9000001     	str	x1, [x0]
ffffff80085ea508: 52800004     	mov	w4, #0x0        // =0
ffffff80085ea50c: 52800001     	mov	w1, #0x0        // =0
ffffff80085ea510: 52800005     	mov	w5, #0x0        // =0
ffffff80085ea514: 5280031c     	mov	w28, #0x18      // =24
ffffff80085ea518: d280011b     	mov	x27, #0x8       // =8
ffffff80085ea51c: 7900301c     	strh	w28, [x0, #0x18]
ffffff80085ea520: 9100a299     	add	x25, x20, #0x28
ffffff80085ea524: f900141b     	str	x27, [x0, #0x28]
ffffff80085ea528: 97ff710d     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085ea52c: aa1403e0     	mov	x0, x20
ffffff80085ea530: 2a1603e1     	mov	w1, w22
ffffff80085ea534: 1280ffe2     	mov	w2, #-0x800     // =-2048
ffffff80085ea538: 52810003     	mov	w3, #0x800      // =2048
ffffff80085ea53c: 52800004     	mov	w4, #0x0        // =0
ffffff80085ea540: 52800005     	mov	w5, #0x0        // =0
ffffff80085ea544: 97ff7106     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085ea548: 1280ffe2     	mov	w2, #-0x800     // =-2048
ffffff80085ea54c: 52810003     	mov	w3, #0x800      // =2048
ffffff80085ea550: 52800004     	mov	w4, #0x0        // =0
ffffff80085ea554: 52800005     	mov	w5, #0x0        // =0
ffffff80085ea558: aa1403e0     	mov	x0, x20
ffffff80085ea55c: 52800041     	mov	w1, #0x2        // =2
ffffff80085ea560: 97ff70ff     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085ea564: f9401e81     	ldr	x1, [x20, #0x38]
ffffff80085ea568: d2800200     	mov	x0, #0x10       // =16
ffffff80085ea56c: b3503c00     	bfi	x0, x0, #48, #16
ffffff80085ea570: aa000020     	orr	x0, x1, x0
ffffff80085ea574: aa1903e1     	mov	x1, x25
ffffff80085ea578: f9001e80     	str	x0, [x20, #0x38]
ffffff80085ea57c: 52800060     	mov	w0, #0x3        // =3
ffffff80085ea580: 940d248f     	bl	0xffffff80089337bc <set_bit>
ffffff80085ea584: aa1903e1     	mov	x1, x25
ffffff80085ea588: 2a1603e0     	mov	w0, w22
ffffff80085ea58c: 940d248c     	bl	0xffffff80089337bc <set_bit>
ffffff80085ea590: f9015e93     	str	x19, [x20, #0x2b8]
ffffff80085ea594: aa1403e0     	mov	x0, x20
ffffff80085ea598: 97ff6fa7     	bl	0xffffff80085c6434 <input_register_device>
ffffff80085ea59c: 2a0003f9     	mov	w25, w0
ffffff80085ea5a0: 34000100     	cbz	w0, 0xffffff80085ea5c0 <mir3da_probe+0x264>
ffffff80085ea5a4: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea5a8: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea5ac: 36001ec0     	tbz	w0, #0x0, 0xffffff80085ea984 <mir3da_probe+0x628>
ffffff80085ea5b0: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea5b4: 9123f800     	add	x0, x0, #0x8fe
ffffff80085ea5b8: 97ec627b     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea5bc: 140000f2     	b	0xffffff80085ea984 <mir3da_probe+0x628>
ffffff80085ea5c0: b27b7be0     	mov	x0, #0xfffffffe0 // =68719476704
ffffff80085ea5c4: f9002260     	str	x0, [x19, #0x40]
ffffff80085ea5c8: 91012260     	add	x0, x19, #0x48
ffffff80085ea5cc: f9000e74     	str	x20, [x19, #0x18]
ffffff80085ea5d0: f9002660     	str	x0, [x19, #0x48]
ffffff80085ea5d4: 52a00401     	mov	w1, #0x200000   // =2097152
ffffff80085ea5d8: d2800002     	mov	x2, #0x0        // =0
ffffff80085ea5dc: d2800003     	mov	x3, #0x0        // =0
ffffff80085ea5e0: f9000400     	str	x0, [x0, #0x8]
ffffff80085ea5e4: f0ffffe0     	adrp	x0, 0xffffff80085e9000 <mir3da_detect+0x34>
ffffff80085ea5e8: 91038000     	add	x0, x0, #0xe0
ffffff80085ea5ec: f9002e60     	str	x0, [x19, #0x58]
ffffff80085ea5f0: 91018260     	add	x0, x19, #0x60
ffffff80085ea5f4: f0002196     	adrp	x22, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085ea5f8: 97ecb849     	bl	0xffffff800811871c <init_timer_key>
ffffff80085ea5fc: b900f67f     	str	wzr, [x19, #0xf4]
ffffff80085ea600: f0ffd6a0     	adrp	x0, 0xffffff80080c1000 <insert_work>
ffffff80085ea604: b901b27f     	str	wzr, [x19, #0x1b0]
ffffff80085ea608: 91153000     	add	x0, x0, #0x54c
ffffff80085ea60c: f90037a0     	str	x0, [x29, #0x68]
ffffff80085ea610: f9003e60     	str	x0, [x19, #0x78]
ffffff80085ea614: 91010260     	add	x0, x19, #0x40
ffffff80085ea618: f9004260     	str	x0, [x19, #0x80]
ffffff80085ea61c: 52807d00     	mov	w0, #0x3e8      // =1000
ffffff80085ea620: b900f260     	str	w0, [x19, #0xf0]
ffffff80085ea624: 97ff6cac     	bl	0xffffff80085c58d4 <input_allocate_device>
ffffff80085ea628: aa0003fa     	mov	x26, x0
ffffff80085ea62c: b5000100     	cbnz	x0, 0xffffff80085ea64c <mir3da_probe+0x2f0>
ffffff80085ea630: 911462c1     	add	x1, x22, #0x518
ffffff80085ea634: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea638: 91249400     	add	x0, x0, #0x925
ffffff80085ea63c: 91036021     	add	x1, x1, #0xd8
ffffff80085ea640: 12800179     	mov	w25, #-0xc      // =-12
ffffff80085ea644: 97ec6258     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea648: 140000cd     	b	0xffffff80085ea97c <mir3da_probe+0x620>
ffffff80085ea64c: f0003401     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea650: 7900301c     	strh	w28, [x0, #0x18]
ffffff80085ea654: 91250c21     	add	x1, x1, #0x943
ffffff80085ea658: f900141b     	str	x27, [x0, #0x28]
ffffff80085ea65c: f9000001     	str	x1, [x0]
ffffff80085ea660: 52800002     	mov	w2, #0x0        // =0
ffffff80085ea664: 52800001     	mov	w1, #0x0        // =0
ffffff80085ea668: 529fffe3     	mov	w3, #0xffff     // =65535
ffffff80085ea66c: 52800004     	mov	w4, #0x0        // =0
ffffff80085ea670: 52800005     	mov	w5, #0x0        // =0
ffffff80085ea674: 97ff70ba     	bl	0xffffff80085c695c <input_set_abs_params>
ffffff80085ea678: f9015f53     	str	x19, [x26, #0x2b8]
ffffff80085ea67c: aa1a03e0     	mov	x0, x26
ffffff80085ea680: 97ff6f6d     	bl	0xffffff80085c6434 <input_register_device>
ffffff80085ea684: 2a0003f9     	mov	w25, w0
ffffff80085ea688: 36f800f9     	tbz	w25, #0x1f, 0xffffff80085ea6a4 <mir3da_probe+0x348>
ffffff80085ea68c: 911462c1     	add	x1, x22, #0x518
ffffff80085ea690: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea694: 91036021     	add	x1, x1, #0xd8
ffffff80085ea698: 91254000     	add	x0, x0, #0x950
ffffff80085ea69c: 97ec6242     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea6a0: 140000b5     	b	0xffffff80085ea974 <mir3da_probe+0x618>
ffffff80085ea6a4: b27b7be0     	mov	x0, #0xfffffffe0 // =68719476704
ffffff80085ea6a8: f9008260     	str	x0, [x19, #0x100]
ffffff80085ea6ac: 91042260     	add	x0, x19, #0x108
ffffff80085ea6b0: f9007e7a     	str	x26, [x19, #0xf8]
ffffff80085ea6b4: f9008660     	str	x0, [x19, #0x108]
ffffff80085ea6b8: 52a00401     	mov	w1, #0x200000   // =2097152
ffffff80085ea6bc: d2800002     	mov	x2, #0x0        // =0
ffffff80085ea6c0: d2800003     	mov	x3, #0x0        // =0
ffffff80085ea6c4: f9000400     	str	x0, [x0, #0x8]
ffffff80085ea6c8: f0ffffe0     	adrp	x0, 0xffffff80085e9000 <mir3da_detect+0x34>
ffffff80085ea6cc: 911e4000     	add	x0, x0, #0x790
ffffff80085ea6d0: f9008e60     	str	x0, [x19, #0x118]
ffffff80085ea6d4: 91048260     	add	x0, x19, #0x120
ffffff80085ea6d8: 97ecb811     	bl	0xffffff800811871c <init_timer_key>
ffffff80085ea6dc: f94037a0     	ldr	x0, [x29, #0x68]
ffffff80085ea6e0: 911462c1     	add	x1, x22, #0x518
ffffff80085ea6e4: f9009e60     	str	x0, [x19, #0x138]
ffffff80085ea6e8: 91040260     	add	x0, x19, #0x100
ffffff80085ea6ec: f900a260     	str	x0, [x19, #0x140]
ffffff80085ea6f0: 91026021     	add	x1, x1, #0x98
ffffff80085ea6f4: f9400e60     	ldr	x0, [x19, #0x18]
ffffff80085ea6f8: 9108c000     	add	x0, x0, #0x230
ffffff80085ea6fc: 97f23d0b     	bl	0xffffff8008279b28 <sysfs_create_group>
ffffff80085ea700: 34000120     	cbz	w0, 0xffffff80085ea724 <mir3da_probe+0x3c8>
ffffff80085ea704: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea708: 128002b9     	mov	w25, #-0x16     // =-22
ffffff80085ea70c: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea710: 360012e0     	tbz	w0, #0x0, 0xffffff80085ea96c <mir3da_probe+0x610>
ffffff80085ea714: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea718: 9125b800     	add	x0, x0, #0x96e
ffffff80085ea71c: 97ec6222     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea720: 14000093     	b	0xffffff80085ea96c <mir3da_probe+0x610>
ffffff80085ea724: 913622a0     	add	x0, x21, #0xd88
ffffff80085ea728: 91040000     	add	x0, x0, #0x100
ffffff80085ea72c: 97fa04d3     	bl	0xffffff800846ba78 <misc_register>
ffffff80085ea730: 2a0003f9     	mov	w25, w0
ffffff80085ea734: 34000140     	cbz	w0, 0xffffff80085ea75c <mir3da_probe+0x400>
ffffff80085ea738: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea73c: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea740: 360010c0     	tbz	w0, #0x0, 0xffffff80085ea958 <mir3da_probe+0x5fc>
ffffff80085ea744: 911462c1     	add	x1, x22, #0x518
ffffff80085ea748: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea74c: 91036021     	add	x1, x1, #0xd8
ffffff80085ea750: 91264c00     	add	x0, x0, #0x993
ffffff80085ea754: 97ec6214     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea758: 14000080     	b	0xffffff80085ea958 <mir3da_probe+0x5fc>
ffffff80085ea75c: f00075e0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085ea760: f0003401     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea764: 91160002     	add	x2, x0, #0x580
ffffff80085ea768: 9126ec21     	add	x1, x1, #0x9bb
ffffff80085ea76c: d2800000     	mov	x0, #0x0        // =0
ffffff80085ea770: 910f2042     	add	x2, x2, #0x3c8
ffffff80085ea774: 97fba713     	bl	0xffffff80084d43c0 <__class_create>
ffffff80085ea778: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085ea77c: aa0003f4     	mov	x20, x0
ffffff80085ea780: 540000e9     	b.ls	0xffffff80085ea79c <mir3da_probe+0x440>
ffffff80085ea784: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea788: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea78c: 36200080     	tbz	w0, #0x4, 0xffffff80085ea79c <mir3da_probe+0x440>
ffffff80085ea790: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea794: 91271800     	add	x0, x0, #0x9c6
ffffff80085ea798: 97ec6203     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea79c: b00033e4     	adrp	x4, 0xffffff8008c67000 <num_spec.56927+0x1d63a8>
ffffff80085ea7a0: aa1403e0     	mov	x0, x20
ffffff80085ea7a4: d2800001     	mov	x1, #0x0        // =0
ffffff80085ea7a8: 52800002     	mov	w2, #0x0        // =0
ffffff80085ea7ac: d2800003     	mov	x3, #0x0        // =0
ffffff80085ea7b0: 910d7c84     	add	x4, x4, #0x35f
ffffff80085ea7b4: 97fb9699     	bl	0xffffff80084d0218 <device_create>
ffffff80085ea7b8: b140041f     	cmn	x0, #0x1, lsl #12 // =0x1000
ffffff80085ea7bc: aa0003f4     	mov	x20, x0
ffffff80085ea7c0: 540000e9     	b.ls	0xffffff80085ea7dc <mir3da_probe+0x480>
ffffff80085ea7c4: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea7c8: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea7cc: 36200080     	tbz	w0, #0x4, 0xffffff80085ea7dc <mir3da_probe+0x480>
ffffff80085ea7d0: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea7d4: 9127d000     	add	x0, x0, #0x9f4
ffffff80085ea7d8: 97ec61f3     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea7dc: 913622b6     	add	x22, x21, #0xd88
ffffff80085ea7e0: aa1403e0     	mov	x0, x20
ffffff80085ea7e4: 9106a2c1     	add	x1, x22, #0x1a8
ffffff80085ea7e8: 97fb8b32     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea7ec: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea80c <mir3da_probe+0x4b0>
ffffff80085ea7f0: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea7f4: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea7f8: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea80c <mir3da_probe+0x4b0>
ffffff80085ea7fc: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea800: f940d6c1     	ldr	x1, [x22, #0x1a8]
ffffff80085ea804: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea808: 97ec61e7     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea80c: 913622b6     	add	x22, x21, #0xd88
ffffff80085ea810: aa1403e0     	mov	x0, x20
ffffff80085ea814: 910722c1     	add	x1, x22, #0x1c8
ffffff80085ea818: 97fb8b26     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea81c: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea83c <mir3da_probe+0x4e0>
ffffff80085ea820: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea824: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea828: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea83c <mir3da_probe+0x4e0>
ffffff80085ea82c: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea830: f940e6c1     	ldr	x1, [x22, #0x1c8]
ffffff80085ea834: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea838: 97ec61db     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea83c: 913622b6     	add	x22, x21, #0xd88
ffffff80085ea840: aa1403e0     	mov	x0, x20
ffffff80085ea844: 9107a2c1     	add	x1, x22, #0x1e8
ffffff80085ea848: 97fb8b1a     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea84c: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea86c <mir3da_probe+0x510>
ffffff80085ea850: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea854: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea858: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea86c <mir3da_probe+0x510>
ffffff80085ea85c: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea860: f940f6c1     	ldr	x1, [x22, #0x1e8]
ffffff80085ea864: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea868: 97ec61cf     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea86c: 913622b6     	add	x22, x21, #0xd88
ffffff80085ea870: aa1403e0     	mov	x0, x20
ffffff80085ea874: 910822c1     	add	x1, x22, #0x208
ffffff80085ea878: 97fb8b0e     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea87c: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea89c <mir3da_probe+0x540>
ffffff80085ea880: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea884: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea888: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea89c <mir3da_probe+0x540>
ffffff80085ea88c: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea890: f94106c1     	ldr	x1, [x22, #0x208]
ffffff80085ea894: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea898: 97ec61c3     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea89c: 913622b6     	add	x22, x21, #0xd88
ffffff80085ea8a0: aa1403e0     	mov	x0, x20
ffffff80085ea8a4: 9108a2c1     	add	x1, x22, #0x228
ffffff80085ea8a8: 97fb8b02     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea8ac: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea8cc <mir3da_probe+0x570>
ffffff80085ea8b0: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea8b4: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea8b8: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea8cc <mir3da_probe+0x570>
ffffff80085ea8bc: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea8c0: f94116c1     	ldr	x1, [x22, #0x228]
ffffff80085ea8c4: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea8c8: 97ec61b7     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea8cc: aa1803e0     	mov	x0, x24
ffffff80085ea8d0: 940006a4     	bl	0xffffff80085ec360 <mir3da_step_count_init>
ffffff80085ea8d4: b901867f     	str	wzr, [x19, #0x184]
ffffff80085ea8d8: 913622b3     	add	x19, x21, #0xd88
ffffff80085ea8dc: aa1403e0     	mov	x0, x20
ffffff80085ea8e0: 91092261     	add	x1, x19, #0x248
ffffff80085ea8e4: 97fb8af3     	bl	0xffffff80084cd4b0 <device_create_file>
ffffff80085ea8e8: 36f80100     	tbz	w0, #0x1f, 0xffffff80085ea908 <mir3da_probe+0x5ac>
ffffff80085ea8ec: d0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085ea8f0: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085ea8f4: 362000a0     	tbz	w0, #0x4, 0xffffff80085ea908 <mir3da_probe+0x5ac>
ffffff80085ea8f8: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea8fc: f9412661     	ldr	x1, [x19, #0x248]
ffffff80085ea900: 9128a000     	add	x0, x0, #0xa28
ffffff80085ea904: 97ec61a8     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea908: aa1803e0     	mov	x0, x24
ffffff80085ea90c: 940006c3     	bl	0xffffff80085ec418 <mir3da_int1_reg_init>
ffffff80085ea910: 97fffe56     	bl	0xffffff80085ea268 <mir3da_int1_gpio_init>
ffffff80085ea914: 91008300     	add	x0, x24, #0x20
ffffff80085ea918: 97fbc5a2     	bl	0xffffff80084dbfa0 <pm_runtime_enable>
ffffff80085ea91c: 913622a1     	add	x1, x21, #0xd88
ffffff80085ea920: b0005440     	adrp	x0, 0xffffff8009073000 <bridge_lock+0x10>
ffffff80085ea924: 9103a021     	add	x1, x1, #0xe8
ffffff80085ea928: 9127e000     	add	x0, x0, #0x9f8
ffffff80085ea92c: 97eb7a0c     	bl	0xffffff80080c915c <blocking_notifier_chain_register>
ffffff80085ea930: 2a0003e1     	mov	w1, w0
ffffff80085ea934: 34000080     	cbz	w0, 0xffffff80085ea944 <mir3da_probe+0x5e8>
ffffff80085ea938: f0003400     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085ea93c: 91295000     	add	x0, x0, #0xa54
ffffff80085ea940: 97ec6199     	bl	0xffffff8008102fa4 <printk>
ffffff80085ea944: f00075e0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085ea948: 52800021     	mov	w1, #0x1        // =1
ffffff80085ea94c: 91160000     	add	x0, x0, #0x580
ffffff80085ea950: 390f0001     	strb	w1, [x0, #0x3c0]
ffffff80085ea954: 1400000f     	b	0xffffff80085ea990 <mir3da_probe+0x634>
ffffff80085ea958: f9400e60     	ldr	x0, [x19, #0x18]
ffffff80085ea95c: 911462c1     	add	x1, x22, #0x518
ffffff80085ea960: 91026021     	add	x1, x1, #0x98
ffffff80085ea964: 9108c000     	add	x0, x0, #0x230
ffffff80085ea968: 97f23d21     	bl	0xffffff8008279dec <sysfs_remove_group>
ffffff80085ea96c: f9407e60     	ldr	x0, [x19, #0xf8]
ffffff80085ea970: 97ff74f2     	bl	0xffffff80085c7d38 <input_unregister_device>
ffffff80085ea974: aa1a03e0     	mov	x0, x26
ffffff80085ea978: 97ff6d7a     	bl	0xffffff80085c5f60 <input_free_device>
ffffff80085ea97c: f9400e60     	ldr	x0, [x19, #0x18]
ffffff80085ea980: 97ff74ee     	bl	0xffffff80085c7d38 <input_unregister_device>
ffffff80085ea984: aa1403e0     	mov	x0, x20
ffffff80085ea988: 2a1903f7     	mov	w23, w25
ffffff80085ea98c: 97ff6d75     	bl	0xffffff80085c5f60 <input_free_device>
ffffff80085ea990: f94033a1     	ldr	x1, [x29, #0x60]
ffffff80085ea994: 2a1703e0     	mov	w0, w23
ffffff80085ea998: f9403fa2     	ldr	x2, [x29, #0x78]
ffffff80085ea99c: f9478421     	ldr	x1, [x1, #0xf08]
ffffff80085ea9a0: eb01005f     	cmp	x2, x1
ffffff80085ea9a4: 54000040     	b.eq	0xffffff80085ea9ac <mir3da_probe+0x650>
ffffff80085ea9a8: 97eaf3b1     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085ea9ac: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085ea9b0: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085ea9b4: a94363f7     	ldp	x23, x24, [sp, #0x30]
ffffff80085ea9b8: a9446bf9     	ldp	x25, x26, [sp, #0x40]
ffffff80085ea9bc: a94573fb     	ldp	x27, x28, [sp, #0x50]
ffffff80085ea9c0: a8c87bfd     	ldp	x29, x30, [sp], #0x80
ffffff80085ea9c4: d65f03c0     	ret

ffffff80085ea9c8 <NSA_NTO_calibrate>:
ffffff80085ea9c8: 52800000     	mov	w0, #0x0        // =0
ffffff80085ea9cc: d65f03c0     	ret

ffffff80085ea9d0 <NSA_NTO_auto_calibrate>:
ffffff80085ea9d0: 52800000     	mov	w0, #0x0        // =0
ffffff80085ea9d4: d65f03c0     	ret

ffffff80085ea9d8 <squareRoot>:
ffffff80085ea9d8: 52800001     	mov	w1, #0x0        // =0
ffffff80085ea9dc: 37f80200     	tbnz	w0, #0x1f, 0xffffff80085eaa1c <squareRoot+0x44>
ffffff80085ea9e0: 52800002     	mov	w2, #0x0        // =0
ffffff80085ea9e4: d2a80006     	mov	x6, #0x40000000 // =1073741824
ffffff80085ea9e8: 9ac228c3     	asr	x3, x6, x2
ffffff80085ea9ec: 11000842     	add	w2, w2, #0x2
ffffff80085ea9f0: 0b030025     	add	w5, w1, w3
ffffff80085ea9f4: 13017c21     	asr	w1, w1, #1
ffffff80085ea9f8: 6b0000bf     	cmp	w5, w0
ffffff80085ea9fc: 4b050004     	sub	w4, w0, w5
ffffff80085eaa00: 1a80d084     	csel	w4, w4, w0, le
ffffff80085eaa04: 2a030023     	orr	w3, w1, w3
ffffff80085eaa08: 6b0000bf     	cmp	w5, w0
ffffff80085eaa0c: 2a0403e0     	mov	w0, w4
ffffff80085eaa10: 1a81d061     	csel	w1, w3, w1, le
ffffff80085eaa14: 7100805f     	cmp	w2, #0x20
ffffff80085eaa18: 54fffe81     	b.ne	0xffffff80085ea9e8 <squareRoot+0x10>
ffffff80085eaa1c: 2a0103e0     	mov	w0, w1
ffffff80085eaa20: d65f03c0     	ret
