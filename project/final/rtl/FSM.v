// ---------------------------------------------------------------------
// Copyright (c) 2007 by University of Toronto ECE 243 development team 
// ---------------------------------------------------------------------
//
// Major Functions:	control processor's datapath
// 
// Input(s):	1. instr: input is used to determine states
//				2. N: if branches, input is used to determine if
//					  negative condition is true
//				3. Z: if branches, input is used to determine if 
//					  zero condition is true
//
// Output(s):	control signals
//
//				** More detail can be found on the course note under
//				   "Multi-Cycle Implementation: The Control Unit"
//
// ---------------------------------------------------------------------

module FSM
(
reset, instr, IR, clock,			// LAB1: full IR added
N, Z,
PCwrite, AddrSel, MemRead,
MemWrite, IRload, R1Sel, MDRload,
R1R2Load, ALU1, ALU2, ALUop,
ALUOutWrite, RFWrite, RegIn, FlagWrite,
Stop,								// LAB1: 1 while halted by STOP
X1Load, X2Load, VRFWrite,			// LAB2: vector datapath controls
T0Ld, T1Ld, T2Ld, T3Ld, VoutSel,	// LAB2
MemInSel, R2Sel, R2Load				// LAB2
//, state
);
	input	[3:0] instr;
	input	[7:0] IR;						// LAB1: the whole instruction, so NOP/STOP are matched on all 8 bits
	output	Stop;							// LAB1
	output	X1Load, X2Load, VRFWrite;		// LAB2
	output	T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;	// LAB2
	output	[2:0] MemInSel;					// LAB2
	output	R2Sel, R2Load;					// LAB2
	input	N, Z;
	input	reset, clock;
	output	PCwrite, AddrSel, MemRead, MemWrite, IRload, R1Sel, MDRload;
	output	R1R2Load, ALU1, ALUOutWrite, RFWrite, RegIn, FlagWrite;
	output	[2:0] ALU2, ALUop;
	//output	[3:0] state;
	
	reg [4:0]	state;						// LAB3: 5 bits (27 states; 4 bits only hold 16)
	reg	PCwrite, AddrSel, MemRead, MemWrite, IRload, R1Sel, MDRload;
	reg	R1R2Load, ALU1, ALUOutWrite, RFWrite, RegIn, FlagWrite;
	reg	[2:0] ALU2, ALUop;
	reg	X1Load, X2Load, VRFWrite;		// LAB2
	reg	T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;	// LAB2
	reg	[2:0] MemInSel;					// LAB2
	reg	R2Sel, R2Load;					// LAB2
	
	
	// state constants (note: asn = add/sub/nand, asnsh = add/sub/nand/shift)
	parameter [4:0] reset_s = 0, c1 = 1, c2 = 2, c3_asn = 3,
					c4_asnsh = 4, c3_shift = 5, c3_ori = 6,
					c4_ori = 7, c5_ori = 8, c3_load = 9, c4_load = 10,
					c3_store = 11, c3_bpz = 12, c3_bz = 13, c3_bnz = 14,
					c_stop = 15,					// LAB1: halt state
					// LAB3: vector states (the cycle number is in the name)
					c3_vld0 = 16, c4_vld1 = 17, c5_vld2 = 18, c6_vld3 = 19,	// VLOAD: T0..T3 <- M[R2], R2++
					c7_vldw = 20,												// VLOAD: Vx <- {T0,T1,T2,T3}
					c3_vst0 = 21, c4_vst1 = 22, c5_vst2 = 23, c6_vst3 = 24,	// VSTORE: M[R2] <- X1 byte k, R2++
					c3_vadd = 25,												// VADD: T <- X1 + X2 (4 adders)
					c4_vaddw = 26;												// VADD: Va <- {T0,T1,T2,T3}

	assign Stop = (state == c_stop);	// LAB1
	
	// determines the next state based upon the current state; supports
	// asynchronous reset
	// LAB1: state updates changed from "=" to "<=" (non-blocking). Same hardware, but with "="
	// the new counter can see the NEW state at the same clock edge in ModelSim (a race).
	always @(posedge clock or posedge reset)
	begin
		if (reset) state <= reset_s;
		else
		begin
			case(state)
				reset_s:	state <= c1; 		// reset state
				c1:			state <= c2; 		// cycle 1
				c2:			begin				// cycle 2
								// LAB1: NOP/STOP are matched on the FULL 8-bit IR and checked first, so a
								// future opcode that only shares the low bits (e.g. a vector op) is not mistaken for them
								if( IR == 8'b00000001 ) state <= c_stop;				// LAB1: STOP -> halt
								else if( IR == 8'b10000001 ) state <= c1;				// LAB1: NOP = 10000001 -> straight back to fetch
								// (00001010, the old NOP, is now VLOAD V0,(k0): no longer a NOP)
								else if(instr == 4'b0100 | instr == 4'b0110 | instr == 4'b1000) state <= c3_asn;
								else if( instr[2:0] == 3'b011 ) state <= c3_shift;
								else if( instr[2:0] == 3'b111 ) state <= c3_ori;
								else if( instr == 4'b0000 ) state <= c3_load;
								else if( instr == 4'b0010 ) state <= c3_store;
								else if( instr == 4'b1101 ) state <= c3_bpz;
								else if( instr == 4'b0101 ) state <= c3_bz;
								else if( instr == 4'b1001 ) state <= c3_bnz;
								else if( instr == 4'b1010 ) state <= c3_vld0;		// LAB3: VLOAD  Vx,(Ky)  xx yy 1010
								else if( instr == 4'b1100 ) state <= c3_vst0;		// LAB3: VSTORE Vx,(Ky)  xx yy 1100
								else if( instr == 4'b1110 ) state <= c3_vadd;		// LAB3: VADD   Va,Vb    aa bb 1110
								else state <= 0;
							end
				c3_asn:		state <= c4_asnsh;	// cycle 3: ADD SUB NAND
				c4_asnsh:	state <= c1;			// cycle 4: ADD SUB NAND/SHIFT
				c3_shift:	state <= c4_asnsh;	// cycle 3: SHIFT
				c3_ori:		state <= c4_ori;		// cycle 3: ORI
				c4_ori:		state <= c5_ori;		// cycle 4: ORI
				c5_ori:		state <= c1;			// cycle 5: ORI
				c3_load:	state <= c4_load;	// cycle 3: LOAD
				c4_load:	state <= c1; 		// cycle 4: LOAD
				c3_store:	state <= c1; 		// cycle 3: STORE
				c3_bpz:		state <= c1; 		// cycle 3: BPZ
				c3_bz:		state <= c1; 		// cycle 3: BZ
				c3_bnz:		state <= c1; 		// cycle 3: BNZ
				c_stop:		state <= c_stop;		// LAB1: stay halted until reset
				// LAB3: vector instructions
				c3_vld0:	state <= c4_vld1;
				c4_vld1:	state <= c5_vld2;
				c5_vld2:	state <= c6_vld3;
				c6_vld3:	state <= c7_vldw;
				c7_vldw:	state <= c1;			// VLOAD  = 7 cycles
				c3_vst0:	state <= c4_vst1;
				c4_vst1:	state <= c5_vst2;
				c5_vst2:	state <= c6_vst3;
				c6_vst3:	state <= c1;			// VSTORE = 6 cycles
				c3_vadd:	state <= c4_vaddw;
				c4_vaddw:	state <= c1;			// VADD   = 4 cycles
				default:	state <= reset_s;
			endcase
		end
	end

	// sets the control sequences based upon the current state and instruction
	always @(*)
	begin
		case (state)
			reset_s:	//control = 19'b0000000000000000000;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end					
			c1: 		//control = 19'b1110100000010000000;
				begin
					PCwrite = 1;
					AddrSel = 1;
					MemRead = 1;
					MemWrite = 0;
					IRload = 1;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b001;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end	
			c2: 		//control = 19'b0000000100000000000;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 1;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_asn:		begin
							if ( instr == 4'b0100 ) 		// add
								//control = 19'b0000000010000001001;
							begin
								PCwrite = 0;
								AddrSel = 0;
								MemRead = 0;
								MemWrite = 0;
								IRload = 0;
								R1Sel = 0;
								MDRload = 0;
								R1R2Load = 0;
								ALU1 = 1;
								ALU2 = 3'b000;
								ALUop = 3'b000;
								ALUOutWrite = 1;
								RFWrite = 0;
								RegIn = 0;
								FlagWrite = 1;
							end	
							else if ( instr == 4'b0110 ) 	// sub
								//control = 19'b0000000010000011001;
							begin
								PCwrite = 0;
								AddrSel = 0;
								MemRead = 0;
								MemWrite = 0;
								IRload = 0;
								R1Sel = 0;
								MDRload = 0;
								R1R2Load = 0;
								ALU1 = 1;
								ALU2 = 3'b000;
								ALUop = 3'b001;
								ALUOutWrite = 1;
								RFWrite = 0;
								RegIn = 0;
								FlagWrite = 1;
							end
							else 							// nand
								//control = 19'b0000000010000111001;
							begin
								PCwrite = 0;
								AddrSel = 0;
								MemRead = 0;
								MemWrite = 0;
								IRload = 0;
								R1Sel = 0;
								MDRload = 0;
								R1R2Load = 0;
								ALU1 = 1;
								ALU2 = 3'b000;
								ALUop = 3'b011;
								ALUOutWrite = 1;
								RFWrite = 0;
								RegIn = 0;
								FlagWrite = 1;
							end
				   		end
			c4_asnsh: 	//control = 19'b0000000000000000100;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 1;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_shift: 	//control = 19'b0000000011001001001;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 1;
					ALU2 = 3'b100;
					ALUop = 3'b100;
					ALUOutWrite = 1;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 1;
				end
			c3_ori: 	//control = 19'b0000010100000000000;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 1;
					MDRload = 0;
					R1R2Load = 1;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c4_ori: 	//control = 19'b0000000010110101001;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 1;
					ALU2 = 3'b011;
					ALUop = 3'b010;
					ALUOutWrite = 1;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 1;
				end
			c5_ori: 	//control = 19'b0000010000000000100;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 1;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 1;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_load: 	//control = 19'b0010001000000000000;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 1;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 1;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c4_load: 	//control = 19'b0000000000000001110;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 1;
					RFWrite = 1;
					RegIn = 1;
					FlagWrite = 0;
				end
			c3_store: 	//control = 19'b0001000000000000000;
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 1;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_bpz: 	//control = {~N,18'b000000000100000000};
				begin
					PCwrite = ~N;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b010;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_bz: 		//control = {Z,18'b000000000100000000};
				begin
					PCwrite = Z;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b010;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			c3_bnz: 	//control = {~Z,18'b000000000100000000};
				begin
					PCwrite = ~Z;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b010;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
			// LAB3: the scalar signals the vector states need (everything else 0)
			c3_vld0, c4_vld1, c5_vld2, c6_vld3:	// VLOAD: read memory at R2
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
					AddrSel = 0;		// address = R2
					MemRead = 1;		// memory byte -> T register (see vector block below)
				end
			c3_vst0, c4_vst1, c5_vst2, c6_vst3:	// VSTORE: write memory at R2
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
					AddrSel = 0;		// address = R2
					MemWrite = 1;		// data = X1 byte chosen by MemInSel (vector block)
				end
			default:	//control = 19'b0000000000000000000;  (LAB1: c_stop lands here: every enable 0)
				begin
					PCwrite = 0;
					AddrSel = 0;
					MemRead = 0;
					MemWrite = 0;
					IRload = 0;
					R1Sel = 0;
					MDRload = 0;
					R1R2Load = 0;
					ALU1 = 0;
					ALU2 = 3'b000;
					ALUop = 3'b000;
					ALUOutWrite = 0;
					RFWrite = 0;
					RegIn = 0;
					FlagWrite = 0;
				end
		endcase
	end

	// ------------------------------------------------------------------
	// LAB2/LAB3: control signals of the vector datapath (defaults = do nothing;
	// LAB3 sets them in the vector states below).
	//   X1Load, X2Load : load X1 <- VRF[IR7..6], X2 <- VRF[IR5..4]
	//   VRFWrite       : VRF[IR7..6] <- {T0,T1,T2,T3}
	//   T0Ld..T3Ld     : load Tk
	//   VoutSel        : 0 = Tk from adder k, 1 = Tk from memory
	//   MemInSel       : memory data in: 0 = R1, 1..4 = X1 element 0..3
	//   R2Sel          : 0 = R2 from RF (as before), 1 = R2 + 1
	//   R2Load         : load R2 alone (R1R2Load still loads R1 and R2)
	// ------------------------------------------------------------------
	always @(*)
	begin
		X1Load = 0; X2Load = 0; VRFWrite = 0;
		T0Ld = 0; T1Ld = 0; T2Ld = 0; T3Ld = 0; VoutSel = 0;
		MemInSel = 3'b000; R2Sel = 0; R2Load = 0;
		case (state)
			// LAB3: decode loads the vector operands for every instruction (harmless
			// for scalar ones, like R1R2Load): X1 <- VRF[IR7..6], X2 <- VRF[IR5..4]
			c2:			begin X1Load = 1; X2Load = 1; end
			// VLOAD: 4 cycles, each loads one T register from memory and steps R2
			c3_vld0:	begin T0Ld = 1; VoutSel = 1; R2Sel = 1; R2Load = 1; end
			c4_vld1:	begin T1Ld = 1; VoutSel = 1; R2Sel = 1; R2Load = 1; end
			c5_vld2:	begin T2Ld = 1; VoutSel = 1; R2Sel = 1; R2Load = 1; end
			c6_vld3:	begin T3Ld = 1; VoutSel = 1; R2Sel = 1; R2Load = 1; end
			c7_vldw:	begin VRFWrite = 1; end				// Vx <- {T0,T1,T2,T3}
			// VSTORE: 4 cycles, each writes one byte of X1 and steps R2
			c3_vst0:	begin MemInSel = 3'd1; R2Sel = 1; R2Load = 1; end	// element 0
			c4_vst1:	begin MemInSel = 3'd2; R2Sel = 1; R2Load = 1; end	// element 1
			c5_vst2:	begin MemInSel = 3'd3; R2Sel = 1; R2Load = 1; end	// element 2
			c6_vst3:	begin MemInSel = 3'd4; R2Sel = 1; R2Load = 1; end	// element 3
			// VADD: all four adders at once, then one VRF write
			c3_vadd:	begin T0Ld = 1; T1Ld = 1; T2Ld = 1; T3Ld = 1; VoutSel = 0; end
			c4_vaddw:	begin VRFWrite = 1; end				// Va <- {T0,T1,T2,T3}
			default: ;
		endcase
	end

endmodule
