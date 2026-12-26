.global _start
.equ LED_BASE,      0xFF200000
.equ BUTTON_EDGE,   0xFF20005C
.text
	.align	2
	.global	myrandom
myrandom:
	li	a5,-14671872
	lw	a0,256(a5)
	srai	a5,a0,8
	andi	a5,a5,255
	xor	a0,a5,a0
	ret
	.global	waithalfasec
waithalfasec:
	slli	a5,a0,1
	add	a5,a5,a0
	slli	a5,a5,6
	sub	a5,a5,a0
	slli	a5,a5,2
	sub	a5,a5,a0
	slli	a5,a5,4
	sub	a5,a5,a0
	slli	a5,a5,5
	add	a5,a5,a0
	slli	a5,a5,7
	li	a4,-14671872
	li	a3,8
	sw	a3,4(a4)
	sw	zero,0(a4)
	li	a3,65536
	addi	a3,a3,-1
	and	a3,a5,a3
	sw	a3,8(a4)
	srli	a5,a5,16
	sw	a5,12(a4)
	li	a5,4
	sw	a5,4(a4)
.L3:
	lw	a5,0(a4)
	andi	a5,a5,1
	beq	a5,zero,.L3
	li	a5,-14671872
	sw	zero,0(a5)
	ret
.data
	.align	2
hexseg7:
	.ascii	"?\006[Ofm}\007\177gw|9^yq"
.text
	.align 2
	.globl	HEXDISPLAY
HEXDISPLAY:
	lui	a4,%hi(hexseg7)
	addi	a4,a4,%lo(hexseg7)
	srli	a5,a0,8
	add	a5,a4,a5
	lbu	a5,0(a5)
	slli	a5,a5,16
	andi	a3,a0,15
	add	a3,a4,a3
	lbu	a3,0(a3)
	or	a5,a5,a3
	srli	a0,a0,4
	andi	a0,a0,15
	add	a4,a4,a0
	lbu	a4,0(a4)
	slli	a4,a4,8
	or	a5,a5,a4
	li	a4,-14680064
	sw	a5,32(a4)
	ret

	.global _start

_start:
    li sp, 0x10000#initialize to unused address  
    li s0, 1         # s0 = seq_length (starts at 1)

NEWROUND:
    # check for length 11 (end)
    li t0, 11
    beq s0, t0, GAMEWIN    #10 rounds

    #random seq
    la a0, seq_array            # array pointer
    mv a1, s0                   # current sequence length
    call SimonGenerate #has function(a0, a1), fills in array at a0 with length a1

    # show on hex
    mv a0, s0
    call HEXDISPLAY

    # play seq
    li s1, 0            #s1= loop counter i=0

PLAYLOOP:
    bge s1, s0, SHOW_ALL_LEDS  #check i >= seq_length, move to input phase
    
    la t0, seq_array #put in address of seq array to t0
    add t0, t0, s1	#offset t0 with s1 (location we are at in the array) -> at location i
    lbu t1, 0(t0)        #t1 = seq_array[i]

    li t2, 1
    sll t2, t2, t1              #mask: 1 << seq_array[i], e.g. move 1 to the proper place to turn on the button
    li t3, LED_BASE # load in address of led to t3
    sw t2, 0(t3)             #save t2 to the leds and show up

    li a0, 2			
    call waithalfasec           # wait 1 second 2*0.5

    li t3, LED_BASE	# load in address of led to t3	
    sw zero, 0(t3)              # save zero to leds 

    li a0, 2
    call waithalfasec           # 0.5s betw leds so consecutive identical buttons are distinct

    addi s1, s1, 1              #i++
    j PLAYLOOP

SHOW_ALL_LEDS:
	li t3, LED_BASE
	li t2, 0x3FF #111 1111 1111
	sw t2, 0(t3) #save to LEDS
	li a0, 1
	call waithalfasec
	sw zero, 0(t3)

CHECKINPUT:
    li s1, 0                    #s1 = input index (i = 0)
CHECKLOOP:
    bge s1, s0, ROUNDWIN    # if user successfully matched all, round won
    
    call GETBUTTONPRESS         #wait for a press. returns button index (0-3) in a0
    mv s2, a0                   #s2 = actual button pressed, stored in a0

    la t0, seq_array
    add t0, t0, s1 #do seq_array+i
    lbu t1, 0(t0)               #t1 = expected button from sequence, is seq[i]

    bne s2, t1, GAMEOVER    #if actual != expected, game over

    addi s1, s1, 1              #i++
    j CHECKLOOP

ROUNDWIN:
    li a0, 0xFAB
    call HEXDISPLAY             # show 0xFAB
    li a0, 6
    call waithalfasec           # show for 3 seconds
    addi s0, s0, 1              # sequence length+=1
    j NEWROUND             

GAMEOVER:
    li a0, 0xBAD
    call HEXDISPLAY             # show 0xBAD
    li a0, 6
    call waithalfasec           # 3 seconds
    li s0, 1                    # reset sequence length to 1
    j NEWROUND #start over              

GAMEWIN:
    li a0, 0xFABFAB
    call HEXDISPLAY             # show 0xFABFAB
    li a0, 10
    call waithalfasec           # show 5 seconds
    li s0, 1                    # reset sequence length
    j NEWROUND            # restart game

#Function: SimonGenerate
# a0=pointer with a1=length random values betw 0 and 3
SimonGenerate:
    addi sp, sp, -16     
    sw ra, 12(sp)
    sw s0, 8(sp)
    sw s1, 4(sp)
    sw s2, 0(sp)
    
    mv s0, a0      #s0 = array pointer
    mv s1, a1                   #s1 = length
    li s2, 0                   #s2 = i = 0
SGLOOP:
    bge s2, s1, SGEND #if at end, i>=length, then have to go back
    call myrandom               #return 0-3 in a0
	andi a0, a0, 3 #and mask 
    sb a0, 0(s0)                # save to array
    addi s0, s0, 1 #move in array
    addi s2, s2, 1 #move in i
    j SGLOOP
SGEND:
    lw ra, 12(sp)               # Epilogue
    lw s0, 8(sp)
    lw s1, 4(sp)
    lw s2, 0(sp)
    addi sp, sp, 16
    ret

# polls EDGE register until button pressed and released, returns the index of the button (0, 1, 2, or 3) in a0.
GETBUTTONPRESS:
    li t0, BUTTON_EDGE
POLL:
    lw t1, 0(t0)
    beq t1, zero, POLL   # wait if no edge detected
    sw t1, 0(t0)                # write back to clear sticky bits

    # find which bit was set
    andi t2, t1, 1              # Check button 0
    bne t2, zero, RET0
    andi t2, t1, 2              # Check button 1
    bne t2, zero, RET1
    andi t2, t1, 4              # Check button 2
    bne t2, zero, RET2
    
    li a0, 3                   # SURELY is button 3
    ret
RET0:
    li a0, 0
    ret
RET1:
    li a0, 1
    ret
RET2:
    li a0, 2
    ret

.data
seq_array:
    .space 15                   # Buffer for the sequence!!