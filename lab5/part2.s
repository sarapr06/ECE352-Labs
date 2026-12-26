.global _start
.equ JTAG_UART_BASE, 0xFF201000
.equ TIMER_BASE,     0xFF202000
.equ SPACE_CHAR,     32
.equ LINE_LEN,       50

.text
_start:
    li sp, 0x20000              # Initialize Stack Pointer
    la t0, interrupt_handler
    csrw mtvec, t0              # Set interrupt handler address

    # 1. Initialize Array with spaces
    la t0, game_line
    li t1, SPACE_CHAR
    li t2, 0
init_loop:
    li t3, LINE_LEN
    bge t2, t3, init_timer
    add t4, t0, t2
    sb t1, 0(t4)
    addi t2, t2, 1
    j init_loop

    # 2. Setup Timer with Interrupts Enabled (CPUlator Speed: ~0.25s)
init_timer:
    li t0, TIMER_BASE
    li t1, 0x7840               # Low Half (25,000,000 cycles)
    sw t1, 8(t0)
    li t1, 0x017D               # High Half
    sw t1, 12(t0)
    li t1, 0b0111               # START = 1, CONT = 1, ITO = 1 (Interrupt Enable)
    sw t1, 4(t0)

    # 3. Setup UART with Read Interrupts Enabled
    li t0, JTAG_UART_BASE
    li t1, 1
    sw t1, 4(t0)                # Enable RE (Read Interrupt Enable)

    # 4. Enable CPU Interrupts (Nios V standard: IRQ0=bit 16, IRQ8=bit 24)
    li t0, (1 << 16) | (1 << 24) # Enable Timer and UART External IRQs
    csrw mie, t0
    li t0, 8
    csrs mstatus, t0            # Global Interrupt Enable (MIE bit)

    # 5. Fast Main Loop (Counter)
    li s11, 0                   # s11 is our performance counter
main_loop:
    addi s11, s11, 1            # Constantly increment counter in the background
    j main_loop


# ==========================================
# INTERRUPT HANDLER
# ==========================================
.align 4
interrupt_handler:
    # Safely save all temp/arg registers that might be modified by our helper functions
    addi sp, sp, -40
    sw ra, 0(sp)
    sw t0, 4(sp)
    sw t1, 8(sp)
    sw t2, 12(sp)
    sw t3, 16(sp)
    sw t4, 20(sp)
    sw t5, 24(sp)
    sw a0, 28(sp)
    sw a1, 32(sp)
    sw a5, 36(sp)

    csrr t0, mcause             # Read cause of interrupt
    bltz t0, external_interrupt # Check if interrupt (MSB=1)
    j isr_end

external_interrupt:
    # --- Check JTAG UART (IRQ 8) ---
    li t0, JTAG_UART_BASE
    lw t1, 4(t0)                # Check control reg for Read Interrupt Pending
    andi t1, t1, 0x100          # RI bit
    bne t1, zero, isr_uart

    # --- Check Timer (IRQ 0) ---
    li t0, TIMER_BASE
    lw t1, 0(t0)                # Check status reg for Timeout
    andi t1, t1, 1
    bne t1, zero, isr_timer

    j isr_end

isr_timer:
    li t0, TIMER_BASE
    sw zero, 0(t0)              # Clear Timeout status

    la t0, game_line
    lbu t1, 0(t0)
    li t2, SPACE_CHAR
    bne t1, t2, isr_game_over

    li t1, 0
    li t2, 49
isr_shift_loop:
    bge t1, t2, isr_gen
    add t3, t0, t1
    addi t4, t3, 1
    lbu t5, 0(t4)
    sb t5, 0(t3)
    addi t1, t1, 1
    j isr_shift_loop
isr_gen:
    call myrandom
    li t1, 10
    remu a0, a0, t1
    addi a0, a0, 48
    la t0, game_line
    addi t0, t0, 49
    sb a0, 0(t0)

    call print_line
    j isr_end

isr_uart:
    li t0, JTAG_UART_BASE
    lw t1, 0(t0)                # Read char (also clears interrupt pending bit)
    andi t1, t1, 0xFF           # Isolate character
    la t0, game_line
    
    li t2, 49                   # t2 = read_index = 49
    li t3, 49                   # t3 = write_index = 49
    
