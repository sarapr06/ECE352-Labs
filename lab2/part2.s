.equ RED_LEDS, 0xFF200000 	   # (From DESL website > NIOS II > devices)


.data                              # "data" section for input and output lists


IN_LIST:                  	   # List of 10 signed halfwords starting at address IN_LIST
    .hword 1
    .hword -1
    .hword -2
    .hword 2
    .hword 0
    .hword -3
    .hword 100
    .hword 0xff9c
    .hword 0b1111
LAST:			 	    # These 2 bytes are the last halfword in IN_LIST
    .byte  0x01		  	    # address LAST
    .byte  0x02		  	    # address LAST+1
    
IN_LINKED_LIST:                     # Used only in Part 3
    A: .word 1
       .word B
    B: .word -1
       .word C
    C: .word -2
       .word E + 8
    D: .word 2
       .word C
    E: .word 0
       .word K
    F: .word -3
       .word G
    G: .word 100
       .word J
    H: .word 0xffffff9c
       .word E
    I: .word 0xff9c
       .word H
    J: .word 0b1111
       .word IN_LINKED_LIST + 0x40
    K: .byte 0x01		    # address K
       .byte 0x02		    # address K+1
       .byte 0x03		    # address K+2
       .byte 0x04		    # address K+3
       .word 0
    
OUT_NEGATIVE:
    .skip 40                         # Reserve space for 10 output words
    
OUT_POSITIVE:
    .skip 40                         # Reserve space for 10 output words

#-----------------------------------------

.text                  # "text" section for code

    # Register allocation:
    #   "zero register" is zero
    #   s0  Holds the number of negative numbers in the list
    #   s2  Holds the number of positive numbers in the list
    #   s_  A pointer to ___
    #   s_  loop counter for ___
    #   t0, t1 Short-lived temporary values.
    #   etc...

	
.global _start
_start: 
	# Your program here. Pseudocode and some code done for you:
    
    # Begin loop to process each number
    
        # Process a number here:
        #    if (number is negative) { 
        #        insert number in OUT_NEGATIVE list
        #        increment count of negative values (r2)
        #    } else if (number is positive) { 
        #        insert number in OUT_POSITIVE list
        #        increment count of positive values (r3)
        #    }
        # Done processing.

	li s0, 0 #count of neg numbers
	li s2, 0 #count of pos numbers
	li s4, 10 #index through list 
	#decrementing easier since you can bnez
	#else need li t1, 10 
	#bltz s4, t1, LOOP 
	
	la s1, OUT_NEGATIVE #pointer to neg list
	la s3, OUT_POSITIVE #pointer to pos list
	la s5, IN_LIST #pointer to list 
	#pointers don't take offsets 
    
    
	LOOP: 
		lh t0, 0 (s5) #sign extend half word 
		bltz t0, NEGATIVE #branch if t0 < 0 
		beqz t0, END #skip if neither positive or negative 
		
		#if not negative, it runs this: 
		sw t0, 0(s3) #save to pos 
		addi s3, s3, 4
		addi s2, s2, 1 #increase count of pos nums
		j DECREMENT 
		
	NEGATIVE: 
		sw t0, 0(s1)
		addi s1, s1, 4
		addi s0, s0, 1 #increase count of neg nums
		#automatically goes to decrement after
	
	DECREMENT: 
	# (You'll learn more about I/O in Lab 4.)
        la  t0, RED_LEDS          # t0 and t1 are temporary values
        lw  t1, 0(t0)
        addi   t1, t1, 1
        sw  t1, 0(t0)
        # Finished output to LEDs.
		
		addi s5, s5, 2 #only two since they're halfwords 
		addi s4, s4, -1
		bnez s4, LOOP 
	
	END: 
		LOOP_FOREVER:
    		j LOOP_FOREVER
        
    # End loop


                   # Loop forever