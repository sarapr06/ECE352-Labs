// ---------------------------------------------------------------------
// Copyright (c) 2007 by University of Toronto ECE 243 development team 
// ---------------------------------------------------------------------
//
// Major Functions:	a simple processor which operates basic mathematical
//					operations as follow:
//					(1)loading, (2)storing, (3)adding, (4)subtracting,
//					(5)shifting, (6)oring, (7)branch if zero,
//					(8)branch if not zero, (9)branch if positive zero
//					 
// Input(s):		1. KEY0(reset): clear all values from registers,
//									reset flags condition, and reset
//									control FSM
//					2. KEY1(clock): manual clock controls FSM and all
//									synchronous components at every
//									positive clock edge
//
//
// Output(s):		1. HEX Display: display registers value K3 to K1
//									in hexadecimal format
//
//					** For more details, please refer to the document
//					   provided with this implementation
//
// ---------------------------------------------------------------------

module multicycle
(
SW, KEY, HEX0, HEX1, HEX2, HEX3,
HEX4, HEX5, LEDR
);

// ------------------------ PORT declaration ------------------------ //
input	[1:0] KEY;
input [4:0] SW;
output	[6:0] HEX0, HEX1, HEX2, HEX3;
output	[6:0] HEX4, HEX5;
output reg [17:0] LEDR;

// ------------------------- Registers/Wires ------------------------ //
wire	clock, reset;
wire	IRLoad, MDRLoad, MemRead, MemWrite, PCWrite, RegIn, AddrSel;
wire	ALU1, ALUOutWrite, FlagWrite, R1R2Load, R1Sel, RFWrite;
wire	[7:0] R2wire, PCwire, R1wire, RFout1wire, RFout2wire;
wire	[7:0] ALU1wire, ALU2wire, ALUwire, ALUOut, MDRwire, MEMwire;
wire	[7:0] IR, SE4wire, ZE5wire, ZE3wire, AddrWire, RegWire;
wire	[7:0] reg0, reg1, reg2, reg3;
wire	[7:0] constant;
wire	[2:0] ALUOp, ALU2;
wire	[1:0] R1_in;
wire	Nwire, Zwire;
reg		N, Z;
wire		Stop;				// LAB1: 1 while the FSM is halted in c_stop
reg	[15:0]	cycle_count;		// LAB1: performance counter

// ------------------------- LAB2: vector datapath wires ------------------------- //
wire		X1Load, X2Load, VRFWrite;			// control (from FSM)
wire		T0Ld, T1Ld, T2Ld, T3Ld, VoutSel;	// control
wire	[2:0]	MemInSel;						// control: memory data-in select
wire		R2Sel, R2Load;						// control: R2 <- R2+1
wire	[31:0]	vdata1, vdata2;					// VRF read ports
wire	[31:0]	X1wire, X2wire;					// temporaries X1, X2
wire	[31:0]	vdataw;							// VRF write data = {T0,T1,T2,T3}
wire	[31:0]	vreg0, vreg1, vreg2, vreg3;		// V0..V3 (for waveforms)
wire	[7:0]	sum0, sum1, sum2, sum3;			// the four 8-bit adders
wire	[7:0]	T0in, T1in, T2in, T3in;			// Tk input (adder or memory)
wire	[7:0]	T0wire, T1wire, T2wire, T3wire;	// T0..T3
wire	[7:0]	MemDataIn;						// memory data input (R1 or an X1 byte)
wire	[7:0]	R2in, R2plus1;					// R2 input mux, R2 + 1

// ------------------------ Input Assignment ------------------------ //
assign	clock = KEY[1];
assign	reset =  ~KEY[0]; // KEY is active high

// ------------------- LAB1: 16-bit cycle counter ------------------- //
// cleared by reset, +1 every clock cycle, frozen once STOP is reached
always @(posedge clock or posedge reset)
begin
	if (reset)
		cycle_count <= 16'd0;
	else if (~Stop)
		cycle_count <= cycle_count + 16'd1;
end


