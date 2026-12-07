module matrix_mult (
    input clk,
    input rstn,
    input [31:0] matrix,
    input start,
    output reg [511:0] result, //flattened 4x4 matrix result
    output reg done
);

reg [511:0] result_n;

reg [31:0] Mv [0:15];  // 4x4 matrix
reg [31:0] Mv_n [0:15];  // 4x4 matrix
reg [31:0] Mp [0:15];  // 4x4 matrix
reg [31:0] Mp_n [0:15];  // 4x4 matrix

reg [31:0] mul [0:15]; // temporary result storage
reg [31:0] mul_n [0:15]; // temporary result storage

reg [2:0] state;
reg [2:0] state_n;
reg [3:0] load_count;
reg [3:0] load_count_n;

reg [4:0] count;
reg [4:0] count_n;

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


integer i;



localparam IDLE = 3'b000,
           LOAD1 = 3'b001,
           LOAD2 = 3'b010,
           MULT = 3'b011,
           DONE = 3'b100;


always @* begin
    state_n = state;
    load_count_n = load_count;
    count_n = count;
    for(i = 0; i < 16; i = i + 1) begin
        Mv_n[i] = Mv[i];
        Mp_n[i] = Mp[i];
        mul_n[i] = mul[i];
    end
    mult_a0 = 32'b0;
    mult_b0 = 32'b0;
    mult_a1 = 32'b0;
    mult_b1 = 32'b0;
    mult_a2 = 32'b0;
    mult_b2 = 32'b0;    
    mult_a3 = 32'b0;
    mult_b3 = 32'b0;
    add_a0 = 32'b0;
    add_b0 = 32'b0;
    add_a1 = 32'b0;
    add_b1 = 32'b0;
    add_a2 = 32'b0;
    add_b2 = 32'b0;
    done = 1'b0;
    result_n = result;
    case(state)
        IDLE: begin
            if (start) begin
                state_n = LOAD1;
                Mv_n[0] = matrix;
                load_count_n = 5'b1;
            end else begin
                state_n = IDLE;
            end
        end

        LOAD1: begin
            if (load_count < 4'd15) begin
                Mv_n[load_count] = matrix;
                load_count_n = load_count + 1;
                state_n = LOAD1;
            end else begin
                Mv_n[load_count] = matrix;
                state_n = LOAD2;
                load_count_n = 4'b0;
            end
        end

        LOAD2: begin
            if (load_count < 4'd15) begin
                Mp_n[load_count] = matrix;
                load_count_n = load_count + 1;
                state_n = LOAD2;
            end else begin
                Mp_n[load_count] = matrix;
                state_n = MULT;
                load_count_n = 4'b0;
            end
        end

        MULT: begin

            case (count)
                0: begin
                    mult_a0 = Mp[0];
                    mult_b0 = Mv[0];
                    mult_a1 = Mp[1];
                    mult_b1 = Mv[4];
                    mult_a2 = Mp[2];
                    mult_b2 = Mv[8];
                    mult_a3 = Mp[3];
                    mult_b3 = Mv[12];
                    count_n = count + 1;
                    state_n = MULT;
                end

                1: begin
                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[0];
                    mult_b0 = Mv[1];
                    mult_a1 = Mp[1];
                    mult_b1 = Mv[5];
                    mult_a2 = Mp[2];
                    mult_b2 = Mv[9];
                    mult_a3 = Mp[3];
                    mult_b3 = Mv[13];

                    count_n = count + 1;
                    state_n = MULT;
                end

                2: begin
                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[0];
                    mult_b0 = Mv[2];
                    mult_a1 = Mp[1];
                    mult_b1 = Mv[6];
                    mult_a2 = Mp[2];
                    mult_b2 = Mv[10];
                    mult_a3 = Mp[3];
                    mult_b3 = Mv[14];

                    count_n = count + 1;
                    state_n = MULT;
                end

                3: begin
                    mul_n[0] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[0];
                    mult_b0 = Mv[3];
                    mult_a1 = Mp[1];
                    mult_b1 = Mv[7];
                    mult_a2 = Mp[2];
                    mult_b2 = Mv[11];
                    mult_a3 = Mp[3];
                    mult_b3 = Mv[15];

                    count_n = count + 1;
                    state_n = MULT;
                end

                4: begin
                    mul_n[1] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[4];
                    mult_b0 = Mv[0];
                    mult_a1 = Mp[5];
                    mult_b1 = Mv[4];
                    mult_a2 = Mp[6];
                    mult_b2 = Mv[8];
                    mult_a3 = Mp[7];
                    mult_b3 = Mv[12];

                    count_n = count + 1;
                    state_n = MULT;
                end

                5: begin
                    mul_n[2] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[4];
                    mult_b0 = Mv[1];
                    mult_a1 = Mp[5];
                    mult_b1 = Mv[5];
                    mult_a2 = Mp[6];
                    mult_b2 = Mv[9];
                    mult_a3 = Mp[7];
                    mult_b3 = Mv[13];

                    count_n = count + 1;
                    state_n = MULT;
                end


                6: begin
                    mul_n[3] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[4];
                    mult_b0 = Mv[2];
                    mult_a1 = Mp[5];
                    mult_b1 = Mv[6];
                    mult_a2 = Mp[6];
                    mult_b2 = Mv[10];
                    mult_a3 = Mp[7];
                    mult_b3 = Mv[14];

                    count_n = count + 1;
                    state_n = MULT;
                end

                7: begin
                    mul_n[4] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[4];
                    mult_b0 = Mv[3];
                    mult_a1 = Mp[5];
                    mult_b1 = Mv[7];
                    mult_a2 = Mp[6];
                    mult_b2 = Mv[11];
                    mult_a3 = Mp[7];
                    mult_b3 = Mv[15];

                    count_n = count + 1;
                    state_n = MULT;
                end

                8: begin
                    mul_n[5] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[8];
                    mult_b0 = Mv[0];
                    mult_a1 = Mp[9];
                    mult_b1 = Mv[4];
                    mult_a2 = Mp[10];
                    mult_b2 = Mv[8];
                    mult_a3 = Mp[11];
                    mult_b3 = Mv[12];

                    count_n = count + 1;
                    state_n = MULT;
                end

                9: begin
                    mul_n[6] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[8];
                    mult_b0 = Mv[1];
                    mult_a1 = Mp[9];
                    mult_b1 = Mv[5];
                    mult_a2 = Mp[10];
                    mult_b2 = Mv[9];
                    mult_a3 = Mp[11];
                    mult_b3 = Mv[13];

                    count_n = count + 1;
                    state_n = MULT;
                end

                10: begin
                    mul_n[7] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[8];
                    mult_b0 = Mv[2];
                    mult_a1 = Mp[9];
                    mult_b1 = Mv[6];
                    mult_a2 = Mp[10];
                    mult_b2 = Mv[10];
                    mult_a3 = Mp[11];
                    mult_b3 = Mv[14];

                    count_n = count + 1;
                    state_n = MULT;
                end

                11: begin
                    mul_n[8] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[8];
                    mult_b0 = Mv[3];
                    mult_a1 = Mp[9];
                    mult_b1 = Mv[7];
                    mult_a2 = Mp[10];
                    mult_b2 = Mv[11];
                    mult_a3 = Mp[11];
                    mult_b3 = Mv[15];

                    count_n = count + 1;
                    state_n = MULT;
                end

                12: begin
                    mul_n[9] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[12];
                    mult_b0 = Mv[0];
                    mult_a1 = Mp[13];
                    mult_b1 = Mv[4];
                    mult_a2 = Mp[14];
                    mult_b2 = Mv[8];
                    mult_a3 = Mp[15];
                    mult_b3 = Mv[12];

                    count_n = count + 1;
                    state_n = MULT;
                end


                13: begin
                    mul_n[10] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[12];
                    mult_b0 = Mv[1];
                    mult_a1 = Mp[13];
                    mult_b1 = Mv[5];
                    mult_a2 = Mp[14];
                    mult_b2 = Mv[9];
                    mult_a3 = Mp[15];
                    mult_b3 = Mv[13];

                    count_n = count + 1;
                    state_n = MULT;
                end

                14: begin
                    mul_n[11] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[12];
                    mult_b0 = Mv[2];
                    mult_a1 = Mp[13];
                    mult_b1 = Mv[6];
                    mult_a2 = Mp[14];
                    mult_b2 = Mv[10];
                    mult_a3 = Mp[15];
                    mult_b3 = Mv[14];

                    count_n = count + 1;
                    state_n = MULT;
                end

                15: begin
                    mul_n[12] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    mult_a0 = Mp[12];
                    mult_b0 = Mv[3];
                    mult_a1 = Mp[13];
                    mult_b1 = Mv[7];
                    mult_a2 = Mp[14];
                    mult_b2 = Mv[11];
                    mult_a3 = Mp[15];
                    mult_b3 = Mv[15];

                    count_n = count + 1;
                    state_n = MULT;
                end

                16: begin
                    mul_n[13] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    add_a0 = product0;
                    add_b0 = product1;
                    add_a1 = product2;
                    add_b1 = product3;

                    count_n = count + 1;
                    state_n = MULT;
                end

                17: begin
                    mul_n[14] = sum2;

                    add_a2 = sum0;
                    add_b2 = sum1;

                    count_n = count + 1;
                    state_n = MULT;
                end

                18: begin
                    mul_n[15] = sum2;

                    count_n = 0;
                    state_n = DONE;
                end     
            endcase
        end

        DONE: begin
            result_n = {mul[0], mul[1], mul[2], mul[3],
                      mul[4], mul[5], mul[6], mul[7],
                      mul[8], mul[9], mul[10], mul[11],
                      mul[12], mul[13], mul[14], mul[15]};
            
            done = 1'b1;
            state_n = IDLE;
        end


    endcase
end

//sequential logic
always @(posedge clk or negedge rstn) begin
    if (~rstn) begin
        state <= IDLE;
        load_count <= 4'b0;
        count <= 5'b0;

        product0 <= 32'b0;
        product1 <= 32'b0;
        product2 <= 32'b0;
        product3 <= 32'b0;
        sum0 <= 32'b0;
        sum1 <= 32'b0;
        sum2 <= 32'b0;

        for (i = 0; i < 16; i = i + 1) begin
            Mv[i] <= 32'b0;
            Mp[i] <= 32'b0;
            mul[i] <= 32'b0;
        end

        result <= 0;

    end else begin
        state <= state_n;
        load_count <= load_count_n;
        count <= count_n;
        product0 <= mult_z0;
        product1 <= mult_z1;
        product2 <= mult_z2;
        product3 <= mult_z3;
        sum0 <= add_z0;
        sum1 <= add_z1;
        sum2 <= add_z2;

        for (i = 0; i < 16; i = i + 1) begin
            Mv[i] <= Mv_n[i];
            Mp[i] <= Mp_n[i];
            mul[i] <= mul_n[i];
        end 

        result <= result_n;
    end
end


fp_mult U_FP_MULT_MATRIX_0 (
    .a(mult_a0),
    .b(mult_b0),
    .z(mult_z0)
);

fp_mult U_FP_MULT_MATRIX_1 (
    .a(mult_a1),
    .b(mult_b1),
    .z(mult_z1)
);

fp_mult U_FP_MULT_MATRIX_2 (
    .a(mult_a2),
    .b(mult_b2),
    .z(mult_z2)
);

fp_mult U_FP_MULT_MATRIX_3 (
    .a(mult_a3),
    .b(mult_b3),
    .z(mult_z3)
);

fp_add U_FP_ADD_MATRIX_0 (
    .a(add_a0),
    .b(add_b0),
    .z(add_z0)
);

fp_add U_FP_ADD_MATRIX_1 (
    .a(add_a1),
    .b(add_b1),
    .z(add_z1)
);

fp_add U_FP_ADD_MATRIX_2 (
    .a(add_a2),
    .b(add_b2),
    .z(add_z2)
);


/*
            if (count < 4'd12) begin
                if (count == 4'd0) begin
                    mult_a = Mp[0];
                    mult_b = Mv[count];
                end else if (count < 4'd4) begin
                    mult_a = Mp[0];
                    mult_b = Mv[count];
                    mul_n[count-1] = product;
                end else if (count < 4'd8) begin
                    mult_a = Mp[5];
                    mult_b = Mv[count];
                    mul_n[count-1] = product;
                end else if (count < 4'd11) begin
                    mult_a = Mp[10];
                    mult_b = Mv[count];
                    mul_n[count-1] = product;
                end else if (count == 4'd11) begin
                    mult_a = Mp[10];
                    mult_b = Mv[11];
                    mul_n[count-1] = product;
                end else begin //4'd12
                    add_a = product;
                    add_b = Mv[11];
                end 
                state_n <= MULT;
                count_n <= count + 1;
            end else begin  //4'd13
                mul_n[11] = sum;
                mul_n[12] = {~Mv[8][31], Mv[8][30:0]};
                mul_n[13] = {~Mv[9][31], Mv[9][30:0]};
                mul_n[14] = {~Mv[10][31], Mv[10][30:0]};
                mul_n[15] = {~Mv[11][31], Mv[11][30:0]}; 
                state_n <= DONE;
                count_n <= 4'b0;
            end
*/
endmodule