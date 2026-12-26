`timescale 1ns/1ps
// ---------------------------------------------------------------------
// tb_vector_datapath.v  (LAB2)
// Tests the vector DATAPATH before the vector control exists.
//  1. runs lab2_setup.s on the real processor until STOP
//     (k0=14 k1=1C k2=10 k3=FF, vectors in memory)
//  2. then plays the role of the control unit: forces IR to a vector
//     instruction and drives the control signals cycle by cycle, exactly
//     the sequence the FSM will produce next week.
// Self-checking: prints PASS/FAIL for every step.
// ModelSim: do simulate_vector.do  (loads ../Lab2_tests/lab2_setup.mif.mem)
// ---------------------------------------------------------------------
module vector_tb;
	reg clock = 0, resetn = 0;
	reg [4:0] SW = 0;
	wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	wire [17:0] LEDR;
	multicycle DUT(SW, {clock, resetn}, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, LEDR);
	always #10 clock = ~clock;

	integer errors = 0;

	// one clock cycle with the given control values (everything else 0)
	task cycle(input r1r2, input r2ld, input r2sel, input addrsel, input mrd, input mwr,
	           input [2:0] meminsel, input x1ld, input x2ld, input [3:0] tld, input vsel, input vrfw);
	begin
		force DUT.R1R2Load = r1r2;  force DUT.R2Load = r2ld;  force DUT.R2Sel = r2sel;
		force DUT.AddrSel = addrsel; force DUT.MemRead = mrd;   force DUT.MemWrite = mwr;
		force DUT.MemInSel = meminsel;
		force DUT.X1Load = x1ld;     force DUT.X2Load = x2ld;
		force DUT.T0Ld = tld[3]; force DUT.T1Ld = tld[2]; force DUT.T2Ld = tld[1]; force DUT.T3Ld = tld[0];
		force DUT.VoutSel = vsel;    force DUT.VRFWrite = vrfw;
		@(posedge clock); #1;
	end
	endtask

	task idle; cycle(0,0,0, 0,0,0, 3'd0, 0,0, 4'b0000, 0, 0); endtask

	// VLOAD Vx,(Ky): read Ky into R2, 4 memory reads into T0..T3 while R2 += 1, write VRF
	task vload(input [7:0] ir);
	begin
		force DUT.IR = ir;  $display("%t: start VLOAD   IR = %b", $realtime, ir);
		cycle(1,0,0, 0,0,0, 3'd0, 0,0, 4'b0000, 0, 0);   // R2 <- RF[IR5..4]
		cycle(0,1,1, 0,1,0, 3'd0, 0,0, 4'b1000, 1, 0);   // T0 <- M[R2], R2 <- R2+1
		cycle(0,1,1, 0,1,0, 3'd0, 0,0, 4'b0100, 1, 0);   // T1 <- M[R2], R2 <- R2+1
		cycle(0,1,1, 0,1,0, 3'd0, 0,0, 4'b0010, 1, 0);   // T2 <- M[R2], R2 <- R2+1
		cycle(0,1,1, 0,1,0, 3'd0, 0,0, 4'b0001, 1, 0);   // T3 <- M[R2], R2 <- R2+1
		cycle(0,0,0, 0,0,0, 3'd0, 0,0, 4'b0000, 0, 1);   // VRF[IR7..6] <- {T0,T1,T2,T3}
	end
	endtask

	// VADD Va,Vb: X1 <- Va, X2 <- Vb; T <- X1+X2 (4 adders); VRF[a] <- T
	task vadd(input [7:0] ir);
	begin
		force DUT.IR = ir;  $display("%t: start VADD    IR = %b", $realtime, ir);
		cycle(0,0,0, 0,0,0, 3'd0, 1,1, 4'b0000, 0, 0);   // X1, X2 <- VRF
		cycle(0,0,0, 0,0,0, 3'd0, 0,0, 4'b1111, 0, 0);   // T0..T3 <- adders
		cycle(0,0,0, 0,0,0, 3'd0, 0,0, 4'b0000, 0, 1);   // VRF[IR7..6] <- T
	end
	endtask

	// VSTORE Vx,(Ky): X1 <- Vx and R2 <- Ky; 4 memory writes of X1 bytes while R2 += 1
	task vstore(input [7:0] ir);
	begin
		force DUT.IR = ir;  $display("%t: start VSTORE  IR = %b", $realtime, ir);
		cycle(1,0,0, 0,0,0, 3'd0, 1,0, 4'b0000, 0, 0);   // X1 <- VRF[IR7..6], R2 <- RF[IR5..4]
		cycle(0,1,1, 0,0,1, 3'd1, 0,0, 4'b0000, 0, 0);   // M[R2] <- X1 element 0, R2+1
		cycle(0,1,1, 0,0,1, 3'd2, 0,0, 4'b0000, 0, 0);   // M[R2] <- X1 element 1, R2+1
		cycle(0,1,1, 0,0,1, 3'd3, 0,0, 4'b0000, 0, 0);   // M[R2] <- X1 element 2, R2+1
		cycle(0,1,1, 0,0,1, 3'd4, 0,0, 4'b0000, 0, 0);   // M[R2] <- X1 element 3, R2+1
	end
	endtask

	task check32(input [8*56-1:0] name, input [31:0] got, input [31:0] exp);
	begin
		if (got === exp) $display("PASS  %0s = %h", name, got);
		else begin $display("FAIL  %0s = %h   expected %h", name, got, exp); errors = errors + 1; end
	end
	endtask

	task check8(input [8*56-1:0] name, input [7:0] got, input [7:0] exp);
	begin
		if (got === exp) $display("PASS  %0s = %h", name, got);
		else begin $display("FAIL  %0s = %h   expected %h", name, got, exp); errors = errors + 1; end
	end
	endtask

	integer i;
	reg [31:0] vD;
	initial begin
		$timeformat(-9, 0, " ns", 8);
		#45 resetn = 1;
		for (i = 0; i < 1000 && !DUT.Stop; i = i + 1) @(posedge clock);
		@(posedge clock); #1;
		$display("setup done: k0=%h k1=%h k2=%h k3=%h", DUT.reg0, DUT.reg1, DUT.reg2, DUT.reg3);

		// ---- VLOAD ----
		vload(8'b00_10_1010);  check32("VLOAD V0,(k2)  V0", DUT.vreg0, 32'h05060708);
		check8 ("        R2 after 4 increments", DUT.R2wire, 8'h14);
		vload(8'b01_00_1010);  check32("VLOAD V1,(k0)  V1", DUT.vreg1, 32'h01020304);
		vload(8'b10_01_1010);  check32("VLOAD V2,(k1)  V2", DUT.vreg2, 32'hFF80017F);
		vload(8'b11_11_1010);  vD = DUT.vreg3;
		check8 ("VLOAD V3,(k3)  V3 elem0 = M[FF]", vD[31:24], 8'hAB);
		check8 ("        R2 wrapped FF->00->...->03", DUT.R2wire, 8'h03);

		// ---- VADD ----
		vadd(8'b00_01_1110);   check32("VADD  V0,V1    V0", DUT.vreg0, 32'h06080A0C);
		check32("        V1 unchanged", DUT.vreg1, 32'h01020304);
		vadd(8'b10_10_1110);   check32("VADD  V2,V2    V2 (no carry between elements)", DUT.vreg2, 32'hFE0002FE);

		// ---- VSTORE, then read back with VLOAD ----
		vstore(8'b00_10_1100); vload(8'b01_10_1010);
		check32("VSTORE V0,(k2) -> VLOAD V1,(k2)  V1", DUT.vreg1, 32'h06080A0C);
		vstore(8'b10_11_1100); vload(8'b11_11_1010);
		check32("VSTORE V2,(k3) (wraps) -> VLOAD V3,(k3)  V3", DUT.vreg3, 32'hFE0002FE);

		// ---- scalar side untouched ----
		check8("k0 unchanged", DUT.reg0, 8'h14); check8("k1 unchanged", DUT.reg1, 8'h1C);
		check8("k2 unchanged", DUT.reg2, 8'h10); check8("k3 unchanged", DUT.reg3, 8'hFF);

		if (errors == 0) $display("=== ALL VECTOR DATAPATH CHECKS PASSED ===");
		else             $display("=== %0d CHECK(S) FAILED ===", errors);
		$finish;
	end
endmodule
