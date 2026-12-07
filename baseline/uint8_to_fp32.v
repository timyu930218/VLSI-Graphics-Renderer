module uint8_to_fp32 (
    input  wire [7:0]  a,
    output wire [31:0] z
);

//wire [7:0] status;

DW_fp_i2flt #(
    .sig_width(23),
    .exp_width(8),
    .isize(8),
    .isign(0)
) u_dw_fp_i2flt (
    .a      (a),
    .rnd    (3'b000),
    .z      (z),
    .status ()
);

endmodule