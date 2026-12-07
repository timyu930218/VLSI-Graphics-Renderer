module vertex_transform (
    input wire clk,
    input wire rstn,
    input start,
    input [7:0] width,
    input [7:0] height,
    input [15:0] nvertex,
    input [511:0] matrix_mul,
    input [31:0] rdatav,
    output reg [19:0] addrv,
    output reg wev,
    output reg [31:0] wdatav,
    output reg done
);


localparam IDLE = 3'b000,
           IDLE2 = 3'b001,
           LOAD = 3'b010,
           VERTEX_TRANSFORM = 3'b011,
           STORE = 3'b100,
           DONE = 3'b101;

reg [2:0] state;
reg [2:0] state_n;

reg [31:0] qx [0:31];
reg [31:0] qx_n [0:31];
reg [31:0] qy [0:31];
reg [31:0] qy_n [0:31];
reg [31:0] qz [0:31];
reg [31:0] qz_n [0:31];

reg [7:0] load_count;
reg [7:0] load_count_n;
reg [5:0] load_index;
reg [5:0] load_index_n;
reg [15:0] load_vertex_count;
reg [15:0] load_vertex_count_n;
reg load_done;


integer i;

wire [31:0] matrix [0:15]; // 4x4 matrix
assign matrix[0] = matrix_mul[511-:32];
assign matrix[1] = matrix_mul[479-:32];
assign matrix[2] = matrix_mul[447-:32];
assign matrix[3] = matrix_mul[415-:32];
assign matrix[4] = matrix_mul[383-:32];
assign matrix[5] = matrix_mul[351-:32];
assign matrix[6] = matrix_mul[319-:32];
assign matrix[7] = matrix_mul[287-:32];
assign matrix[8] = matrix_mul[255-:32];
assign matrix[9] = matrix_mul[223-:32];
assign matrix[10] = matrix_mul[191-:32];
assign matrix[11] = matrix_mul[159-:32];
assign matrix[12] = matrix_mul[127-:32];
assign matrix[13] = matrix_mul[95-:32];
assign matrix[14] = matrix_mul[63-:32];
assign matrix[15] = matrix_mul[31-:32];

reg [31:0] mult_a0;
reg [31:0] mult_b0;
wire [31:0] mult_z0;
reg [31:0] product0;

reg [31:0] mult_a1;
reg [31:0] mult_b1;
wire [31:0] mult_z1;
reg [31:0] product1;

reg [31:0] mult_a2;
reg [31:0] mult_b2;
wire [31:0] mult_z2;
reg [31:0] product2;

reg [31:0] mult_a3;
reg [31:0] mult_b3;
wire [31:0] mult_z3;
reg [31:0] product3;

reg [31:0] mult_a4;
reg [31:0] mult_b4;
wire [31:0] mult_z4;
reg [31:0] product4;

reg [31:0] mult_a5;
reg [31:0] mult_b5;
wire [31:0] mult_z5;
reg [31:0] product5;

reg [31:0] mult_a6;
reg [31:0] mult_b6;
wire [31:0] mult_z6;
reg [31:0] product6;

reg [31:0] mult_a7;
reg [31:0] mult_b7;
wire [31:0] mult_z7;
reg [31:0] product7;

reg [31:0] mult_a8;
reg [31:0] mult_b8;
wire [31:0] mult_z8;
reg [31:0] product8;

reg [31:0] mult_a9;
reg [31:0] mult_b9;
wire [31:0] mult_z9;
reg [31:0] product9;

reg [31:0] mult_a10;
reg [31:0] mult_b10;
wire [31:0] mult_z10;
reg [31:0] product10;

reg [31:0] mult_a11;
reg [31:0] mult_b11;
wire [31:0] mult_z11;
reg [31:0] product11;

reg [31:0] mult_a12;
reg [31:0] mult_b12;
wire [31:0] mult_z12;
reg [31:0] product12;

reg [31:0] mult_a13;
reg [31:0] mult_b13;
wire [31:0] mult_z13;
reg [31:0] product13;

wire [31:0] width_mul;
wire [31:0] height_mul;

reg [31:0] add_a0;
reg [31:0] add_b0;
wire [31:0] add_z0;
reg [31:0] sum0;

reg [31:0] add_a1;
reg [31:0] add_b1;
wire [31:0] add_z1;
reg [31:0] sum1;

reg [31:0] add_a2;
reg [31:0] add_b2;
wire [31:0] add_z2;
reg [31:0] sum2; 

