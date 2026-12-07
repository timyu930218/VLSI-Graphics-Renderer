module fp_mult (
    input  wire [31:0] a,
    input  wire [31:0] b,
    output wire [31:0] z
);

//wire [7:0] status;

DW_fp_mult #(
    .sig_width       (23),
    .exp_width       (8),
    .ieee_compliance (0)
) U_DW_FP_MULT (
    .a      (a),
    .b      (b),
    .rnd    (3'b000),
    .z      (z),
    .status ()
);

endmodule