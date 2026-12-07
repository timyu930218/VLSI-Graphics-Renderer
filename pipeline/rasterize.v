module rasterize (
    input clk,
    input rstn,
    input start,
    input [7:0] width,
    input [7:0] height,
    input [15:0] ntriangle,
    output reg [19:0] addrv,
    output reg wev, 
    input [31:0] rdatav,
    output reg [19:0] addri, 
    output reg wei, 
    output reg [31:0] wdatai, 
    input [31:0] rdatai,
    output reg [19:0] addrf, 
    output reg wef, 
    output reg [31:0] wdataf, 
    output reg done
);


localparam IDLE = 3'b000,
           B_BOX = 3'b001,
           CALC = 3'b010,
           DONE = 3'b011;


reg [2:0] state;
reg [2:0] state_n;

integer i;

reg [3:0] b_box_count;
reg [3:0] b_box_count_n;

reg [15:0] triangle_count;
reg [15:0] triangle_count_n;

reg [19:0] index_i, index_i_n;
reg [19:0] index_j, index_j_n;
reg [19:0] index_k, index_k_n;

reg [31:0] vertex_i_x, vertex_i_x_n;
reg [31:0] vertex_j_x, vertex_j_x_n;
reg [31:0] vertex_k_x, vertex_k_x_n;
reg [31:0] vertex_i_y, vertex_i_y_n;
reg [31:0] vertex_j_y, vertex_j_y_n;
reg [31:0] vertex_k_y, vertex_k_y_n;

reg [31:0] xmin_ij;
reg [31:0] xmax_ij;
reg [31:0] xmin_n;
reg [31:0] xmax_n;
reg [31:0] xmin;
reg [31:0] xmax;

reg [31:0] ymin_ij;
reg [31:0] ymax_ij;
reg [31:0] ymin;
reg [31:0] ymax;
reg [31:0] ymin_n;
reg [31:0] ymax_n;

reg [7:0] xmin_scan_n, xmin_scan;
reg [7:0] ymin_scan_n, ymin_scan;
reg [7:0] xmax_scan_n, xmax_scan;
reg [7:0] ymax_scan_n, ymax_scan;
reg [7:0] xmin_scan_temp;
reg [7:0] ymin_scan_temp;
reg [7:0] xmax_scan_temp;
reg [7:0] ymax_scan_temp;

wire [31:0] width_fp;
wire [31:0] height_fp;

reg b_box_valid;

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

reg [31:0] add_a11;
reg [31:0] add_b11;
wire [31:0] add_z11;
reg [31:0] sum11;

reg [31:0] add_a12;
reg [31:0] add_b12;
wire [31:0] add_z12;
reg [31:0] sum12;

reg [31:0] add_a13;
reg [31:0] add_b13;
wire [31:0] add_z13;
reg [31:0] sum13; 

reg [31:0] add_a14;
reg [31:0] add_b14;
wire [31:0] add_z14;
reg [31:0] sum14;

reg [31:0] add_a15;
reg [31:0] add_b15;
wire [31:0] add_z15;
reg [31:0] sum15;

reg [31:0] add_a16;
reg [31:0] add_b16;
wire [31:0] add_z16;
reg [31:0] sum16;

reg [31:0] add_a17;
reg [31:0] add_b17;
wire [31:0] add_z17;
reg [31:0] sum17;

reg [31:0] add_a18;
reg [31:0] add_b18;
wire [31:0] add_z18;
reg [31:0] sum18; 

reg [31:0] add_a19;
reg [31:0] add_b19;
wire [31:0] add_z19;
reg [31:0] sum19;

reg [31:0] mul [0:3]; //temp value
reg [31:0] mul_n [0:3]; //temp value

reg [31:0] result [0:3];

//s0_stage
reg s0_valid;
reg s0_done;
reg [7:0] s0_x_scan;
reg [7:0] s0_y_scan;
reg [15:0] s0_triangle_count;
reg [31:0] s0_x_scan_fp;
reg [31:0] s0_y_scan_fp;

//s1_stage
reg s1_valid;
reg s1_done;
reg [7:0] s1_x_scan;
reg [7:0] s1_y_scan;
reg [15:0] s1_triangle_count;
reg [31:0] s1_x_scan_fp;
//reg [31:0] s1_y_scan_fp;

//s2_stage
reg s2_valid;
reg s2_done;
reg [7:0] s2_x_scan;
reg [7:0] s2_y_scan;
reg [15:0] s2_triangle_count;
//reg [31:0] s2_x_scan_fp;
//reg [31:0] s2_y_scan_fp;

//s3_stage
reg s3_valid;
reg s3_done;
reg [7:0] s3_x_scan;
reg [7:0] s3_y_scan;
reg [15:0] s3_triangle_count;
//reg [31:0] s3_x_scan_fp;
//reg [31:0] s3_y_scan_fp;

//s4_stage
reg s4_valid;
reg s4_done;
reg [7:0] s4_x_scan;
reg [7:0] s4_y_scan;
reg [15:0] s4_triangle_count;
//reg [31:0] s4_x_scan_fp;
//reg [31:0] s4_y_scan_fp;

//s5_stage
reg s5_valid;
reg s5_done;
reg [7:0] s5_x_scan;
reg [7:0] s5_y_scan;
reg [15:0] s5_triangle_count;
//reg [31:0] s5_x_scan_fp;
//reg [31:0] s5_y_scan_fp;

always @* begin
    state_n = state;
    b_box_count_n = b_box_count;

    triangle_count_n = triangle_count;

    wev = 0;
    addrv = 0;

    addri = 0;
    wei = 0;
    wdatai = 0;

    index_i_n = index_i;
    index_j_n = index_j;
    index_k_n = index_k;

    vertex_i_x_n = vertex_i_x;
    vertex_j_x_n = vertex_j_x;
    vertex_k_x_n = vertex_k_x;

    vertex_i_y_n = vertex_i_y;
    vertex_j_y_n = vertex_j_y;
    vertex_k_y_n = vertex_k_y;

    xmin_ij = 0;
    xmax_ij = 0;
    ymin_ij = 0;
    ymax_ij = 0;

    xmin_n = xmin;
    xmax_n = xmax;
    ymin_n = ymin;
    ymax_n = ymax;

    xmin_scan_n = xmin_scan;
    xmax_scan_n = xmax_scan;
    ymin_scan_n = ymin_scan;
    ymax_scan_n = ymax_scan;

    xmin_scan_temp = 0;
    ymin_scan_temp = 0;
    xmax_scan_temp = 0;
    ymax_scan_temp = 0;


    b_box_valid = 0;

    done = 0;

    case(state)
        IDLE : begin
            if (start) begin
                triangle_count_n = 0;
                state_n = B_BOX;
            end else begin
                state_n = IDLE;
            end    
        end

        B_BOX : begin
            case (b_box_count)
                0: begin //obtain index i
                    wei = 0;
                    addri = 3*triangle_count;
                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end

                1: begin //obtain index j
                    wei = 0;
                    addri = 3*triangle_count + 1;

                    index_i_n = rdatai[19:0];

                    wev = 0;
                    addrv = 3*index_i_n; // get index i's x_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end

                2: begin //obtain index k
                    wei = 0;
                    addri = 3*triangle_count + 2;

                    index_j_n = rdatai[19:0]; 

                    wev = 0;
                    addrv = 3*index_i + 1; // get index i's y_screen

                    vertex_i_x_n = rdatav; // index i's x_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end


                3: begin
                    index_k_n = rdatai[19:0];

                    wev = 0;
                    addrv = 3*index_j; // get index j's x_screen

                    vertex_i_y_n = rdatav; // index i's y_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end

                4: begin
                    wev = 0;
                    addrv = 3*index_j + 1; // get index j's y_screen

                    vertex_j_x_n = rdatav; // index j's x_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end

                5: begin
                    wev = 0;
                    addrv = 3*index_k; // get index k's x_screen

                    vertex_j_y_n = rdatav; // index j's y_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end

                6: begin
                    wev = 0;
                    addrv = 3*index_k + 1; // get index k's y_screen

                    vertex_k_x_n = rdatav; // index k's x_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;  
                end