reg [31:0] add_a3;
reg [31:0] add_b3;
wire [31:0] add_z3;
reg [31:0] sum3;

reg [31:0] add_a4;
reg [31:0] add_b4;
wire [31:0] add_z4;
reg [31:0] sum4;

reg [31:0] add_a5;
reg [31:0] add_b5;
wire [31:0] add_z5;
reg [31:0] sum5; 

reg [31:0] add_a6;
reg [31:0] add_b6;
wire [31:0] add_z6;
reg [31:0] sum6;

reg [31:0] add_a7;
reg [31:0] add_b7;
wire [31:0] add_z7;
reg [31:0] sum7;

reg [31:0] add_a8;
reg [31:0] add_b8;
wire [31:0] add_z8;
reg [31:0] sum8; 

reg [31:0] add_a9;
reg [31:0] add_b9;
wire [31:0] add_z9;
reg [31:0] sum9;

reg [31:0] add_a10;
reg [31:0] add_b10;
wire [31:0] add_z10;
reg [31:0] sum10;

reg [31:0] div_a0;
reg [31:0] div_b0;
wire [31:0] div_z0;
reg [31:0] quotient0;

reg [31:0] div_a1;
reg [31:0] div_b1;
wire [31:0] div_z1;
reg [31:0] quotient1;


reg [31:0] mul [0:11];
reg [31:0] mul_n [0:11];

//s0_stage
reg s0_valid;
reg s0_done;
reg [4:0] s0_vertex_count;

//s1_stage
reg s1_valid;
reg s1_done;
reg [4:0] s1_vertex_count;
reg [31:0] s1_mul [0:15];

//s2_stage
reg s2_valid;
reg s2_done;
reg [4:0] s2_vertex_count;
reg [31:0] s2_mul [0:15];

//s3_stage
reg s3_valid;
reg s3_done;
reg [4:0] s3_vertex_count;
reg [31:0] s3_mul [0:15];
reg [31:0] s3_qx_pr;

//s4_stage
reg s4_valid;
reg s4_done;
reg [4:0] s4_vertex_count;
reg [31:0] s4_qx_pr;
reg [31:0] s4_qy_pr;

//s5_stage
reg s5_valid;
reg s5_done;
reg [4:0] s5_vertex_count;
reg [31:0] s5_qx_pr;
reg [31:0] s5_qy_pr;


//s6_stage
reg s6_valid;
reg s6_done;
reg [4:0] s6_vertex_count;

//s7_stage
reg s7_valid;
reg s7_done;
reg [4:0] s7_vertex_count;

//s8_stage
reg s8_valid;
reg s8_done;
reg [4:0] s8_vertex_count;

reg [31:0] x_screen [0:31];
reg [31:0] y_screen [0:31];
reg [31:0] x_screen_n [0:31];
reg [31:0] y_screen_n [0:31];


reg [5:0] store_count;
reg [5:0] store_count_n;
reg [15:0] store_vertex_count;
reg [15:0] store_vertex_count_n;

wire [31:0] width_fp;
wire [31:0] height_fp;

