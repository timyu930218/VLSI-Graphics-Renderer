module fp_add (
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire [31:0] z
);

//wire [7:0] status;

DW_fp_add #(
    .sig_width       (23),
    .exp_width       (8),
    .ieee_compliance (0)
) U_DW_FP_ADD (
    .a      (a),
    .b      (b),
    .rnd    (3'b000),   // round to nearest
    .z      (z),
    .status ()
);

endmodule