/*
                7: begin
                    wev = 0;

                    vertex_k_y_n = rdatav; // index k's y_screen

                    b_box_count_n = b_box_count + 1;
                    state_n = B_BOX;
                end
*/
                7: begin // comparison and check bounding box available

                    vertex_k_y_n = rdatav;

                    xmin_ij = (fp32_key(vertex_i_x) < fp32_key(vertex_j_x)) ? vertex_i_x : vertex_j_x;
                    xmin_n = (fp32_key(xmin_ij) < fp32_key(vertex_k_x)) ? xmin_ij : vertex_k_x;

                    xmax_ij = (fp32_key(vertex_i_x) > fp32_key(vertex_j_x)) ? vertex_i_x : vertex_j_x;
                    xmax_n = (fp32_key(xmax_ij) > fp32_key(vertex_k_x)) ? xmax_ij : vertex_k_x;

                    ymin_ij = (fp32_key(vertex_i_y) < fp32_key(vertex_j_y)) ? vertex_i_y : vertex_j_y;
                    ymin_n = (fp32_key(ymin_ij) < fp32_key(vertex_k_y_n)) ? ymin_ij : vertex_k_y_n;

                    ymax_ij = (fp32_key(vertex_i_y) > fp32_key(vertex_j_y)) ? vertex_i_y : vertex_j_y;
                    ymax_n = (fp32_key(ymax_ij) > fp32_key(vertex_k_y_n)) ? ymax_ij : vertex_k_y_n;                

                    if((fp32_key(xmax_n) >= fp32_key(32'h00000000)) && (fp32_key(xmin_n) <= fp32_key(width_fp))
                        && (fp32_key(ymax_n) >= fp32_key(32'h00000000)) && (fp32_key(ymin_n) <= fp32_key(height_fp))) begin

                        b_box_valid = 1;
                        b_box_count_n = b_box_count + 1;
                        state_n = B_BOX;

                    end else begin
                        if (triangle_count == ntriangle - 1) begin //in the last tiangle, we find it is ouside bounding box
                            state_n = DONE;
                        end else begin
                            b_box_valid = 0;
                            b_box_count_n = 0;
                            triangle_count_n = triangle_count + 1;
                            state_n = B_BOX;
                        end
                    end

                end

                8: begin //decide bounding box
                    xmin_scan_temp = fp32_to_uint8(xmin);
                    xmax_scan_temp = fp32_to_uint8(xmax);
                    ymin_scan_temp = fp32_to_uint8(ymin);
                    ymax_scan_temp = fp32_to_uint8(ymax);

                    if (xmin_scan_temp == 0 || xmin_scan_temp == 1) begin
                        xmin_scan_n = 0;
                    end else begin
                        xmin_scan_n = xmin_scan_temp;
                    end

                    if (ymin_scan_temp == 0 || ymin_scan_temp == 1) begin
                        ymin_scan_n = 0;
                    end else begin
                        ymin_scan_n = ymin_scan_temp;
                    end              
                    
                    if (xmax_scan_temp >= width) begin
                        xmax_scan_n = width - 1;
                    end else begin
                        xmax_scan_n = xmax_scan_temp;
                    end

                    if (ymax_scan_temp >= height) begin
                        ymax_scan_n = height - 1;
                    end else begin
                        ymax_scan_n = ymax_scan_temp;
                    end

                    b_box_count_n = 0;
                    state_n = CALC;
                end

            endcase
        end

        CALC : begin 
            if (s4_done == 1) begin
                if (s4_triangle_count == ntriangle - 1) begin
                    state_n = DONE;
                end else begin
                    triangle_count_n = triangle_count + 1;
                    state_n = B_BOX;
                end
            end else begin
                state_n = CALC;
            end
        end

        DONE: begin
            done = 1;
            state_n = IDLE;
        end

    endcase
end


always @* begin

    mult_a0 = 0; mult_b0 = 0;
    mult_a1 = 0; mult_b1 = 0;
    mult_a2 = 0; mult_b2 = 0;
    mult_a3 = 0; mult_b3 = 0;
    mult_a4 = 0; mult_b4 = 0;
    mult_a5 = 0; mult_b5 = 0;
    mult_a6 = 0; mult_b6 = 0;
    mult_a7 = 0; mult_b7 = 0;
    mult_a8 = 0; mult_b8 = 0;
    mult_a9 = 0; mult_b9 = 0;
    mult_a10 = 0; mult_b10 = 0;
    mult_a11 = 0; mult_b11 = 0;

    add_a0 = 0; add_b0 = 0;
    add_a1 = 0; add_b1 = 0;
    add_a2 = 0; add_b2 = 0;
    add_a3 = 0; add_b3 = 0;
    add_a4 = 0; add_b4 = 0;
    add_a5 = 0; add_b5 = 0;
    add_a6 = 0; add_b6 = 0;
    add_a7 = 0; add_b7 = 0;
    add_a8 = 0; add_b8 = 0;
    add_a9 = 0; add_b9 = 0;
    add_a10 = 0; add_b10 = 0;
    add_a11 = 0; add_b11 = 0;
    add_a12 = 0; add_b12 = 0;
    add_a13 = 0; add_b13 = 0;
    add_a14 = 0; add_b14 = 0;
    add_a15 = 0; add_b15 = 0;
    add_a16 = 0; add_b16 = 0;
    add_a17 = 0; add_b17 = 0;
    add_a18 = 0; add_b18 = 0;
    add_a19 = 0; add_b19 = 0;

    for (i = 0; i < 4; i = i + 1) mul_n[i] = mul[i];
    for (i = 0; i < 4; i = i + 1) result[i] = 0;

    addrf = 0;
    wef = 0;
    wdataf = 0;

    //s0_state check which scan pixel
    /*
    if (s0_valid) begin

    end
    */

    if (s0_valid) begin

        //triangle ijk
        add_a0 = vertex_j_y;
        add_b0 = {~vertex_k_y[31], vertex_k_y[30:0]};

        add_a1 = vertex_k_y;
        add_b1 = {~vertex_i_y[31], vertex_i_y[30:0]};

        add_a2 = vertex_i_y;
        add_b2 = {~vertex_j_y[31], vertex_j_y[30:0]};

        //triangle ijp
        add_a3 = vertex_j_y;
        add_b3 = {~s0_y_scan_fp[31], s0_y_scan_fp[30:0]};

        add_a4 = s0_y_scan_fp;
        add_b4 = {~vertex_i_y[31], vertex_i_y[30:0]};

        add_a5 = vertex_i_y;
        add_b5 = {~vertex_j_y[31], vertex_j_y[30:0]};

        //triangle ikp
        add_a6 = vertex_k_y;
        add_b6 = {~s0_y_scan_fp[31], s0_y_scan_fp[30:0]};

        add_a7 = s0_y_scan_fp;
        add_b7 = {~vertex_j_y[31], vertex_j_y[30:0]};

        add_a8 = vertex_j_y;
        add_b8 = {~vertex_k_y[31], vertex_k_y[30:0]};

        //triangle kip
        add_a9 = vertex_i_y;
        add_b9 = {~s0_y_scan_fp[31], s0_y_scan_fp[30:0]};

        add_a10 = s0_y_scan_fp;
        add_b10 = {~vertex_k_y[31], vertex_k_y[30:0]};

        add_a11 = vertex_k_y;
        add_b11 = {~vertex_i_y[31], vertex_i_y[30:0]};       

    end

    if (s1_valid) begin

        // triangle ijk
        // xi(yj-yk)
        mult_a0 = vertex_i_x;
        mult_b0 = sum0;

        // xj(yk-yi)
        mult_a1 = vertex_j_x;
        mult_b1 = sum1;

        // xk(yi-yj)
        mult_a2 = vertex_k_x;
        mult_b2 = sum2;

        // triangle ijp
        // xi(yj-yp)
        mult_a3 = vertex_i_x;
        mult_b3 = sum3;

        // xj(yp-yi)
        mult_a4 = vertex_j_x;
        mult_b4 = sum4;

        // xp(yi-yj)
        mult_a5 = s1_x_scan_fp;
        mult_b5 = sum5;

        // triangle jkp
        // xj(yk-yp)
        mult_a6 = vertex_j_x;
        mult_b6 = sum6;

        // xk(yp-yj)
        mult_a7 = vertex_k_x;
        mult_b7 = sum7;

        // xp(yj-yk)
        mult_a8 = s1_x_scan_fp;
        mult_b8 = sum8;

        // triangle kip
        // xk(yi-yp)
        mult_a9 = vertex_k_x;
        mult_b9 = sum9;

        // xi(yp-yk)
        mult_a10 = vertex_i_x;
        mult_b10 = sum10;

        // xp(yk-yi)
        mult_a11 = s1_x_scan_fp;
        mult_b11 = sum11;

    end

    if (s2_valid) begin

        //triangle ijk
        add_a12 = product0;
        add_b12 = product1;
        mul_n[0] = product2;

        //triangle ijp
        add_a13 = product3;
        add_b13 = product4;
        mul_n[1] = product5;

        //triangle jkp
        add_a14 = product6;
        add_b14 = product7;
        mul_n[2] = product8;

        //triangle kip
        add_a15 = product9;
        add_b15 = product10;
        mul_n[3] = product11;

    end

    if (s3_valid) begin

        //triangle ijk
        add_a16 = sum12;
        add_b16 = mul[0];

        //triangle ijp
        add_a17 = sum13;
        add_b17 = mul[1];

        //triangle jkp
        add_a18 = sum14;
        add_b18 = mul[2];

        //triangle kip
        add_a19 = sum15;
        add_b19 = mul[3];

    end

    if (s4_valid) begin
        result[0] = {~sum16[31], sum16[30:0]};
        result[1] = {~sum17[31], sum17[30:0]};
        result[2] = {~sum18[31], sum18[30:0]};
        result[3] = {~sum19[31], sum19[30:0]};

        //coverage test
        if ((result[0][31] == 0 && result[0][30:0] != 0 && 
            (result[1][31] == 0 || (result[1][31] == 1 && result[1][30:0] == 0)) && 
            (result[2][31] == 0 || (result[2][31] == 1 && result[2][30:0] == 0)) && 
            (result[3][31] == 0 || (result[3][31] == 1 && result[3][30:0] == 0))) || 
            (result[0][31] == 1 && result[0][30:0] != 0 && 
            (result[1][31] == 1 || (result[1][31] == 0 && result[1][30:0] == 0)) && 
            (result[2][31] == 1 || (result[2][31] == 0 && result[2][30:0] == 0)) && 
            (result[3][31] == 1 || (result[3][31] == 0 && result[3][30:0] == 0)))
            ) begin
            wef = 1;
            addrf = 9'd256*s4_y_scan + s4_x_scan;
            wdataf = 32'h000080FF;
        end

    end
end

/*
function automatic [31:0] fp32_key; //unsigned comparator
    input [31:0] a;
    begin
        if (a == 32'h80000000) begin
            fp32_key = 32'h00000000;
        end else begin
            fp32_key = a[31] ? ~a : (a ^ 32'h80000000); // be careful about NaN and signed zero
        end
    end
endfunction
*/


function automatic [31:0] fp32_key;
    input [31:0] a;
    begin
        if (a[30:0] == 31'd0) begin
            fp32_key = 32'h00000000;
        end
        else begin
            fp32_key = a[31] ? ~a : (a ^ 32'h80000000);
        end
    end
endfunction


function automatic [7:0] fp32_to_uint8;
    input [31:0] fp;

    reg [7:0]  exp;
    reg [23:0] mant; 
    reg [8:0] shift;
    reg [23:0] mant_after_shift;

    begin
        exp  = fp[30:23];
        mant = {1'b1, fp[22:0]}; // mantisa = 23bit

        if (fp[31]) begin
            // Negative value -> 0
            fp32_to_uint8 = 8'd0;
        end
        else if (exp < 8'd127) begin
            // 0 <= fp < 1
            fp32_to_uint8 = 8'd0;
        end
        else if (exp >= 8'd135) begin
            // fp >= 256 -> 255
            fp32_to_uint8 = 8'd255;
        end
        else begin
            // 1 <= fp < 256
            shift = 9'd150 - {1'b0, exp};
            mant_after_shift = mant >> shift;
            fp32_to_uint8 = mant_after_shift[7:0];
        end
    end
endfunction


always @(posedge clk or negedge rstn) begin
    if (~rstn) begin
        state <= IDLE;

        b_box_count <= 0;
        triangle_count <= 0;

        index_i <= 0;
        index_j <= 0;
        index_k <= 0;

        vertex_i_x <= 0;
        vertex_j_x <= 0;
        vertex_k_x <= 0;
        vertex_i_y <= 0;
        vertex_j_y <= 0;
        vertex_k_y <= 0;
        
        xmin <= 0;
        xmax <= 0;
        ymin <= 0;
        ymax <= 0;

        xmin_scan <= 0;
        xmax_scan <= 0;
        ymin_scan <= 0;
        ymax_scan <= 0;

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
        sum11 <= 32'b0;
        sum12 <= 32'b0;
        sum13 <= 32'b0;
        sum14 <= 32'b0;
        sum15 <= 32'b0;
        sum16 <= 32'b0;
        sum17 <= 32'b0;
        sum18 <= 32'b0;
        sum19 <= 32'b0;

        for (i = 0; i < 4; i = i + 1) mul[i] <= 0;


        s0_valid <= 0;
        s0_done <= 0;
        s0_x_scan <= 0;
        s0_y_scan <= 0;
        s0_triangle_count <= 0;
        //s0_x_scan_fp <= 0;
        //s0_y_scan_fp <= 0;

        s1_valid <= 0;
        s1_done <= 0;
        s1_x_scan <= 0;
        s1_y_scan <= 0;
        s1_triangle_count <= 0;
        s1_x_scan_fp <= 0;
        //s1_y_scan_fp <= 0;

        s2_valid <= 0;
        s2_done <= 0;
        s2_x_scan <= 0;
        s2_y_scan <= 0;
        s2_triangle_count <= 0;
        //s2_x_scan_fp <= 0;
        //s2_y_scan_fp <= 0;

        s3_valid <= 0;
        s3_done <= 0;
        s3_x_scan <= 0;
        s3_y_scan <= 0;
        s3_triangle_count <= 0;
        //s3_x_scan_fp <= 0;
        //s3_y_scan_fp <= 0;

        s4_valid <= 0;
        s4_done <= 0;
        s4_x_scan <= 0;
        s4_y_scan <= 0;
        s4_triangle_count <= 0;
        //s4_x_scan_fp <= 0;
        //s4_y_scan_fp <= 0;

        //s5_valid <= 0;
        //s5_done <= 0;
        //s5_x_scan <= 0;
        //s5_y_scan <= 0;
        //s5_triangle_count <= 0;
        //s5_x_scan_fp <= 0;
        //s5_y_scan_fp <= 0;

    end else begin


        state <= state_n;

        b_box_count <= b_box_count_n;
        triangle_count <= triangle_count_n;

        index_i <= index_i_n;
        index_j <= index_j_n;
        index_k <= index_k_n;

        vertex_i_x <= vertex_i_x_n;
        vertex_j_x <= vertex_j_x_n;
        vertex_k_x <= vertex_k_x_n;
        vertex_i_y <= vertex_i_y_n;
        vertex_j_y <= vertex_j_y_n;
        vertex_k_y <= vertex_k_y_n;

        xmin <= xmin_n;
        xmax <= xmax_n;
        ymin <= ymin_n;
        ymax <= ymax_n;

        xmin_scan <= xmin_scan_n;
        xmax_scan <= xmax_scan_n;
        ymin_scan <= ymin_scan_n;
        ymax_scan <= ymax_scan_n;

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
        sum11 <= add_z11;
        sum12 <= add_z12;
        sum13 <= add_z13;
        sum14 <= add_z14;
        sum15 <= add_z15;
        sum16 <= add_z16;
        sum17 <= add_z17;
        sum18 <= add_z18;
        sum19 <= add_z19;

        for (i = 0; i < 4; i = i + 1) mul[i] <= mul_n[i];

        if (state == B_BOX && b_box_count == 8) begin
            s0_valid <= 1; 
            s0_x_scan <= xmin_scan_n;
            s0_y_scan <= ymin_scan_n;
            s0_triangle_count <= triangle_count;
        end else if (state == CALC) begin
            if (s0_y_scan < ymax_scan) begin
                if (s0_x_scan < xmax_scan) begin
                    s0_valid <= 1;
                    s0_x_scan <= s0_x_scan + 1;
                    s0_y_scan <= s0_y_scan;
                    s0_triangle_count <= s0_triangle_count;
                end else begin
                    s0_valid <= 1;
                    s0_x_scan <= xmin_scan;
                    s0_y_scan <= s0_y_scan + 1;
                    s0_triangle_count <= s0_triangle_count;
                end
            end else begin
                if (s0_x_scan < xmax_scan) begin
                    s0_valid <= 1;
                    s0_x_scan <= s0_x_scan + 1;
                    s0_y_scan <= s0_y_scan;
                    s0_triangle_count <= s0_triangle_count;
                end else begin
                    s0_valid <= 0;
                    s0_done <= 1;
                    s0_triangle_count <= s0_triangle_count;
                end
            end
        end else begin
            s0_valid <= 0;
            s0_done <= 0;
        end

        s1_valid <= s0_valid;
        s1_done <= s0_done;
        s1_x_scan <= s0_x_scan;
        s1_y_scan <= s0_y_scan;
        s1_x_scan_fp <= s0_x_scan_fp;
        //s1_y_scan_fp <= s0_y_scan_fp;
        s1_triangle_count <= s0_triangle_count;

        s2_valid <= s1_valid;
        s2_done <= s1_done;
        s2_x_scan <= s1_x_scan;
        s2_y_scan <= s1_y_scan;
        //s2_x_scan_fp <= s1_x_scan_fp;
        //s2_y_scan_fp <= s1_y_scan_fp;
        s2_triangle_count <= s1_triangle_count;

        s3_valid <= s2_valid;
        s3_done <= s2_done;
        s3_x_scan <= s2_x_scan;
        s3_y_scan <= s2_y_scan;
        //s3_x_scan_fp <= s2_x_scan_fp;
        //s3_y_scan_fp <= s2_y_scan_fp;
        s3_triangle_count <= s2_triangle_count;

        s4_valid <= s3_valid;
        s4_done <= s3_done;
        s4_x_scan <= s3_x_scan;
        s4_y_scan <= s3_y_scan;
        //s4_x_scan_fp <= s3_x_scan_fp;
        //s4_y_scan_fp <= s3_y_scan_fp;
        s4_triangle_count <= s3_triangle_count;

        //s5_valid <= s4_valid;
        //s5_done <= s4_done;
        //s5_x_scan <= s4_x_scan;
        //s5_y_scan <= s4_y_scan;
        //s5_x_scan_fp <= s4_x_scan_fp;
        //s5_y_scan_fp <= s4_y_scan_fp;
        //s5_triangle_count <= s4_triangle_count;

    end
end

uint8_to_fp32 U_UNIT8_TO_FP32_RASTERIZE_0 (
    .a(width),
    .z(width_fp)
);

uint8_to_fp32 U_UNIT8_TO_FP32_RASTERIZE_1 (
    .a(height),
    .z(height_fp)
);

fp_mult U_FP_MULT_RASTERIZE_0 (
    .a(mult_a0),
    .b(mult_b0),
    .z(mult_z0)
);

fp_mult U_FP_MULT_RASTERIZE_1 (
    .a(mult_a1),
    .b(mult_b1),
    .z(mult_z1)
);

fp_mult U_FP_MULT_RASTERIZE_2 (
    .a(mult_a2),
    .b(mult_b2),
    .z(mult_z2)
);

fp_mult U_FP_MULT_RASTERIZE_3 (
    .a(mult_a3),
    .b(mult_b3),
    .z(mult_z3)
);

fp_mult U_FP_MULT_RASTERIZE_4 (
    .a(mult_a4),
    .b(mult_b4),
    .z(mult_z4)
);

fp_mult U_FP_MULT_RASTERIZE_5 (
    .a(mult_a5),
    .b(mult_b5),
    .z(mult_z5)
);

fp_mult U_FP_MULT_RASTERIZE_6 (
    .a(mult_a6),
    .b(mult_b6),
    .z(mult_z6)
);

fp_mult U_FP_MULT_RASTERIZE_7 (
    .a(mult_a7),
    .b(mult_b7),
    .z(mult_z7)
);

fp_mult U_FP_MULT_RASTERIZE_8 (
    .a(mult_a8),
    .b(mult_b8),
    .z(mult_z8)
);

fp_mult U_FP_MULT_RASTERIZE_9 (
    .a(mult_a9),
    .b(mult_b9),
    .z(mult_z9)
);

fp_mult U_FP_MULT_RASTERIZE_10 (
    .a(mult_a10),
    .b(mult_b10),
    .z(mult_z10)
);

fp_mult U_FP_MULT_RASTERIZE_11 (
    .a(mult_a11),
    .b(mult_b11),
    .z(mult_z11)
);

fp_add U_FP_ADD_RASTERIZE_0 (
    .a(add_a0),
    .b(add_b0),
    .z(add_z0)
);

fp_add U_FP_ADD_RASTERIZE_1 (
    .a(add_a1),
    .b(add_b1),
    .z(add_z1)
);

fp_add U_FP_ADD_RASTERIZE_2 (
    .a(add_a2),
    .b(add_b2),
    .z(add_z2)
);

fp_add U_FP_ADD_RASTERIZE_3 (
    .a(add_a3),
    .b(add_b3),
    .z(add_z3)
);

fp_add U_FP_ADD_RASTERIZE_4 (
    .a(add_a4),
    .b(add_b4),
    .z(add_z4)
);

fp_add U_FP_ADD_RASTERIZE_5 (
    .a(add_a5),
    .b(add_b5),
    .z(add_z5)
);

fp_add U_FP_ADD_RASTERIZE_6 (
    .a(add_a6),
    .b(add_b6),
    .z(add_z6)
);

fp_add U_FP_ADD_RASTERIZE_7 (
    .a(add_a7),
    .b(add_b7),
    .z(add_z7)
);

fp_add U_FP_ADD_RASTERIZE_8 (
    .a(add_a8),
    .b(add_b8),
    .z(add_z8)
);

fp_add U_FP_ADD_RASTERIZE_9 (
    .a(add_a9),
    .b(add_b9),
    .z(add_z9)
);

fp_add U_FP_ADD_RASTERIZE_10 (
    .a(add_a10),
    .b(add_b10),
    .z(add_z10)
);

fp_add U_FP_ADD_RASTERIZE_11 (
    .a(add_a11),
    .b(add_b11),
    .z(add_z11)
);

fp_add U_FP_ADD_RASTERIZE_12 (
    .a(add_a12),
    .b(add_b12),
    .z(add_z12)
);

fp_add U_FP_ADD_RASTERIZE_13 (
    .a(add_a13),
    .b(add_b13),
    .z(add_z13)
);

fp_add U_FP_ADD_RASTERIZE_14 (
    .a(add_a14),
    .b(add_b14),
    .z(add_z14)
);

fp_add U_FP_ADD_RASTERIZE_15 (
    .a(add_a15),
    .b(add_b15),
    .z(add_z15)
);

fp_add U_FP_ADD_RASTERIZE_16 (
    .a(add_a16),
    .b(add_b16),
    .z(add_z16)
);

fp_add U_FP_ADD_RASTERIZE_17 (
    .a(add_a17),
    .b(add_b17),
    .z(add_z17)
);

fp_add U_FP_ADD_RASTERIZE_18 (
    .a(add_a18),
    .b(add_b18),
    .z(add_z18)
);

fp_add U_FP_ADD_RASTERIZE_19 (
    .a(add_a19),
    .b(add_b19),
    .z(add_z19)
);

// LUT: integer s0_x_scan (0~255) + 0.5 -> IEEE-754 FP32

always @* begin
    case (s0_x_scan)
        8'd0  : s0_x_scan_fp = 32'h3F000000; // 0.5
        8'd1  : s0_x_scan_fp = 32'h3FC00000; // 1.5
        8'd2  : s0_x_scan_fp = 32'h40200000; // 2.5
        8'd3  : s0_x_scan_fp = 32'h40600000; // 3.5
        8'd4  : s0_x_scan_fp = 32'h40900000; // 4.5
        8'd5  : s0_x_scan_fp = 32'h40B00000; // 5.5
        8'd6  : s0_x_scan_fp = 32'h40D00000; // 6.5
        8'd7  : s0_x_scan_fp = 32'h40F00000; // 7.5
        8'd8  : s0_x_scan_fp = 32'h41080000; // 8.5
        8'd9  : s0_x_scan_fp = 32'h41180000; // 9.5
        8'd10 : s0_x_scan_fp = 32'h41280000; // 10.5
        8'd11 : s0_x_scan_fp = 32'h41380000; // 11.5
        8'd12 : s0_x_scan_fp = 32'h41480000; // 12.5
        8'd13 : s0_x_scan_fp = 32'h41580000; // 13.5
        8'd14 : s0_x_scan_fp = 32'h41680000; // 14.5
        8'd15 : s0_x_scan_fp = 32'h41780000; // 15.5
        8'd16 : s0_x_scan_fp = 32'h41840000; // 16.5
        8'd17 : s0_x_scan_fp = 32'h418C0000; // 17.5
        8'd18 : s0_x_scan_fp = 32'h41940000; // 18.5
        8'd19 : s0_x_scan_fp = 32'h419C0000; // 19.5
        8'd20 : s0_x_scan_fp = 32'h41A40000; // 20.5
        8'd21 : s0_x_scan_fp = 32'h41AC0000; // 21.5
        8'd22 : s0_x_scan_fp = 32'h41B40000; // 22.5
        8'd23 : s0_x_scan_fp = 32'h41BC0000; // 23.5
        8'd24 : s0_x_scan_fp = 32'h41C40000; // 24.5
        8'd25 : s0_x_scan_fp = 32'h41CC0000; // 25.5
        8'd26 : s0_x_scan_fp = 32'h41D40000; // 26.5
        8'd27 : s0_x_scan_fp = 32'h41DC0000; // 27.5
        8'd28 : s0_x_scan_fp = 32'h41E40000; // 28.5
        8'd29 : s0_x_scan_fp = 32'h41EC0000; // 29.5
        8'd30 : s0_x_scan_fp = 32'h41F40000; // 30.5
        8'd31 : s0_x_scan_fp = 32'h41FC0000; // 31.5
        8'd32 : s0_x_scan_fp = 32'h42020000; // 32.5
        8'd33 : s0_x_scan_fp = 32'h42060000; // 33.5
        8'd34 : s0_x_scan_fp = 32'h420A0000; // 34.5
        8'd35 : s0_x_scan_fp = 32'h420E0000; // 35.5
        8'd36 : s0_x_scan_fp = 32'h42120000; // 36.5
        8'd37 : s0_x_scan_fp = 32'h42160000; // 37.5
        8'd38 : s0_x_scan_fp = 32'h421A0000; // 38.5
        8'd39 : s0_x_scan_fp = 32'h421E0000; // 39.5
        8'd40 : s0_x_scan_fp = 32'h42220000; // 40.5
        8'd41 : s0_x_scan_fp = 32'h42260000; // 41.5
        8'd42 : s0_x_scan_fp = 32'h422A0000; // 42.5
        8'd43 : s0_x_scan_fp = 32'h422E0000; // 43.5
        8'd44 : s0_x_scan_fp = 32'h42320000; // 44.5
        8'd45 : s0_x_scan_fp = 32'h42360000; // 45.5
        8'd46 : s0_x_scan_fp = 32'h423A0000; // 46.5
        8'd47 : s0_x_scan_fp = 32'h423E0000; // 47.5
        8'd48 : s0_x_scan_fp = 32'h42420000; // 48.5
        8'd49 : s0_x_scan_fp = 32'h42460000; // 49.5
        8'd50 : s0_x_scan_fp = 32'h424A0000; // 50.5
        8'd51 : s0_x_scan_fp = 32'h424E0000; // 51.5
        8'd52 : s0_x_scan_fp = 32'h42520000; // 52.5
        8'd53 : s0_x_scan_fp = 32'h42560000; // 53.5
        8'd54 : s0_x_scan_fp = 32'h425A0000; // 54.5
        8'd55 : s0_x_scan_fp = 32'h425E0000; // 55.5
        8'd56 : s0_x_scan_fp = 32'h42620000; // 56.5
        8'd57 : s0_x_scan_fp = 32'h42660000; // 57.5
        8'd58 : s0_x_scan_fp = 32'h426A0000; // 58.5
        8'd59 : s0_x_scan_fp = 32'h426E0000; // 59.5
        8'd60 : s0_x_scan_fp = 32'h42720000; // 60.5
        8'd61 : s0_x_scan_fp = 32'h42760000; // 61.5
        8'd62 : s0_x_scan_fp = 32'h427A0000; // 62.5
        8'd63 : s0_x_scan_fp = 32'h427E0000; // 63.5
        8'd64 : s0_x_scan_fp = 32'h42810000; // 64.5
        8'd65 : s0_x_scan_fp = 32'h42830000; // 65.5
        8'd66 : s0_x_scan_fp = 32'h42850000; // 66.5
        8'd67 : s0_x_scan_fp = 32'h42870000; // 67.5
        8'd68 : s0_x_scan_fp = 32'h42890000; // 68.5
        8'd69 : s0_x_scan_fp = 32'h428B0000; // 69.5
        8'd70 : s0_x_scan_fp = 32'h428D0000; // 70.5
        8'd71 : s0_x_scan_fp = 32'h428F0000; // 71.5
        8'd72 : s0_x_scan_fp = 32'h42910000; // 72.5
        8'd73 : s0_x_scan_fp = 32'h42930000; // 73.5
        8'd74 : s0_x_scan_fp = 32'h42950000; // 74.5
        8'd75 : s0_x_scan_fp = 32'h42970000; // 75.5
        8'd76 : s0_x_scan_fp = 32'h42990000; // 76.5
        8'd77 : s0_x_scan_fp = 32'h429B0000; // 77.5
        8'd78 : s0_x_scan_fp = 32'h429D0000; // 78.5
        8'd79 : s0_x_scan_fp = 32'h429F0000; // 79.5
        8'd80 : s0_x_scan_fp = 32'h42A10000; // 80.5
        8'd81 : s0_x_scan_fp = 32'h42A30000; // 81.5
        8'd82 : s0_x_scan_fp = 32'h42A50000; // 82.5
        8'd83 : s0_x_scan_fp = 32'h42A70000; // 83.5
        8'd84 : s0_x_scan_fp = 32'h42A90000; // 84.5
        8'd85 : s0_x_scan_fp = 32'h42AB0000; // 85.5
        8'd86 : s0_x_scan_fp = 32'h42AD0000; // 86.5
        8'd87 : s0_x_scan_fp = 32'h42AF0000; // 87.5
        8'd88 : s0_x_scan_fp = 32'h42B10000; // 88.5
        8'd89 : s0_x_scan_fp = 32'h42B30000; // 89.5
        8'd90 : s0_x_scan_fp = 32'h42B50000; // 90.5
        8'd91 : s0_x_scan_fp = 32'h42B70000; // 91.5
        8'd92 : s0_x_scan_fp = 32'h42B90000; // 92.5
        8'd93 : s0_x_scan_fp = 32'h42BB0000; // 93.5
        8'd94 : s0_x_scan_fp = 32'h42BD0000; // 94.5
        8'd95 : s0_x_scan_fp = 32'h42BF0000; // 95.5
        8'd96 : s0_x_scan_fp = 32'h42C10000; // 96.5
        8'd97 : s0_x_scan_fp = 32'h42C30000; // 97.5
        8'd98 : s0_x_scan_fp = 32'h42C50000; // 98.5
        8'd99 : s0_x_scan_fp = 32'h42C70000; // 99.5
        8'd100: s0_x_scan_fp = 32'h42C90000; // 100.5
        8'd101: s0_x_scan_fp = 32'h42CB0000; // 101.5
        8'd102: s0_x_scan_fp = 32'h42CD0000; // 102.5
        8'd103: s0_x_scan_fp = 32'h42CF0000; // 103.5
        8'd104: s0_x_scan_fp = 32'h42D10000; // 104.5
        8'd105: s0_x_scan_fp = 32'h42D30000; // 105.5
        8'd106: s0_x_scan_fp = 32'h42D50000; // 106.5
        8'd107: s0_x_scan_fp = 32'h42D70000; // 107.5
        8'd108: s0_x_scan_fp = 32'h42D90000; // 108.5
        8'd109: s0_x_scan_fp = 32'h42DB0000; // 109.5
        8'd110: s0_x_scan_fp = 32'h42DD0000; // 110.5
        8'd111: s0_x_scan_fp = 32'h42DF0000; // 111.5
        8'd112: s0_x_scan_fp = 32'h42E10000; // 112.5
        8'd113: s0_x_scan_fp = 32'h42E30000; // 113.5
        8'd114: s0_x_scan_fp = 32'h42E50000; // 114.5
        8'd115: s0_x_scan_fp = 32'h42E70000; // 115.5
        8'd116: s0_x_scan_fp = 32'h42E90000; // 116.5
        8'd117: s0_x_scan_fp = 32'h42EB0000; // 117.5
        8'd118: s0_x_scan_fp = 32'h42ED0000; // 118.5
        8'd119: s0_x_scan_fp = 32'h42EF0000; // 119.5
        8'd120: s0_x_scan_fp = 32'h42F10000; // 120.5
        8'd121: s0_x_scan_fp = 32'h42F30000; // 121.5
        8'd122: s0_x_scan_fp = 32'h42F50000; // 122.5
        8'd123: s0_x_scan_fp = 32'h42F70000; // 123.5
        8'd124: s0_x_scan_fp = 32'h42F90000; // 124.5
        8'd125: s0_x_scan_fp = 32'h42FB0000; // 125.5
        8'd126: s0_x_scan_fp = 32'h42FD0000; // 126.5
        8'd127: s0_x_scan_fp = 32'h42FF0000; // 127.5
        8'd128: s0_x_scan_fp = 32'h43008000; // 128.5
        8'd129: s0_x_scan_fp = 32'h43018000; // 129.5
        8'd130: s0_x_scan_fp = 32'h43028000; // 130.5
        8'd131: s0_x_scan_fp = 32'h43038000; // 131.5
        8'd132: s0_x_scan_fp = 32'h43048000; // 132.5
        8'd133: s0_x_scan_fp = 32'h43058000; // 133.5
        8'd134: s0_x_scan_fp = 32'h43068000; // 134.5
        8'd135: s0_x_scan_fp = 32'h43078000; // 135.5
        8'd136: s0_x_scan_fp = 32'h43088000; // 136.5
        8'd137: s0_x_scan_fp = 32'h43098000; // 137.5
        8'd138: s0_x_scan_fp = 32'h430A8000; // 138.5
        8'd139: s0_x_scan_fp = 32'h430B8000; // 139.5
        8'd140: s0_x_scan_fp = 32'h430C8000; // 140.5
        8'd141: s0_x_scan_fp = 32'h430D8000; // 141.5
        8'd142: s0_x_scan_fp = 32'h430E8000; // 142.5
        8'd143: s0_x_scan_fp = 32'h430F8000; // 143.5
        8'd144: s0_x_scan_fp = 32'h43108000; // 144.5
        8'd145: s0_x_scan_fp = 32'h43118000; // 145.5
        8'd146: s0_x_scan_fp = 32'h43128000; // 146.5
        8'd147: s0_x_scan_fp = 32'h43138000; // 147.5
        8'd148: s0_x_scan_fp = 32'h43148000; // 148.5
        8'd149: s0_x_scan_fp = 32'h43158000; // 149.5
        8'd150: s0_x_scan_fp = 32'h43168000; // 150.5
        8'd151: s0_x_scan_fp = 32'h43178000; // 151.5
        8'd152: s0_x_scan_fp = 32'h43188000; // 152.5
        8'd153: s0_x_scan_fp = 32'h43198000; // 153.5
        8'd154: s0_x_scan_fp = 32'h431A8000; // 154.5
        8'd155: s0_x_scan_fp = 32'h431B8000; // 155.5
        8'd156: s0_x_scan_fp = 32'h431C8000; // 156.5
        8'd157: s0_x_scan_fp = 32'h431D8000; // 157.5
        8'd158: s0_x_scan_fp = 32'h431E8000; // 158.5
        8'd159: s0_x_scan_fp = 32'h431F8000; // 159.5
        8'd160: s0_x_scan_fp = 32'h43208000; // 160.5
        8'd161: s0_x_scan_fp = 32'h43218000; // 161.5
        8'd162: s0_x_scan_fp = 32'h43228000; // 162.5
        8'd163: s0_x_scan_fp = 32'h43238000; // 163.5
        8'd164: s0_x_scan_fp = 32'h43248000; // 164.5
        8'd165: s0_x_scan_fp = 32'h43258000; // 165.5
        8'd166: s0_x_scan_fp = 32'h43268000; // 166.5
        8'd167: s0_x_scan_fp = 32'h43278000; // 167.5
        8'd168: s0_x_scan_fp = 32'h43288000; // 168.5
        8'd169: s0_x_scan_fp = 32'h43298000; // 169.5
        8'd170: s0_x_scan_fp = 32'h432A8000; // 170.5
        8'd171: s0_x_scan_fp = 32'h432B8000; // 171.5
        8'd172: s0_x_scan_fp = 32'h432C8000; // 172.5
        8'd173: s0_x_scan_fp = 32'h432D8000; // 173.5
        8'd174: s0_x_scan_fp = 32'h432E8000; // 174.5
        8'd175: s0_x_scan_fp = 32'h432F8000; // 175.5
        8'd176: s0_x_scan_fp = 32'h43308000; // 176.5
        8'd177: s0_x_scan_fp = 32'h43318000; // 177.5
        8'd178: s0_x_scan_fp = 32'h43328000; // 178.5
        8'd179: s0_x_scan_fp = 32'h43338000; // 179.5
        8'd180: s0_x_scan_fp = 32'h43348000; // 180.5
        8'd181: s0_x_scan_fp = 32'h43358000; // 181.5
        8'd182: s0_x_scan_fp = 32'h43368000; // 182.5
        8'd183: s0_x_scan_fp = 32'h43378000; // 183.5
        8'd184: s0_x_scan_fp = 32'h43388000; // 184.5
        8'd185: s0_x_scan_fp = 32'h43398000; // 185.5
        8'd186: s0_x_scan_fp = 32'h433A8000; // 186.5
        8'd187: s0_x_scan_fp = 32'h433B8000; // 187.5
        8'd188: s0_x_scan_fp = 32'h433C8000; // 188.5
        8'd189: s0_x_scan_fp = 32'h433D8000; // 189.5
        8'd190: s0_x_scan_fp = 32'h433E8000; // 190.5
        8'd191: s0_x_scan_fp = 32'h433F8000; // 191.5
        8'd192: s0_x_scan_fp = 32'h43408000; // 192.5
        8'd193: s0_x_scan_fp = 32'h43418000; // 193.5
        8'd194: s0_x_scan_fp = 32'h43428000; // 194.5
        8'd195: s0_x_scan_fp = 32'h43438000; // 195.5
        8'd196: s0_x_scan_fp = 32'h43448000; // 196.5
        8'd197: s0_x_scan_fp = 32'h43458000; // 197.5
        8'd198: s0_x_scan_fp = 32'h43468000; // 198.5
        8'd199: s0_x_scan_fp = 32'h43478000; // 199.5
        8'd200: s0_x_scan_fp = 32'h43488000; // 200.5
        8'd201: s0_x_scan_fp = 32'h43498000; // 201.5
        8'd202: s0_x_scan_fp = 32'h434A8000; // 202.5
        8'd203: s0_x_scan_fp = 32'h434B8000; // 203.5
        8'd204: s0_x_scan_fp = 32'h434C8000; // 204.5
        8'd205: s0_x_scan_fp = 32'h434D8000; // 205.5
        8'd206: s0_x_scan_fp = 32'h434E8000; // 206.5
        8'd207: s0_x_scan_fp = 32'h434F8000; // 207.5
        8'd208: s0_x_scan_fp = 32'h43508000; // 208.5
        8'd209: s0_x_scan_fp = 32'h43518000; // 209.5
        8'd210: s0_x_scan_fp = 32'h43528000; // 210.5
        8'd211: s0_x_scan_fp = 32'h43538000; // 211.5
        8'd212: s0_x_scan_fp = 32'h43548000; // 212.5
        8'd213: s0_x_scan_fp = 32'h43558000; // 213.5
        8'd214: s0_x_scan_fp = 32'h43568000; // 214.5
        8'd215: s0_x_scan_fp = 32'h43578000; // 215.5
        8'd216: s0_x_scan_fp = 32'h43588000; // 216.5
        8'd217: s0_x_scan_fp = 32'h43598000; // 217.5
        8'd218: s0_x_scan_fp = 32'h435A8000; // 218.5
        8'd219: s0_x_scan_fp = 32'h435B8000; // 219.5
        8'd220: s0_x_scan_fp = 32'h435C8000; // 220.5
        8'd221: s0_x_scan_fp = 32'h435D8000; // 221.5
        8'd222: s0_x_scan_fp = 32'h435E8000; // 222.5
        8'd223: s0_x_scan_fp = 32'h435F8000; // 223.5
        8'd224: s0_x_scan_fp = 32'h43608000; // 224.5
        8'd225: s0_x_scan_fp = 32'h43618000; // 225.5
        8'd226: s0_x_scan_fp = 32'h43628000; // 226.5
        8'd227: s0_x_scan_fp = 32'h43638000; // 227.5
        8'd228: s0_x_scan_fp = 32'h43648000; // 228.5
        8'd229: s0_x_scan_fp = 32'h43658000; // 229.5
        8'd230: s0_x_scan_fp = 32'h43668000; // 230.5
        8'd231: s0_x_scan_fp = 32'h43678000; // 231.5
        8'd232: s0_x_scan_fp = 32'h43688000; // 232.5
        8'd233: s0_x_scan_fp = 32'h43698000; // 233.5
        8'd234: s0_x_scan_fp = 32'h436A8000; // 234.5
        8'd235: s0_x_scan_fp = 32'h436B8000; // 235.5
        8'd236: s0_x_scan_fp = 32'h436C8000; // 236.5
        8'd237: s0_x_scan_fp = 32'h436D8000; // 237.5
        8'd238: s0_x_scan_fp = 32'h436E8000; // 238.5
        8'd239: s0_x_scan_fp = 32'h436F8000; // 239.5
        8'd240: s0_x_scan_fp = 32'h43708000; // 240.5
        8'd241: s0_x_scan_fp = 32'h43718000; // 241.5
        8'd242: s0_x_scan_fp = 32'h43728000; // 242.5
        8'd243: s0_x_scan_fp = 32'h43738000; // 243.5
        8'd244: s0_x_scan_fp = 32'h43748000; // 244.5
        8'd245: s0_x_scan_fp = 32'h43758000; // 245.5
        8'd246: s0_x_scan_fp = 32'h43768000; // 246.5
        8'd247: s0_x_scan_fp = 32'h43778000; // 247.5
        8'd248: s0_x_scan_fp = 32'h43788000; // 248.5
        8'd249: s0_x_scan_fp = 32'h43798000; // 249.5
        8'd250: s0_x_scan_fp = 32'h437A8000; // 250.5
        8'd251: s0_x_scan_fp = 32'h437B8000; // 251.5
        8'd252: s0_x_scan_fp = 32'h437C8000; // 252.5
        8'd253: s0_x_scan_fp = 32'h437D8000; // 253.5
        8'd254: s0_x_scan_fp = 32'h437E8000; // 254.5
        8'd255: s0_x_scan_fp = 32'h437F8000; // 255.5
        default: s0_x_scan_fp = 32'h3F000000;
    endcase
end

always @* begin
    case (s0_y_scan)
        8'd0  : s0_y_scan_fp = 32'h3F000000; // 0.5
        8'd1  : s0_y_scan_fp = 32'h3FC00000; // 1.5
        8'd2  : s0_y_scan_fp = 32'h40200000; // 2.5
        8'd3  : s0_y_scan_fp = 32'h40600000; // 3.5
        8'd4  : s0_y_scan_fp = 32'h40900000; // 4.5
        8'd5  : s0_y_scan_fp = 32'h40B00000; // 5.5
        8'd6  : s0_y_scan_fp = 32'h40D00000; // 6.5
        8'd7  : s0_y_scan_fp = 32'h40F00000; // 7.5
        8'd8  : s0_y_scan_fp = 32'h41080000; // 8.5
        8'd9  : s0_y_scan_fp = 32'h41180000; // 9.5
        8'd10 : s0_y_scan_fp = 32'h41280000; // 10.5
        8'd11 : s0_y_scan_fp = 32'h41380000; // 11.5
        8'd12 : s0_y_scan_fp = 32'h41480000; // 12.5
        8'd13 : s0_y_scan_fp = 32'h41580000; // 13.5
        8'd14 : s0_y_scan_fp = 32'h41680000; // 14.5
        8'd15 : s0_y_scan_fp = 32'h41780000; // 15.5
        8'd16 : s0_y_scan_fp = 32'h41840000; // 16.5
        8'd17 : s0_y_scan_fp = 32'h418C0000; // 17.5
        8'd18 : s0_y_scan_fp = 32'h41940000; // 18.5
        8'd19 : s0_y_scan_fp = 32'h419C0000; // 19.5
        8'd20 : s0_y_scan_fp = 32'h41A40000; // 20.5
        8'd21 : s0_y_scan_fp = 32'h41AC0000; // 21.5
        8'd22 : s0_y_scan_fp = 32'h41B40000; // 22.5
        8'd23 : s0_y_scan_fp = 32'h41BC0000; // 23.5
        8'd24 : s0_y_scan_fp = 32'h41C40000; // 24.5
        8'd25 : s0_y_scan_fp = 32'h41CC0000; // 25.5
        8'd26 : s0_y_scan_fp = 32'h41D40000; // 26.5
        8'd27 : s0_y_scan_fp = 32'h41DC0000; // 27.5
        8'd28 : s0_y_scan_fp = 32'h41E40000; // 28.5
        8'd29 : s0_y_scan_fp = 32'h41EC0000; // 29.5
        8'd30 : s0_y_scan_fp = 32'h41F40000; // 30.5
        8'd31 : s0_y_scan_fp = 32'h41FC0000; // 31.5
        8'd32 : s0_y_scan_fp = 32'h42020000; // 32.5
        8'd33 : s0_y_scan_fp = 32'h42060000; // 33.5
        8'd34 : s0_y_scan_fp = 32'h420A0000; // 34.5
        8'd35 : s0_y_scan_fp = 32'h420E0000; // 35.5
        8'd36 : s0_y_scan_fp = 32'h42120000; // 36.5
        8'd37 : s0_y_scan_fp = 32'h42160000; // 37.5
        8'd38 : s0_y_scan_fp = 32'h421A0000; // 38.5
        8'd39 : s0_y_scan_fp = 32'h421E0000; // 39.5
        8'd40 : s0_y_scan_fp = 32'h42220000; // 40.5
        8'd41 : s0_y_scan_fp = 32'h42260000; // 41.5
        8'd42 : s0_y_scan_fp = 32'h422A0000; // 42.5
        8'd43 : s0_y_scan_fp = 32'h422E0000; // 43.5
        8'd44 : s0_y_scan_fp = 32'h42320000; // 44.5
        8'd45 : s0_y_scan_fp = 32'h42360000; // 45.5
        8'd46 : s0_y_scan_fp = 32'h423A0000; // 46.5
        8'd47 : s0_y_scan_fp = 32'h423E0000; // 47.5
        8'd48 : s0_y_scan_fp = 32'h42420000; // 48.5
        8'd49 : s0_y_scan_fp = 32'h42460000; // 49.5
        8'd50 : s0_y_scan_fp = 32'h424A0000; // 50.5
        8'd51 : s0_y_scan_fp = 32'h424E0000; // 51.5
        8'd52 : s0_y_scan_fp = 32'h42520000; // 52.5
        8'd53 : s0_y_scan_fp = 32'h42560000; // 53.5
        8'd54 : s0_y_scan_fp = 32'h425A0000; // 54.5
        8'd55 : s0_y_scan_fp = 32'h425E0000; // 55.5
        8'd56 : s0_y_scan_fp = 32'h42620000; // 56.5
        8'd57 : s0_y_scan_fp = 32'h42660000; // 57.5
        8'd58 : s0_y_scan_fp = 32'h426A0000; // 58.5
        8'd59 : s0_y_scan_fp = 32'h426E0000; // 59.5
        8'd60 : s0_y_scan_fp = 32'h42720000; // 60.5
        8'd61 : s0_y_scan_fp = 32'h42760000; // 61.5
        8'd62 : s0_y_scan_fp = 32'h427A0000; // 62.5
        8'd63 : s0_y_scan_fp = 32'h427E0000; // 63.5
        8'd64 : s0_y_scan_fp = 32'h42810000; // 64.5
        8'd65 : s0_y_scan_fp = 32'h42830000; // 65.5
        8'd66 : s0_y_scan_fp = 32'h42850000; // 66.5
        8'd67 : s0_y_scan_fp = 32'h42870000; // 67.5
        8'd68 : s0_y_scan_fp = 32'h42890000; // 68.5
        8'd69 : s0_y_scan_fp = 32'h428B0000; // 69.5
        8'd70 : s0_y_scan_fp = 32'h428D0000; // 70.5
        8'd71 : s0_y_scan_fp = 32'h428F0000; // 71.5
        8'd72 : s0_y_scan_fp = 32'h42910000; // 72.5
        8'd73 : s0_y_scan_fp = 32'h42930000; // 73.5
        8'd74 : s0_y_scan_fp = 32'h42950000; // 74.5
        8'd75 : s0_y_scan_fp = 32'h42970000; // 75.5
        8'd76 : s0_y_scan_fp = 32'h42990000; // 76.5
        8'd77 : s0_y_scan_fp = 32'h429B0000; // 77.5
        8'd78 : s0_y_scan_fp = 32'h429D0000; // 78.5
        8'd79 : s0_y_scan_fp = 32'h429F0000; // 79.5
        8'd80 : s0_y_scan_fp = 32'h42A10000; // 80.5
        8'd81 : s0_y_scan_fp = 32'h42A30000; // 81.5
        8'd82 : s0_y_scan_fp = 32'h42A50000; // 82.5
        8'd83 : s0_y_scan_fp = 32'h42A70000; // 83.5
        8'd84 : s0_y_scan_fp = 32'h42A90000; // 84.5
        8'd85 : s0_y_scan_fp = 32'h42AB0000; // 85.5
        8'd86 : s0_y_scan_fp = 32'h42AD0000; // 86.5
        8'd87 : s0_y_scan_fp = 32'h42AF0000; // 87.5
        8'd88 : s0_y_scan_fp = 32'h42B10000; // 88.5
        8'd89 : s0_y_scan_fp = 32'h42B30000; // 89.5
        8'd90 : s0_y_scan_fp = 32'h42B50000; // 90.5
        8'd91 : s0_y_scan_fp = 32'h42B70000; // 91.5
        8'd92 : s0_y_scan_fp = 32'h42B90000; // 92.5
        8'd93 : s0_y_scan_fp = 32'h42BB0000; // 93.5
        8'd94 : s0_y_scan_fp = 32'h42BD0000; // 94.5
        8'd95 : s0_y_scan_fp = 32'h42BF0000; // 95.5
        8'd96 : s0_y_scan_fp = 32'h42C10000; // 96.5
        8'd97 : s0_y_scan_fp = 32'h42C30000; // 97.5
        8'd98 : s0_y_scan_fp = 32'h42C50000; // 98.5
        8'd99 : s0_y_scan_fp = 32'h42C70000; // 99.5
        8'd100: s0_y_scan_fp = 32'h42C90000; // 100.5
        8'd101: s0_y_scan_fp = 32'h42CB0000; // 101.5
        8'd102: s0_y_scan_fp = 32'h42CD0000; // 102.5
        8'd103: s0_y_scan_fp = 32'h42CF0000; // 103.5
        8'd104: s0_y_scan_fp = 32'h42D10000; // 104.5
        8'd105: s0_y_scan_fp = 32'h42D30000; // 105.5
        8'd106: s0_y_scan_fp = 32'h42D50000; // 106.5
        8'd107: s0_y_scan_fp = 32'h42D70000; // 107.5
        8'd108: s0_y_scan_fp = 32'h42D90000; // 108.5
        8'd109: s0_y_scan_fp = 32'h42DB0000; // 109.5
        8'd110: s0_y_scan_fp = 32'h42DD0000; // 110.5
        8'd111: s0_y_scan_fp = 32'h42DF0000; // 111.5
        8'd112: s0_y_scan_fp = 32'h42E10000; // 112.5
        8'd113: s0_y_scan_fp = 32'h42E30000; // 113.5
        8'd114: s0_y_scan_fp = 32'h42E50000; // 114.5
        8'd115: s0_y_scan_fp = 32'h42E70000; // 115.5
        8'd116: s0_y_scan_fp = 32'h42E90000; // 116.5
        8'd117: s0_y_scan_fp = 32'h42EB0000; // 117.5
        8'd118: s0_y_scan_fp = 32'h42ED0000; // 118.5
        8'd119: s0_y_scan_fp = 32'h42EF0000; // 119.5
        8'd120: s0_y_scan_fp = 32'h42F10000; // 120.5
        8'd121: s0_y_scan_fp = 32'h42F30000; // 121.5
        8'd122: s0_y_scan_fp = 32'h42F50000; // 122.5
        8'd123: s0_y_scan_fp = 32'h42F70000; // 123.5
        8'd124: s0_y_scan_fp = 32'h42F90000; // 124.5
        8'd125: s0_y_scan_fp = 32'h42FB0000; // 125.5
        8'd126: s0_y_scan_fp = 32'h42FD0000; // 126.5
        8'd127: s0_y_scan_fp = 32'h42FF0000; // 127.5
        8'd128: s0_y_scan_fp = 32'h43008000; // 128.5
        8'd129: s0_y_scan_fp = 32'h43018000; // 129.5
        8'd130: s0_y_scan_fp = 32'h43028000; // 130.5
        8'd131: s0_y_scan_fp = 32'h43038000; // 131.5
        8'd132: s0_y_scan_fp = 32'h43048000; // 132.5
        8'd133: s0_y_scan_fp = 32'h43058000; // 133.5
        8'd134: s0_y_scan_fp = 32'h43068000; // 134.5
        8'd135: s0_y_scan_fp = 32'h43078000; // 135.5
        8'd136: s0_y_scan_fp = 32'h43088000; // 136.5
        8'd137: s0_y_scan_fp = 32'h43098000; // 137.5
        8'd138: s0_y_scan_fp = 32'h430A8000; // 138.5
        8'd139: s0_y_scan_fp = 32'h430B8000; // 139.5
        8'd140: s0_y_scan_fp = 32'h430C8000; // 140.5
        8'd141: s0_y_scan_fp = 32'h430D8000; // 141.5
        8'd142: s0_y_scan_fp = 32'h430E8000; // 142.5
        8'd143: s0_y_scan_fp = 32'h430F8000; // 143.5
        8'd144: s0_y_scan_fp = 32'h43108000; // 144.5
        8'd145: s0_y_scan_fp = 32'h43118000; // 145.5
        8'd146: s0_y_scan_fp = 32'h43128000; // 146.5
        8'd147: s0_y_scan_fp = 32'h43138000; // 147.5
        8'd148: s0_y_scan_fp = 32'h43148000; // 148.5
        8'd149: s0_y_scan_fp = 32'h43158000; // 149.5
        8'd150: s0_y_scan_fp = 32'h43168000; // 150.5
        8'd151: s0_y_scan_fp = 32'h43178000; // 151.5
        8'd152: s0_y_scan_fp = 32'h43188000; // 152.5
        8'd153: s0_y_scan_fp = 32'h43198000; // 153.5
        8'd154: s0_y_scan_fp = 32'h431A8000; // 154.5
        8'd155: s0_y_scan_fp = 32'h431B8000; // 155.5
        8'd156: s0_y_scan_fp = 32'h431C8000; // 156.5
        8'd157: s0_y_scan_fp = 32'h431D8000; // 157.5
        8'd158: s0_y_scan_fp = 32'h431E8000; // 158.5
        8'd159: s0_y_scan_fp = 32'h431F8000; // 159.5
        8'd160: s0_y_scan_fp = 32'h43208000; // 160.5
        8'd161: s0_y_scan_fp = 32'h43218000; // 161.5
        8'd162: s0_y_scan_fp = 32'h43228000; // 162.5
        8'd163: s0_y_scan_fp = 32'h43238000; // 163.5
        8'd164: s0_y_scan_fp = 32'h43248000; // 164.5
        8'd165: s0_y_scan_fp = 32'h43258000; // 165.5
        8'd166: s0_y_scan_fp = 32'h43268000; // 166.5
        8'd167: s0_y_scan_fp = 32'h43278000; // 167.5
        8'd168: s0_y_scan_fp = 32'h43288000; // 168.5
        8'd169: s0_y_scan_fp = 32'h43298000; // 169.5
        8'd170: s0_y_scan_fp = 32'h432A8000; // 170.5
        8'd171: s0_y_scan_fp = 32'h432B8000; // 171.5
        8'd172: s0_y_scan_fp = 32'h432C8000; // 172.5
        8'd173: s0_y_scan_fp = 32'h432D8000; // 173.5
        8'd174: s0_y_scan_fp = 32'h432E8000; // 174.5
        8'd175: s0_y_scan_fp = 32'h432F8000; // 175.5
        8'd176: s0_y_scan_fp = 32'h43308000; // 176.5
        8'd177: s0_y_scan_fp = 32'h43318000; // 177.5
        8'd178: s0_y_scan_fp = 32'h43328000; // 178.5
        8'd179: s0_y_scan_fp = 32'h43338000; // 179.5
        8'd180: s0_y_scan_fp = 32'h43348000; // 180.5
        8'd181: s0_y_scan_fp = 32'h43358000; // 181.5
        8'd182: s0_y_scan_fp = 32'h43368000; // 182.5
        8'd183: s0_y_scan_fp = 32'h43378000; // 183.5
        8'd184: s0_y_scan_fp = 32'h43388000; // 184.5
        8'd185: s0_y_scan_fp = 32'h43398000; // 185.5
        8'd186: s0_y_scan_fp = 32'h433A8000; // 186.5
        8'd187: s0_y_scan_fp = 32'h433B8000; // 187.5
        8'd188: s0_y_scan_fp = 32'h433C8000; // 188.5
        8'd189: s0_y_scan_fp = 32'h433D8000; // 189.5
        8'd190: s0_y_scan_fp = 32'h433E8000; // 190.5
        8'd191: s0_y_scan_fp = 32'h433F8000; // 191.5
        8'd192: s0_y_scan_fp = 32'h43408000; // 192.5
        8'd193: s0_y_scan_fp = 32'h43418000; // 193.5
        8'd194: s0_y_scan_fp = 32'h43428000; // 194.5
        8'd195: s0_y_scan_fp = 32'h43438000; // 195.5
        8'd196: s0_y_scan_fp = 32'h43448000; // 196.5
        8'd197: s0_y_scan_fp = 32'h43458000; // 197.5
        8'd198: s0_y_scan_fp = 32'h43468000; // 198.5
        8'd199: s0_y_scan_fp = 32'h43478000; // 199.5
        8'd200: s0_y_scan_fp = 32'h43488000; // 200.5
        8'd201: s0_y_scan_fp = 32'h43498000; // 201.5
        8'd202: s0_y_scan_fp = 32'h434A8000; // 202.5
        8'd203: s0_y_scan_fp = 32'h434B8000; // 203.5
        8'd204: s0_y_scan_fp = 32'h434C8000; // 204.5
        8'd205: s0_y_scan_fp = 32'h434D8000; // 205.5
        8'd206: s0_y_scan_fp = 32'h434E8000; // 206.5
        8'd207: s0_y_scan_fp = 32'h434F8000; // 207.5
        8'd208: s0_y_scan_fp = 32'h43508000; // 208.5
        8'd209: s0_y_scan_fp = 32'h43518000; // 209.5
        8'd210: s0_y_scan_fp = 32'h43528000; // 210.5
        8'd211: s0_y_scan_fp = 32'h43538000; // 211.5
        8'd212: s0_y_scan_fp = 32'h43548000; // 212.5
        8'd213: s0_y_scan_fp = 32'h43558000; // 213.5
        8'd214: s0_y_scan_fp = 32'h43568000; // 214.5
        8'd215: s0_y_scan_fp = 32'h43578000; // 215.5
        8'd216: s0_y_scan_fp = 32'h43588000; // 216.5
        8'd217: s0_y_scan_fp = 32'h43598000; // 217.5
        8'd218: s0_y_scan_fp = 32'h435A8000; // 218.5
        8'd219: s0_y_scan_fp = 32'h435B8000; // 219.5
        8'd220: s0_y_scan_fp = 32'h435C8000; // 220.5
        8'd221: s0_y_scan_fp = 32'h435D8000; // 221.5
        8'd222: s0_y_scan_fp = 32'h435E8000; // 222.5
        8'd223: s0_y_scan_fp = 32'h435F8000; // 223.5
        8'd224: s0_y_scan_fp = 32'h43608000; // 224.5
        8'd225: s0_y_scan_fp = 32'h43618000; // 225.5
        8'd226: s0_y_scan_fp = 32'h43628000; // 226.5
        8'd227: s0_y_scan_fp = 32'h43638000; // 227.5
        8'd228: s0_y_scan_fp = 32'h43648000; // 228.5
        8'd229: s0_y_scan_fp = 32'h43658000; // 229.5
        8'd230: s0_y_scan_fp = 32'h43668000; // 230.5
        8'd231: s0_y_scan_fp = 32'h43678000; // 231.5
        8'd232: s0_y_scan_fp = 32'h43688000; // 232.5
        8'd233: s0_y_scan_fp = 32'h43698000; // 233.5
        8'd234: s0_y_scan_fp = 32'h436A8000; // 234.5
        8'd235: s0_y_scan_fp = 32'h436B8000; // 235.5
        8'd236: s0_y_scan_fp = 32'h436C8000; // 236.5
        8'd237: s0_y_scan_fp = 32'h436D8000; // 237.5
        8'd238: s0_y_scan_fp = 32'h436E8000; // 238.5
        8'd239: s0_y_scan_fp = 32'h436F8000; // 239.5
        8'd240: s0_y_scan_fp = 32'h43708000; // 240.5
        8'd241: s0_y_scan_fp = 32'h43718000; // 241.5
        8'd242: s0_y_scan_fp = 32'h43728000; // 242.5
        8'd243: s0_y_scan_fp = 32'h43738000; // 243.5
        8'd244: s0_y_scan_fp = 32'h43748000; // 244.5
        8'd245: s0_y_scan_fp = 32'h43758000; // 245.5
        8'd246: s0_y_scan_fp = 32'h43768000; // 246.5
        8'd247: s0_y_scan_fp = 32'h43778000; // 247.5
        8'd248: s0_y_scan_fp = 32'h43788000; // 248.5
        8'd249: s0_y_scan_fp = 32'h43798000; // 249.5
        8'd250: s0_y_scan_fp = 32'h437A8000; // 250.5
        8'd251: s0_y_scan_fp = 32'h437B8000; // 251.5
        8'd252: s0_y_scan_fp = 32'h437C8000; // 252.5
        8'd253: s0_y_scan_fp = 32'h437D8000; // 253.5
        8'd254: s0_y_scan_fp = 32'h437E8000; // 254.5
        8'd255: s0_y_scan_fp = 32'h437F8000; // 255.5
        default: s0_y_scan_fp = 32'h3F000000;
    endcase
end

endmodule
