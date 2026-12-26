; Extra credit, our own test (assemble with asm_ec)
;  - MOVI into all four k registers, hex immediates up to $FF
;  - V0, V7, V8 and V15 (4-bit register numbers)
;  - VMUL keeps only the lowest 8 bits of each product
;  - VLOAD address wraps 0xFF -> 0x00
;  - a loop whose branch jumps back over 2-byte instructions
;  - vector instructions do not change the N/Z flags
; Expected: k0=0F k1=24 k2=00 k3=01
;           V0=05100202 V7=E1002424 V8=5A0E304E V15=0F00FE00
;           memory 0x38..0x3F = E1 00 24 24 0F 00 FE 00
	movi	k0,$30		; k0 = 0x30 (vector A)
	movi	k1,$34		; k1 = 0x34 (vector B)
	vload	v15,(k0)	; V15 = 03 10 FF 80
	vload	v0,(k1)		; V0  = 05 10 02 02
	vmul	v15,v0		; V15 = 0F 00 FE 00  (16*16=100, FF*2=1FE, 80*2=100: low 8 bits)
	movi	k3,$FF
	vload	v8,(k3)		; wraps: V8 = M[FF],M[00],M[01],M[02] = 5A 0E 30 4E
	movi	k2,3		; loop counter
	movi	k3,1
loop	vadd	v7,v0		; V7 = V7 + V0
	sub	k2,k3		; k2 = k2 - 1 (sets Z)
	nop
	bnz	loop		; runs 3 times; jumps back over 2-byte instructions
	vmul	v7,v7		; V7 = (0F 30 06 06)^2 = E1 00 24 24
	bz	ok		; taken: Z is still 1 (vector instructions do not touch flags)
	movi	k0,$EE		; skipped
ok	movi	k1,$38
	vstore	v7,(k1)		; memory 0x38.. = E1 00 24 24
	movi	k1,$3C
	vstore	v15,(k1)	; memory 0x3C.. = 0F 00 FE 00
	load	k0,(k1)		; k0 = 0F
	movi	k1,$3A
	load	k1,(k1)		; k1 = 24
	stop
	org	$30
	db	3
	db	$10
	db	$FF
	db	$80
	db	5
	db	$10
	db	2
	db	2
	org	255
	db	$5A
