
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff8008523230 <compat_map_user_ioctl>:
ffffff8008523230: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff8008523234: 910003fd     	mov	x29, sp
ffffff8008523238: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff800852323c: aa0003f4     	mov	x20, x0
ffffff8008523240: 528de000     	mov	w0, #0x6f00     // =28416
ffffff8008523244: 72b80180     	movk	w0, #0xc00c, lsl #16
ffffff8008523248: 6b00003f     	cmp	w1, w0
ffffff800852324c: 54001201     	b.ne	0xffffff800852348c <compat_map_user_ioctl+0x25c>
ffffff8008523250: f9401680     	ldr	x0, [x20, #0x28]
ffffff8008523254: f9402400     	ldr	x0, [x0, #0x48]
ffffff8008523258: b40011a0     	cbz	x0, 0xffffff800852348c <compat_map_user_ioctl+0x25c>
ffffff800852325c: d2800300     	mov	x0, #0x18       // =24
ffffff8008523260: 92407c53     	and	x19, x2, #0xffffffff
ffffff8008523264: 97f04bc5     	bl	0xffffff8008136178 <compat_alloc_user_space>
ffffff8008523268: aa0003e2     	mov	x2, x0
ffffff800852326c: 928001a0     	mov	x0, #-0xe       // =-14
ffffff8008523270: b4001102     	cbz	x2, 0xffffff8008523490 <compat_map_user_ioctl+0x260>
ffffff8008523274: d5384100     	mrs	x0, SP_EL0
ffffff8008523278: f9400403     	ldr	x3, [x0, #0x8]
ffffff800852327c: aa1303e0     	mov	x0, x19
ffffff8008523280: aa0303e1     	mov	x1, x3
ffffff8008523284: b1001000     	adds	x0, x0, #0x4
ffffff8008523288: 9a8183e1     	csel	x1, xzr, x1, hi
ffffff800852328c: da9f3000     	csinv	x0, x0, xzr, lo
ffffff8008523290: fa01001f     	sbcs	xzr, x0, x1
ffffff8008523294: 9a9f87e0     	cset	x0, ls
ffffff8008523298: b4000120     	cbz	x0, 0xffffff80085232bc <compat_map_user_ioctl+0x8c>
ffffff800852329c: ea23027f     	bics	xzr, x19, x3
ffffff80085232a0: 9a9f0260     	csel	x0, x19, xzr, eq
ffffff80085232a4: d503229f     	csdb
ffffff80085232a8: d503201f     	nop
ffffff80085232ac: 52800001     	mov	w1, #0x0        // =0
ffffff80085232b0: b9400003     	ldr	w3, [x0]
ffffff80085232b4: d503201f     	nop
ffffff80085232b8: 14000003     	b	0xffffff80085232c4 <compat_map_user_ioctl+0x94>
ffffff80085232bc: 128001a1     	mov	w1, #-0xe       // =-14
ffffff80085232c0: 52800003     	mov	w3, #0x0        // =0
ffffff80085232c4: d5384100     	mrs	x0, SP_EL0
ffffff80085232c8: f9400405     	ldr	x5, [x0, #0x8]
ffffff80085232cc: aa0203e4     	mov	x4, x2
ffffff80085232d0: aa0503e0     	mov	x0, x5
ffffff80085232d4: b1002084     	adds	x4, x4, #0x8
ffffff80085232d8: 9a8083e0     	csel	x0, xzr, x0, hi
ffffff80085232dc: da9f3084     	csinv	x4, x4, xzr, lo
ffffff80085232e0: fa00009f     	sbcs	xzr, x4, x0
ffffff80085232e4: 9a9f87e4     	cset	x4, ls
ffffff80085232e8: 128001a0     	mov	w0, #-0xe       // =-14
ffffff80085232ec: b4000124     	cbz	x4, 0xffffff8008523310 <compat_map_user_ioctl+0xe0>
ffffff80085232f0: ea25005f     	bics	xzr, x2, x5
ffffff80085232f4: 9a9f0044     	csel	x4, x2, xzr, eq
ffffff80085232f8: d503229f     	csdb
ffffff80085232fc: d503201f     	nop
ffffff8008523300: 52800000     	mov	w0, #0x0        // =0
ffffff8008523304: 2a0303e3     	mov	w3, w3
ffffff8008523308: f9000083     	str	x3, [x4]
ffffff800852330c: d503201f     	nop
ffffff8008523310: 2a010003     	orr	w3, w0, w1
ffffff8008523314: 91001265     	add	x5, x19, #0x4
ffffff8008523318: d5384100     	mrs	x0, SP_EL0
ffffff800852331c: f9400406     	ldr	x6, [x0, #0x8]
ffffff8008523320: aa0503e0     	mov	x0, x5
ffffff8008523324: aa0603e1     	mov	x1, x6
ffffff8008523328: b1001000     	adds	x0, x0, #0x4
ffffff800852332c: 9a8183e1     	csel	x1, xzr, x1, hi
ffffff8008523330: da9f3000     	csinv	x0, x0, xzr, lo
ffffff8008523334: fa01001f     	sbcs	xzr, x0, x1
ffffff8008523338: 9a9f87e0     	cset	x0, ls
ffffff800852333c: b4000120     	cbz	x0, 0xffffff8008523360 <compat_map_user_ioctl+0x130>
ffffff8008523340: ea2600bf     	bics	xzr, x5, x6
ffffff8008523344: 9a9f00a4     	csel	x4, x5, xzr, eq
ffffff8008523348: d503229f     	csdb
ffffff800852334c: d503201f     	nop
ffffff8008523350: 52800001     	mov	w1, #0x0        // =0
ffffff8008523354: b9400080     	ldr	w0, [x4]
ffffff8008523358: d503201f     	nop
ffffff800852335c: 14000003     	b	0xffffff8008523368 <compat_map_user_ioctl+0x138>
ffffff8008523360: 128001a1     	mov	w1, #-0xe       // =-14
ffffff8008523364: 52800000     	mov	w0, #0x0        // =0
ffffff8008523368: 2a010061     	orr	w1, w3, w1
ffffff800852336c: 91002045     	add	x5, x2, #0x8
ffffff8008523370: d5384103     	mrs	x3, SP_EL0
ffffff8008523374: f9400466     	ldr	x6, [x3, #0x8]
ffffff8008523378: aa0503e4     	mov	x4, x5
ffffff800852337c: aa0603e3     	mov	x3, x6
ffffff8008523380: b1001084     	adds	x4, x4, #0x4
ffffff8008523384: 9a8383e3     	csel	x3, xzr, x3, hi
ffffff8008523388: da9f3084     	csinv	x4, x4, xzr, lo
ffffff800852338c: fa03009f     	sbcs	xzr, x4, x3
ffffff8008523390: 9a9f87e4     	cset	x4, ls
ffffff8008523394: 128001a3     	mov	w3, #-0xe       // =-14
ffffff8008523398: b4000104     	cbz	x4, 0xffffff80085233b8 <compat_map_user_ioctl+0x188>
ffffff800852339c: ea2600bf     	bics	xzr, x5, x6
ffffff80085233a0: 9a9f00a4     	csel	x4, x5, xzr, eq
ffffff80085233a4: d503229f     	csdb
ffffff80085233a8: d503201f     	nop
ffffff80085233ac: 52800003     	mov	w3, #0x0        // =0
ffffff80085233b0: b9000080     	str	w0, [x4]
ffffff80085233b4: d503201f     	nop
ffffff80085233b8: 2a030024     	orr	w4, w1, w3
ffffff80085233bc: 91002273     	add	x19, x19, #0x8
ffffff80085233c0: d5384100     	mrs	x0, SP_EL0
ffffff80085233c4: f9400403     	ldr	x3, [x0, #0x8]
ffffff80085233c8: aa1303e0     	mov	x0, x19
ffffff80085233cc: aa0303e1     	mov	x1, x3
ffffff80085233d0: b1001000     	adds	x0, x0, #0x4
ffffff80085233d4: 9a8183e1     	csel	x1, xzr, x1, hi
ffffff80085233d8: da9f3000     	csinv	x0, x0, xzr, lo
ffffff80085233dc: fa01001f     	sbcs	xzr, x0, x1
ffffff80085233e0: 9a9f87e0     	cset	x0, ls
ffffff80085233e4: b4000120     	cbz	x0, 0xffffff8008523408 <compat_map_user_ioctl+0x1d8>
ffffff80085233e8: ea23027f     	bics	xzr, x19, x3
ffffff80085233ec: 9a9f0260     	csel	x0, x19, xzr, eq
ffffff80085233f0: d503229f     	csdb
ffffff80085233f4: d503201f     	nop
ffffff80085233f8: 52800001     	mov	w1, #0x0        // =0
ffffff80085233fc: b9400003     	ldr	w3, [x0]
ffffff8008523400: d503201f     	nop
ffffff8008523404: 14000003     	b	0xffffff8008523410 <compat_map_user_ioctl+0x1e0>
ffffff8008523408: 128001a1     	mov	w1, #-0xe       // =-14
ffffff800852340c: 52800003     	mov	w3, #0x0        // =0
ffffff8008523410: d5384100     	mrs	x0, SP_EL0
ffffff8008523414: f9400405     	ldr	x5, [x0, #0x8]
ffffff8008523418: 2a010093     	orr	w19, w4, w1
ffffff800852341c: 91004044     	add	x4, x2, #0x10
ffffff8008523420: aa0403e0     	mov	x0, x4
ffffff8008523424: aa0503e1     	mov	x1, x5
ffffff8008523428: b1002000     	adds	x0, x0, #0x8
ffffff800852342c: 9a8183e1     	csel	x1, xzr, x1, hi
ffffff8008523430: da9f3000     	csinv	x0, x0, xzr, lo
ffffff8008523434: fa01001f     	sbcs	xzr, x0, x1
ffffff8008523438: 9a9f87e0     	cset	x0, ls
ffffff800852343c: 128001a1     	mov	w1, #-0xe       // =-14
ffffff8008523440: b4000120     	cbz	x0, 0xffffff8008523464 <compat_map_user_ioctl+0x234>
ffffff8008523444: ea25009f     	bics	xzr, x4, x5
ffffff8008523448: 9a9f0080     	csel	x0, x4, xzr, eq
ffffff800852344c: d503229f     	csdb
ffffff8008523450: d503201f     	nop
ffffff8008523454: 52800001     	mov	w1, #0x0        // =0
ffffff8008523458: 2a0303e3     	mov	w3, w3
ffffff800852345c: f9000003     	str	x3, [x0]
ffffff8008523460: d503201f     	nop
ffffff8008523464: 2a010261     	orr	w1, w19, w1
ffffff8008523468: 93407c20     	sxtw	x0, w1
ffffff800852346c: b5000120     	cbnz	x0, 0xffffff8008523490 <compat_map_user_ioctl+0x260>
ffffff8008523470: f9401680     	ldr	x0, [x20, #0x28]
ffffff8008523474: 528de001     	mov	w1, #0x6f00     // =28416
ffffff8008523478: 72b80301     	movk	w1, #0xc018, lsl #16
ffffff800852347c: f9402403     	ldr	x3, [x0, #0x48]
ffffff8008523480: aa1403e0     	mov	x0, x20
ffffff8008523484: d63f0060     	blr	x3
ffffff8008523488: 14000002     	b	0xffffff8008523490 <compat_map_user_ioctl+0x260>
ffffff800852348c: 92800300     	mov	x0, #-0x19      // =-25
ffffff8008523490: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff8008523494: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff8008523498: d65f03c0     	ret

ffffff800852349c <map_user_remove>:
ffffff800852349c: a9bf7bfd     	stp	x29, x30, [sp, #-0x10]!
ffffff80085234a0: f0005aa0     	adrp	x0, 0xffffff800907a000 <audio_mem_driver+0xa0>
ffffff80085234a4: 91232000     	add	x0, x0, #0x8c8
ffffff80085234a8: 910003fd     	mov	x29, sp
ffffff80085234ac: 9102c000     	add	x0, x0, #0xb0
ffffff80085234b0: 97fd225d     	bl	0xffffff800846be24 <misc_deregister>
ffffff80085234b4: 52800000     	mov	w0, #0x0        // =0
ffffff80085234b8: a8c17bfd     	ldp	x29, x30, [sp], #0x10
ffffff80085234bc: d65f03c0     	ret

ffffff80085234c0 <map_user_release>:
ffffff80085234c0: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085234c4: 910003fd     	mov	x29, sp
ffffff80085234c8: f9406420     	ldr	x0, [x1, #0xc8]
ffffff80085234cc: f9000fa1     	str	x1, [x29, #0x18]
ffffff80085234d0: 97f308ac     	bl	0xffffff80081e5780 <kfree>
ffffff80085234d4: f9400fa1     	ldr	x1, [x29, #0x18]
ffffff80085234d8: 52800000     	mov	w0, #0x0        // =0
ffffff80085234dc: f900643f     	str	xzr, [x1, #0xc8]
ffffff80085234e0: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085234e4: d65f03c0     	ret

ffffff80085234e8 <map_user_open>:
ffffff80085234e8: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085234ec: f0006200     	adrp	x0, 0xffffff8009166000 <iter.40910+0x2048>
ffffff80085234f0: d2800302     	mov	x2, #0x18       // =24
ffffff80085234f4: 910003fd     	mov	x29, sp
ffffff80085234f8: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085234fc: aa0103f3     	mov	x19, x1
ffffff8008523500: f9459c00     	ldr	x0, [x0, #0xb38]
ffffff8008523504: 52901801     	mov	w1, #0x80c0     // =32960
ffffff8008523508: 72a02801     	movk	w1, #0x140, lsl #16
ffffff800852350c: 97f30d3f     	bl	0xffffff80081e6a08 <kmem_cache_alloc_trace>
ffffff8008523510: aa0003e1     	mov	x1, x0
ffffff8008523514: 12800240     	mov	w0, #-0x13      // =-19
ffffff8008523518: b4000061     	cbz	x1, 0xffffff8008523524 <map_user_open+0x3c>
ffffff800852351c: f9006661     	str	x1, [x19, #0xc8]
ffffff8008523520: 52800000     	mov	w0, #0x0        // =0
ffffff8008523524: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff8008523528: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff800852352c: d65f03c0     	ret

ffffff8008523530 <map_user_mmap>:
ffffff8008523530: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff8008523534: 910003fd     	mov	x29, sp
ffffff8008523538: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff800852353c: f90013f5     	str	x21, [sp, #0x20]
ffffff8008523540: f9406413     	ldr	x19, [x0, #0xc8]
ffffff8008523544: 12800240     	mov	w0, #-0x13      // =-19
ffffff8008523548: b4000373     	cbz	x19, 0xffffff80085235b4 <map_user_mmap+0x84>
ffffff800852354c: f9400262     	ldr	x2, [x19]
ffffff8008523550: aa0103f4     	mov	x20, x1
ffffff8008523554: d00025b5     	adrp	x21, 0xffffff80089d9000 <sprd_audcp_boot_match_table+0x218>
ffffff8008523558: b4000222     	cbz	x2, 0xffffff800852359c <map_user_mmap+0x6c>
ffffff800852355c: f9400a60     	ldr	x0, [x19, #0x10]
ffffff8008523560: b40001e0     	cbz	x0, 0xffffff800852359c <map_user_mmap+0x6c>
ffffff8008523564: f9402820     	ldr	x0, [x1, #0x50]
ffffff8008523568: 97f2ad6e     	bl	0xffffff80081ceb20 <vm_get_page_prot>
ffffff800852356c: f9002680     	str	x0, [x20, #0x48]
ffffff8008523570: b00039a0     	adrp	x0, 0xffffff8008c58000 <num_spec.56927+0x1c73a8>
ffffff8008523574: 9101a2a1     	add	x1, x21, #0x68
ffffff8008523578: f9400262     	ldr	x2, [x19]
ffffff800852357c: 913c8400     	add	x0, x0, #0xf21
ffffff8008523580: f9400a63     	ldr	x3, [x19, #0x10]
ffffff8008523584: 97ef7e88     	bl	0xffffff8008102fa4 <printk>
ffffff8008523588: f9400261     	ldr	x1, [x19]
ffffff800852358c: aa1403e0     	mov	x0, x20
ffffff8008523590: f9400a62     	ldr	x2, [x19, #0x10]
ffffff8008523594: 97f29f82     	bl	0xffffff80081cb39c <vm_iomap_memory>
ffffff8008523598: 14000007     	b	0xffffff80085235b4 <map_user_mmap+0x84>
ffffff800852359c: b00039a0     	adrp	x0, 0xffffff8008c58000 <num_spec.56927+0x1c73a8>
ffffff80085235a0: f9400a63     	ldr	x3, [x19, #0x10]
ffffff80085235a4: 913d0c00     	add	x0, x0, #0xf43
ffffff80085235a8: 9101a2a1     	add	x1, x21, #0x68
ffffff80085235ac: 97ef7e7e     	bl	0xffffff8008102fa4 <printk>
ffffff80085235b0: 128002a0     	mov	w0, #-0x16      // =-22
ffffff80085235b4: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085235b8: f94013f5     	ldr	x21, [sp, #0x20]
ffffff80085235bc: a8c37bfd     	ldp	x29, x30, [sp], #0x30
ffffff80085235c0: d65f03c0     	ret

ffffff80085235c4 <map_user_ioctl>:
ffffff80085235c4: a9bb7bfd     	stp	x29, x30, [sp, #-0x50]!
ffffff80085235c8: 910003fd     	mov	x29, sp
ffffff80085235cc: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085235d0: d0005653     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085235d4: f90013f5     	str	x21, [sp, #0x20]
ffffff80085235d8: f9406415     	ldr	x21, [x0, #0xc8]
ffffff80085235dc: 92800240     	mov	x0, #-0x13      // =-19
ffffff80085235e0: f9478663     	ldr	x3, [x19, #0xf08]
ffffff80085235e4: f90027a3     	str	x3, [x29, #0x48]
ffffff80085235e8: b40004f5     	cbz	x21, 0xffffff8008523684 <map_user_ioctl+0xc0>
ffffff80085235ec: 528de000     	mov	w0, #0x6f00     // =28416
ffffff80085235f0: 72b80300     	movk	w0, #0xc018, lsl #16
ffffff80085235f4: 6b00003f     	cmp	w1, w0
ffffff80085235f8: 54000441     	b.ne	0xffffff8008523680 <map_user_ioctl+0xbc>
ffffff80085235fc: d5384100     	mrs	x0, SP_EL0
ffffff8008523600: f9400403     	ldr	x3, [x0, #0x8]
ffffff8008523604: aa0203e0     	mov	x0, x2
ffffff8008523608: aa0303e1     	mov	x1, x3
ffffff800852360c: b1006000     	adds	x0, x0, #0x18
ffffff8008523610: 9a8183e1     	csel	x1, xzr, x1, hi
ffffff8008523614: da9f3000     	csinv	x0, x0, xzr, lo
ffffff8008523618: fa01001f     	sbcs	xzr, x0, x1
ffffff800852361c: 9a9f87e0     	cset	x0, ls
ffffff8008523620: 9100c3b4     	add	x20, x29, #0x30
ffffff8008523624: b4000140     	cbz	x0, 0xffffff800852364c <map_user_ioctl+0x88>
ffffff8008523628: ea23005f     	bics	xzr, x2, x3
ffffff800852362c: 9a9f0041     	csel	x1, x2, xzr, eq
ffffff8008523630: d503229f     	csdb
ffffff8008523634: d2800302     	mov	x2, #0x18       // =24
ffffff8008523638: aa1403e0     	mov	x0, x20
ffffff800852363c: 941040d1     	bl	0xffffff8008933980 <__arch_copy_from_user>
ffffff8008523640: aa0003e2     	mov	x2, x0
ffffff8008523644: b40002a0     	cbz	x0, 0xffffff8008523698 <map_user_ioctl+0xd4>
ffffff8008523648: 14000002     	b	0xffffff8008523650 <map_user_ioctl+0x8c>
ffffff800852364c: d2800302     	mov	x2, #0x18       // =24
ffffff8008523650: cb020280     	sub	x0, x20, x2
ffffff8008523654: 52800001     	mov	w1, #0x0        // =0
ffffff8008523658: 91006000     	add	x0, x0, #0x18
ffffff800852365c: 941044a9     	bl	0xffffff8008934900 <memset>
ffffff8008523660: d00025a1     	adrp	x1, 0xffffff80089d9000 <sprd_audcp_boot_match_table+0x218>
ffffff8008523664: b00039a0     	adrp	x0, 0xffffff8008c58000 <num_spec.56927+0x1c73a8>
ffffff8008523668: 9101a021     	add	x1, x1, #0x68
ffffff800852366c: 913da800     	add	x0, x0, #0xf6a
ffffff8008523670: 91004021     	add	x1, x1, #0x10
ffffff8008523674: 97ef7e4c     	bl	0xffffff8008102fa4 <printk>
ffffff8008523678: 928001a0     	mov	x0, #-0xe       // =-14
ffffff800852367c: 14000002     	b	0xffffff8008523684 <map_user_ioctl+0xc0>
ffffff8008523680: 92800300     	mov	x0, #-0x19      // =-25
ffffff8008523684: f94027a2     	ldr	x2, [x29, #0x48]
ffffff8008523688: f9478661     	ldr	x1, [x19, #0xf08]
ffffff800852368c: eb01005f     	cmp	x2, x1
ffffff8008523690: 54000100     	b.eq	0xffffff80085236b0 <map_user_ioctl+0xec>
ffffff8008523694: 97ee1076     	bl	0xffffff80080a786c <__stack_chk_fail>
ffffff8008523698: f9401ba0     	ldr	x0, [x29, #0x30]
ffffff800852369c: f90002a0     	str	x0, [x21]
ffffff80085236a0: f94023a0     	ldr	x0, [x29, #0x40]
ffffff80085236a4: f9000aa0     	str	x0, [x21, #0x10]
ffffff80085236a8: d2800000     	mov	x0, #0x0        // =0
ffffff80085236ac: 17fffff6     	b	0xffffff8008523684 <map_user_ioctl+0xc0>
ffffff80085236b0: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff80085236b4: f94013f5     	ldr	x21, [sp, #0x20]
ffffff80085236b8: a8c57bfd     	ldp	x29, x30, [sp], #0x50
ffffff80085236bc: d65f03c0     	ret

ffffff80085236c0 <map_user_probe>:
ffffff80085236c0: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085236c4: 910003fd     	mov	x29, sp
ffffff80085236c8: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff80085236cc: aa0003f4     	mov	x20, x0
ffffff80085236d0: f0005aa0     	adrp	x0, 0xffffff800907a000 <audio_mem_driver+0xa0>
ffffff80085236d4: 91232000     	add	x0, x0, #0x8c8
ffffff80085236d8: 9102c000     	add	x0, x0, #0xb0
ffffff80085236dc: 97fd20e7     	bl	0xffffff800846ba78 <misc_register>
ffffff80085236e0: 2a0003f3     	mov	w19, w0
ffffff80085236e4: 340000e0     	cbz	w0, 0xffffff8008523700 <map_user_probe+0x40>
ffffff80085236e8: b00039a1     	adrp	x1, 0xffffff8008c58000 <num_spec.56927+0x1c73a8>
ffffff80085236ec: 91004280     	add	x0, x20, #0x10
ffffff80085236f0: 913e3021     	add	x1, x1, #0xf8c
ffffff80085236f4: 52801fe2     	mov	w2, #0xff       // =255
ffffff80085236f8: 2a1303e3     	mov	w3, w19
ffffff80085236fc: 97feaba5     	bl	0xffffff80084ce590 <dev_err>
ffffff8008523700: 2a1303e0     	mov	w0, w19
ffffff8008523704: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff8008523708: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff800852370c: d65f03c0     	ret

ffffff8008523710 <mfd_cell_enable>:
ffffff8008523710: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff8008523714: aa0003e2     	mov	x2, x0
ffffff8008523718: 910003fd     	mov	x29, sp
ffffff800852371c: a90153f3     	stp	x19, x20, [sp, #0x10]
ffffff8008523720: f9417814     	ldr	x20, [x0, #0x2f0]
ffffff8008523724: 52800020     	mov	w0, #0x1        // =1
ffffff8008523728: f9400a81     	ldr	x1, [x20, #0x10]
ffffff800852372c: 94103c9a     	bl	0xffffff8008932994 <__ll_sc_atomic_add_return>
ffffff8008523730: d503201f     	nop
ffffff8008523734: 7100041f     	cmp	w0, #0x1
ffffff8008523738: 52800003     	mov	w3, #0x0        // =0
ffffff800852373c: 54000161     	b.ne	0xffffff8008523768 <mfd_cell_enable+0x58>
ffffff8008523740: f9400e81     	ldr	x1, [x20, #0x18]
ffffff8008523744: 2a0003f3     	mov	w19, w0
ffffff8008523748: aa0203e0     	mov	x0, x2
ffffff800852374c: d63f0020     	blr	x1
ffffff8008523750: 2a0003e3     	mov	w3, w0
ffffff8008523754: 340000a0     	cbz	w0, 0xffffff8008523768 <mfd_cell_enable+0x58>
ffffff8008523758: f9400a81     	ldr	x1, [x20, #0x10]
ffffff800852375c: 2a1303e0     	mov	w0, w19
ffffff8008523760: 94103cd7     	bl	0xffffff8008932abc <__ll_sc_atomic_sub>
ffffff8008523764: d503201f     	nop
ffffff8008523768: 2a0303e0     	mov	w0, w3
ffffff800852376c: a94153f3     	ldp	x19, x20, [sp, #0x10]
ffffff8008523770: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff8008523774: d65f03c0     	ret

ffffff8008523778 <mfd_cell_disable>:
ffffff8008523778: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff800852377c: aa0003e2     	mov	x2, x0
ffffff8008523780: 910003fd     	mov	x29, sp
ffffff8008523784: f9000bf3     	str	x19, [sp, #0x10]
ffffff8008523788: f9417813     	ldr	x19, [x0, #0x2f0]
ffffff800852378c: 52800020     	mov	w0, #0x1        // =1
ffffff8008523790: f9400a61     	ldr	x1, [x19, #0x10]
ffffff8008523794: 94103cd0     	bl	0xffffff8008932ad4 <__ll_sc_atomic_sub_return>
ffffff8008523798: d503201f     	nop
ffffff800852379c: d503201f     	nop
ffffff80085237a0: 52800003     	mov	w3, #0x0        // =0
ffffff80085237a4: 35000120     	cbnz	w0, 0xffffff80085237c8 <mfd_cell_disable+0x50>
ffffff80085237a8: f9401261     	ldr	x1, [x19, #0x20]
ffffff80085237ac: aa0203e0     	mov	x0, x2
ffffff80085237b0: d63f0020     	blr	x1
ffffff80085237b4: 2a0003e3     	mov	w3, w0
ffffff80085237b8: 34000080     	cbz	w0, 0xffffff80085237c8 <mfd_cell_disable+0x50>
ffffff80085237bc: 52800020     	mov	w0, #0x1        // =1
ffffff80085237c0: f9400a61     	ldr	x1, [x19, #0x10]
ffffff80085237c4: 94103c6e     	bl	0xffffff800893297c <__ll_sc_atomic_add>
ffffff80085237c8: f9400a60     	ldr	x0, [x19, #0x10]
ffffff80085237cc: b9400000     	ldr	w0, [x0]
ffffff80085237d0: 36f80040     	tbz	w0, #0x1f, 0xffffff80085237d8 <mfd_cell_disable+0x60>
ffffff80085237d4: d4210000     	brk	#0x800
ffffff80085237d8: 2a0303e0     	mov	w0, w3
ffffff80085237dc: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085237e0: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085237e4: d65f03c0     	ret

ffffff80085237e8 <mfd_remove_devices>:
ffffff80085237e8: a9bd7bfd     	stp	x29, x30, [sp, #-0x30]!
ffffff80085237ec: 90000002     	adrp	x2, 0xffffff8008523000 <sprd_audcp_boot_probe+0x10c>
ffffff80085237f0: 910003fd     	mov	x29, sp
ffffff80085237f4: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085237f8: d0005653     	adrp	x19, 0xffffff8008fed000 <nf_conntrack_locks+0x580>
ffffff80085237fc: 91378042     	add	x2, x2, #0xde0
