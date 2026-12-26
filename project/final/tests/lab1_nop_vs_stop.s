; Lab 1 test C: NOPs between real work must not halt or change anything,
; and STOP must halt. If NOP were decoded as STOP, k3 would stay 0.
; Expected: k0=00 k1=01 k2=00 k3=03, counter = 0022 (34)
;   1 + sub 4 + sub 4 + ori 5 + (nop 2 + add 4) x 3 + stop 2 = 34
	sub	k3,k3
	sub	k1,k1
	ori	1	; k1 = 1
	nop
	add	k3,k1	; k3 = 1
	nop
	add	k3,k1	; k3 = 2
	nop
	add	k3,k1	; k3 = 3
	stop
