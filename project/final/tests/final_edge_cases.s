; Final test B: edge cases
;  - element overflow wraps inside each byte (no carry into the next element)
;  - vector instructions do NOT change the N/Z flags
;  - VLOAD address wraps 0xFF -> 0x00 (MOD 256)
;  - all of V1, V2, V3 used; VADD with the same register twice; NOP between vector ops
; Expected: k0=A9 k1=1F k2=04 k3=FF
;           V0=00000000 V1=FF80017F V2=FE0002FE V3=A956C904
;           memory 0x1C..0x1F = A9 56 C9 04
	sub	k1,k1		; byte 0x56 at address 00
	ori	24		; byte 0xC7 at address 01: k1 = 0x18
	sub	k0,k0		; byte 0x06 at address 02: k0 = 0, Z = 1
	vload	v2,(k1)		; V2 = FF 80 01 7F
	vadd	v2,v2		; V2 = FE 00 02 FE  (FF+FF and 80+80 wrap inside their byte)
	nop
	bz	flagok		; taken: Z is still 1 from "sub k0,k0"
	ori	3		; skipped
flagok	nand	k3,k3		; k3 = NAND(0,0) = FF
	vload	v3,(k3)		; wraps: V3 = M[FF],M[00],M[01],M[02] = AB 56 C7 06
	vadd	v3,v2		; V3 = AB+FE, 56+00, C7+02, 06+FE = A9 56 C9 04
	vload	v1,(k1)		; V1 = FF 80 01 7F (data at 0x18 never changed)
	ori	28		; k1 = 0x18 | 0x1C = 0x1C
	vstore	v3,(k1)		; memory 0x1C..0x1F = A9 56 C9 04
	load	k0,(k1)		; k0 = A9
	ori	3		; k1 = 0x1F
	load	k2,(k1)		; k2 = 04
	stop
	org	24
	db	$FF
	db	$80
	db	$01
	db	$7F
	org	255
	db	$AB
