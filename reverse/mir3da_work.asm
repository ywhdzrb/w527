
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085e90e0 <mir3da_work_func>:
ffffff80085e90e0: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e90e4: 910003fd     	mov	x29, sp
ffffff80085e90e8: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085e90ec: 90005035     	adrp	x21, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e90f0: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e90f4: aa0003f3     	mov	x19, x0
ffffff80085e90f8: 790067bf     	strh	wzr, [x29, #0x32]
ffffff80085e90fc: f94786a0     	ldr	x0, [x21, #0xf08]
ffffff80085e9100: d1008274     	sub	x20, x19, #0x20
ffffff80085e9104: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085e9108: aa1403e0     	mov	x0, x20
ffffff80085e910c: 79006bbf     	strh	wzr, [x29, #0x34]
ffffff80085e9110: 79006fbf     	strh	wzr, [x29, #0x36]
ffffff80085e9114: 940d9033     	bl	0xffffff800894d1e0 <mutex_lock>
ffffff80085e9118: f85c0260     	ldur	x0, [x19, #-0x40]
ffffff80085e911c: 9100cba1     	add	x1, x29, #0x32
ffffff80085e9120: 9100d3a2     	add	x2, x29, #0x34
ffffff80085e9124: 9100dba3     	add	x3, x29, #0x36
ffffff80085e9128: 94000ee8     	bl	0xffffff80085eccc8 <mir3da_read_data>
ffffff80085e912c: 2a0003f6     	mov	w22, w0
ffffff80085e9130: aa1403e0     	mov	x0, x20
ffffff80085e9134: 90007614     	adrp	x20, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9138: 940d9295     	bl	0xffffff800894db8c <mutex_unlock>
ffffff80085e913c: 36f80116     	tbz	w22, #0x1f, 0xffffff80085e915c <mir3da_work_func+0x7c>
ffffff80085e9140: f0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085e9144: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085e9148: 360003c0     	tbz	w0, #0x0, 0xffffff80085e91c0 <mir3da_work_func+0xe0>
ffffff80085e914c: 90003420     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e9150: 91140400     	add	x0, x0, #0x501
ffffff80085e9154: 97ec6794     	bl	0xffffff8008102fa4 <printk>
ffffff80085e9158: 1400001a     	b	0xffffff80085e91c0 <mir3da_work_func+0xe0>
ffffff80085e915c: b9458283     	ldr	w3, [x20, #0x580]
ffffff80085e9160: 9100d3a1     	add	x1, x29, #0x34
ffffff80085e9164: 9100dba2     	add	x2, x29, #0x36
ffffff80085e9168: 9100cba0     	add	x0, x29, #0x32
ffffff80085e916c: 94000802     	bl	0xffffff80085eb174 <mir3da_direction_remap>
ffffff80085e9170: f85d8260     	ldur	x0, [x19, #-0x28]
ffffff80085e9174: 52800061     	mov	w1, #0x3        // =3
ffffff80085e9178: 79c067a3     	ldrsh	w3, [x29, #0x32]
ffffff80085e917c: 52800002     	mov	w2, #0x0        // =0
ffffff80085e9180: 97ff7cbf     	bl	0xffffff80085c847c <input_event>
ffffff80085e9184: f85d8260     	ldur	x0, [x19, #-0x28]
ffffff80085e9188: 52800061     	mov	w1, #0x3        // =3
ffffff80085e918c: 79c06ba3     	ldrsh	w3, [x29, #0x34]
ffffff80085e9190: 52800022     	mov	w2, #0x1        // =1
ffffff80085e9194: 97ff7cba     	bl	0xffffff80085c847c <input_event>
ffffff80085e9198: f85d8260     	ldur	x0, [x19, #-0x28]
ffffff80085e919c: 52800061     	mov	w1, #0x3        // =3
ffffff80085e91a0: 79c06fa3     	ldrsh	w3, [x29, #0x36]
ffffff80085e91a4: 52800042     	mov	w2, #0x2        // =2
ffffff80085e91a8: 97ff7cb5     	bl	0xffffff80085c847c <input_event>
ffffff80085e91ac: f85d8260     	ldur	x0, [x19, #-0x28]
ffffff80085e91b0: 52800001     	mov	w1, #0x0        // =0
ffffff80085e91b4: 52800002     	mov	w2, #0x0        // =0
ffffff80085e91b8: 52800003     	mov	w3, #0x0        // =0
ffffff80085e91bc: 97ff7cb0     	bl	0xffffff80085c847c <input_event>
ffffff80085e91c0: 91160281     	add	x1, x20, #0x580
ffffff80085e91c4: 79c067a2     	ldrsh	w2, [x29, #0x32]
ffffff80085e91c8: 91006023     	add	x3, x1, #0x18
ffffff80085e91cc: 531e7442     	lsl	w2, w2, #2
ffffff80085e91d0: b9401020     	ldr	w0, [x1, #0x10]
ffffff80085e91d4: 78205862     	strh	w2, [x3, w0, uxtw #1]
ffffff80085e91d8: 91046023     	add	x3, x1, #0x118
ffffff80085e91dc: 79c06ba2     	ldrsh	w2, [x29, #0x34]
ffffff80085e91e0: 531e7442     	lsl	w2, w2, #2
ffffff80085e91e4: 78205862     	strh	w2, [x3, w0, uxtw #1]
ffffff80085e91e8: 91086023     	add	x3, x1, #0x218
ffffff80085e91ec: 79c06fa2     	ldrsh	w2, [x29, #0x36]
ffffff80085e91f0: 531e7442     	lsl	w2, w2, #2
ffffff80085e91f4: 78205862     	strh	w2, [x3, w0, uxtw #1]
ffffff80085e91f8: 11000400     	add	w0, w0, #0x1
ffffff80085e91fc: 7100fc1f     	cmp	w0, #0x3f
ffffff80085e9200: 1a9f9000     	csel	w0, w0, wzr, ls
ffffff80085e9204: b9001020     	str	w0, [x1, #0x10]
ffffff80085e9208: b85c8260     	ldur	w0, [x19, #-0x38]
ffffff80085e920c: 97ecb1e8     	bl	0xffffff80081159ac <__msecs_to_jiffies>
ffffff80085e9210: aa0003e3     	mov	x3, x0
ffffff80085e9214: 90005021     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9218: 52800080     	mov	w0, #0x4        // =4
ffffff80085e921c: aa1303e2     	mov	x2, x19
ffffff80085e9220: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085e9224: 97eb60fd     	bl	0xffffff80080c1618 <queue_delayed_work_on>
ffffff80085e9228: f9401fa1     	ldr	x1, [x29, #0x38]
ffffff80085e922c: f94786a0     	ldr	x0, [x21, #0xf08]
ffffff80085e9230: eb00003f     	cmp	x1, x0
ffffff80085e9234: 54000040     	b.eq	0xffffff80085e923c <mir3da_work_func+0x15c>
ffffff80085e9238: 97eaf98d     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e923c: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e9240: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085e9244: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e9248: d65f03c0     	ret

ffffff80085e924c <mir3da_suspend>:
ffffff80085e924c: a9bf7bfd     	stp	x29, x30, [sp, #-0x10]!
ffffff80085e9250: 910003fd     	mov	x29, sp
ffffff80085e9254: f9404c00     	ldr	x0, [x0, #0x98]
ffffff80085e9258: b9400c01     	ldr	w1, [x0, #0xc]
ffffff80085e925c: 34000061     	cbz	w1, 0xffffff80085e9268 <mir3da_suspend+0x1c>
ffffff80085e9260: 91010000     	add	x0, x0, #0x40
ffffff80085e9264: 97eb640c     	bl	0xffffff80080c2294 <cancel_delayed_work_sync>
ffffff80085e9268: 52800000     	mov	w0, #0x0        // =0
ffffff80085e926c: a8c17bfd     	ldp	x29, x30, [sp], #0x10
ffffff80085e9270: d65f03c0     	ret

ffffff80085e9274 <mir3da_enable_store>:
ffffff80085e9274: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9278: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff80085e927c: 910003fd     	mov	x29, sp
ffffff80085e9280: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e9284: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e9288: a9025bf5     	stp	x21, x22, [sp, #0x20]
ffffff80085e928c: f9405c13     	ldr	x19, [x0, #0xb8]
ffffff80085e9290: 92800000     	mov	x0, #-0x1       // =-1
ffffff80085e9294: b40005a2     	cbz	x2, 0xffffff80085e9348 <mir3da_enable_store+0xd4>
ffffff80085e9298: 39400054     	ldrb	w20, [x2]
ffffff80085e929c: 900021a1     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085e92a0: 90003420     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e92a4: 91146021     	add	x1, x1, #0x518
ffffff80085e92a8: aa0303f5     	mov	x21, x3
ffffff80085e92ac: 91149000     	add	x0, x0, #0x524
ffffff80085e92b0: 9100a021     	add	x1, x1, #0x28
ffffff80085e92b4: 528055c2     	mov	w2, #0x2ae      // =686
ffffff80085e92b8: 2a1403e3     	mov	w3, w20
ffffff80085e92bc: 97ec673a     	bl	0xffffff8008102fa4 <printk>
ffffff80085e92c0: f0005520     	adrp	x0, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085e92c4: b9418800     	ldr	w0, [x0, #0x188]
ffffff80085e92c8: 361000a0     	tbz	w0, #0x2, 0xffffff80085e92dc <mir3da_enable_store+0x68>
ffffff80085e92cc: 90003420     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e92d0: 2a1403e1     	mov	w1, w20
ffffff80085e92d4: 91152c00     	add	x0, x0, #0x54b
ffffff80085e92d8: 97ec6733     	bl	0xffffff8008102fa4 <printk>
ffffff80085e92dc: 91008276     	add	x22, x19, #0x20
ffffff80085e92e0: aa1603e0     	mov	x0, x22
ffffff80085e92e4: 940d8fbf     	bl	0xffffff800894d1e0 <mutex_lock>
ffffff80085e92e8: 34000074     	cbz	w20, 0xffffff80085e92f4 <mir3da_enable_store+0x80>
ffffff80085e92ec: 7100c29f     	cmp	w20, #0x30
ffffff80085e92f0: 540000a1     	b.ne	0xffffff80085e9304 <mir3da_enable_store+0x90>
ffffff80085e92f4: 91010260     	add	x0, x19, #0x40
ffffff80085e92f8: 97eb63e7     	bl	0xffffff80080c2294 <cancel_delayed_work_sync>
ffffff80085e92fc: b9000e7f     	str	wzr, [x19, #0xc]
ffffff80085e9300: 1400000f     	b	0xffffff80085e933c <mir3da_enable_store+0xc8>
ffffff80085e9304: 7100069f     	cmp	w20, #0x1
ffffff80085e9308: 54000060     	b.eq	0xffffff80085e9314 <mir3da_enable_store+0xa0>
ffffff80085e930c: 7100c69f     	cmp	w20, #0x31
ffffff80085e9310: 54000161     	b.ne	0xffffff80085e933c <mir3da_enable_store+0xc8>
ffffff80085e9314: b9400a60     	ldr	w0, [x19, #0x8]
ffffff80085e9318: 97ecb1a5     	bl	0xffffff80081159ac <__msecs_to_jiffies>
ffffff80085e931c: aa0003e3     	mov	x3, x0
ffffff80085e9320: 90005021     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9324: 52800080     	mov	w0, #0x4        // =4
ffffff80085e9328: 91010262     	add	x2, x19, #0x40
ffffff80085e932c: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085e9330: 97eb60ba     	bl	0xffffff80080c1618 <queue_delayed_work_on>
ffffff80085e9334: 52800020     	mov	w0, #0x1        // =1
ffffff80085e9338: b9000e60     	str	w0, [x19, #0xc]
ffffff80085e933c: aa1603e0     	mov	x0, x22
ffffff80085e9340: 940d9213     	bl	0xffffff800894db8c <mutex_unlock>
ffffff80085e9344: aa1503e0     	mov	x0, x21
ffffff80085e9348: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e934c: a9425bf5     	ldp	x21, x22, [sp, #0x20]
ffffff80085e9350: a8c37bfd     	ldp	x29, x30, [sp], #0x30
ffffff80085e9354: d65f03c0     	ret

ffffff80085e9358 <mir3da_primary_offset_show>:
ffffff80085e9358: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e935c: 910003fd     	mov	x29, sp
ffffff80085e9360: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e9364: 90005033     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9368: aa0203f4     	mov	x20, x2
ffffff80085e936c: b9002fbf     	str	wzr, [x29, #0x2c]
ffffff80085e9370: 9100b3a1     	add	x1, x29, #0x2c
ffffff80085e9374: b90033bf     	str	wzr, [x29, #0x30]
ffffff80085e9378: 9100c3a2     	add	x2, x29, #0x30
ffffff80085e937c: f9478660     	ldr	x0, [x19, #0xf08]
ffffff80085e9380: 9100d3a3     	add	x3, x29, #0x34
ffffff80085e9384: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085e9388: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e938c: b90037bf     	str	wzr, [x29, #0x34]
ffffff80085e9390: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e9394: f9405c00     	ldr	x0, [x0, #0xb8]
ffffff80085e9398: f9400000     	ldr	x0, [x0]
ffffff80085e939c: 940009ec     	bl	0xffffff80085ebb4c <mir3da_get_primary_offset>
ffffff80085e93a0: b9402fa2     	ldr	w2, [x29, #0x2c]
ffffff80085e93a4: 90003421     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e93a8: b94033a3     	ldr	w3, [x29, #0x30]
ffffff80085e93ac: 91158421     	add	x1, x1, #0x561
ffffff80085e93b0: b94037a4     	ldr	w4, [x29, #0x34]
ffffff80085e93b4: aa1403e0     	mov	x0, x20
ffffff80085e93b8: 940d778f     	bl	0xffffff80089471f4 <sprintf>
ffffff80085e93bc: 93407c00     	sxtw	x0, w0
ffffff80085e93c0: f9401fa2     	ldr	x2, [x29, #0x38]
ffffff80085e93c4: f9478661     	ldr	x1, [x19, #0xf08]
ffffff80085e93c8: eb01005f     	cmp	x2, x1
ffffff80085e93cc: 54000040     	b.eq	0xffffff80085e93d4 <mir3da_primary_offset_show+0x7c>
ffffff80085e93d0: 97eaf927     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e93d4: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e93d8: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e93dc: d65f03c0     	ret

ffffff80085e93e0 <mir3da_direction_remap_store>:
ffffff80085e93e0: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085e93e4: aa0203e0     	mov	x0, x2
ffffff80085e93e8: d2800001     	mov	x1, #0x0        // =0
ffffff80085e93ec: 910003fd     	mov	x29, sp
ffffff80085e93f0: 52800142     	mov	w2, #0xa        // =10
ffffff80085e93f4: f9000fa3     	str	x3, [x29, #0x18]
ffffff80085e93f8: 940d6a72     	bl	0xffffff8008943dc0 <simple_strtoul>
ffffff80085e93fc: 90007601     	adrp	x1, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9400: f9400fa3     	ldr	x3, [x29, #0x18]
ffffff80085e9404: b9058020     	str	w0, [x1, #0x580]
ffffff80085e9408: aa0303e0     	mov	x0, x3
ffffff80085e940c: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085e9410: d65f03c0     	ret

ffffff80085e9414 <mir3da_log_level_store>:
ffffff80085e9414: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085e9418: aa0203e0     	mov	x0, x2
ffffff80085e941c: d2800001     	mov	x1, #0x0        // =0
ffffff80085e9420: 910003fd     	mov	x29, sp
ffffff80085e9424: 52800142     	mov	w2, #0xa        // =10
ffffff80085e9428: f9000fa3     	str	x3, [x29, #0x18]
ffffff80085e942c: 940d6a65     	bl	0xffffff8008943dc0 <simple_strtoul>
ffffff80085e9430: f0005521     	adrp	x1, 0xffffff8009090000 <___modver_attr+0x10>
ffffff80085e9434: f9400fa3     	ldr	x3, [x29, #0x18]
ffffff80085e9438: b9018820     	str	w0, [x1, #0x188]
ffffff80085e943c: aa0303e0     	mov	x0, x3
ffffff80085e9440: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085e9444: d65f03c0     	ret

ffffff80085e9448 <mir3da_enable_sc_store>:
ffffff80085e9448: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e944c: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e9450: 910003fd     	mov	x29, sp
ffffff80085e9454: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e9458: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e945c: f90013f5     	str	x21, [sp, #0x20]
ffffff80085e9460: f9405c14     	ldr	x20, [x0, #0xb8]
ffffff80085e9464: 92800000     	mov	x0, #-0x1       // =-1
ffffff80085e9468: b4000442     	cbz	x2, 0xffffff80085e94f0 <mir3da_enable_sc_store+0xa8>
ffffff80085e946c: aa0203e0     	mov	x0, x2
ffffff80085e9470: d2800001     	mov	x1, #0x0        // =0
ffffff80085e9474: 52800142     	mov	w2, #0xa        // =10
ffffff80085e9478: aa0303f3     	mov	x19, x3
ffffff80085e947c: 940d6a51     	bl	0xffffff8008943dc0 <simple_strtoul>
ffffff80085e9480: eb1f001f     	cmp	x0, xzr
ffffff80085e9484: 900021a1     	adrp	x1, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085e9488: 1a9f07f5     	cset	w21, ne
ffffff80085e948c: 90003420     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e9490: 91146021     	add	x1, x1, #0x518
ffffff80085e9494: 52805d02     	mov	w2, #0x2e8      // =744
ffffff80085e9498: 9115cc00     	add	x0, x0, #0x573
ffffff80085e949c: 91010021     	add	x1, x1, #0x40
ffffff80085e94a0: 2a1503e3     	mov	w3, w21
ffffff80085e94a4: 97ec66c0     	bl	0xffffff8008102fa4 <printk>
ffffff80085e94a8: 91040282     	add	x2, x20, #0x100
ffffff80085e94ac: 340001b5     	cbz	w21, 0xffffff80085e94e0 <mir3da_enable_sc_store+0x98>
ffffff80085e94b0: b940f280     	ldr	w0, [x20, #0xf0]
ffffff80085e94b4: f9001fa2     	str	x2, [x29, #0x38]
ffffff80085e94b8: 97ecb13d     	bl	0xffffff80081159ac <__msecs_to_jiffies>
ffffff80085e94bc: aa0003e3     	mov	x3, x0
ffffff80085e94c0: 90005021     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e94c4: f9401fa2     	ldr	x2, [x29, #0x38]
ffffff80085e94c8: 52800080     	mov	w0, #0x4        // =4
ffffff80085e94cc: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085e94d0: 97eb6052     	bl	0xffffff80080c1618 <queue_delayed_work_on>
ffffff80085e94d4: 52800020     	mov	w0, #0x1        // =1
ffffff80085e94d8: b900f680     	str	w0, [x20, #0xf4]
ffffff80085e94dc: 14000004     	b	0xffffff80085e94ec <mir3da_enable_sc_store+0xa4>
ffffff80085e94e0: aa0203e0     	mov	x0, x2
ffffff80085e94e4: 97eb636c     	bl	0xffffff80080c2294 <cancel_delayed_work_sync>
ffffff80085e94e8: b900f69f     	str	wzr, [x20, #0xf4]
ffffff80085e94ec: aa1303e0     	mov	x0, x19
ffffff80085e94f0: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e94f4: f94013f5     	ldr	x21, [sp, #0x20]
ffffff80085e94f8: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e94fc: d65f03c0     	ret

ffffff80085e9500 <mir3da_reg_data_store>:
ffffff80085e9500: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e9504: b0003301     	adrp	x1, 0xffffff8008c4a000 <num_spec.56927+0x1b93a8>
ffffff80085e9508: 910003fd     	mov	x29, sp
ffffff80085e950c: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e9510: 90005033     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9514: f90013f5     	str	x21, [sp, #0x20]
ffffff80085e9518: 911ba821     	add	x1, x1, #0x6ea
ffffff80085e951c: aa0303f4     	mov	x20, x3
ffffff80085e9520: 9100d3a3     	add	x3, x29, #0x34
ffffff80085e9524: f9478660     	ldr	x0, [x19, #0xf08]
ffffff80085e9528: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085e952c: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9530: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e9534: f9405c15     	ldr	x21, [x0, #0xb8]
ffffff80085e9538: aa0203e0     	mov	x0, x2
ffffff80085e953c: 9100c3a2     	add	x2, x29, #0x30
ffffff80085e9540: 940d735e     	bl	0xffffff80089462b8 <sscanf>
ffffff80085e9544: f94002a0     	ldr	x0, [x21]
ffffff80085e9548: 794063a1     	ldrh	w1, [x29, #0x30]
ffffff80085e954c: 3940d3a2     	ldrb	w2, [x29, #0x34]
ffffff80085e9550: 9400063a     	bl	0xffffff80085eae38 <mir3da_register_write>
ffffff80085e9554: 34000180     	cbz	w0, 0xffffff80085e9584 <mir3da_reg_data_store+0x84>
ffffff80085e9558: 900021a3     	adrp	x3, 0xffffff8008a1d000 <CSWTCH.126>
ffffff80085e955c: 90003420     	adrp	x0, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e9560: 90003421     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e9564: 91146063     	add	x3, x3, #0x518
ffffff80085e9568: 90003424     	adrp	x4, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e956c: 91163800     	add	x0, x0, #0x58e
ffffff80085e9570: 9116bc21     	add	x1, x1, #0x5af
ffffff80085e9574: 52806a22     	mov	w2, #0x351      // =849
ffffff80085e9578: 91016063     	add	x3, x3, #0x58
ffffff80085e957c: 91186c84     	add	x4, x4, #0x61b
ffffff80085e9580: 97ec6689     	bl	0xffffff8008102fa4 <printk>
ffffff80085e9584: f9401fa2     	ldr	x2, [x29, #0x38]
ffffff80085e9588: aa1403e0     	mov	x0, x20
ffffff80085e958c: f9478661     	ldr	x1, [x19, #0xf08]
ffffff80085e9590: eb01005f     	cmp	x2, x1
ffffff80085e9594: 54000040     	b.eq	0xffffff80085e959c <mir3da_reg_data_store+0x9c>
ffffff80085e9598: 97eaf8b5     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e959c: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e95a0: f94013f5     	ldr	x21, [sp, #0x20]
ffffff80085e95a4: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e95a8: d65f03c0     	ret

ffffff80085e95ac <mir3da_reg_data_show>:
ffffff80085e95ac: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e95b0: aa0203e1     	mov	x1, x2
ffffff80085e95b4: a9bf7bfd     	stp	x29, x30, [sp, #-0x10]!
ffffff80085e95b8: 910003fd     	mov	x29, sp
ffffff80085e95bc: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e95c0: f9405c00     	ldr	x0, [x0, #0xb8]
ffffff80085e95c4: f9400000     	ldr	x0, [x0]
ffffff80085e95c8: 94000835     	bl	0xffffff80085eb69c <mir3da_get_reg_data>
ffffff80085e95cc: 93407c00     	sxtw	x0, w0
ffffff80085e95d0: a8c17bfd     	ldp	x29, x30, [sp], #0x10
ffffff80085e95d4: d65f03c0     	ret

ffffff80085e95d8 <mir3da_axis_data_show>:
ffffff80085e95d8: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff80085e95dc: 910003fd     	mov	x29, sp
ffffff80085e95e0: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e95e4: 90005033     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e95e8: aa0203f4     	mov	x20, x2
ffffff80085e95ec: 91008ba1     	add	x1, x29, #0x22
ffffff80085e95f0: 910093a2     	add	x2, x29, #0x24
ffffff80085e95f4: 91009ba3     	add	x3, x29, #0x26
ffffff80085e95f8: f9478660     	ldr	x0, [x19, #0xf08]
ffffff80085e95fc: f90017a0     	str	x0, [x29, #0x28]
ffffff80085e9600: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9604: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e9608: f9405c00     	ldr	x0, [x0, #0xb8]
ffffff80085e960c: f9400000     	ldr	x0, [x0]
ffffff80085e9610: 94000dae     	bl	0xffffff80085eccc8 <mir3da_read_data>
ffffff80085e9614: 35000120     	cbnz	w0, 0xffffff80085e9638 <mir3da_axis_data_show+0x60>
ffffff80085e9618: 90003421     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e961c: 79c047a2     	ldrsh	w2, [x29, #0x22]
ffffff80085e9620: 79c04ba3     	ldrsh	w3, [x29, #0x24]
ffffff80085e9624: aa1403e0     	mov	x0, x20
ffffff80085e9628: 79c04fa4     	ldrsh	w4, [x29, #0x26]
ffffff80085e962c: 91189421     	add	x1, x1, #0x625
ffffff80085e9630: 940d76f1     	bl	0xffffff80089471f4 <sprintf>
ffffff80085e9634: 14000006     	b	0xffffff80085e964c <mir3da_axis_data_show+0x74>
ffffff80085e9638: 90003421     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e963c: aa1403e0     	mov	x0, x20
ffffff80085e9640: 9118d821     	add	x1, x1, #0x636
ffffff80085e9644: 940d65a8     	bl	0xffffff8008942ce4 <strcpy>
ffffff80085e9648: 528001e0     	mov	w0, #0xf        // =15
ffffff80085e964c: f94017a2     	ldr	x2, [x29, #0x28]
ffffff80085e9650: 93407c00     	sxtw	x0, w0
ffffff80085e9654: f9478661     	ldr	x1, [x19, #0xf08]
ffffff80085e9658: eb01005f     	cmp	x2, x1
ffffff80085e965c: 54000040     	b.eq	0xffffff80085e9664 <mir3da_axis_data_show+0x8c>
ffffff80085e9660: 97eaf883     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e9664: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e9668: a8c37bfd     	ldp	x29, x30, [sp], #0x30
ffffff80085e966c: d65f03c0     	ret

ffffff80085e9670 <gsensor_show_name>:
ffffff80085e9670: a9bf7bfd     	stp	x29, x30, [sp, #-0x10]!
ffffff80085e9674: 90003421     	adrp	x1, 0xffffff8008c6d000 <num_spec.56927+0x1dc3a8>
ffffff80085e9678: aa0203e0     	mov	x0, x2
ffffff80085e967c: 910003fd     	mov	x29, sp
ffffff80085e9680: 91191821     	add	x1, x1, #0x646
ffffff80085e9684: 940d6598     	bl	0xffffff8008942ce4 <strcpy>
ffffff80085e9688: d28000e0     	mov	x0, #0x7        // =7
ffffff80085e968c: a8c17bfd     	ldp	x29, x30, [sp], #0x10
ffffff80085e9690: d65f03c0     	ret

ffffff80085e9694 <mir3da_delay_store>:
ffffff80085e9694: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e9698: f0003621     	adrp	x1, 0xffffff8008cb0000 <num_spec.56927+0x21f3a8>
ffffff80085e969c: 910003fd     	mov	x29, sp
ffffff80085e96a0: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e96a4: 90005033     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e96a8: 910103a4     	add	x4, x29, #0x40
ffffff80085e96ac: 9125e821     	add	x1, x1, #0x97a
ffffff80085e96b0: f90017a3     	str	x3, [x29, #0x28]
ffffff80085e96b4: f9478660     	ldr	x0, [x19, #0xf08]
ffffff80085e96b8: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085e96bc: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e96c0: b81f4c9f     	str	wzr, [x4, #-0xc]!
ffffff80085e96c4: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e96c8: f9405c14     	ldr	x20, [x0, #0xb8]
ffffff80085e96cc: aa0203e0     	mov	x0, x2
ffffff80085e96d0: aa0403e2     	mov	x2, x4
ffffff80085e96d4: 940d72f9     	bl	0xffffff80089462b8 <sscanf>
ffffff80085e96d8: b94037a1     	ldr	w1, [x29, #0x34]
ffffff80085e96dc: f9400280     	ldr	x0, [x20]
ffffff80085e96e0: 940007fc     	bl	0xffffff80085eb6d0 <mir3da_set_odr>
ffffff80085e96e4: b94037a0     	ldr	w0, [x29, #0x34]
ffffff80085e96e8: b9000a80     	str	w0, [x20, #0x8]
ffffff80085e96ec: f94017a3     	ldr	x3, [x29, #0x28]
ffffff80085e96f0: f9401fa2     	ldr	x2, [x29, #0x38]
ffffff80085e96f4: f9478661     	ldr	x1, [x19, #0xf08]
ffffff80085e96f8: aa0303e0     	mov	x0, x3
ffffff80085e96fc: eb01005f     	cmp	x2, x1
ffffff80085e9700: 54000040     	b.eq	0xffffff80085e9708 <mir3da_delay_store+0x74>
ffffff80085e9704: 97eaf85a     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e9708: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e970c: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e9710: d65f03c0     	ret

ffffff80085e9714 <mir3da_enable_show>:
ffffff80085e9714: a9bc7bfd     	stp	x29, x30, [sp, #-0x40]!
ffffff80085e9718: 910003fd     	mov	x29, sp
ffffff80085e971c: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085e9720: 90005033     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9724: 9100dfa1     	add	x1, x29, #0x37
ffffff80085e9728: f90017a2     	str	x2, [x29, #0x28]
ffffff80085e972c: f9478660     	ldr	x0, [x19, #0xf08]
ffffff80085e9730: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085e9734: 90007600     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e9738: f942c400     	ldr	x0, [x0, #0x588]
ffffff80085e973c: f9405c00     	ldr	x0, [x0, #0xb8]
ffffff80085e9740: f9400000     	ldr	x0, [x0]
ffffff80085e9744: 9400078f     	bl	0xffffff80085eb580 <mir3da_get_enable>
ffffff80085e9748: 128002a1     	mov	w1, #-0x16      // =-22
ffffff80085e974c: 37f80100     	tbnz	w0, #0x1f, 0xffffff80085e976c <mir3da_enable_show+0x58>
ffffff80085e9750: f94017a2     	ldr	x2, [x29, #0x28]
ffffff80085e9754: f0003621     	adrp	x1, 0xffffff8008cb0000 <num_spec.56927+0x21f3a8>
ffffff80085e9758: 9125e821     	add	x1, x1, #0x97a
ffffff80085e975c: aa0203e0     	mov	x0, x2
ffffff80085e9760: 3940dfa2     	ldrb	w2, [x29, #0x37]
ffffff80085e9764: 940d76a4     	bl	0xffffff80089471f4 <sprintf>
ffffff80085e9768: 2a0003e1     	mov	w1, w0
ffffff80085e976c: f9401fa2     	ldr	x2, [x29, #0x38]
ffffff80085e9770: 93407c20     	sxtw	x0, w1
ffffff80085e9774: f9478661     	ldr	x1, [x19, #0xf08]
ffffff80085e9778: eb01005f     	cmp	x2, x1
ffffff80085e977c: 54000040     	b.eq	0xffffff80085e9784 <mir3da_enable_show+0x70>
ffffff80085e9780: 97eaf83b     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e9784: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085e9788: a8c47bfd     	ldp	x29, x30, [sp], #0x40
ffffff80085e978c: d65f03c0     	ret

ffffff80085e9790 <mir3da_work_sc_func>:
ffffff80085e9790: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff80085e9794: 910003fd     	mov	x29, sp
ffffff80085e9798: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085e979c: 90005034     	adrp	x20, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e97a0: aa0003f3     	mov	x19, x0
ffffff80085e97a4: 9100c3a1     	add	x1, x29, #0x30
ffffff80085e97a8: f9478680     	ldr	x0, [x20, #0xf08]
ffffff80085e97ac: f90017a0     	str	x0, [x29, #0x28]
ffffff80085e97b0: f8500260     	ldur	x0, [x19, #-0x100]
ffffff80085e97b4: 781f6c3f     	strh	wzr, [x1, #-0xa]!
ffffff80085e97b8: 9400068d     	bl	0xffffff80085eb1ec <mir3da_read_step>
ffffff80085e97bc: 90007601     	adrp	x1, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085e97c0: 91160021     	add	x1, x1, #0x580
ffffff80085e97c4: 34000080     	cbz	w0, 0xffffff80085e97d4 <mir3da_work_sc_func+0x44>
ffffff80085e97c8: 79463020     	ldrh	w0, [x1, #0x318]
ffffff80085e97cc: 79004fa0     	strh	w0, [x29, #0x26]
ffffff80085e97d0: 14000003     	b	0xffffff80085e97dc <mir3da_work_sc_func+0x4c>
ffffff80085e97d4: 79404fa0     	ldrh	w0, [x29, #0x26]
ffffff80085e97d8: 79063020     	strh	w0, [x1, #0x318]
ffffff80085e97dc: f85f8260     	ldur	x0, [x19, #-0x8]
ffffff80085e97e0: 52800061     	mov	w1, #0x3        // =3
ffffff80085e97e4: 79404fa3     	ldrh	w3, [x29, #0x26]
ffffff80085e97e8: 52800002     	mov	w2, #0x0        // =0
ffffff80085e97ec: 97ff7b24     	bl	0xffffff80085c847c <input_event>
ffffff80085e97f0: f85f8260     	ldur	x0, [x19, #-0x8]
ffffff80085e97f4: 52800001     	mov	w1, #0x0        // =0
ffffff80085e97f8: 52800002     	mov	w2, #0x0        // =0
ffffff80085e97fc: 52800003     	mov	w3, #0x0        // =0
ffffff80085e9800: 97ff7b1f     	bl	0xffffff80085c847c <input_event>
ffffff80085e9804: b85f0260     	ldur	w0, [x19, #-0x10]
ffffff80085e9808: 97ecb069     	bl	0xffffff80081159ac <__msecs_to_jiffies>
ffffff80085e980c: aa0003e3     	mov	x3, x0
ffffff80085e9810: 90005021     	adrp	x1, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085e9814: 52800080     	mov	w0, #0x4        // =4
ffffff80085e9818: aa1303e2     	mov	x2, x19
ffffff80085e981c: f947b021     	ldr	x1, [x1, #0xf60]
ffffff80085e9820: 97eb5f7e     	bl	0xffffff80080c1618 <queue_delayed_work_on>
ffffff80085e9824: f94017a1     	ldr	x1, [x29, #0x28]
ffffff80085e9828: f9478680     	ldr	x0, [x20, #0xf08]
ffffff80085e982c: eb00003f     	cmp	x1, x0
ffffff80085e9830: 54000040     	b.eq	0xffffff80085e9838 <mir3da_work_sc_func+0xa8>
ffffff80085e9834: 97eaf80e     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff80085e9838: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085e983c: a8c37bfd     	ldp	x29, x30, [sp], #0x30
ffffff80085e9840: d65f03c0     	ret
