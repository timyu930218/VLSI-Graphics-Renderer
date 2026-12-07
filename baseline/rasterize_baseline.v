// Non-overlapped, single-pixel rasterization baseline.
// Same FP32 operators, rounding order, bounding-box and fetch schedule as rasterize(3).v.
// One pixel occupies five FSM cycles; intermediate registers are scratch storage,
// not pipeline registers for overlapping different pixels.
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


// Five serial phases. Only one pixel is active at a time.
localparam DIFF = 3'd0, MULT = 3'd1, PARTIAL = 3'd2,
           FINAL = 3'd3, CHECK = 3'd4;
reg [2:0] phase;
reg [7:0] x_scan, y_scan;
wire last_pixel;
assign last_pixel = (x_scan >= xmax_scan) && (y_scan >= ymax_scan);
wire [31:0] xp, yp;
assign xp = pixel_center_fp(x_scan);
assign yp = pixel_center_fp(y_scan);
wire [31:0] diff_out [0:11];
wire [31:0] prod_out [0:11];
wire [31:0] partial_out [0:3];
wire [31:0] final_out [0:3];
reg [31:0] diff_reg [0:11];
reg [31:0] prod_reg [0:11];
reg [31:0] partial_reg [0:3];
reg [31:0] final_reg [0:3];
integer j;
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


    done = 0;

    case(state)
        IDLE : begin
            if (start) begin
                triangle_count_n = 0;
                state_n = (ntriangle == 0) ? DONE : B_BOX;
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

                        b_box_count_n = b_box_count + 1;
                        state_n = B_BOX;

                    end else begin
                        if (triangle_count == ntriangle - 1) begin //in the last tiangle, we find it is ouside bounding box
                            state_n = DONE;
                        end else begin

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

                default: begin
                    b_box_count_n = 0;
                    state_n = B_BOX;
                end
            endcase
        end

        CALC: begin
            // Only advance to the next triangle after the last pixel is written.
            if (phase == CHECK && last_pixel) begin
                if (triangle_count == ntriangle - 1) begin
                    state_n = DONE;
                end else begin
                    triangle_count_n = triangle_count + 1'b1;
                    state_n = B_BOX;
                end
            end
        end

        DONE: begin
            done = 1;
            state_n = IDLE;
        end

        default: state_n = IDLE;
    endcase
end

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