always@* begin

    for (i = 0; i < 32; i = i + 1) qx_n[i] = qx[i];
    for (i = 0; i < 32; i = i + 1) qy_n[i] = qy[i];
    for (i = 0; i < 32; i = i + 1) qz_n[i] = qz[i];
    for (i = 0; i < 12; i = i + 1) mul_n[i] = mul[i];

    wev = 0;
    addrv = 0;
    wdatav = 0;
    mult_a0 = 0;
    mult_b0 = 0;
    mult_a1 = 0;
    mult_b1 = 0;
    mult_a2 = 0;
    mult_b2 = 0;
    mult_a3 = 0;
    mult_b3 = 0;
    mult_a4 = 0;
    mult_b4 = 0;
    mult_a5 = 0;
    mult_b5 = 0;
    mult_a6 = 0;
    mult_b6 = 0;
    mult_a7 = 0;
    mult_b7 = 0;
    mult_a8 = 0;
    mult_b8 = 0;
    mult_a9 = 0;
    mult_b9 = 0;
    mult_a10 = 0;
    mult_b10 = 0;
    mult_a11 = 0;
    mult_b11 = 0;
    mult_a12 = 0;
    mult_b12 = 0;
    mult_a13 = 0;
    mult_b13 = 0;

    add_a0 = 0;
    add_b0 = 0;
    add_a1 = 0;
    add_b1 = 0;
    add_a2 = 0;
    add_b2 = 0;
    add_a3 = 0;
    add_b3 = 0;
    add_a4 = 0;
    add_b4 = 0;
    add_a5 = 0;
    add_b5 = 0;
    add_a6 = 0;
    add_b6 = 0;
    add_a7 = 0;
    add_b7 = 0;
    add_a8 = 0;
    add_b8 = 0;
    add_a9 = 0;
    add_b9 = 0;
    add_a10 = 0;
    add_b10 = 0;

    div_a0 = 0;
    div_b0 = 0;

    div_a1 = 0;
    div_b1 = 0;

    s3_qx_pr = 0;
    s4_qy_pr = 0;

    for (i = 0; i < 32; i = i + 1) x_screen_n[i] = x_screen[i];
    for (i = 0; i < 32; i = i + 1) y_screen_n[i] = y_screen[i];

    if (state == LOAD) begin //////
        wev = 0;
        addrv = 3*load_vertex_count + (load_count %3);
        if (load_count %3 == 1) begin
            qx_n[{load_index[4:0]}] = rdatav;
        end else if (load_count %3 == 2) begin
            qy_n[{load_index[4:0]}] = rdatav;
        end else begin
            if (load_index == 6'd32) begin
                qz_n[31] = rdatav;
            end else begin
                qz_n[{load_index[4:0]} - 1] = rdatav;
            end
        end

    end

    //s0_stage //qx multiplication //get qz
    if (s0_valid) begin

        mult_a0 = matrix[0];
        mult_b0 = qx[s0_vertex_count];
        mult_a1 = matrix[1];
        mult_b1 = qy[s0_vertex_count];
        mult_a2 = matrix[2];
        mult_b2 = qz[s0_vertex_count];
        mult_a3 = matrix[3];
        mult_b3 = 32'h3F800000;
    end

    //s1_stage //qy multiplication
    if (s1_valid) begin
        mul_n[0] = product0;
        mul_n[1] = product1;
        mul_n[2] = product2;
        mul_n[3] = product3;

        mult_a4 = matrix[4];
        mult_b4 = qx[s1_vertex_count];
        mult_a5 = matrix[5];
        mult_b5 = qy[s1_vertex_count];
        mult_a6 = matrix[6];
        mult_b6 = qz[s1_vertex_count];
        mult_a7 = matrix[7];
        mult_b7 = 32'h3F800000;

        add_a0 = mul_n[0];
        add_b0 = mul_n[1];
        add_a1 = mul_n[2];
        add_b1 = mul_n[3];
    end

    //s2_stage  //qw multiplication
    if (s2_valid) begin
        mul_n[4] = product4;
        mul_n[5] = product5;
        mul_n[6] = product6;
        mul_n[7] = product7;

        mult_a8 = matrix[12];
        mult_b8 = qx[s2_vertex_count];
        mult_a9 = matrix[13];
        mult_b9 = qy[s2_vertex_count];
        mult_a10 = matrix[14];
        mult_b10 = qz[s2_vertex_count];
        mult_a11 = matrix[15];
        mult_b11 = 32'h3F800000;

        add_a2 = sum0;
        add_b2 = sum1;/////

        add_a3 = mul_n[4];
        add_b3 = mul_n[5];
        add_a4 = mul_n[6];
        add_b4 = mul_n[7];

    end

    //s3_stage  //weight multiplication

    if (s3_valid) begin
        mul_n[8] = product8;
        mul_n[9] = product9;
        mul_n[10] = product10;
        mul_n[11] = product11;

        s3_qx_pr = sum2;

        add_a5 = sum3;
        add_b5 = sum4;/////

        add_a6 = mul_n[8];
        add_b6 = mul_n[9];
        add_a7 = mul_n[10];
        add_b7 = mul_n[11];
    end

    //s4_stage

    if (s4_valid) begin

        s4_qy_pr = sum5;

        add_a8 = sum6;
        add_b8 = sum7;/////
    end

    //s5_stage

    if (s5_valid) begin 

        div_a0 = s5_qx_pr;
        div_b0 = sum8;
        div_a1 = s5_qy_pr;
        div_b1 = sum8;
    end

    //s6_stage
    if (s6_valid) begin
        add_a9 = quotient0;
        add_b9 = 32'h3F800000;
        add_a10 = 32'h3F800000;
        add_b10 = {~quotient1[31], quotient1[30:0]};

    end

    //s7_stage

    if (s7_valid) begin
        mult_a12 = sum9;
        mult_b12 = width_mul;
        mult_a13 = sum10;
        mult_b13 = height_mul;
    end

    //s8_stage
    if (s8_valid) begin
        x_screen_n[s8_vertex_count] = product12;
        y_screen_n[s8_vertex_count] = product13;
    end

    if (state == STORE) begin
        wev = 1;
        addrv = 3*store_vertex_count + (store_count % 2);
        if (store_count %2 == 0) begin
            wdatav = x_screen[{store_count[5:1]}];
        end else begin
            wdatav = y_screen[{store_count[5:1]}];
        end
    end

end


// FSM
always@* begin

    state_n = state;
    store_count_n = store_count;
    store_vertex_count_n = store_vertex_count;
    load_index_n = load_index;
    load_count_n = load_count;
    load_vertex_count_n =load_vertex_count;
    load_done = 0;
    done = 0;


    case (state)
        IDLE: begin
            if (start) begin
                state_n = LOAD;
            end else begin
                state_n = IDLE;
            end
        end

        IDLE2: begin
            state_n = LOAD;
        end

        LOAD: begin

            if (load_vertex_count < nvertex) begin
                if (load_count < 7'd96) begin //need stall 2 cycles
                    load_count_n = load_count + 1;
                    state_n = LOAD;
                end else begin
                    load_count_n = 0;
                    load_done = 1;
                    state_n = VERTEX_TRANSFORM;
                end

                if (load_count %3 == 2) begin
                    load_vertex_count_n = load_vertex_count + 1;
                    if (load_count == 7'd96) begin
                        load_index_n = 0;
                    end else begin
                        if (load_index == 7'd32) begin
                            load_index_n = 0;
                        end else begin
                            load_index_n = load_index + 1;
                        end 
                    end
                end else begin
                    load_vertex_count_n = load_vertex_count;
                end

            end else begin
                load_done = 1;
                state_n = VERTEX_TRANSFORM;
            end

        end

        VERTEX_TRANSFORM: begin
            if (s8_done) begin
                state_n = STORE;
            end else begin
                state_n = VERTEX_TRANSFORM;
            end
        end

        STORE: begin
            if (store_vertex_count < nvertex) begin
                if (store_count < 6'd63) begin
                    store_count_n = store_count + 1;
                    state_n = STORE;
                end else begin
                    load_index_n = 0;
                    store_count_n = 0;
                    state_n = LOAD;
                end

                if (store_count %2 == 1) begin
                    store_vertex_count_n = store_vertex_count + 1;
                end else begin
                    store_vertex_count_n = store_vertex_count;
                end
            end else begin
                state_n = DONE;
            end
        end

        DONE: begin
            done = 1'b1;
            state_n = IDLE;
        end
    endcase
end

always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
        state <= IDLE;

        for (i = 0; i < 32; i = i + 1) qx[i] <= 32'b0;
        for (i = 0; i < 32; i = i + 1) qy[i] <= 32'b0;
        for (i = 0; i < 32; i = i + 1) qz[i] <= 32'b0;
        for (i = 0; i < 12; i = i + 1) mul[i] <= 32'b0;

        load_count <= 7'b0;
        load_vertex_count <= 16'b0;
        load_index <= 6'b0;

        s0_valid <= 0;
        s0_vertex_count <= 0;
        s0_done <= 0;

        s1_valid <= 0;
        s1_vertex_count <= 0;
        s1_done <= 0;

        s2_valid <= 0;
        s2_vertex_count <= 0;
        s2_done <= 0;

        s3_valid <= 0;
        s3_vertex_count <= 0;
        s3_done <= 0;
        //s3_qx_pr <= 0;

        s4_valid <= 0;
        s4_vertex_count <= 0;
        s4_done <= 0;
        s4_qx_pr <= 0;
        //s4_qy_pr <= 0;

        s5_valid <= 0;
        s5_vertex_count <= 0;
        s5_done <= 0;
        s5_qx_pr <= 0;
        s5_qy_pr <= 0;

        s6_valid <= 0;
        s6_vertex_count <= 0;
        s6_done <= 0;

        s7_valid <= 0;
        s7_vertex_count <= 0;
        s7_done <= 0;

        s8_valid <= 0;
        s8_vertex_count <= 0;
        s8_done <= 0;

        for (i = 0; i < 32; i = i + 1) x_screen[i] <= 0;
        for (i = 0; i < 32; i = i + 1) y_screen[i] <= 0;

        product0 <= 32'b0;
        product1 <= 32'b0;
        product2 <= 32'b0;
        product3 <= 32'b0;
        product4 <= 32'b0;
        product5 <= 32'b0;
        product6 <= 32'b0;
        product7 <= 32'b0;
        product8 <= 32'b0;
        product9 <= 32'b0;
        product10 <= 32'b0;
        product11 <= 32'b0;
        product12 <= 32'b0;
        product13 <= 32'b0;

        sum0 <= 32'b0;
        sum1 <= 32'b0;
        sum2 <= 32'b0;
        sum3 <= 32'b0;
        sum4 <= 32'b0;
        sum5 <= 32'b0;
        sum6 <= 32'b0;
        sum7 <= 32'b0;
        sum8 <= 32'b0;
        sum9 <= 32'b0;
        sum10 <= 32'b0;

        quotient0 <= 32'b0;
        quotient1 <= 32'b0;

        store_count <= 0;
        store_vertex_count <= 0;

    end else begin
        state <= state_n;

        for (i = 0; i < 32; i = i + 1) qx[i] <= qx_n[i];
        for (i = 0; i < 32; i = i + 1) qy[i] <= qy_n[i];
        for (i = 0; i < 32; i = i + 1) qz[i] <= qz_n[i];
        for (i = 0; i < 12; i = i + 1) mul[i] <= mul_n[i];

        load_count <= load_count_n;
        load_vertex_count <= load_vertex_count_n;
        load_index <= load_index_n;

        product0 <= mult_z0;
        product1 <= mult_z1;
        product2 <= mult_z2;
        product3 <= mult_z3;
        product4 <= mult_z4;
        product5 <= mult_z5;
        product6 <= mult_z6;
        product7 <= mult_z7;
        product8 <= mult_z8;
        product9 <= mult_z9;
        product10 <= mult_z10;
        product11 <= mult_z11;
        product12 <= mult_z12;
        product13 <= mult_z13;

        sum0 <= add_z0;
        sum1 <= add_z1;
        sum2 <= add_z2;
        sum3 <= add_z3;
        sum4 <= add_z4;
        sum5 <= add_z5;
        sum6 <= add_z6;
        sum7 <= add_z7;
        sum8 <= add_z8;
        sum9 <= add_z9;
        sum10 <= add_z10;

        quotient0 <= div_z0;
        quotient1 <= div_z1;
        
        //s0_stage
        if (state == LOAD) begin
            if (load_done == 1) begin
                s0_valid <= 1;
                s0_vertex_count <= 0;
            end else begin
                s0_valid <= 0;
                s0_vertex_count <= 0;
            end
        end else if (state == VERTEX_TRANSFORM) begin
            if (s0_vertex_count < 7'd31) begin
                s0_valid <= 1;
                s0_vertex_count <= s0_vertex_count + 7'd1;
                s0_done <= 0;
            end else begin
                s0_valid <= 0;
                s0_vertex_count <= s0_vertex_count;
                s0_done <= 1;
            end
        end else begin
                s0_valid <= 0;
                s0_vertex_count <= 0;
                s0_done <= 0;
        end

        //s1_stage
        s1_valid <= s0_valid;
        s1_vertex_count <= s0_vertex_count;
        s1_done <= s0_done;

        //s2_stage
        s2_valid <= s1_valid;
        s2_vertex_count <= s1_vertex_count;
        s2_done <= s1_done;

        //s3_stage
        s3_valid <= s2_valid;
        s3_vertex_count <= s2_vertex_count;
        s3_done <= s2_done;

        //s4_stage
        s4_valid <= s3_valid;
        s4_vertex_count <= s3_vertex_count;
        s4_done <= s3_done;
        s4_qx_pr <= s3_qx_pr;

        //s5_stage
        s5_valid <= s4_valid;
        s5_vertex_count <= s4_vertex_count;
        s5_done <= s4_done;
        s5_qx_pr <= s4_qx_pr;
        s5_qy_pr <= s4_qy_pr;


        //s6_stage
        s6_valid <= s5_valid;
        s6_vertex_count <= s5_vertex_count;
        s6_done <= s5_done;

        //s7_stage
        s7_valid <= s6_valid;
        s7_vertex_count <= s6_vertex_count;
        s7_done <= s6_done;

        //s8_stage
        s8_valid <= s7_valid;
        s8_vertex_count <= s7_vertex_count;
        s8_done <= s7_done;

        for (i = 0; i < 32; i = i + 1) x_screen[i] <= x_screen_n[i];
        for (i = 0; i < 32; i = i + 1) y_screen[i] <= y_screen_n[i];

        store_count <= store_count_n;
        store_vertex_count <= store_vertex_count_n;

    end
end

fp_mult U_FP_MULT_VERTEX_0 (
    .a(mult_a0),
    .b(mult_b0),
    .z(mult_z0)
);

fp_mult U_FP_MULT_VERTEX_1 (
    .a(mult_a1),
    .b(mult_b1),
    .z(mult_z1)
);

fp_mult U_FP_MULT_VERTEX_2 (
    .a(mult_a2),
    .b(mult_b2),
    .z(mult_z2)
);

fp_mult U_FP_MULT_VERTEX_3 (
    .a(mult_a3),
    .b(mult_b3),
    .z(mult_z3)
);

fp_mult U_FP_MULT_VERTEX_4 (
    .a(mult_a4),
    .b(mult_b4),
    .z(mult_z4)
);

fp_mult U_FP_MULT_VERTEX_5 (
    .a(mult_a5),
    .b(mult_b5),
    .z(mult_z5)
);

fp_mult U_FP_MULT_VERTEX_6 (
    .a(mult_a6),
    .b(mult_b6),
    .z(mult_z6)
);

fp_mult U_FP_MULT_VERTEX_7 (
    .a(mult_a7),
    .b(mult_b7),
    .z(mult_z7)
);

fp_mult U_FP_MULT_VERTEX_8 (
    .a(mult_a8),
    .b(mult_b8),
    .z(mult_z8)
);

fp_mult U_FP_MULT_VERTEX_9 (
    .a(mult_a9),
    .b(mult_b9),
    .z(mult_z9)
);

fp_mult U_FP_MULT_VERTEX_10 (
    .a(mult_a10),
    .b(mult_b10),
    .z(mult_z10)
);

fp_mult U_FP_MULT_VERTEX_11 (
    .a(mult_a11),
    .b(mult_b11),
    .z(mult_z11)
);

fp_mult U_FP_MULT_VERTEX_12 (
    .a(mult_a12),
    .b(mult_b12),
    .z(mult_z12)
);

fp_mult U_FP_MULT_VERTEX_13 (
    .a(mult_a13),
    .b(mult_b13),
    .z(mult_z13)
);

fp_mult U_FP_MULT_VERTEX_14 (
    .a(width_fp),
    .b(32'h3F000000),
    .z(width_mul)
);

fp_mult U_FP_MULT_VERTEX_15 (
    .a(height_fp),
    .b(32'h3F000000),
    .z(height_mul)
);


fp_add U_FP_ADD_VERTEX_0 (
    .a(add_a0),
    .b(add_b0),
    .z(add_z0)
);

fp_add U_FP_ADD_VERTEX_1 (
    .a(add_a1),
    .b(add_b1),
    .z(add_z1)
);

fp_add U_FP_ADD_VERTEX_2 (
    .a(add_a2),
    .b(add_b2),
    .z(add_z2)
);

fp_add U_FP_ADD_VERTEX_3 (
    .a(add_a3),
    .b(add_b3),
    .z(add_z3)
);

fp_add U_FP_ADD_VERTEX_4 (
    .a(add_a4),
    .b(add_b4),
    .z(add_z4)
);

fp_add U_FP_ADD_VERTEX_5 (
    .a(add_a5),
    .b(add_b5),
    .z(add_z5)
);

fp_add U_FP_ADD_VERTEX_6 (
    .a(add_a6),
    .b(add_b6),
    .z(add_z6)
);

fp_add U_FP_ADD_VERTEX_7 (
    .a(add_a7),
    .b(add_b7),
    .z(add_z7)
);

fp_add U_FP_ADD_VERTEX_8 (
    .a(add_a8),
    .b(add_b8),
    .z(add_z8)
);

fp_add U_FP_ADD_VERTEX_9 (
    .a(add_a9),
    .b(add_b9),
    .z(add_z9)
);

fp_add U_FP_ADD_VERTEX_10 (
    .a(add_a10),
    .b(add_b10),
    .z(add_z10)
);


fp_div U_FP_DIV_VERTEX_0 (
    .a(div_a0),
    .b(div_b0),
    .z(div_z0)
);

fp_div U_FP_DIV_VERTEX_1 (
    .a(div_a1),
    .b(div_b1),
    .z(div_z1)
);

uint8_to_fp32 u_UNIT8_TO_FP32_0 (
    .a(width),
    .z(width_fp)
);

uint8_to_fp32 u_UNIT8_TO_FP32_1 (
    .a(height),
    .z(height_fp)
);

endmodule