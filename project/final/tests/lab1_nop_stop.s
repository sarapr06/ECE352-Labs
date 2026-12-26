; Lab 1 test A: NOP changes nothing, STOP halts and freezes the counter
; Expected: k0=0A k1=05 k2=00 k3=00, counter = 001E (30)
;   reset state 1 + sub 4 + sub 4 + ori 5 + nop 2 + nop 2 + add 4
;   + nop 2 + add 4 + stop 2 (fetch, decode) = 30
	sub	k0,k0	; k0 = 0
	sub	k1,k1	; k1 = 0
	ori	5	; k1 = 5
	nop
	nop
	add	k0,k1	; k0 = 5
	nop
	add	k0,k1	; k0 = 0A
	stop
	add	k0,k1	; must NEVER run (k0 would become 0F)
	ori	31	; must NEVER run (k1 would become 1F)
	add	k2,k1	; must NEVER run
