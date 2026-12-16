
vmlinux_prod.elf:	file format elf64-littleaarch64

Disassembly of section .kernel:

ffffff80085f1ad8 <hx3918_hrs_ppg_init>:
ffffff80085f1ad8: a9be7bfd     	stp	x29, x30, [sp, #-0x20]!
ffffff80085f1adc: b0002160     	adrp	x0, 0xffffff8008a1e000 <__func__.41500+0x10>
ffffff80085f1ae0: 528001e1     	mov	w1, #0xf        // =15
ffffff80085f1ae4: 910003fd     	mov	x29, sp
ffffff80085f1ae8: f9000bf3     	str	x19, [sp, #0x10]
ffffff80085f1aec: 394f4013     	ldrb	w19, [x0, #0x3d0]
ffffff80085f1af0: 528002c0     	mov	w0, #0x16       // =22
ffffff80085f1af4: 97fff9bf     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1af8: 12800141     	mov	w1, #-0xb       // =-11
ffffff80085f1afc: 528002e0     	mov	w0, #0x17       // =23
ffffff80085f1b00: 97fff9bc     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b04: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1b08: 52800300     	mov	w0, #0x18       // =24
ffffff80085f1b0c: 97fff9b9     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b10: 528000a1     	mov	w1, #0x5        // =5
ffffff80085f1b14: 52800320     	mov	w0, #0x19       // =25
ffffff80085f1b18: 97fff9b6     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b1c: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1b20: 52800340     	mov	w0, #0x1a       // =26
ffffff80085f1b24: 97fff9b3     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b28: 52800bc1     	mov	w1, #0x5e       // =94
ffffff80085f1b2c: 52800360     	mov	w0, #0x1b       // =27
ffffff80085f1b30: 97fff9b0     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b34: 2a1303e1     	mov	w1, w19
ffffff80085f1b38: 52800380     	mov	w0, #0x1c       // =28
ffffff80085f1b3c: 97fff9ad     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b40: 52800201     	mov	w1, #0x10       // =16
ffffff80085f1b44: 528003a0     	mov	w0, #0x1d       // =29
ffffff80085f1b48: 97fff9aa     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b4c: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1b50: 528003c0     	mov	w0, #0x1e       // =30
ffffff80085f1b54: 97fff9a7     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b58: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1b5c: 528003e0     	mov	w0, #0x1f       // =31
ffffff80085f1b60: 97fff9a4     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b64: 52800400     	mov	w0, #0x20       // =32
ffffff80085f1b68: 2a0003e1     	mov	w1, w0
ffffff80085f1b6c: 97fff9a1     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b70: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1b74: 52800420     	mov	w0, #0x21       // =33
ffffff80085f1b78: 97fff99e     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b7c: 12800a01     	mov	w1, #-0x51      // =-81
ffffff80085f1b80: 52800460     	mov	w0, #0x23       // =35
ffffff80085f1b84: 97fff99b     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b88: 52800aa1     	mov	w1, #0x55       // =85
ffffff80085f1b8c: 52800480     	mov	w0, #0x24       // =36
ffffff80085f1b90: 97fff998     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1b94: 52800aa1     	mov	w1, #0x55       // =85
ffffff80085f1b98: 528004a0     	mov	w0, #0x25       // =37
ffffff80085f1b9c: 97fff995     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1ba0: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1ba4: 528004c0     	mov	w0, #0x26       // =38
ffffff80085f1ba8: 97fff992     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bac: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1bb0: 528004e0     	mov	w0, #0x27       // =39
ffffff80085f1bb4: 97fff98f     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bb8: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1bbc: 52800500     	mov	w0, #0x28       // =40
ffffff80085f1bc0: 97fff98c     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bc4: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1bc8: 52800520     	mov	w0, #0x29       // =41
ffffff80085f1bcc: 97fff989     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bd0: 52800401     	mov	w1, #0x20       // =32
ffffff80085f1bd4: 52800540     	mov	w0, #0x2a       // =42
ffffff80085f1bd8: 97fff986     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bdc: 52800201     	mov	w1, #0x10       // =16
ffffff80085f1be0: 52800560     	mov	w0, #0x2b       // =43
ffffff80085f1be4: 97fff983     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1be8: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1bec: 52800580     	mov	w0, #0x2c       // =44
ffffff80085f1bf0: 97fff980     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1bf4: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1bf8: 528005a0     	mov	w0, #0x2d       // =45
ffffff80085f1bfc: 97fff97d     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c00: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1c04: 528005c0     	mov	w0, #0x2e       // =46
ffffff80085f1c08: 97fff97a     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c0c: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1c10: 528005e0     	mov	w0, #0x2f       // =47
ffffff80085f1c14: 97fff977     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c18: 52800301     	mov	w1, #0x18       // =24
ffffff80085f1c1c: 528006c0     	mov	w0, #0x36       // =54
ffffff80085f1c20: 97fff974     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c24: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1c28: 528009c0     	mov	w0, #0x4e       // =78
ffffff80085f1c2c: 97fff971     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c30: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1c34: 52800da0     	mov	w0, #0x6d       // =109
ffffff80085f1c38: 97fff96e     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c3c: 52800441     	mov	w1, #0x22       // =34
ffffff80085f1c40: 128001e0     	mov	w0, #-0x10      // =-16
ffffff80085f1c44: 97fff96b     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c48: 52800501     	mov	w1, #0x28       // =40
ffffff80085f1c4c: 128001c0     	mov	w0, #-0xf       // =-15
ffffff80085f1c50: 97fff968     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c54: 52800081     	mov	w1, #0x4        // =4
ffffff80085f1c58: 128001a0     	mov	w0, #-0xe       // =-14
ffffff80085f1c5c: 97fff965     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c60: 52800e01     	mov	w1, #0x70       // =112
ffffff80085f1c64: 12800180     	mov	w0, #-0xd       // =-13
ffffff80085f1c68: 97fff962     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c6c: 52800641     	mov	w1, #0x32       // =50
ffffff80085f1c70: 12800160     	mov	w0, #-0xc       // =-12
ffffff80085f1c74: 97fff95f     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c78: 12800ec1     	mov	w1, #-0x77      // =-119
ffffff80085f1c7c: 12800140     	mov	w0, #-0xb       // =-11
ffffff80085f1c80: 97fff95c     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c84: 52800561     	mov	w1, #0x2b       // =43
ffffff80085f1c88: 12800120     	mov	w0, #-0xa       // =-10
ffffff80085f1c8c: 97fff959     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c90: 12800f41     	mov	w1, #-0x7b      // =-123
ffffff80085f1c94: 12800100     	mov	w0, #-0x9       // =-9
ffffff80085f1c98: 97fff956     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1c9c: 528004e1     	mov	w1, #0x27       // =39
ffffff80085f1ca0: 128000e0     	mov	w0, #-0x8       // =-8
ffffff80085f1ca4: 97fff953     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1ca8: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1cac: 128000c0     	mov	w0, #-0x7       // =-7
ffffff80085f1cb0: 97fff950     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1cb4: 12800ee1     	mov	w1, #-0x78      // =-120
ffffff80085f1cb8: 128000a0     	mov	w0, #-0x6       // =-6
ffffff80085f1cbc: 97fff94d     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1cc0: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1cc4: 12800080     	mov	w0, #-0x5       // =-5
ffffff80085f1cc8: 97fff94a     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1ccc: 52800561     	mov	w1, #0x2b       // =43
ffffff80085f1cd0: 12800120     	mov	w0, #-0xa       // =-10
ffffff80085f1cd4: 97fff947     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1cd8: 12800f81     	mov	w1, #-0x7d      // =-125
ffffff80085f1cdc: 528007a0     	mov	w0, #0x3d       // =61
ffffff80085f1ce0: 97fff944     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1ce4: 52800401     	mov	w1, #0x20       // =32
ffffff80085f1ce8: 528007c0     	mov	w0, #0x3e       // =62
ffffff80085f1cec: 97fff941     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1cf0: 528003e1     	mov	w1, #0x1f       // =31
ffffff80085f1cf4: 52800780     	mov	w0, #0x3c       // =60
ffffff80085f1cf8: 97fff93e     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1cfc: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1d00: 528006e0     	mov	w0, #0x37       // =55
ffffff80085f1d04: 97fff93b     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1d08: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1d0c: 52800760     	mov	w0, #0x3b       // =59
ffffff80085f1d10: 97fff938     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1d14: 52800201     	mov	w1, #0x10       // =16
ffffff80085f1d18: 52800760     	mov	w0, #0x3b       // =59
ffffff80085f1d1c: 97fff935     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1d20: 52800021     	mov	w1, #0x1        // =1
ffffff80085f1d24: 528009a0     	mov	w0, #0x4d       // =77
ffffff80085f1d28: 97fff932     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1d2c: 528000a0     	mov	w0, #0x5        // =5
ffffff80085f1d30: 97fffa1d     	bl	0xffffff80085f05a4 <hx3918_delay>
ffffff80085f1d34: 52800001     	mov	w1, #0x0        // =0
ffffff80085f1d38: 528009a0     	mov	w0, #0x4d       // =77
ffffff80085f1d3c: 97fff92d     	bl	0xffffff80085f01f0 <hx3918_write_reg>
ffffff80085f1d40: 528000a0     	mov	w0, #0x5        // =5
ffffff80085f1d44: 97fffa18     	bl	0xffffff80085f05a4 <hx3918_delay>
ffffff80085f1d48: f9400bf3     	ldr	x19, [sp, #0x10]
ffffff80085f1d4c: 900075c0     	adrp	x0, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085f1d50: 52800021     	mov	w1, #0x1        // =1
ffffff80085f1d54: a8c27bfd     	ldp	x29, x30, [sp], #0x20
ffffff80085f1d58: 392e8401     	strb	w1, [x0, #0xba1]
ffffff80085f1d5c: d65f03c0     	ret

ffffff80085f1d60 <Init_hrs_PPG_Calibration_Routine>:
ffffff80085f1d60: 528001e1     	mov	w1, #0xf        // =15
ffffff80085f1d64: 39000001     	strb	w1, [x0]
ffffff80085f1d68: 528000a1     	mov	w1, #0x5        // =5
ffffff80085f1d6c: 39002001     	strb	w1, [x0, #0x8]
ffffff80085f1d70: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1d74: 79000801     	strh	w1, [x0, #0x4]
ffffff80085f1d78: 900075c1     	adrp	x1, 0xffffff80094a9000 <dual_role_dev_type>
ffffff80085f1d7c: 3900181f     	strb	wzr, [x0, #0x6]
ffffff80085f1d80: 39001c1f     	strb	wzr, [x0, #0x7]
ffffff80085f1d84: 3900301f     	strb	wzr, [x0, #0xc]
ffffff80085f1d88: 396e8821     	ldrb	w1, [x1, #0xba2]
ffffff80085f1d8c: 3900081f     	strb	wzr, [x0, #0x2]
ffffff80085f1d90: 7100043f     	cmp	w1, #0x1
ffffff80085f1d94: b0002161     	adrp	x1, 0xffffff8008a1e000 <__func__.41500+0x10>
ffffff80085f1d98: 39000c1f     	strb	wzr, [x0, #0x3]
ffffff80085f1d9c: 394f8021     	ldrb	w1, [x1, #0x3e0]
ffffff80085f1da0: 54000041     	b.ne	0xffffff80085f1da8 <Init_hrs_PPG_Calibration_Routine+0x48>
ffffff80085f1da4: 53017c21     	lsr	w1, w1, #1
ffffff80085f1da8: 39003401     	strb	w1, [x0, #0xd]
ffffff80085f1dac: d65f03c0     	ret

ffffff80085f1db0 <Restart_hrs_PPG_Calibration_Routine>:
ffffff80085f1db0: 52800041     	mov	w1, #0x2        // =2
ffffff80085f1db4: 3900081f     	strb	wzr, [x0, #0x2]
ffffff80085f1db8: 39000001     	strb	w1, [x0]
ffffff80085f1dbc: 39003001     	strb	w1, [x0, #0xc]
ffffff80085f1dc0: d65f03c0     	ret

ffffff80085f1dc4 <PPG_hrs_Calibration_Routine>:
ffffff80085f1dc4: 39403003     	ldrb	w3, [x0, #0xc]
ffffff80085f1dc8: 7100047f     	cmp	w3, #0x1
ffffff80085f1dcc: 540000e0     	b.eq	0xffffff80085f1de8 <PPG_hrs_Calibration_Routine+0x24>
ffffff80085f1dd0: 34000083     	cbz	w3, 0xffffff80085f1de0 <PPG_hrs_Calibration_Routine+0x1c>
ffffff80085f1dd4: 7100087f     	cmp	w3, #0x2
ffffff80085f1dd8: 54000620     	b.eq	0xffffff80085f1e9c <PPG_hrs_Calibration_Routine+0xd8>
ffffff80085f1ddc: 14000047     	b	0xffffff80085f1ef8 <PPG_hrs_Calibration_Routine+0x134>
ffffff80085f1de0: 52800021     	mov	w1, #0x1        // =1
ffffff80085f1de4: 1400002c     	b	0xffffff80085f1e94 <PPG_hrs_Calibration_Routine+0xd0>
ffffff80085f1de8: 5288b804     	mov	w4, #0x45c0     // =17856
ffffff80085f1dec: 52800003     	mov	w3, #0x0        // =0
ffffff80085f1df0: 72a00084     	movk	w4, #0x4, lsl #16
ffffff80085f1df4: 6b04005f     	cmp	w2, w4
ffffff80085f1df8: 540000cd     	b.le	0xffffff80085f1e10 <PPG_hrs_Calibration_Routine+0x4c>
ffffff80085f1dfc: 51411043     	sub	w3, w2, #0x44, lsl #12 // =0x44000
ffffff80085f1e00: 5284e204     	mov	w4, #0x2710     // =10000
ffffff80085f1e04: 51170063     	sub	w3, w3, #0x5c0
ffffff80085f1e08: 1ac40c63     	sdiv	w3, w3, w4
ffffff80085f1e0c: 53001c63     	uxtb	w3, w3
ffffff80085f1e10: 11020044     	add	w4, w2, #0x80
ffffff80085f1e14: 39001c03     	strb	w3, [x0, #0x7]
ffffff80085f1e18: 6b04003f     	cmp	w1, w4
ffffff80085f1e1c: b0002165     	adrp	x5, 0xffffff8008a1e000 <__func__.41500+0x10>
ffffff80085f1e20: 39403404     	ldrb	w4, [x0, #0xd]
ffffff80085f1e24: 5400026d     	b.le	0xffffff80085f1e70 <PPG_hrs_Calibration_Routine+0xac>
ffffff80085f1e28: 4b020021     	sub	w1, w1, w2
ffffff80085f1e2c: 394f90a2     	ldrb	w2, [x5, #0x3e4]
ffffff80085f1e30: 52800806     	mov	w6, #0x40       // =64
ffffff80085f1e34: 52827105     	mov	w5, #0x1388     // =5000
ffffff80085f1e38: 0b030043     	add	w3, w2, w3
ffffff80085f1e3c: 1ac60c21     	sdiv	w1, w1, w6
ffffff80085f1e40: 1b057c63     	mul	w3, w3, w5
ffffff80085f1e44: 79001401     	strh	w1, [x0, #0xa]
ffffff80085f1e48: 12003c21     	and	w1, w1, #0xffff
ffffff80085f1e4c: 1ac10c63     	sdiv	w3, w3, w1
ffffff80085f1e50: 53003c63     	uxth	w3, w3
ffffff80085f1e54: 79000803     	strh	w3, [x0, #0x4]
ffffff80085f1e58: 6b24007f     	cmp	w3, w4, uxtb
ffffff80085f1e5c: 54000049     	b.ls	0xffffff80085f1e64 <PPG_hrs_Calibration_Routine+0xa0>
ffffff80085f1e60: 79000804     	strh	w4, [x0, #0x4]
ffffff80085f1e64: 53017c42     	lsr	w2, w2, #1
ffffff80085f1e68: 39001802     	strb	w2, [x0, #0x6]
ffffff80085f1e6c: 14000005     	b	0xffffff80085f1e80 <PPG_hrs_Calibration_Routine+0xbc>
ffffff80085f1e70: 394f90a1     	ldrb	w1, [x5, #0x3e4]
ffffff80085f1e74: 79000804     	strh	w4, [x0, #0x4]
ffffff80085f1e78: 53017c21     	lsr	w1, w1, #1
ffffff80085f1e7c: 39001801     	strb	w1, [x0, #0x6]
ffffff80085f1e80: 52800801     	mov	w1, #0x40       // =64
ffffff80085f1e84: 39002001     	strb	w1, [x0, #0x8]
ffffff80085f1e88: 528001e1     	mov	w1, #0xf        // =15
ffffff80085f1e8c: 39000001     	strb	w1, [x0]
ffffff80085f1e90: 52800041     	mov	w1, #0x2        // =2
ffffff80085f1e94: 39003001     	strb	w1, [x0, #0xc]
ffffff80085f1e98: 14000018     	b	0xffffff80085f1ef8 <PPG_hrs_Calibration_Routine+0x134>
ffffff80085f1e9c: 528ae602     	mov	w2, #0x5730     // =22320
ffffff80085f1ea0: 72a000a2     	movk	w2, #0x5, lsl #16
ffffff80085f1ea4: 6b02003f     	cmp	w1, w2
ffffff80085f1ea8: 540000cd     	b.le	0xffffff80085f1ec0 <PPG_hrs_Calibration_Routine+0xfc>
ffffff80085f1eac: 39401801     	ldrb	w1, [x0, #0x6]
ffffff80085f1eb0: 7101e03f     	cmp	w1, #0x78
ffffff80085f1eb4: 540001a8     	b.hi	0xffffff80085f1ee8 <PPG_hrs_Calibration_Routine+0x124>
ffffff80085f1eb8: 11000421     	add	w1, w1, #0x1
ffffff80085f1ebc: 14000008     	b	0xffffff80085f1edc <PPG_hrs_Calibration_Routine+0x118>
ffffff80085f1ec0: 52893de2     	mov	w2, #0x49ef     // =18927
ffffff80085f1ec4: 33103c62     	bfi	w2, w3, #16, #16
ffffff80085f1ec8: 6b02003f     	cmp	w1, w2
ffffff80085f1ecc: 540000ec     	b.gt	0xffffff80085f1ee8 <PPG_hrs_Calibration_Routine+0x124>
ffffff80085f1ed0: 39401801     	ldrb	w1, [x0, #0x6]
ffffff80085f1ed4: 340000a1     	cbz	w1, 0xffffff80085f1ee8 <PPG_hrs_Calibration_Routine+0x124>
ffffff80085f1ed8: 51000421     	sub	w1, w1, #0x1
ffffff80085f1edc: 39001801     	strb	w1, [x0, #0x6]
ffffff80085f1ee0: 39003003     	strb	w3, [x0, #0xc]
ffffff80085f1ee4: 14000003     	b	0xffffff80085f1ef0 <PPG_hrs_Calibration_Routine+0x12c>
ffffff80085f1ee8: 52800061     	mov	w1, #0x3        // =3
ffffff80085f1eec: 39003001     	strb	w1, [x0, #0xc]
ffffff80085f1ef0: 52800041     	mov	w1, #0x2        // =2
ffffff80085f1ef4: 39000001     	strb	w1, [x0]
ffffff80085f1ef8: d65f03c0     	ret
