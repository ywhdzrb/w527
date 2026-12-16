
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085f66c0 <tyhx_hrs_alg_send_data>:
ffffff80085f66c0: a9bb7bfd     	stp	x29, x30, [sp, #-0x50]!
ffffff80085f66c4: 910003fd     	mov	x29, sp
ffffff80085f66c8: f9001fa0     	str	x0, [x29, #0x38]
ffffff80085f66cc: 3900dfa1     	strb	w1, [x29, #0x37]
ffffff80085f66d0: f90017a2     	str	x2, [x29, #0x28]
ffffff80085f66d4: f90013a3     	str	x3, [x29, #0x20]
ffffff80085f66d8: f9000fa4     	str	x4, [x29, #0x18]
ffffff80085f66dc: 39013fbf     	strb	wzr, [x29, #0x4f]
ffffff80085f66e0: d00075a0     	adrp	x0, 0xffffff80094ac000 <alg_ram+0x2000>
ffffff80085f66e4: 9131a000     	add	x0, x0, #0xc68
ffffff80085f66e8: f9400000     	ldr	x0, [x0]
ffffff80085f66ec: eb1f001f     	cmp	x0, xzr
ffffff80085f66f0: 54000061     	b.ne	0xffffff80085f66fc <tyhx_hrs_alg_send_data+0x3c>
ffffff80085f66f4: 52800000     	mov	w0, #0x0        // =0
ffffff80085f66f8: 14000024     	b	0xffffff80085f6788 <tyhx_hrs_alg_send_data+0xc8>
ffffff80085f66fc: 39013fbf     	strb	wzr, [x29, #0x4f]
ffffff80085f6700: 1400001d     	b	0xffffff80085f6774 <tyhx_hrs_alg_send_data+0xb4>
ffffff80085f6704: 39413fa0     	ldrb	w0, [x29, #0x4f]
ffffff80085f6708: d37ef400     	lsl	x0, x0, #2
ffffff80085f670c: f9401fa1     	ldr	x1, [x29, #0x38]
ffffff80085f6710: 8b000020     	add	x0, x1, x0
ffffff80085f6714: b9400004     	ldr	w4, [x0]
ffffff80085f6718: 39413fa0     	ldrb	w0, [x29, #0x4f]
ffffff80085f671c: 8b000000     	add	x0, x0, x0
ffffff80085f6720: aa0003e1     	mov	x1, x0
ffffff80085f6724: f94017a0     	ldr	x0, [x29, #0x28]
ffffff80085f6728: 8b010000     	add	x0, x0, x1
ffffff80085f672c: 79c00001     	ldrsh	w1, [x0]
ffffff80085f6730: 39413fa0     	ldrb	w0, [x29, #0x4f]
ffffff80085f6734: 8b000000     	add	x0, x0, x0
ffffff80085f6738: aa0003e2     	mov	x2, x0
ffffff80085f673c: f94013a0     	ldr	x0, [x29, #0x20]
ffffff80085f6740: 8b020000     	add	x0, x0, x2
ffffff80085f6744: 79c00002     	ldrsh	w2, [x0]
ffffff80085f6748: 39413fa0     	ldrb	w0, [x29, #0x4f]
ffffff80085f674c: 8b000000     	add	x0, x0, x0
ffffff80085f6750: aa0003e3     	mov	x3, x0
ffffff80085f6754: f9400fa0     	ldr	x0, [x29, #0x18]
ffffff80085f6758: 8b030000     	add	x0, x0, x3
ffffff80085f675c: 79c00003     	ldrsh	w3, [x0]
ffffff80085f6760: 2a0403e0     	mov	w0, w4
ffffff80085f6764: 9400000b     	bl	0xffffff80085f6790 <tyhx_hrs_alg>
ffffff80085f6768: 39413fa0     	ldrb	w0, [x29, #0x4f]
ffffff80085f676c: 11000400     	add	w0, w0, #0x1
ffffff80085f6770: 39013fa0     	strb	w0, [x29, #0x4f]
ffffff80085f6774: 39413fa1     	ldrb	w1, [x29, #0x4f]
ffffff80085f6778: 3940dfa0     	ldrb	w0, [x29, #0x37]
ffffff80085f677c: 6b00003f     	cmp	w1, w0
ffffff80085f6780: 54fffc23     	b.lo	0xffffff80085f6704 <tyhx_hrs_alg_send_data+0x44>
ffffff80085f6784: 52800020     	mov	w0, #0x1        // =1
ffffff80085f6788: a8c57bfd     	ldp	x29, x30, [sp], #0x50
ffffff80085f678c: d65f03c0     	ret

ffffff80085f6790 <tyhx_hrs_alg>:
ffffff80085f6790: a9af7bfd     	stp	x29, x30, [sp, #-0x110]!
ffffff80085f6794: 910003fd     	mov	x29, sp
ffffff80085f6798: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085f679c: b9002fa0     	str	w0, [x29, #0x2c]
ffffff80085f67a0: 790057a1     	strh	w1, [x29, #0x2a]
ffffff80085f67a4: 790053a2     	strh	w2, [x29, #0x28]
ffffff80085f67a8: 79004fa3     	strh	w3, [x29, #0x26]
ffffff80085f67ac: b900c3bf     	str	wzr, [x29, #0xc0]
ffffff80085f67b0: b900bfbf     	str	wzr, [x29, #0xbc]
ffffff80085f67b4: 39043fbf     	strb	wzr, [x29, #0x10f]
ffffff80085f67b8: 79021bbf     	strh	wzr, [x29, #0x10c]
ffffff80085f67bc: 790217bf     	strh	wzr, [x29, #0x10a]
ffffff80085f67c0: b900bbbf     	str	wzr, [x29, #0xb8]
ffffff80085f67c4: b90107bf     	str	wzr, [x29, #0x104]
ffffff80085f67c8: b90103bf     	str	wzr, [x29, #0x100]
ffffff80085f67cc: b900ffbf     	str	wzr, [x29, #0xfc]
ffffff80085f67d0: b900fbbf     	str	wzr, [x29, #0xf8]
ffffff80085f67d4: 52800140     	mov	w0, #0xa        // =10
ffffff80085f67d8: b900f7a0     	str	w0, [x29, #0xf4]
ffffff80085f67dc: 910263a0     	add	x0, x29, #0x98
ffffff80085f67e0: f900001f     	str	xzr, [x0]
ffffff80085f67e4: 7900101f     	strh	wzr, [x0, #0x8]
ffffff80085f67e8: 910223a0     	add	x0, x29, #0x88
ffffff80085f67ec: f900001f     	str	xzr, [x0]
ffffff80085f67f0: 7900101f     	strh	wzr, [x0, #0x8]
ffffff80085f67f4: 9101c3a0     	add	x0, x29, #0x70
ffffff80085f67f8: a9007c1f     	stp	xzr, xzr, [x0]
ffffff80085f67fc: b900101f     	str	wzr, [x0, #0x10]
ffffff80085f6800: 910183a0     	add	x0, x29, #0x60
ffffff80085f6804: f900001f     	str	xzr, [x0]
ffffff80085f6808: b900081f     	str	wzr, [x0, #0x8]
ffffff80085f680c: 910143a0     	add	x0, x29, #0x50
ffffff80085f6810: f900001f     	str	xzr, [x0]
ffffff80085f6814: b900081f     	str	wzr, [x0, #0x8]
ffffff80085f6818: 9100e3a0     	add	x0, x29, #0x38
ffffff80085f681c: a9007c1f     	stp	xzr, xzr, [x0]
ffffff80085f6820: f900081f     	str	xzr, [x0, #0x10]
ffffff80085f6824: 3903cfbf     	strb	wzr, [x29, #0xf3]
ffffff80085f6828: 3903cbbf     	strb	wzr, [x29, #0xf2]
ffffff80085f682c: 3903c7bf     	strb	wzr, [x29, #0xf1]
ffffff80085f6830: 3903c3bf     	strb	wzr, [x29, #0xf0]
ffffff80085f6834: 3903bfbf     	strb	wzr, [x29, #0xef]
ffffff80085f6838: 3903bbbf     	strb	wzr, [x29, #0xee]
ffffff80085f683c: 79016fbf     	strh	wzr, [x29, #0xb6]
ffffff80085f6840: 52800100     	mov	w0, #0x8        // =8
ffffff80085f6844: 3903b7a0     	strb	w0, [x29, #0xed]
ffffff80085f6848: 52800100     	mov	w0, #0x8        // =8
ffffff80085f684c: 3903b3a0     	strb	w0, [x29, #0xec]
ffffff80085f6850: 3903afbf     	strb	wzr, [x29, #0xeb]
ffffff80085f6854: 3902d7bf     	strb	wzr, [x29, #0xb5]
ffffff80085f6858: b900e7bf     	str	wzr, [x29, #0xe4]
ffffff80085f685c: 790167bf     	strh	wzr, [x29, #0xb2]
ffffff80085f6860: 790163bf     	strh	wzr, [x29, #0xb0]
ffffff80085f6864: 79015fbf     	strh	wzr, [x29, #0xae]
ffffff80085f6868: 39038fbf     	strb	wzr, [x29, #0xe3]
ffffff80085f686c: 39038bbf     	strb	wzr, [x29, #0xe2]
ffffff80085f6870: 3902b7bf     	strb	wzr, [x29, #0xad]
ffffff80085f6874: 390387bf     	strb	wzr, [x29, #0xe1]
ffffff80085f6878: 9100c3a0     	add	x0, x29, #0x30
ffffff80085f687c: b900001f     	str	wzr, [x0]
ffffff80085f6880: 7900081f     	strh	wzr, [x0, #0x4]
ffffff80085f6884: 390383bf     	strb	wzr, [x29, #0xe0]
ffffff80085f6888: 39037fbf     	strb	wzr, [x29, #0xdf]
ffffff80085f688c: 3902b3bf     	strb	wzr, [x29, #0xac]
ffffff80085f6890: 39037bbf     	strb	wzr, [x29, #0xde]
ffffff80085f6894: 3902afbf     	strb	wzr, [x29, #0xab]
ffffff80085f6898: 390377bf     	strb	wzr, [x29, #0xdd]
ffffff80085f689c: 390373bf     	strb	wzr, [x29, #0xdc]
ffffff80085f68a0: 7901b7bf     	strh	wzr, [x29, #0xda]
ffffff80085f68a4: b900d7bf     	str	wzr, [x29, #0xd4]
ffffff80085f68a8: b900d3bf     	str	wzr, [x29, #0xd0]
ffffff80085f68ac: 39033fbf     	strb	wzr, [x29, #0xcf]
ffffff80085f68b0: 39033bbf     	strb	wzr, [x29, #0xce]
ffffff80085f68b4: 3902abbf     	strb	wzr, [x29, #0xaa]
ffffff80085f68b8: b900cbbf     	str	wzr, [x29, #0xc8]
ffffff80085f68bc: b900c7bf     	str	wzr, [x29, #0xc4]
