# ECE352-Labs
RISC-V (Nios V) assembly and Verilog from ECE352: Computer Organization at the University of Toronto. The first five labs target the DE1-SoC Computer System in CPUlator. The final project extends a multicycle processor with vector instructions.

Lab partner: [Jessica Fu](https://www.linkedin.com/in/jessica-xuezheng-fu/)

## Lab1
Introduction to Nios V assembly and memory-mapped I/O. Loops over a byte array and shows its values on the red LEDs, with a software delay between steps.

## Lab2
Arrays, pointers and linked lists. Sorts the numbers of a list into separate negative and positive output arrays while counting each.
- Parts 1 and 2: a list of signed halfwords
- Part 3: the same task on a linked list, following `next` pointers until null

## Lab3
Subroutines, the stack and the RISC-V calling convention.
- Part 1: calls C print functions (octal, hex, decimal) from an assembly `main`
- Part 2: `printn`, a function with a variable number of arguments that walks a format string and prints each number in the requested base

## Lab4
A Simon memory game on the DE1-SoC. A random sequence plays on the LEDs and the player repeats it on the pushbuttons, which are polled through the edge-capture register. The sequence grows by one each round, and the HEX displays show the round, a win or a loss.

## Lab5
A scrolling number game over the JTAG UART. Random digits scroll in from the right, and typing a digit removes every copy of it from the line.
- Part 1: polls the timer and UART
- Part 2: handles both with interrupts (`mtvec`, `mie`, `mcause`, `mret`) while the main loop runs a counter, shown on a HEX display at game over

## Final project: vector extension for a multicycle processor
Verilog changes to an 8-bit multicycle processor, in three stages:
1. **NOP, STOP and a 16-bit cycle counter** that freezes when the program halts
2. **Vector datapath**: a vector register file (4 registers of 4 x 8 bits), four parallel 8-bit adders, and an auto-incrementing address register
3. **Vector control**: 11 new FSM states

| Instruction | Cycles |
|---|---|
| `VLOAD` | 7 |
| `VSTORE` | 6 |
| `VADD` | 4 |

**Extra credit** (`project/extra-credit`): adds `MOVI` and `VMUL`, expands the register file to 16 vector registers, and moves to 2-byte instruction encodings with a second fetch state.

Each test program lists its expected register values in its header comments. Changes to the original processor are marked `// LAB1`, `// LAB2`, `// LAB3` and `// EC`.

### Note on course files
`FSM.v` and `multicycle.v` are modified versions of the course's starter processor (Copyright (c) 2007 University of Toronto ECE 243 development team). `lab1`, `lab2` and `lab4` also build on code provided by the course. The rest of the starter project, the assembler, the C helper files and the lab handouts are not included, so the project does not compile from this repo alone.
