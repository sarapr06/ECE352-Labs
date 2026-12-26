// ---------------------------------------------------------------------
// vmul.v : four independent 8-bit multipliers  (EXTRA CREDIT: VMUL)
//   prod_k = lowest 8 bits of (a_k * b_k)
//   (the low 8 bits of a product are the same for signed and unsigned)
//   a, b are 32 bits = 4 elements, element 0 in bits [31:24]
// ---------------------------------------------------------------------
module vmul
(
a, b, prod0, prod1, prod2, prod3
);
	input	[31:0]	a, b;
	output	[7:0]	prod0, prod1, prod2, prod3;

	wire	[15:0]	p0, p1, p2, p3;			// full 16-bit products

	assign	p0 = a[31:24] * b[31:24];		// element 0
	assign	p1 = a[23:16] * b[23:16];		// element 1
	assign	p2 = a[15:8]  * b[15:8];		// element 2
	assign	p3 = a[7:0]   * b[7:0];			// element 3

	assign	prod0 = p0[7:0];				// keep the lowest 8 bits
	assign	prod1 = p1[7:0];
	assign	prod2 = p2[7:0];
	assign	prod3 = p3[7:0];
endmodule
