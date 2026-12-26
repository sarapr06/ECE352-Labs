; Lab 1 test B: counter with a loop and a taken/not-taken branch
; Expected: k0=00 k1=01 k2=00 k3=00, counter = 0040 (64)
;   1 (reset) + sub 4 + sub 4 + ori 5 + add 4 + sub 4 + ori 5 = 27
;   loop body (sub 4 + bnz 3) x 5 = 35, stop 2 -> 27 + 35 + 2 = 64
	sub	k0,k0
	sub	k1,k1
	ori	5	; k1 = 5
	add	k0,k1	; k0 = 5 (loop count)
	sub	k1,k1
	ori	1	; k1 = 1
loop	sub	k0,k1	; k0--
	bnz	loop	; 4 taken, 1 not taken
	stop
	nop
