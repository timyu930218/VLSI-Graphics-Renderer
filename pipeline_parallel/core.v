module core (
    input clk, 
    input rstn,
    input [7:0] width, 
    input [7:0] height,
    input [15:0] nvertex, 
    input [15:0] ntriangle,
    input [31:0] matrix, 
    input valid,
    output reg finish,
    output reg [19:0] addrv,
    output reg wev, 
    output reg [31:0] wdatav, 
    input [31:0] rdatav,
    output reg [19:0] addri, 
    output reg wei, 
    output reg [31:0] wdatai, 
    input [31:0] rdatai,
    output reg [19:0] addrf, 
    output reg wef, 
    output reg [31:0] wdataf, 
    input [31:0] rdataf
);

//input registers

reg [7:0] width_reg;
reg [7:0] height_reg;
reg [15:0] nvertex_reg;
reg [15:0] ntriangle_reg;
reg [31:0] matrix_reg;
reg valid_reg;
//reg [31:0] rdatav_reg;
//reg [31:0] rdatai_reg;
//reg [31:0] rdataf_reg;


//output registers
/*
reg finish_reg;
reg [19:0] addrv_reg;
reg wev_reg;
reg [31:0] wdatav_reg;
reg [19:0] addri_reg;
reg wei_reg;
reg [31:0] wdatai_reg;
reg [19:0] addrf_reg;
reg wef_reg;
reg [31:0] wdataf_reg;
*/


localparam IDLE = 3'b000,
           MATRIX_MUL = 3'b001,
           VERTEX_TRANSFORM = 3'b010,
           RASTERIZE = 3'b011,
           DONE = 3'b100;

reg [2:0] state;
reg [2:0] state_n;

reg matrix_mul_start;
wire matrix_mul_done;
wire [511:0] matrix_mul_result;

reg vertex_transform_start;
wire vertex_transform_done;
wire [19:0] vertex_transform_addrv;
wire vertex_transform_wev;
wire [31:0] vertex_transform_wdatav;

reg rasterize_start;
wire rasterize_done;
wire [19:0] rasterize_addrv;
wire rasterize_wev;
wire [19:0] rasterize_addri;
wire rasterize_wei;
wire [31:0] rasterize_wdatai;
wire [19:0] rasterize_addrf;
wire rasterize_wef;
wire [31:0] rasterize_wdataf;

//combinational logic

always @* begin
    addrv = 0;
    wev = 0;
    wdatav = 0;
    addri = 0;
    wei = 0;
    wdatai = 0;
    addrf = 0;
    wef = 0;
    wdataf = 0;

    if (state == VERTEX_TRANSFORM) begin
        addrv = vertex_transform_addrv;
        wev = vertex_transform_wev;
        wdatav = vertex_transform_wdatav;
    end else begin
        addrv = rasterize_addrv;
        wev = rasterize_wev;
        addri = rasterize_addri;
        wei = rasterize_wei;
        wdatai = rasterize_wdatai;
        addrf = rasterize_addrf;
        wef = rasterize_wef;
        wdataf = rasterize_wdataf;
    end
end

always @* begin
    matrix_mul_start = 1'b0;
    vertex_transform_start = 1'b0;
    rasterize_start = 1'b0;

    finish = 1'b0;

    case(state)
        IDLE: begin
            if (valid_reg) begin
                matrix_mul_start = 1'b1;
                state_n = MATRIX_MUL;
            end else begin
                state_n = IDLE;
            end
        end

        MATRIX_MUL: begin
            // Implement matrix multiplication logic here
            if (matrix_mul_done) begin
                vertex_transform_start = 1;
                state_n = VERTEX_TRANSFORM;
            end else begin
                state_n = MATRIX_MUL;
            end
        end

        VERTEX_TRANSFORM: begin
            if (vertex_transform_done) begin
                rasterize_start = 1;
                state_n = RASTERIZE;
            end else begin
                state_n = VERTEX_TRANSFORM;
            end
        end

        RASTERIZE: begin
            if (rasterize_done) begin
                state_n = DONE;
            end else begin
                state_n = RASTERIZE;
            end
        end

        DONE: begin
            finish = 1'b1;
            state_n = IDLE;
        end

        default: begin
            state_n = IDLE;
        end
    endcase
end


//sequential logic
always @(posedge clk or negedge rstn) begin
    if (~rstn) begin
        state <= IDLE;
    end else begin
        state <= state_n;
    end
end

matrix_mult U_MATRIX_MULT (
    .clk(clk),
    .rstn(rstn),
    .matrix(matrix_reg),
    .start(matrix_mul_start),
    .result(matrix_mul_result),
    .done(matrix_mul_done)
);

vertex_transform U_VERTEX_TRANSFORM(
    .clk(clk),
    .rstn(rstn),
    .start(vertex_transform_start),
    .width(width_reg),
    .height(height_reg),
    .nvertex(nvertex_reg),
    .matrix_mul(matrix_mul_result),
    .rdatav(rdatav), //read data no stall!!! only delay one cycle
    .addrv(vertex_transform_addrv),
    .wev(vertex_transform_wev),
    .wdatav(vertex_transform_wdatav),
    .done(vertex_transform_done)
);

rasterize U_RASTERIZE(
    .clk(clk),
    .rstn(rstn),
    .start(rasterize_start),
    .width(width_reg),
    .height(height_reg),
    .ntriangle(ntriangle_reg),
    .addrv(rasterize_addrv),
    .wev(rasterize_wev),
    .rdatav(rdatav), 
    .addri(rasterize_addri),
    .wei(rasterize_wei),
    .wdatai(rasterize_wdatai),
    .rdatai(rdatai),
    .addrf(rasterize_addrf),
    .wef(rasterize_wef),
    .wdataf(rasterize_wdataf),
    .done(rasterize_done)
);

//sequential logic

always @(posedge clk or negedge rstn) begin
    if (~rstn) begin
        width_reg <= 0;
        height_reg <= 0;
        nvertex_reg <= 0;
        ntriangle_reg <= 0;
        matrix_reg <= 0;
        valid_reg <= 0;
        //rdatav_reg <= 0;
        //rdatai_reg <= 0;
        //rdataf_reg <= 0;

        /*
        finish <= 0;
        addrv <= 0;
        wev <= 0;
        wdatav <= 0;
        addri <= 0;
        wei <= 0;
        wdatai <= 0;
        addrf <= 0;
        wef <= 0;
        wdataf <= 0;
        */
    end else begin
        width_reg <= width;
        height_reg <= height;
        nvertex_reg <= nvertex;
        ntriangle_reg <= ntriangle;
        matrix_reg <= matrix;
        valid_reg <= valid;
        //rdatav_reg <= rdatav;
        //rdatai_reg <= rdatai;
        //rdataf_reg <= rdataf;

        /*
        finish <= finish_reg;
        addrv <= addrv_reg;
        wev <= wev_reg;
        wdatav <= wdatav_reg;
        addri <= addri_reg;
        wei <= wei_reg;
        wdatai <= wdatai_reg;
        addrf <= addrf_reg;
        wef <= wef_reg;
        wdataf <= wdataf_reg;
        */
    end
end



endmodule
