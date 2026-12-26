.global main
main:
    #save to stack so we don't liose it in this function
    addi sp, sp, -4
    sw ra, 0(sp)
    #initialize a0 each time because the answer is returned in a0
    li a0, 10
    call printOct
    li a0, 10
    call printHex
    li a0, 10
    call printDec
    li a0,0 #C functions usually return 0
    lw ra, 0(sp)
    addi sp, sp, 4
    ret
    