// ------------------- DE2 compatible HEX display ------------------- //
HEXs	HEX_display(
	.in0(reg0),
	.in1(SW[2] ? 8'h00             : reg1),	// LAB1: SW[2]=1 shows the counter
	.in2(SW[2] ? cycle_count[15:8] : reg2),	// LAB1   on HEX3..HEX0 (HEX5..4 = 00)
	.in3(SW[2] ? cycle_count[7:0]  : reg3),	// LAB1
	.selH(SW[0] | SW[2]),						// LAB1
	.out0(HEX0),.out1(HEX1),.out2(HEX2),.out3(HEX3),
	.out4(HEX4),.out5(HEX5)
);
// ----------------- END DE2 compatible HEX display ----------------- //

/*
// ------------------- DE1 compatible HEX display ------------------- //
chooseHEXs	HEX_display(
	.in0(reg0),.in1(reg1),.in2(reg2),.in3(reg3),
	.out0(HEX0),.out1(HEX1),.select(SW[1:0])
);
// turn other HEX display off
assign HEX2 = 7'b1111111;
assign HEX3 = 7'b1111111;
assign HEX4 = 7'b1111111;
assign HEX5 = 7'b1111111;
assign HEX6 = 7'b1111111;
assign HEX7 = 7'b1111111;
// ----------------- END DE1 compatible HEX display ----------------- //
*/

FSM		Control(
	.reset(reset),.clock(clock),.N(N),.Z(Z),.instr(IR[3:0]),
	.IR(IR),.Stop(Stop),						// LAB1: full IR for exact NOP/STOP matching
	.PCwrite(PCWrite),.AddrSel(AddrSel),.MemRead(MemRead),.MemWrite(MemWrite),
	.IRload(IRLoad),.R1Sel(R1Sel),.MDRload(MDRLoad),.R1R2Load(R1R2Load),
	.ALU1(ALU1),.ALUOutWrite(ALUOutWrite),.RFWrite(RFWrite),.RegIn(RegIn),
	.FlagWrite(FlagWrite),.ALU2(ALU2),.ALUop(ALUOp),
	.X1Load(X1Load),.X2Load(X2Load),.VRFWrite(VRFWrite),			// LAB2
	.T0Ld(T0Ld),.T1Ld(T1Ld),.T2Ld(T2Ld),.T3Ld(T3Ld),.VoutSel(VoutSel),	// LAB2
	.MemInSel(MemInSel),.R2Sel(R2Sel),.R2Load(R2Load)				// LAB2
);

memory	DataMem(
	.MemRead(MemRead),.wren(MemWrite),.clock(clock),
	.address(AddrWire),.data(MemDataIn),.q(MEMwire)		// LAB2: data was R1wire
);

ALU		ALU(
	.in1(ALU1wire),.in2(ALU2wire),.out(ALUwire),
	.ALUOp(ALUOp),.N(Nwire),.Z(Zwire)
);

RF		RF_block(
	.clock(clock),.reset(reset),.RFWrite(RFWrite),
	.dataw(RegWire),.reg1(R1_in),.reg2(IR[5:4]),
	.regw(R1_in),.data1(RFout1wire),.data2(RFout2wire),
	.r0(reg0),.r1(reg1),.r2(reg2),.r3(reg3)
);

register_8bit	IR_reg(
	.clock(clock),.aclr(reset),.enable(IRLoad),
	.data(MEMwire),.q(IR)
);

register_8bit	MDR_reg(
	.clock(clock),.aclr(reset),.enable(MDRLoad),
	.data(MEMwire),.q(MDRwire)
);

register_8bit	PC(
	.clock(clock),.aclr(reset),.enable(PCWrite),
	.data(ALUwire),.q(PCwire)
);

register_8bit	R1(
	.clock(clock),.aclr(reset),.enable(R1R2Load),
	.data(RFout1wire),.q(R1wire)
);

// LAB2: R2 can now load from the RF (R2Sel=0, as before) or R2+1 (R2Sel=1),
// and can be loaded on its own with R2Load (R1R2Load still loads both R1 and R2)
register_8bit	R2(
	.clock(clock),.aclr(reset),.enable(R1R2Load | R2Load),
	.data(R2in),.q(R2wire)
);

assign	R2plus1 = R2wire + 8'd1;				// LAB2: the +1 adder (wraps 255 -> 0 = MOD 256)

mux2to1_8bit		R2Sel_mux(					// LAB2
	.data0x(RFout2wire),.data1x(R2plus1),
	.sel(R2Sel),.result(R2in)
);

register_8bit	ALUOut_reg(
	.clock(clock),.aclr(reset),.enable(ALUOutWrite),
	.data(ALUwire),.q(ALUOut)
);

mux2to1_2bit		R1Sel_mux(
	.data0x(IR[7:6]),.data1x(constant[1:0]),
	.sel(R1Sel),.result(R1_in)
);

mux2to1_8bit 		AddrSel_mux(
	.data0x(R2wire),.data1x(PCwire),
	.sel(AddrSel),.result(AddrWire)
);

mux2to1_8bit 		RegMux(
	.data0x(ALUOut),.data1x(MDRwire),
	.sel(RegIn),.result(RegWire)
);

mux2to1_8bit 		ALU1_mux(
	.data0x(PCwire),.data1x(R1wire),
	.sel(ALU1),.result(ALU1wire)
);

mux5to1_8bit 		ALU2_mux(
	.data0x(R2wire),.data1x(constant),.data2x(SE4wire),
	.data3x(ZE5wire),.data4x(ZE3wire),.sel(ALU2),.result(ALU2wire)
);

// =========================== LAB2: VECTOR DATAPATH =========================== //
// Vector register file: read ports use IR7..6 (X1 / A) and IR5..4 (X2 / B),
// the write port writes IR7..6 (the destination of VLOAD and VADD).
VRF		VRF_block(
	.clock(clock),.reset(reset),.VRFWrite(VRFWrite),
	.vreg1(IR[7:6]),.vreg2(IR[5:4]),.vregw(IR[7:6]),
	.vdataw(vdataw),.vdata1(vdata1),.vdata2(vdata2),
	.v0(vreg0),.v1(vreg1),.v2(vreg2),.v3(vreg3)
);

// Temporary vector registers, one on each read port
register_32bit	X1_reg(
	.clock(clock),.aclr(reset),.enable(X1Load),
	.data(vdata1),.q(X1wire)
);

register_32bit	X2_reg(
	.clock(clock),.aclr(reset),.enable(X2Load),
	.data(vdata2),.q(X2wire)
);

// Four 8-bit adders, element by element (no carries between elements)
vadder	VADD_unit(
	.a(X1wire),.b(X2wire),
	.sum0(sum0),.sum1(sum1),.sum2(sum2),.sum3(sum3)
);

// Each T register takes its own adder (VoutSel=0) or the memory byte (VoutSel=1)
mux2to1_8bit	T0_mux(.data0x(sum0),.data1x(MEMwire),.sel(VoutSel),.result(T0in));
mux2to1_8bit	T1_mux(.data0x(sum1),.data1x(MEMwire),.sel(VoutSel),.result(T1in));
mux2to1_8bit	T2_mux(.data0x(sum2),.data1x(MEMwire),.sel(VoutSel),.result(T2in));
mux2to1_8bit	T3_mux(.data0x(sum3),.data1x(MEMwire),.sel(VoutSel),.result(T3in));

register_8bit	T0_reg(.clock(clock),.aclr(reset),.enable(T0Ld),.data(T0in),.q(T0wire));
register_8bit	T1_reg(.clock(clock),.aclr(reset),.enable(T1Ld),.data(T1in),.q(T1wire));
register_8bit	T2_reg(.clock(clock),.aclr(reset),.enable(T2Ld),.data(T2in),.q(T2wire));
register_8bit	T3_reg(.clock(clock),.aclr(reset),.enable(T3Ld),.data(T3in),.q(T3wire));

// The VRF is written with all four T registers at once
assign	vdataw = {T0wire, T1wire, T2wire, T3wire};

// Memory data input: R1 (scalar STORE, as before) or one byte of X1 (VSTORE)
mux5to1_8bit	MemIn_mux(
	.data0x(R1wire),
	.data1x(X1wire[31:24]),.data2x(X1wire[23:16]),
	.data3x(X1wire[15:8]), .data4x(X1wire[7:0]),
	.sel(MemInSel),.result(MemDataIn)
);
// ========================= END LAB2: VECTOR DATAPATH ========================= //

sExtend		SE4(.in(IR[7:4]),.out(SE4wire));
zExtend		ZE3(.in(IR[5:3]),.out(ZE3wire));
zExtend		ZE5(.in(IR[7:3]),.out(ZE5wire));
// define parameter for the data size to be extended
defparam	SE4.n = 4;
defparam	ZE3.n = 3;
defparam	ZE5.n = 5;

always@(posedge clock or posedge reset)
begin
if (reset)
	begin
	N <= 0;
	Z <= 0;
	end
else
if (FlagWrite)
	begin
	N <= Nwire;
	Z <= Zwire;
	end
end

// ------------------------ Assign Constant 1 ----------------------- //
assign	constant = 1;

// ------------------------- LEDs Indicator ------------------------- //
always @ (*)
begin

    case({SW[4],SW[3]})
    2'b00:
    begin
      LEDR[9] = Stop;				// LAB1 (was 0): lit while halted
      LEDR[8] = 0;
      LEDR[7] = PCWrite;
      LEDR[6] = AddrSel;
      LEDR[5] = MemRead;
      LEDR[4] = MemWrite;
      LEDR[3] = IRLoad;
      LEDR[2] = R1Sel;
      LEDR[1] = MDRLoad;
      LEDR[0] = R1R2Load;
    end

    2'b01:
    begin
      LEDR[9] = ALU1;
      LEDR[8:6] = ALU2[2:0];
      LEDR[5:3] = ALUOp[2:0];
      LEDR[2] = ALUOutWrite;
      LEDR[1] = RFWrite;
      LEDR[0] = RegIn;
    end

    2'b10:
    begin
      LEDR[9] = 0;
      LEDR[8] = 0;
      LEDR[7] = FlagWrite;
      LEDR[6:2] = constant[7:3];
      LEDR[1] = N;
      LEDR[0] = Z;
    end

    2'b11:
    begin
      LEDR[9:0] = 10'b0;
    end
  endcase
end
endmodule