function automatic [31:0] pixel_center_fp;
    input [7:0] coord;
    begin
    case (coord)
        8'd0  : pixel_center_fp = 32'h3F000000; // 0.5
        8'd1  : pixel_center_fp = 32'h3FC00000; // 1.5
        8'd2  : pixel_center_fp = 32'h40200000; // 2.5
        8'd3  : pixel_center_fp = 32'h40600000; // 3.5
        8'd4  : pixel_center_fp = 32'h40900000; // 4.5
        8'd5  : pixel_center_fp = 32'h40B00000; // 5.5
        8'd6  : pixel_center_fp = 32'h40D00000; // 6.5
        8'd7  : pixel_center_fp = 32'h40F00000; // 7.5
        8'd8  : pixel_center_fp = 32'h41080000; // 8.5
        8'd9  : pixel_center_fp = 32'h41180000; // 9.5
        8'd10 : pixel_center_fp = 32'h41280000; // 10.5
        8'd11 : pixel_center_fp = 32'h41380000; // 11.5
        8'd12 : pixel_center_fp = 32'h41480000; // 12.5
        8'd13 : pixel_center_fp = 32'h41580000; // 13.5
        8'd14 : pixel_center_fp = 32'h41680000; // 14.5
        8'd15 : pixel_center_fp = 32'h41780000; // 15.5
        8'd16 : pixel_center_fp = 32'h41840000; // 16.5
        8'd17 : pixel_center_fp = 32'h418C0000; // 17.5
        8'd18 : pixel_center_fp = 32'h41940000; // 18.5
        8'd19 : pixel_center_fp = 32'h419C0000; // 19.5
        8'd20 : pixel_center_fp = 32'h41A40000; // 20.5
        8'd21 : pixel_center_fp = 32'h41AC0000; // 21.5
        8'd22 : pixel_center_fp = 32'h41B40000; // 22.5
        8'd23 : pixel_center_fp = 32'h41BC0000; // 23.5
        8'd24 : pixel_center_fp = 32'h41C40000; // 24.5
        8'd25 : pixel_center_fp = 32'h41CC0000; // 25.5
        8'd26 : pixel_center_fp = 32'h41D40000; // 26.5
        8'd27 : pixel_center_fp = 32'h41DC0000; // 27.5
        8'd28 : pixel_center_fp = 32'h41E40000; // 28.5
        8'd29 : pixel_center_fp = 32'h41EC0000; // 29.5
        8'd30 : pixel_center_fp = 32'h41F40000; // 30.5
        8'd31 : pixel_center_fp = 32'h41FC0000; // 31.5
        8'd32 : pixel_center_fp = 32'h42020000; // 32.5
        8'd33 : pixel_center_fp = 32'h42060000; // 33.5
        8'd34 : pixel_center_fp = 32'h420A0000; // 34.5
        8'd35 : pixel_center_fp = 32'h420E0000; // 35.5
        8'd36 : pixel_center_fp = 32'h42120000; // 36.5
        8'd37 : pixel_center_fp = 32'h42160000; // 37.5
        8'd38 : pixel_center_fp = 32'h421A0000; // 38.5
        8'd39 : pixel_center_fp = 32'h421E0000; // 39.5
        8'd40 : pixel_center_fp = 32'h42220000; // 40.5
        8'd41 : pixel_center_fp = 32'h42260000; // 41.5
        8'd42 : pixel_center_fp = 32'h422A0000; // 42.5
        8'd43 : pixel_center_fp = 32'h422E0000; // 43.5
        8'd44 : pixel_center_fp = 32'h42320000; // 44.5
        8'd45 : pixel_center_fp = 32'h42360000; // 45.5
        8'd46 : pixel_center_fp = 32'h423A0000; // 46.5
        8'd47 : pixel_center_fp = 32'h423E0000; // 47.5
        8'd48 : pixel_center_fp = 32'h42420000; // 48.5
        8'd49 : pixel_center_fp = 32'h42460000; // 49.5
        8'd50 : pixel_center_fp = 32'h424A0000; // 50.5
        8'd51 : pixel_center_fp = 32'h424E0000; // 51.5
        8'd52 : pixel_center_fp = 32'h42520000; // 52.5
        8'd53 : pixel_center_fp = 32'h42560000; // 53.5
        8'd54 : pixel_center_fp = 32'h425A0000; // 54.5
        8'd55 : pixel_center_fp = 32'h425E0000; // 55.5
        8'd56 : pixel_center_fp = 32'h42620000; // 56.5
        8'd57 : pixel_center_fp = 32'h42660000; // 57.5
        8'd58 : pixel_center_fp = 32'h426A0000; // 58.5
        8'd59 : pixel_center_fp = 32'h426E0000; // 59.5
        8'd60 : pixel_center_fp = 32'h42720000; // 60.5
        8'd61 : pixel_center_fp = 32'h42760000; // 61.5
        8'd62 : pixel_center_fp = 32'h427A0000; // 62.5
        8'd63 : pixel_center_fp = 32'h427E0000; // 63.5
        8'd64 : pixel_center_fp = 32'h42810000; // 64.5
        8'd65 : pixel_center_fp = 32'h42830000; // 65.5
        8'd66 : pixel_center_fp = 32'h42850000; // 66.5
        8'd67 : pixel_center_fp = 32'h42870000; // 67.5
        8'd68 : pixel_center_fp = 32'h42890000; // 68.5
        8'd69 : pixel_center_fp = 32'h428B0000; // 69.5
        8'd70 : pixel_center_fp = 32'h428D0000; // 70.5
        8'd71 : pixel_center_fp = 32'h428F0000; // 71.5
        8'd72 : pixel_center_fp = 32'h42910000; // 72.5
        8'd73 : pixel_center_fp = 32'h42930000; // 73.5
        8'd74 : pixel_center_fp = 32'h42950000; // 74.5
        8'd75 : pixel_center_fp = 32'h42970000; // 75.5
        8'd76 : pixel_center_fp = 32'h42990000; // 76.5
        8'd77 : pixel_center_fp = 32'h429B0000; // 77.5
        8'd78 : pixel_center_fp = 32'h429D0000; // 78.5
        8'd79 : pixel_center_fp = 32'h429F0000; // 79.5
        8'd80 : pixel_center_fp = 32'h42A10000; // 80.5
        8'd81 : pixel_center_fp = 32'h42A30000; // 81.5
        8'd82 : pixel_center_fp = 32'h42A50000; // 82.5
        8'd83 : pixel_center_fp = 32'h42A70000; // 83.5
        8'd84 : pixel_center_fp = 32'h42A90000; // 84.5
        8'd85 : pixel_center_fp = 32'h42AB0000; // 85.5
        8'd86 : pixel_center_fp = 32'h42AD0000; // 86.5
        8'd87 : pixel_center_fp = 32'h42AF0000; // 87.5
        8'd88 : pixel_center_fp = 32'h42B10000; // 88.5
        8'd89 : pixel_center_fp = 32'h42B30000; // 89.5
        8'd90 : pixel_center_fp = 32'h42B50000; // 90.5
        8'd91 : pixel_center_fp = 32'h42B70000; // 91.5
        8'd92 : pixel_center_fp = 32'h42B90000; // 92.5
        8'd93 : pixel_center_fp = 32'h42BB0000; // 93.5
        8'd94 : pixel_center_fp = 32'h42BD0000; // 94.5
        8'd95 : pixel_center_fp = 32'h42BF0000; // 95.5
        8'd96 : pixel_center_fp = 32'h42C10000; // 96.5
        8'd97 : pixel_center_fp = 32'h42C30000; // 97.5
        8'd98 : pixel_center_fp = 32'h42C50000; // 98.5
        8'd99 : pixel_center_fp = 32'h42C70000; // 99.5
        8'd100: pixel_center_fp = 32'h42C90000; // 100.5
        8'd101: pixel_center_fp = 32'h42CB0000; // 101.5
        8'd102: pixel_center_fp = 32'h42CD0000; // 102.5
        8'd103: pixel_center_fp = 32'h42CF0000; // 103.5
        8'd104: pixel_center_fp = 32'h42D10000; // 104.5
        8'd105: pixel_center_fp = 32'h42D30000; // 105.5
        8'd106: pixel_center_fp = 32'h42D50000; // 106.5
        8'd107: pixel_center_fp = 32'h42D70000; // 107.5
        8'd108: pixel_center_fp = 32'h42D90000; // 108.5
        8'd109: pixel_center_fp = 32'h42DB0000; // 109.5
        8'd110: pixel_center_fp = 32'h42DD0000; // 110.5
        8'd111: pixel_center_fp = 32'h42DF0000; // 111.5
        8'd112: pixel_center_fp = 32'h42E10000; // 112.5
        8'd113: pixel_center_fp = 32'h42E30000; // 113.5
        8'd114: pixel_center_fp = 32'h42E50000; // 114.5
        8'd115: pixel_center_fp = 32'h42E70000; // 115.5
        8'd116: pixel_center_fp = 32'h42E90000; // 116.5
        8'd117: pixel_center_fp = 32'h42EB0000; // 117.5
        8'd118: pixel_center_fp = 32'h42ED0000; // 118.5
        8'd119: pixel_center_fp = 32'h42EF0000; // 119.5
        8'd120: pixel_center_fp = 32'h42F10000; // 120.5
        8'd121: pixel_center_fp = 32'h42F30000; // 121.5
        8'd122: pixel_center_fp = 32'h42F50000; // 122.5
        8'd123: pixel_center_fp = 32'h42F70000; // 123.5
        8'd124: pixel_center_fp = 32'h42F90000; // 124.5
        8'd125: pixel_center_fp = 32'h42FB0000; // 125.5
        8'd126: pixel_center_fp = 32'h42FD0000; // 126.5
        8'd127: pixel_center_fp = 32'h42FF0000; // 127.5
        8'd128: pixel_center_fp = 32'h43008000; // 128.5
        8'd129: pixel_center_fp = 32'h43018000; // 129.5
        8'd130: pixel_center_fp = 32'h43028000; // 130.5
        8'd131: pixel_center_fp = 32'h43038000; // 131.5
        8'd132: pixel_center_fp = 32'h43048000; // 132.5
        8'd133: pixel_center_fp = 32'h43058000; // 133.5
        8'd134: pixel_center_fp = 32'h43068000; // 134.5
        8'd135: pixel_center_fp = 32'h43078000; // 135.5
        8'd136: pixel_center_fp = 32'h43088000; // 136.5
        8'd137: pixel_center_fp = 32'h43098000; // 137.5
        8'd138: pixel_center_fp = 32'h430A8000; // 138.5
        8'd139: pixel_center_fp = 32'h430B8000; // 139.5
        8'd140: pixel_center_fp = 32'h430C8000; // 140.5
        8'd141: pixel_center_fp = 32'h430D8000; // 141.5
        8'd142: pixel_center_fp = 32'h430E8000; // 142.5
        8'd143: pixel_center_fp = 32'h430F8000; // 143.5
        8'd144: pixel_center_fp = 32'h43108000; // 144.5
        8'd145: pixel_center_fp = 32'h43118000; // 145.5
        8'd146: pixel_center_fp = 32'h43128000; // 146.5
        8'd147: pixel_center_fp = 32'h43138000; // 147.5
        8'd148: pixel_center_fp = 32'h43148000; // 148.5
        8'd149: pixel_center_fp = 32'h43158000; // 149.5
        8'd150: pixel_center_fp = 32'h43168000; // 150.5
        8'd151: pixel_center_fp = 32'h43178000; // 151.5
        8'd152: pixel_center_fp = 32'h43188000; // 152.5
        8'd153: pixel_center_fp = 32'h43198000; // 153.5
        8'd154: pixel_center_fp = 32'h431A8000; // 154.5
        8'd155: pixel_center_fp = 32'h431B8000; // 155.5
        8'd156: pixel_center_fp = 32'h431C8000; // 156.5
        8'd157: pixel_center_fp = 32'h431D8000; // 157.5
        8'd158: pixel_center_fp = 32'h431E8000; // 158.5
        8'd159: pixel_center_fp = 32'h431F8000; // 159.5
        8'd160: pixel_center_fp = 32'h43208000; // 160.5
        8'd161: pixel_center_fp = 32'h43218000; // 161.5
        8'd162: pixel_center_fp = 32'h43228000; // 162.5
        8'd163: pixel_center_fp = 32'h43238000; // 163.5
        8'd164: pixel_center_fp = 32'h43248000; // 164.5
        8'd165: pixel_center_fp = 32'h43258000; // 165.5
        8'd166: pixel_center_fp = 32'h43268000; // 166.5
        8'd167: pixel_center_fp = 32'h43278000; // 167.5
        8'd168: pixel_center_fp = 32'h43288000; // 168.5
        8'd169: pixel_center_fp = 32'h43298000; // 169.5
        8'd170: pixel_center_fp = 32'h432A8000; // 170.5
        8'd171: pixel_center_fp = 32'h432B8000; // 171.5
        8'd172: pixel_center_fp = 32'h432C8000; // 172.5
        8'd173: pixel_center_fp = 32'h432D8000; // 173.5
        8'd174: pixel_center_fp = 32'h432E8000; // 174.5
        8'd175: pixel_center_fp = 32'h432F8000; // 175.5
        8'd176: pixel_center_fp = 32'h43308000; // 176.5
        8'd177: pixel_center_fp = 32'h43318000; // 177.5
        8'd178: pixel_center_fp = 32'h43328000; // 178.5
        8'd179: pixel_center_fp = 32'h43338000; // 179.5
        8'd180: pixel_center_fp = 32'h43348000; // 180.5
        8'd181: pixel_center_fp = 32'h43358000; // 181.5
        8'd182: pixel_center_fp = 32'h43368000; // 182.5
        8'd183: pixel_center_fp = 32'h43378000; // 183.5
        8'd184: pixel_center_fp = 32'h43388000; // 184.5
        8'd185: pixel_center_fp = 32'h43398000; // 185.5
        8'd186: pixel_center_fp = 32'h433A8000; // 186.5
        8'd187: pixel_center_fp = 32'h433B8000; // 187.5
        8'd188: pixel_center_fp = 32'h433C8000; // 188.5
        8'd189: pixel_center_fp = 32'h433D8000; // 189.5
        8'd190: pixel_center_fp = 32'h433E8000; // 190.5
        8'd191: pixel_center_fp = 32'h433F8000; // 191.5
        8'd192: pixel_center_fp = 32'h43408000; // 192.5
        8'd193: pixel_center_fp = 32'h43418000; // 193.5
        8'd194: pixel_center_fp = 32'h43428000; // 194.5
        8'd195: pixel_center_fp = 32'h43438000; // 195.5
        8'd196: pixel_center_fp = 32'h43448000; // 196.5
        8'd197: pixel_center_fp = 32'h43458000; // 197.5
        8'd198: pixel_center_fp = 32'h43468000; // 198.5
        8'd199: pixel_center_fp = 32'h43478000; // 199.5
        8'd200: pixel_center_fp = 32'h43488000; // 200.5
        8'd201: pixel_center_fp = 32'h43498000; // 201.5
        8'd202: pixel_center_fp = 32'h434A8000; // 202.5
        8'd203: pixel_center_fp = 32'h434B8000; // 203.5
        8'd204: pixel_center_fp = 32'h434C8000; // 204.5
        8'd205: pixel_center_fp = 32'h434D8000; // 205.5
        8'd206: pixel_center_fp = 32'h434E8000; // 206.5
        8'd207: pixel_center_fp = 32'h434F8000; // 207.5
        8'd208: pixel_center_fp = 32'h43508000; // 208.5
        8'd209: pixel_center_fp = 32'h43518000; // 209.5
        8'd210: pixel_center_fp = 32'h43528000; // 210.5
        8'd211: pixel_center_fp = 32'h43538000; // 211.5
        8'd212: pixel_center_fp = 32'h43548000; // 212.5
        8'd213: pixel_center_fp = 32'h43558000; // 213.5
        8'd214: pixel_center_fp = 32'h43568000; // 214.5
        8'd215: pixel_center_fp = 32'h43578000; // 215.5
        8'd216: pixel_center_fp = 32'h43588000; // 216.5
        8'd217: pixel_center_fp = 32'h43598000; // 217.5
        8'd218: pixel_center_fp = 32'h435A8000; // 218.5
        8'd219: pixel_center_fp = 32'h435B8000; // 219.5
        8'd220: pixel_center_fp = 32'h435C8000; // 220.5
        8'd221: pixel_center_fp = 32'h435D8000; // 221.5
        8'd222: pixel_center_fp = 32'h435E8000; // 222.5
        8'd223: pixel_center_fp = 32'h435F8000; // 223.5
        8'd224: pixel_center_fp = 32'h43608000; // 224.5
        8'd225: pixel_center_fp = 32'h43618000; // 225.5
        8'd226: pixel_center_fp = 32'h43628000; // 226.5
        8'd227: pixel_center_fp = 32'h43638000; // 227.5
        8'd228: pixel_center_fp = 32'h43648000; // 228.5
        8'd229: pixel_center_fp = 32'h43658000; // 229.5
        8'd230: pixel_center_fp = 32'h43668000; // 230.5
        8'd231: pixel_center_fp = 32'h43678000; // 231.5
        8'd232: pixel_center_fp = 32'h43688000; // 232.5
        8'd233: pixel_center_fp = 32'h43698000; // 233.5
        8'd234: pixel_center_fp = 32'h436A8000; // 234.5
        8'd235: pixel_center_fp = 32'h436B8000; // 235.5
        8'd236: pixel_center_fp = 32'h436C8000; // 236.5
        8'd237: pixel_center_fp = 32'h436D8000; // 237.5
        8'd238: pixel_center_fp = 32'h436E8000; // 238.5
        8'd239: pixel_center_fp = 32'h436F8000; // 239.5
        8'd240: pixel_center_fp = 32'h43708000; // 240.5
        8'd241: pixel_center_fp = 32'h43718000; // 241.5
        8'd242: pixel_center_fp = 32'h43728000; // 242.5
        8'd243: pixel_center_fp = 32'h43738000; // 243.5
        8'd244: pixel_center_fp = 32'h43748000; // 244.5
        8'd245: pixel_center_fp = 32'h43758000; // 245.5
        8'd246: pixel_center_fp = 32'h43768000; // 246.5
        8'd247: pixel_center_fp = 32'h43778000; // 247.5
        8'd248: pixel_center_fp = 32'h43788000; // 248.5
        8'd249: pixel_center_fp = 32'h43798000; // 249.5
        8'd250: pixel_center_fp = 32'h437A8000; // 250.5
        8'd251: pixel_center_fp = 32'h437B8000; // 251.5
        8'd252: pixel_center_fp = 32'h437C8000; // 252.5
        8'd253: pixel_center_fp = 32'h437D8000; // 253.5
        8'd254: pixel_center_fp = 32'h437E8000; // 254.5
        8'd255: pixel_center_fp = 32'h437F8000; // 255.5
        default: pixel_center_fp = 32'h3F000000;
    endcase
    end
