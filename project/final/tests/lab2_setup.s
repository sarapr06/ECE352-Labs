; Lab 2 (vector DATAPATH) setup program.
; The vector control does not exist yet, so this scalar program only puts the
; addresses into k0..k3 and the vectors into memory, then STOPs. After that,
; tb_vector_datapath.v drives the vector control signals by hand.
; End state: k0=14 k1=1C k2=10 k3=FF
	sub	k1,k1
	sub	k2,k2
	ori	16	; k1 = 0x10
	add	k2,k1	; k2 = 0x10  (vector A)
	ori	20	; k1 = 0x10 | 0x14 = 0x14
	add	k0,k1	; k0 = 0x14  (vector B)
	ori	24	; k1 = 0x14 | 0x18 = 0x1C (vector C)
	nand	k3,k3	; k3 = NAND(0,0) = 0xFF   (vector D wraps 0xFF -> 0x00)
	stop
	org	16
	db	5	; A = (5,6,7,8)       at 0x10
	db	6
	db	7
	db	8
	db	1	; B = (1,2,3,4)       at 0x14
	db	2
	db	3
	db	4
	org	28
	db	$FF	; C = (FF,80,01,7F)   at 0x1C  (element overflow test)
	db	$80
	db	$01
	db	$7F
	org	255
	db	$AB	; D starts at 0xFF and wraps to 0x00, 0x01, 0x02
