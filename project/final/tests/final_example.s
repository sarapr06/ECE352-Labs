; Final test A: the handout's example (with the data moved to 0x18 so it
; does not overlap this longer program), then the result is read back into
; k0..k3 so it can also be checked on the board's HEX display.
; Expected: V0 = 06080A0C, V1 = 01020304, memory 0x18..0x1B = 06 08 0A 0C
;           k0=06 k1=08 k2=0A k3=0C
	sub	k1,k1
	ori	24		; k1 = 0x18
	vload	v0,(k1)		; V0 = (5,6,7,8)
	ori	28		; k1 = 0x18 | 0x1C = 0x1C
	vload	v1,(k1)		; V1 = (1,2,3,4)
	vadd	v0,v1		; V0 = (6,8,10,12)
	sub	k1,k1
	ori	24		; k1 = 0x18
	vstore	v0,(k1)		; memory 0x18.. = 6,8,10,12
	load	k0,(k1)		; k0 = M[18] = 06
	ori	2		; k1 = 0x1A
	load	k2,(k1)		; k2 = M[1A] = 0A
	ori	1		; k1 = 0x1B
	load	k3,(k1)		; k3 = M[1B] = 0C
	sub	k1,k1
	ori	25		; k1 = 0x19
	load	k1,(k1)		; k1 = M[19] = 08
	stop
	org	24
	db	5
	db	6
	db	7
	db	8
	db	1
	db	2
	db	3
	db	4