isr_compact_loop:
    blt t2, zero, isr_fill_spaces # If read_index < 0, we finished reading
    
    add t4, t0, t2              # Get address of game_line[read_index]
    lbu t5, 0(t4)               # Load character
    
    beq t5, t1, isr_skip_char   # If it's the deleted char, skip it (don't save it)
    
    # Otherwise, keep it and write to the current write_index
    add t4, t0, t3              # Re-use t4 for game_line[write_index] address
    sb t5, 0(t4)                # Save the character
    addi t3, t3, -1             # move write_index left
    
isr_skip_char:
    addi t2, t2, -1             # move read_index left
    j isr_compact_loop
    
isr_fill_spaces:
    blt t3, zero, isr_clear_done  # If write_index < 0, we finished padding spaces
    
    add t4, t0, t3              # Address for space padding
    li t5, SPACE_CHAR           # Load space character (32)
    sb t5, 0(t4)                # Pad the remaining left-side gaps with spaces
    addi t3, t3, -1             # move write_index left
    j isr_fill_spaces
    
isr_clear_done:
    call print_line
    j isr_end

isr_game_over:
    # Disable Global Interrupts
    csrw mie, zero
    la a0, msg_gameover
    call print_string
    
    # Divide counter by 100 and display on HEX0
    li t0, 100
    divu a0, s11, t0
    li a1, 0                    # HEX0
    call HEX_DISP

inf_over: j inf_over

isr_end:
    lw a5, 36(sp)
    lw a1, 32(sp)
    lw a0, 28(sp)
    lw t5, 24(sp)
    lw t4, 20(sp)
    lw t3, 16(sp)
    lw t2, 12(sp)
    lw t1, 8(sp)
    lw t0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 40
    mret

# ==========================================
# UTILITY FUNCTIONS
# ==========================================

# --- Utility: Print Line (FIXED) ---
print_line:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    li a0, '\r'                 # Carriage return to overwrite same line
    call uart_putc
    
    la s0, game_line            # Use s0 for array pointer
    li s1, 0                    # Use s1 for loop counter i=0
    li s2, LINE_LEN             # Use s2 for max length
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

uart_putc:
    li t0, JTAG_UART_BASE
putc_wait:
    lw t1, 4(t0)
    lui t2, 0xFFFF
    and t2, t1, t2
    beq t2, zero, putc_wait
    sw a0, 0(t0)
    ret

# --- HELPER: Random Generator ---
myrandom:
    li a5, -14671872
    lw a0, 256(a5)
    srai a5, a0, 8
    andi a5, a5, 255
    xor a0, a5, a0
    ret

# --- HELPER: HEX Display ---
HEX_DISP:   
    addi sp, sp, -16
    sw s0, 0(sp)
    sw s1, 4(sp)
    sw s2, 8(sp)
    sw s3, 12(sp)

    la s0, BIT_CODES
    andi s1, a0, 0x10
    beq s1, zero, not_blank 
    mv s2, zero
    j DO_DISP
not_blank:  
    andi a0, a0, 0x0f
    add a0, a0, s0
    lb s2, 0(a0)

DO_DISP:    
    li s0, 0xff200020
    li s1, 4
    blt a1, s1, FIRST_SET
    sub a1, a1, s1
    addi s0, s0, 0x0010
FIRST_SET:
    slli a1, a1, 3
    addi s3, zero, 0xff
    sll s3, s3, a1 
    li a0, -1
    xor s3, s3, a0  
    sll a0, s2, a1
    lw a1, 0(s0)
    and a1, a1, s3
    or a1, a1, a0
    sw a1, 0(s0)

    mv a0, s2
    lw s0, 0(sp)
    lw s1, 4(sp)
    lw s2, 8(sp)
    lw s3, 12(sp)
    addi sp, sp, 16
    ret

.data
game_line:    .space 50
msg_gameover: .asciz "\r\nGAME OVER\r\n"

BIT_CODES:  .byte 0b00111111, 0b00000110, 0b01011011, 0b01001111
            .byte 0b01100110, 0b01101101, 0b01111101, 0b00000111
            .byte 0b01111111, 0b01100111, 0b01110111, 0b01111100
            .byte 0b00111001, 0b01011110, 0b01111001, 0b01110001