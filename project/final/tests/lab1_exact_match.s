; Lab 1 test D: NOP and STOP must match ALL 8 bits of the instruction.
; $11 (0001 0001) shares STOP's low nibble but is NOT STOP.
; $1A (0001 1010) is NOT a NOP (only 10000001 is). Since the final part it is
; a real instruction: VLOAD V0,(k1) (7 cycles). Unknown opcodes are skipped (reset state -> fetch), so the
; program must keep going and only halt at the real STOP.
; Expected: k0=02 k1=01 k2=00 k3=00, counter = 0022 (34)
;   1 + sub 4 + sub 4 + ori 5 + unknown 3 + add 4 + VLOAD 7 + add 4 + stop 2 = 34
;   (counter was 001E before the vector control existed: $1A was skipped in 3 cycles)
; (an unknown opcode costs 3: fetch, decode, reset state)
	sub	k0,k0
	sub	k1,k1
	ori	1	; k1 = 1
	db	$11	; NOT stop (only the low 4 bits match)
	add	k0,k1	; k0 = 1  (proves we did not halt)
	db	$1A	; NOT nop
	add	k0,k1	; k0 = 2
	stop
	add	k0,k1	; must never run
