// ---------------------------------------------------------------------
// vadder.v : four independent 8-bit adders (LAB2)
//   sum_k = a_k + b_k  (mod 256: no carry between elements, no flags)
//   a, b, sum are 32 bits = 4 elements, element 0 in bits [31:24]
// ---------------------------------------------------------------------
module vadder
(
a, b, sum0, sum1, sum2, sum3
);
	input	[31:0]	a, b;
	output	[7:0]	sum0, sum1, sum2, sum3;

	assign	sum0 = a[31:24] + b[31:24];		// element 0
	assign	sum1 = a[23:16] + b[23:16];		// element 1
	assign	sum2 = a[15:8]  + b[15:8];		// element 2
	assign	sum3 = a[7:0]   + b[7:0];		// element 3
endmodule
