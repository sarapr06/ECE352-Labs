.global _start
_start:
	
	.global _start
.equ JTAG_UART_BASE, 0xFF201000
.equ TIMER_BASE,     0xFF202000
.equ SPACE_CHAR,     32 #in ascii
.equ LINE_LEN,       50

.text
_start:
    li sp, 0x20000              #start sp

    # 1. character array has 50 spaces, start it
    la t0, game_line
    li t1, SPACE_CHAR
    li t2, 0
init_loop: #initialize with all spaces
    li t3, LINE_LEN
    bge t2, t3, init_timer
    add t4, t0, t2
    sb t1, 0(t4)
    addi t2, t2, 1
    j init_loop

    #set up the timer with a 1 second time out
init_timer:
    li t0, TIMER_BASE
    li t1, 0x7840               # Low Half
    sw t1, 8(t0)                
    li t1, 0x017D               # High Half
    sw t1, 12(t0)               
    li t1, 0b0100               
    sw t1, 4(t0)
main_poll_loop:
    # --- A. Poll Timer ---
    li t0, TIMER_BASE
    lw t1, 0(t0)                
    andi t2, t1, 1              
    bne t2, zero, handle_timer

    # --- B. Poll JTAG UART ---
    li t0, JTAG_UART_BASE
    lw t1, 0(t0)                # Read UART Data Register
    
    # [CHANGE THE LINE BELOW FROM 'lui' TO 'li']
    li t2, 0x8000               # Bit 15 is RVALID
    
    and t3, t1, t2
    bne t3, zero, handle_uart

    j main_poll_loop

#TIMER HANDLER and scroll left
handle_timer:
    li t0, TIMER_BASE
    sw zero, 0(t0)              #clear TO

    #check game over (if array[0] != space)
    la t0, game_line
    lbu t1, 0(t0)
    li t2, SPACE_CHAR
    bne t1, t2, game_over

    #shift array left to make it ‘scroll’
    li t1, 0                    # i = 0
    li t2, 49                   # length - 1
shift_loop:
    bge t1, t2, generate_new
    add t3, t0, t1              # &array[i]
    addi t4, t3, 1              # &array[i+1]
    lbu t5, 0(t4)               # load array[i+1]
    sb t5, 0(t3)                # array[i] = array[i+1]
    addi t1, t1, 1
    j shift_loop

generate_new:
    #new random number
    call myrandom
    li t1, 10
    remu a0, a0, t1             #mod 10 to give something 0 to 9
    addi a0, a0, 48             # convert to ASCII '0'-'9'
    la t0, game_line
    addi t0, t0, 49             # array[49]
    sb a0, 0(t0)

    #print line
    call print_line
    
    #restart timer
    li t0, TIMER_BASE
    li t1, 0b0100               # START = 1
    sw t1, 4(t0)
    j main_poll_loop

#uart handler to clear it AND collapse gaps
handle_uart:
    andi t1, t1, 0xFF           # t1 = pressed character
    la t0, game_line
    
    li t2, 49                   # t2 = read_index = 49
    li t3, 49                   # t3 = write_index = 49
    
compact_loop:
    blt t2, zero, fill_spaces   # If read_index < 0, we finished reading
    
    add t4, t0, t2              # Get address of game_line[read_index]
    lbu t5, 0(t4)               # Load character
    
    beq t5, t1, skip_char       # If it's the deleted char, skip it (don't save it)
    
    # Otherwise, keep it and write to the current write_index
    add t6, t0, t3              # Get address of game_line[write_index]
    sb t5, 0(t6)                # Save the character
    addi t3, t3, -1             # move write_index left
    
skip_char:
    addi t2, t2, -1             # move read_index left
    j compact_loop
    
fill_spaces:
    blt t3, zero, clear_done    # If write_index < 0, we finished padding spaces
    
    add t6, t0, t3
    li t5, SPACE_CHAR           # Load space character (32)
    sb t5, 0(t6)                # Pad the remaining left-side gaps with spaces
    addi t3, t3, -1             # move write_index left
    j fill_spaces
    
clear_done:
    call print_line
    j main_poll_loop

game_over:
    la a0, msg_gameover
    call print_string
inf_loop: j inf_loop


# print line
print_line:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    li a0, '\r'                 #overwrite same line
    call uart_putc
    
    la s0, game_line            # use s0 for array pointer
    li s1, 0                    # use s1 for loop counter i=0
    li s2, LINE_LEN             # use s2 for max length
pl_loop:
    bge s1, s2, pl_end
    add t3, s0, s1
    lbu a0, 0(t3)
    call uart_putc
    addi s1, s1, 1
    j pl_loop
pl_end:
    lw ra, 0(sp)
    lw s0, 4(sp)
    lw s1, 8(sp)
    lw s2, 12(sp)
    addi sp, sp, 16
    ret


print_string:
    addi sp, sp, -8
    sw ra, 4(sp)
    sw s0, 0(sp)
    mv s0, a0
ps_loop:
    lbu a0, 0(s0)
    beq a0, zero, ps_end
    call uart_putc
    addi s0, s0, 1
    j ps_loop
ps_end:
    lw s0, 0(sp)
    lw ra, 4(sp)
    addi sp, sp, 8
    ret

# uart putc
uart_putc:
    li t0, JTAG_UART_BASE
putc_wait:
    lw t1, 4(t0)                # read Control Reg
    lui t2, 0xFFFF              # WSPACE mask
    and t2, t1, t2
    beq t2, zero, putc_wait     # wait if FIFO full
    sw a0, 0(t0)                # write character
    ret

# random generator
myrandom:
    li a5, -14671872
    lw a0, 256(a5)
    srai a5, a0, 8
    andi a5, a5, 255
    xor a0, a5, a0
    ret

.data
game_line:    .space 50
msg_gameover: .asciz "\r\nGAME OVER\r\n"