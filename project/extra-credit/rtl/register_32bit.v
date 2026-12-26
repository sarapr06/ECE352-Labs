// ---------------------------------------------------------------------
// register_32bit.v : 32-bit edge-triggered register with enable and
// asynchronous clear (LAB2: used for the vector temporaries X1 and X2).
// Same behaviour as the starter's register_8bit, just wider.
// ---------------------------------------------------------------------
module register_32bit
(
clock, aclr, enable, data, q
);
	input			clock, aclr, enable;
	input	[31:0]	data;
	output	[31:0]	q;
	reg		[31:0]	q;

	always @(posedge clock or posedge aclr)
	begin
		if (aclr)
			q <= 32'd0;
		else if (enable)
			q <= data;
	end
endmodule