endfunction

uint8_to_fp32 U_WIDTH (.a(width), .z(width_fp));
uint8_to_fp32 U_HEIGHT (.a(height), .z(height_fp));
fp_add U_DIFF_0 (.a(vertex_j_y), .b({~vertex_k_y[31], vertex_k_y[30:0]}), .z(diff_out[0]));
fp_add U_DIFF_1 (.a(vertex_k_y), .b({~vertex_i_y[31], vertex_i_y[30:0]}), .z(diff_out[1]));
fp_add U_DIFF_2 (.a(vertex_i_y), .b({~vertex_j_y[31], vertex_j_y[30:0]}), .z(diff_out[2]));
fp_add U_DIFF_3 (.a(vertex_j_y), .b({~yp[31], yp[30:0]}), .z(diff_out[3]));
fp_add U_DIFF_4 (.a(yp), .b({~vertex_i_y[31], vertex_i_y[30:0]}), .z(diff_out[4]));
fp_add U_DIFF_5 (.a(vertex_i_y), .b({~vertex_j_y[31], vertex_j_y[30:0]}), .z(diff_out[5]));
fp_add U_DIFF_6 (.a(vertex_k_y), .b({~yp[31], yp[30:0]}), .z(diff_out[6]));
fp_add U_DIFF_7 (.a(yp), .b({~vertex_j_y[31], vertex_j_y[30:0]}), .z(diff_out[7]));
fp_add U_DIFF_8 (.a(vertex_j_y), .b({~vertex_k_y[31], vertex_k_y[30:0]}), .z(diff_out[8]));
fp_add U_DIFF_9 (.a(vertex_i_y), .b({~yp[31], yp[30:0]}), .z(diff_out[9]));
fp_add U_DIFF_10 (.a(yp), .b({~vertex_k_y[31], vertex_k_y[30:0]}), .z(diff_out[10]));
fp_add U_DIFF_11 (.a(vertex_k_y), .b({~vertex_i_y[31], vertex_i_y[30:0]}), .z(diff_out[11]));
fp_mult U_MULT_0 (.a(vertex_i_x), .b(diff_reg[0]), .z(prod_out[0]));
fp_mult U_MULT_1 (.a(vertex_j_x), .b(diff_reg[1]), .z(prod_out[1]));
fp_mult U_MULT_2 (.a(vertex_k_x), .b(diff_reg[2]), .z(prod_out[2]));
fp_mult U_MULT_3 (.a(vertex_i_x), .b(diff_reg[3]), .z(prod_out[3]));
fp_mult U_MULT_4 (.a(vertex_j_x), .b(diff_reg[4]), .z(prod_out[4]));
fp_mult U_MULT_5 (.a(xp), .b(diff_reg[5]), .z(prod_out[5]));
fp_mult U_MULT_6 (.a(vertex_j_x), .b(diff_reg[6]), .z(prod_out[6]));
fp_mult U_MULT_7 (.a(vertex_k_x), .b(diff_reg[7]), .z(prod_out[7]));
fp_mult U_MULT_8 (.a(xp), .b(diff_reg[8]), .z(prod_out[8]));
fp_mult U_MULT_9 (.a(vertex_k_x), .b(diff_reg[9]), .z(prod_out[9]));
fp_mult U_MULT_10 (.a(vertex_i_x), .b(diff_reg[10]), .z(prod_out[10]));
fp_mult U_MULT_11 (.a(xp), .b(diff_reg[11]), .z(prod_out[11]));
fp_add U_PARTIAL_0 (.a(prod_reg[0]), .b(prod_reg[1]), .z(partial_out[0]));
fp_add U_FINAL_0 (.a(partial_reg[0]), .b(prod_reg[2]), .z(final_out[0]));
fp_add U_PARTIAL_1 (.a(prod_reg[3]), .b(prod_reg[4]), .z(partial_out[1]));
fp_add U_FINAL_1 (.a(partial_reg[1]), .b(prod_reg[5]), .z(final_out[1]));
fp_add U_PARTIAL_2 (.a(prod_reg[6]), .b(prod_reg[7]), .z(partial_out[2]));
fp_add U_FINAL_2 (.a(partial_reg[2]), .b(prod_reg[8]), .z(final_out[2]));
fp_add U_PARTIAL_3 (.a(prod_reg[9]), .b(prod_reg[10]), .z(partial_out[3]));
fp_add U_FINAL_3 (.a(partial_reg[3]), .b(prod_reg[11]), .z(final_out[3]));

