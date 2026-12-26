.global printn

printn:
	#to avoid a bunch of ifs of calling a bunch of different
	#a registers and then resorting to stack, lets just save everything
	#to stack and then we increment by 4
	addi sp, sp, -48
	sw a1, 20(sp)
	sw a2, 24(sp)
	sw a3, 28(sp)
	sw a4, 32(sp)
	sw a5, 36(sp)
	sw a6, 40(sp)
	sw a7, 44(sp)
	#then save ra, s0, s1 by convention
	sw ra, 16(sp)
	sw s0, 12(sp)
	sw s1, 8(sp)
	#leave some 8 buffer in sp 'just in case'
	
	 addi s1, sp, 20 #now s1 points to a1, we can increment s1 through the stack
	 mv s0, a0 #holds pointer to address of first char in the string
ITER:
	lb t0, 0(s0) #load byte from pointer
	beqz   t0, END #hit the end of the array
	addi s0, s0, 1 #iterate through the CHARACTERS (1 byte each)
	lw a0, 0(s1) #load the integer
	addi s1, s1, 4 #increment through stack
	 
	li t1, 'O'
	beq t0, t1, OCTAL
	li t1, 'H'
	beq t0, t1, HEX
	li t1, 'D'
	beq t0, t1, DEC
	j ITER #if none of them lowk just continue
OCTAL:
	printOct a0
	j ITER
HEX:
	printHex a0
	j ITER
DEC:
	printDec a0
	j ITER
END:
	lw ra, 16(sp)
	lw s0, 12(sp)
	lw s1, 8(sp)
	addi sp, sp, 48
	ret