// ---------------------------------------------------------------------
// VRF.v : Vector Register File (LAB2)
//   4 vector registers V0..V3, each 32 bits = 4 bytes (4 x 8b elements)
//   Element 0 (the byte at the lowest memory address) is bits [31:24],
//   element 3 is bits [7:0]  ->  V0 = (6,8,10,12) reads as 32'h06080A0C
//   Two read ports, combinational (no clock):  (vreg1 -> vdata1), (vreg2 -> vdata2)
//   One write port, edge triggered:            (vregw, vdataw, VRFWrite)
// ---------------------------------------------------------------------
module VRF
(
clock, reset, VRFWrite,
vreg1, vreg2, vregw, vdataw,
vdata1, vdata2,
v0, v1, v2, v3
);
	input			clock, reset, VRFWrite;
	input	[1:0]	vreg1, vreg2, vregw;
	input	[31:0]	vdataw;
	output	[31:0]	vdata1, vdata2;
	output	[31:0]	v0, v1, v2, v3;		// all four, for display / waveforms

	reg		[31:0]	V [0:3];

	// read ports: combinational
	assign	vdata1 = V[vreg1];
	assign	vdata2 = V[vreg2];

	assign	v0 = V[0];
	assign	v1 = V[1];
	assign	v2 = V[2];
	assign	v3 = V[3];

	// write port: on the rising edge, only when VRFWrite = 1
	always @(posedge clock or posedge reset)
	begin
		if (reset)
		begin
			V[0] <= 32'd0;
			V[1] <= 32'd0;
			V[2] <= 32'd0;
			V[3] <= 32'd0;
		end
		else if (VRFWrite)
			V[vregw] <= vdataw;
	end
endmodule
