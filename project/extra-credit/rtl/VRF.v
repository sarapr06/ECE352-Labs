// ---------------------------------------------------------------------
// VRF.v : Vector Register File  (EXTRA CREDIT: 16 registers)
//   16 vector registers V0..V15, each 32 bits = 4 bytes (4 x 8b elements)
//   Element 0 (the byte at the lowest memory address) is bits [31:24].
//   Register numbers are now 4 bits (they come from the 2nd instruction byte).
//   Two read ports, combinational (no clock):  (vreg1 -> vdata1), (vreg2 -> vdata2)
//   One write port, edge triggered:            (vregw, vdataw, VRFWrite)
// ---------------------------------------------------------------------
module VRF
(
clock, reset, VRFWrite,
vreg1, vreg2, vregw, vdataw,
vdata1, vdata2
);
	input			clock, reset, VRFWrite;
	input	[3:0]	vreg1, vreg2, vregw;	// EC: 4-bit register numbers
	input	[31:0]	vdataw;
	output	[31:0]	vdata1, vdata2;

	reg		[31:0]	V [0:15];				// EC: 16 registers
	integer			i;

	// named copies of every register, only so ModelSim can show them by name
	// (e.g. /multicycle_tb/DUT/VRF_block/V6); unused by the hardware
	wire	[31:0]	V0 = V[0],   V1 = V[1],   V2 = V[2],   V3 = V[3];
	wire	[31:0]	V4 = V[4],   V5 = V[5],   V6 = V[6],   V7 = V[7];
	wire	[31:0]	V8 = V[8],   V9 = V[9],   V10 = V[10], V11 = V[11];
	wire	[31:0]	V12 = V[12], V13 = V[13], V14 = V[14], V15 = V[15];

	// read ports: combinational
	assign	vdata1 = V[vreg1];
	assign	vdata2 = V[vreg2];

	// write port: on the rising edge, only when VRFWrite = 1
	always @(posedge clock or posedge reset)
	begin
		if (reset)
		begin
			for (i = 0; i < 16; i = i + 1)
				V[i] <= 32'd0;
		end
		else if (VRFWrite)
			V[vregw] <= vdataw;
	end
endmodule
