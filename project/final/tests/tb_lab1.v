`timescale 1ns/1ps
module tb;
	reg clock = 0, resetn = 0;     // resetn = KEY0 (active low)
	reg [4:0] SW = 0;
	wire [6:0] HEX0,HEX1,HEX2,HEX3,HEX4,HEX5;
	wire [17:0] LEDR;
	multicycle DUT(SW, {clock, resetn}, HEX0,HEX1,HEX2,HEX3,HEX4,HEX5, LEDR);
	always #10 clock = ~clock;
	function [3:0] seg2hex(input [6:0] s);
		case (s) 7'b1000000:seg2hex=0; 7'b1111001:seg2hex=1; 7'b0100100:seg2hex=2; 7'b0110000:seg2hex=3;
		7'b0011001:seg2hex=4; 7'b0010010:seg2hex=5; 7'b0000010:seg2hex=6; 7'b1111000:seg2hex=7;
		7'b0000000:seg2hex=8; 7'b0010000:seg2hex=9; 7'b0001000:seg2hex=10; 7'b0000011:seg2hex=11;
		7'b1000110:seg2hex=12; 7'b0100001:seg2hex=13; 7'b0000110:seg2hex=14; 7'b0001110:seg2hex=15;
		default: seg2hex=4'hx; endcase
	endfunction
	integer i, at_stop;
	initial begin
		#45 resetn = 1;
		at_stop = -1;
		for (i = 0; i < 3000 && at_stop < 0; i = i + 1) begin
			@(posedge clock); #1 if (DUT.Stop) at_stop = i;
		end
		repeat (50) @(posedge clock);   // keep clocking: nothing may change
		#1;
		$display("stopped=%0d  k0=%h k1=%h k2=%h k3=%h  PC=%h  count=%h (%0d)",
			DUT.Stop, DUT.reg0, DUT.reg1, DUT.reg2, DUT.reg3, DUT.PCwire, DUT.cycle_count, DUT.cycle_count);
		SW[2] = 1; #5;
		$display("SW2=1 HEX5..0 = %h%h %h%h %h%h   LEDR9(stop)=%b",
			seg2hex(HEX5),seg2hex(HEX4),seg2hex(HEX3),seg2hex(HEX2),seg2hex(HEX1),seg2hex(HEX0), LEDR[9]);
		SW[2] = 0; SW[0] = 1; #5;
		$display("SW0=1 HEX5..0 = %h%h %h%h %h%h  (k1 k2 k3)",
			seg2hex(HEX5),seg2hex(HEX4),seg2hex(HEX3),seg2hex(HEX2),seg2hex(HEX1),seg2hex(HEX0));
		// press reset again: counter must clear and the program must run again
		resetn = 0; #25; $display("during reset count=%0d", DUT.cycle_count); resetn = 1;
		repeat (3000) @(posedge clock); #1;
		$display("after re-run   count=%0d stopped=%0d", DUT.cycle_count, DUT.Stop);
		$finish;
	end
endmodule