wire covered;
assign covered = (final_reg[0][30:0] != 31'd0) &&
    ((final_reg[1][31] == final_reg[0][31]) || (final_reg[1][30:0] == 31'd0)) &&
    ((final_reg[2][31] == final_reg[0][31]) || (final_reg[2][30:0] == 31'd0)) &&
    ((final_reg[3][31] == final_reg[0][31]) || (final_reg[3][30:0] == 31'd0));

always @* begin
    addrf = 0;
    wef = 0;
    wdataf = 0;
    if (state == CALC && phase == CHECK && covered) begin
        wef = 1;
        addrf = {4'b0, y_scan, x_scan}; // y*256+x
        wdataf = 32'h000080FF;
    end
end
always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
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

        x_scan <= 0;
        y_scan <= 0;
        phase <= DIFF;
        for (j = 0; j < 12; j = j + 1) begin
            diff_reg[j] <= 0;
            prod_reg[j] <= 0;
        end
        for (j = 0; j < 4; j = j + 1) begin
            partial_reg[j] <= 0;
            final_reg[j] <= 0;
        end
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

        if (state == B_BOX && b_box_count == 8) begin
            x_scan <= xmin_scan_n;
            y_scan <= ymin_scan_n;
            phase <= DIFF;
        end else if (state == CALC) begin
            case (phase)
                DIFF: begin
                    for (j = 0; j < 12; j = j + 1) diff_reg[j] <= diff_out[j];
                    phase <= MULT;
                end
                MULT: begin
                    for (j = 0; j < 12; j = j + 1) prod_reg[j] <= prod_out[j];
                    phase <= PARTIAL;
                end
                PARTIAL: begin
                    for (j = 0; j < 4; j = j + 1) partial_reg[j] <= partial_out[j];
                    phase <= FINAL;
                end
                FINAL: begin
                    for (j = 0; j < 4; j = j + 1) final_reg[j] <= final_out[j];
                    phase <= CHECK;
                end
                CHECK: begin
                    phase <= DIFF;
                    if (!last_pixel) begin
                        if (x_scan < xmax_scan) begin
                            x_scan <= x_scan + 1'b1;
                        end else begin
                            x_scan <= xmin_scan;
                            y_scan <= y_scan + 1'b1;
                        end
                    end
                end
                default: phase <= DIFF;
            endcase
        end
    end
end

endmodule
