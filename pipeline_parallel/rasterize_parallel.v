// ============================================================================
// rasterize : triangle-parallel + pixel-parallel rasterizer
//
// Units work on different triangles at the same time:
//
//   [F] fetch : 6-cycle window per triangle (vertex memory is the limit:
//               xi, yi, xj, yj, xk, yk). The index memory reads of the
//               NEXT triangle are hidden inside the same window.
//   [T] setup : bounding box (fp min / max) -> scan range (integer).
//               Triangles without any pixel to scan are dropped here.
//   [Q] FIFO  : triangle queue, decouples fetch from scan.
//   [G] scan  : LANES pixels of one row per cycle, no bubble between
//               triangles.
//   [S1..S4]  : coverage pipeline, same fp operations / order as before:
//               S0(G) y diff -> S1 mult -> S2 add -> S3 add -> S4 test
//   [W] write : frame write queue (memory takes 1 write per cycle).
//
//   triangle t+2 : F
//   triangle t+1 :     T -> Q
//   triangle t   :            G -> S1 -> S2 -> S3 -> S4 -> W
//
// A triangle costs about max(6, pixels / LANES) cycles,
// instead of 9 + pixels + 5 in the previous version.
// ============================================================================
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

// ----------------------------------------------------------------------------
// parameters
// ----------------------------------------------------------------------------
localparam IDLE = 2'd0,
           RUN  = 2'd1,
           DONE = 2'd2;

localparam LANES    = 4;            // pixels per cycle in [G]

localparam TQ_DEPTH = 4;            // triangle FIFO depth (power of 2)
localparam TQ_AW    = 2;            // log2(TQ_DEPTH)

localparam WQ_DEPTH = 32;           // write queue depth (power of 2, >= 8*LANES)
localparam WQ_AW    = 5;            // log2(WQ_DEPTH)

// Scan range margin around the bounding box, in 1/16 pixel.
// A pixel (x, y) is scanned if its center lies within
// [min - margin, max + margin] (both axes).
// BBOX_MARGIN = 8 scans exactly floor(min) .. floor(max), the same pixels
// as the previous version, so the frame is bit-identical to it.
localparam BBOX_MARGIN = 16'sd8;


// ----------------------------------------------------------------------------
// top FSM
// ----------------------------------------------------------------------------
reg [1:0] state, state_n;
wire all_empty;

// ----------------------------------------------------------------------------
// [F] fetch unit
// window w : read indices of triangle w   (slot 0~2, if w < ntriangle)
//            read vertices of triangle w-1 (slot 0~5, if w > 0)
// ----------------------------------------------------------------------------
reg f_active, f_active_n;           // fetch windows still running
reg [16:0] f_win, f_win_n;          // window number w (0 ~ ntriangle)
reg [2:0] f_slot, f_slot_n;         // slot in window (0 ~ 5)
reg [19:0] f_ibase, f_ibase_n;      // 3*w, index memory base address

reg [19:0] va_nxt_i, va_nxt_i_n;    // 3*index of triangle w   (being read)
reg [19:0] va_nxt_j, va_nxt_j_n;
reg [19:0] va_nxt_k, va_nxt_k_n;
reg [19:0] va_cur_i, va_cur_i_n;    // 3*index of triangle w-1 (being used)
reg [19:0] va_cur_j, va_cur_j_n;
reg [19:0] va_cur_k, va_cur_k_n;

reg rd_ivalid, rd_ivalid_n;         // an index read was issued last cycle
reg [1:0] rd_islot, rd_islot_n;     // which one (0: i, 1: j, 2: k)
reg rd_vvalid, rd_vvalid_n;         // a vertex read was issued last cycle
reg [2:0] rd_vslot, rd_vslot_n;     // which one (0: xi ... 5: yk)

reg [31:0] f_xi, f_xi_n;            // fetched vertex data
reg [31:0] f_yi, f_yi_n;
reg [31:0] f_xj, f_xj_n;
reg [31:0] f_yj, f_yj_n;
reg [31:0] f_xk, f_xk_n;
reg [31:0] f_yk, f_yk_n;
reg f_tri_valid, f_tri_valid_n;     // f_* holds a complete triangle

reg f_has_idx;                      // this window reads indices
reg f_has_vtx;                      // this window reads vertices
reg f_go;                           // window may run this cycle
reg f_tri_start;                    // vertex fetch of a triangle starts

reg [3:0] tri_pending, tri_pending_n;   // triangles between [F] start and [G] pop

// ----------------------------------------------------------------------------
// [T] setup stage : bounding box
// ----------------------------------------------------------------------------
reg t_valid, t_valid_n;
reg [31:0] t_xi, t_yi, t_xj, t_yj, t_xk, t_yk;
reg [31:0] t_xmin, t_xmax, t_ymin, t_ymax;
reg [31:0] t_xmin_n, t_xmax_n, t_ymin_n, t_ymax_n;
reg [31:0] xmin_ij, xmax_ij, ymin_ij, ymax_ij;

// scan range (combinational from [T])
reg signed [15:0] qx_min, qx_max, qy_min, qy_max;   // floor(fp * 16)
reg signed [15:0] sx0, sx1, sy0, sy1;               // unclamped range
reg signed [15:0] w_last, h_last;                   // width-1, height-1
reg [7:0] r_x0, r_x1, r_y0, r_y1;                   // clamped range
reg r_empty;
reg t_push;                         // push triangle into FIFO
reg t_drop;                         // triangle has no pixel to scan

// ----------------------------------------------------------------------------
// [Q] triangle FIFO
// ----------------------------------------------------------------------------
reg [31:0] tq_xi [0:TQ_DEPTH-1];
reg [31:0] tq_yi [0:TQ_DEPTH-1];
reg [31:0] tq_xj [0:TQ_DEPTH-1];
reg [31:0] tq_yj [0:TQ_DEPTH-1];
reg [31:0] tq_xk [0:TQ_DEPTH-1];
reg [31:0] tq_yk [0:TQ_DEPTH-1];
reg [7:0]  tq_x0 [0:TQ_DEPTH-1];
reg [7:0]  tq_x1 [0:TQ_DEPTH-1];
reg [7:0]  tq_y0 [0:TQ_DEPTH-1];
reg [7:0]  tq_y1 [0:TQ_DEPTH-1];
reg [31:0] tq_xi_n [0:TQ_DEPTH-1];
reg [31:0] tq_yi_n [0:TQ_DEPTH-1];
reg [31:0] tq_xj_n [0:TQ_DEPTH-1];
reg [31:0] tq_yj_n [0:TQ_DEPTH-1];
reg [31:0] tq_xk_n [0:TQ_DEPTH-1];
reg [31:0] tq_yk_n [0:TQ_DEPTH-1];
reg [7:0]  tq_x0_n [0:TQ_DEPTH-1];
reg [7:0]  tq_x1_n [0:TQ_DEPTH-1];
reg [7:0]  tq_y0_n [0:TQ_DEPTH-1];
reg [7:0]  tq_y1_n [0:TQ_DEPTH-1];

reg [TQ_AW-1:0] tq_wptr, tq_wptr_n;
reg [TQ_AW-1:0] tq_rptr, tq_rptr_n;
reg [TQ_AW:0]   tq_cnt, tq_cnt_n;
reg tq_pop;

// ----------------------------------------------------------------------------
// [G] pixel generator (= S0 stage registers)
// LANES neighboring pixels of one row per cycle : (x, y) ... (x+LANES-1, y)
// ----------------------------------------------------------------------------
reg g_valid, g_valid_n;
reg [7:0] g_x, g_x_n;               // first pixel of current group
reg [7:0] g_y, g_y_n;
reg [7:0] g_x0, g_x0_n;             // scan range of current triangle
reg [7:0] g_x1, g_x1_n;
reg [7:0] g_y1, g_y1_n;
reg [31:0] g_xi, g_xi_n;            // current triangle
reg [31:0] g_yi, g_yi_n;
reg [31:0] g_xj, g_xj_n;
reg [31:0] g_yj, g_yj_n;
reg [31:0] g_xk, g_xk_n;
reg [31:0] g_yk, g_yk_n;
reg g_row_end;                      // group reaches end of row
reg g_last;                         // last group of current triangle
reg g_issue;                        // group goes to S1 this cycle
reg [LANES-1:0] g_mask;             // lanes inside scan range

// ----------------------------------------------------------------------------
// coverage pipeline (same fp operations / order as before)
//
//   E(ijk) = (xi(yj-yk) + xj(yk-yi)) + xk(yi-yj)       shared
//   E(ijp) = (xi(yj-yp) + xj(yp-yi)) + xp(yi-yj)       per lane
//   E(jkp) = (xj(yk-yp) + xk(yp-yj)) + xp(yj-yk)       per lane
//   E(kip) = (xk(yi-yp) + xi(yp-yk)) + xp(yk-yi)       per lane
//
// All lanes have the same triangle and the same yp, so only the
// xp(...) products and the last adds are per lane.
//
//   S0 : dy   9 adders  (shared)
//   S1 : pm   9 mults   (shared)   lm  3*LANES mults
//   S2 : ps   4 adders  (shared)
//   S3 : as   1 adder   (shared)   es  3*LANES adders
//   S4 : coverage test -> write queue
// ----------------------------------------------------------------------------
reg  [31:0] dy_a [0:8];             // S0 y differences
reg  [31:0] dy_b [0:8];
wire [31:0] dy_z [0:8];
reg  [31:0] pm_a [0:8];             // S1 shared products
reg  [31:0] pm_b [0:8];
wire [31:0] pm_z [0:8];
reg  [31:0] lm_a [0:3*LANES-1];     // S1 lane products, [3*lane + edge]
reg  [31:0] lm_b [0:3*LANES-1];
wire [31:0] lm_z [0:3*LANES-1];
reg  [31:0] ps_a [0:3];             // S2 partial sums
reg  [31:0] ps_b [0:3];
wire [31:0] ps_z [0:3];
wire [31:0] as_z;                   // S3 triangle area
reg  [31:0] es_a [0:3*LANES-1];     // S3 lane edge sums, [3*lane + edge]
reg  [31:0] es_b [0:3*LANES-1];
wire [31:0] es_z [0:3*LANES-1];

wire [31:0] s0_yp;                  // y + 0.5
reg  [31:0] s0_xp [0:LANES-1];      // x + lane + 0.5

// S1 : y differences
reg [LANES-1:0] s1_mask;
reg [7:0] s1_x, s1_y;
reg [31:0] s1_xi, s1_xj, s1_xk;
reg [31:0] s1_xp [0:LANES-1];
reg [31:0] s1_dy [0:8];

// S2 : products
reg [LANES-1:0] s2_mask;
reg [7:0] s2_x, s2_y;
reg [31:0] s2_pm [0:8];
reg [31:0] s2_lm [0:3*LANES-1];

// S3 : partial sums
reg [LANES-1:0] s3_mask;
reg [7:0] s3_x, s3_y;
reg [31:0] s3_ps [0:3];
reg [31:0] s3_pm2;                  // xk(yi-yj) for E(ijk)
reg [31:0] s3_lm [0:3*LANES-1];

// S4 : sums (before sign flip)
reg [LANES-1:0] s4_mask;
reg [7:0] s4_x, s4_y;
reg [31:0] s4_area;
reg [31:0] s4_edge [0:3*LANES-1];

reg [31:0] area_ijk, area_ijp, area_jkp, area_kip;
reg [LANES-1:0] covered;
reg [7:0] lane_x;

// ----------------------------------------------------------------------------
// [W] frame write queue : up to LANES writes in, 1 write out per cycle
// ----------------------------------------------------------------------------
reg [15:0] wq_addr   [0:WQ_DEPTH-1];
reg [15:0] wq_addr_n [0:WQ_DEPTH-1];
reg [WQ_AW-1:0] wq_wptr, wq_wptr_n;
reg [WQ_AW-1:0] wq_rptr, wq_rptr_n;
reg [WQ_AW:0]   wq_cnt, wq_cnt_n;
reg [WQ_AW:0]   wq_push_cnt;
reg wq_pop;
reg wq_ok;                          // room for every lane still in S1~S4

// ============================================================================
// combinational logic
// ============================================================================

// ----------------------------------------------------------------------------
// top FSM
// ----------------------------------------------------------------------------
assign all_empty = !f_active && !rd_vvalid && !f_tri_valid && !t_valid &&
                   (tq_cnt == 0) && !g_valid &&
                   (s1_mask == 0) && (s2_mask == 0) && (s3_mask == 0) &&
                   (s4_mask == 0) && (wq_cnt == 0);

always @* begin
    state_n = state;
    done = 0;

    case (state)
        IDLE: begin
            if (start) begin
                if (ntriangle == 0) begin
                    state_n = DONE;
                end else begin
                    state_n = RUN;
                end
            end
        end

        RUN: begin
            if (all_empty) begin
                state_n = DONE;
            end
        end

        DONE: begin
            done = 1;
            state_n = IDLE;
        end

        default: begin
            state_n = IDLE;
        end
    endcase
end

// ----------------------------------------------------------------------------
// [F] fetch unit
// ----------------------------------------------------------------------------
always @* begin
    f_active_n = f_active;
    f_win_n = f_win;
    f_slot_n = f_slot;
    f_ibase_n = f_ibase;

    va_nxt_i_n = va_nxt_i;
    va_nxt_j_n = va_nxt_j;
    va_nxt_k_n = va_nxt_k;
    va_cur_i_n = va_cur_i;
    va_cur_j_n = va_cur_j;
    va_cur_k_n = va_cur_k;

    rd_ivalid_n = 0;
    rd_islot_n = f_slot[1:0];
    rd_vvalid_n = 0;
    rd_vslot_n = f_slot;

    addri = 0;
    wei = 0;
    wdatai = 0;
    addrv = 0;
    wev = 0;

    f_has_idx = (f_win < {1'b0, ntriangle});
    f_has_vtx = (f_win != 0);

    // a window needs a free FIFO entry before fetching vertices
    if (f_slot == 0 && f_has_vtx) begin
        f_go = f_active && (tri_pending < TQ_DEPTH);
    end else begin
        f_go = f_active;
    end

    f_tri_start = f_go && (f_slot == 0) && f_has_vtx;

    if (state == IDLE && start) begin
        f_active_n = (ntriangle != 0);
        f_win_n = 0;
        f_slot_n = 0;
        f_ibase_n = 0;
    end else if (f_go) begin
        // index memory : triangle w
        if (f_has_idx && f_slot < 3) begin
            addri = f_ibase + f_slot;
            rd_ivalid_n = 1;
        end

        // vertex memory : triangle w-1
        if (f_has_vtx) begin
            case (f_slot)
                3'd0: addrv = va_cur_i;         // xi
                3'd1: addrv = va_cur_i + 1;     // yi
                3'd2: addrv = va_cur_j;         // xj
                3'd3: addrv = va_cur_j + 1;     // yj
                3'd4: addrv = va_cur_k;         // xk
                default: addrv = va_cur_k + 1;  // yk
            endcase
            rd_vvalid_n = 1;
        end

        // next slot / next window
        if (f_slot == 5) begin
            f_slot_n = 0;
            f_win_n = f_win + 1;
            f_ibase_n = f_ibase + 3;
            va_cur_i_n = va_nxt_i;
            va_cur_j_n = va_nxt_j;
            va_cur_k_n = va_nxt_k;
            if (f_win == {1'b0, ntriangle}) begin
                f_active_n = 0;                 // last window done
            end
        end else begin
            f_slot_n = f_slot + 1;
        end
    end

    // index data arrives one cycle after the read
    if (rd_ivalid) begin
        case (rd_islot)
            2'd0: va_nxt_i_n = times3(rdatai[15:0]);
            2'd1: va_nxt_j_n = times3(rdatai[15:0]);
            default: va_nxt_k_n = times3(rdatai[15:0]);
        endcase
    end
end

// vertex data arrives one cycle after the read
always @* begin
    f_xi_n = f_xi;
    f_yi_n = f_yi;
    f_xj_n = f_xj;
    f_yj_n = f_yj;
    f_xk_n = f_xk;
    f_yk_n = f_yk;
    f_tri_valid_n = 0;

    if (rd_vvalid) begin
        case (rd_vslot)
            3'd0: f_xi_n = rdatav;
            3'd1: f_yi_n = rdatav;
            3'd2: f_xj_n = rdatav;
            3'd3: f_yj_n = rdatav;
            3'd4: f_xk_n = rdatav;
            default: begin
                f_yk_n = rdatav;
                f_tri_valid_n = 1;          // all 6 values ready next cycle
            end
        endcase
    end
end

// ----------------------------------------------------------------------------
// [T] setup : bounding box (fp)
// ----------------------------------------------------------------------------
always @* begin
    t_valid_n = f_tri_valid;

    xmin_ij = (fp32_key(f_xi) < fp32_key(f_xj)) ? f_xi : f_xj;
    xmax_ij = (fp32_key(f_xi) > fp32_key(f_xj)) ? f_xi : f_xj;
    ymin_ij = (fp32_key(f_yi) < fp32_key(f_yj)) ? f_yi : f_yj;
    ymax_ij = (fp32_key(f_yi) > fp32_key(f_yj)) ? f_yi : f_yj;

    t_xmin_n = (fp32_key(xmin_ij) < fp32_key(f_xk)) ? xmin_ij : f_xk;
    t_xmax_n = (fp32_key(xmax_ij) > fp32_key(f_xk)) ? xmax_ij : f_xk;
    t_ymin_n = (fp32_key(ymin_ij) < fp32_key(f_yk)) ? ymin_ij : f_yk;
    t_ymax_n = (fp32_key(ymax_ij) > fp32_key(f_yk)) ? ymax_ij : f_yk;
end

// ----------------------------------------------------------------------------
// [T] setup : scan range (integer)
//   first pixel = floor((min*16 + 8 - margin) / 16)
//   last  pixel = floor((max*16 - 8 + margin) / 16)
// ----------------------------------------------------------------------------
always @* begin
    qx_min = fp32_to_fix4(t_xmin);
    qx_max = fp32_to_fix4(t_xmax);
    qy_min = fp32_to_fix4(t_ymin);
    qy_max = fp32_to_fix4(t_ymax);

    sx0 = (qx_min + 16'sd8 - BBOX_MARGIN) >>> 4;
    sx1 = (qx_max - 16'sd8 + BBOX_MARGIN) >>> 4;
    sy0 = (qy_min + 16'sd8 - BBOX_MARGIN) >>> 4;
    sy1 = (qy_max - 16'sd8 + BBOX_MARGIN) >>> 4;

    w_last = $signed({8'd0, width}) - 16'sd1;
    h_last = $signed({8'd0, height}) - 16'sd1;

    // clip to frame
    r_x0 = (sx0 < 0) ? 8'd0 : sx0[7:0];
    r_y0 = (sy0 < 0) ? 8'd0 : sy0[7:0];
    r_x1 = (sx1 > w_last) ? w_last[7:0] : sx1[7:0];
    r_y1 = (sy1 > h_last) ? h_last[7:0] : sy1[7:0];

    r_empty = (sx1 < 0) || (sy1 < 0) || (sx0 > w_last) || (sy0 > h_last) ||
              (sx1 < sx0) || (sy1 < sy0);

    t_push = t_valid && !r_empty;
    t_drop = t_valid && r_empty;
end

// ----------------------------------------------------------------------------
// [Q] triangle FIFO
// ----------------------------------------------------------------------------
always @* begin : B_TQ
    integer i;

    for (i = 0; i < TQ_DEPTH; i = i + 1) begin
        tq_xi_n[i] = tq_xi[i];
        tq_yi_n[i] = tq_yi[i];
        tq_xj_n[i] = tq_xj[i];
        tq_yj_n[i] = tq_yj[i];
        tq_xk_n[i] = tq_xk[i];
        tq_yk_n[i] = tq_yk[i];
        tq_x0_n[i] = tq_x0[i];
        tq_x1_n[i] = tq_x1[i];
        tq_y0_n[i] = tq_y0[i];
        tq_y1_n[i] = tq_y1[i];
    end
    tq_wptr_n = tq_wptr;
    tq_rptr_n = tq_rptr;

    if (t_push) begin
        tq_xi_n[tq_wptr] = t_xi;
        tq_yi_n[tq_wptr] = t_yi;
        tq_xj_n[tq_wptr] = t_xj;
        tq_yj_n[tq_wptr] = t_yj;
        tq_xk_n[tq_wptr] = t_xk;
        tq_yk_n[tq_wptr] = t_yk;
        tq_x0_n[tq_wptr] = r_x0;
        tq_x1_n[tq_wptr] = r_x1;
        tq_y0_n[tq_wptr] = r_y0;
        tq_y1_n[tq_wptr] = r_y1;
        tq_wptr_n = tq_wptr + 1;
    end

    if (tq_pop) begin
        tq_rptr_n = tq_rptr + 1;
    end

    tq_cnt_n = tq_cnt + t_push - tq_pop;

    // credit : +1 when a vertex fetch starts, -1 when it leaves (pop or drop)
    tri_pending_n = tri_pending + f_tri_start - tq_pop - t_drop;
end

// ----------------------------------------------------------------------------
// [G] pixel generator : raster order inside the scan range, LANES per cycle
// ----------------------------------------------------------------------------
always @* begin : B_GEN
    integer i;

    g_valid_n = g_valid;
    g_x_n = g_x;
    g_y_n = g_y;
    g_x0_n = g_x0;
    g_x1_n = g_x1;
    g_y1_n = g_y1;
    g_xi_n = g_xi;
    g_yi_n = g_yi;
    g_xj_n = g_xj;
    g_yj_n = g_yj;
    g_xk_n = g_xk;
    g_yk_n = g_yk;
    tq_pop = 0;

    // stall when the write queue may overflow
    wq_ok = (wq_cnt <= WQ_DEPTH - 5*LANES);

    for (i = 0; i < LANES; i = i + 1) begin
        g_mask[i] = g_valid && ({1'b0, g_x} + i[8:0] <= {1'b0, g_x1});
    end

    g_row_end = ({1'b0, g_x} + LANES > {1'b0, g_x1});
    g_last = g_row_end && (g_y == g_y1);
    g_issue = g_valid && wq_ok;

    if (g_valid && !wq_ok) begin            // hold
        g_valid_n = 1;
    end else if (g_valid && !g_last) begin
        if (g_row_end) begin                // next row
            g_x_n = g_x0;
            g_y_n = g_y + 1;
        end else begin                      // next group
            g_x_n = g_x + LANES;
        end
    end else if (tq_cnt != 0) begin         // next triangle
        tq_pop = 1;
        g_valid_n = 1;
        g_x_n  = tq_x0[tq_rptr];
        g_y_n  = tq_y0[tq_rptr];
        g_x0_n = tq_x0[tq_rptr];
        g_x1_n = tq_x1[tq_rptr];
        g_y1_n = tq_y1[tq_rptr];
        g_xi_n = tq_xi[tq_rptr];
        g_yi_n = tq_yi[tq_rptr];
        g_xj_n = tq_xj[tq_rptr];
        g_yj_n = tq_yj[tq_rptr];
        g_xk_n = tq_xk[tq_rptr];
        g_yk_n = tq_yk[tq_rptr];
    end else begin
        g_valid_n = 0;
    end
end

// ----------------------------------------------------------------------------
// S0 : y differences, shared by all lanes
// ----------------------------------------------------------------------------
assign s0_yp = uint8_half_to_fp32(g_y);

always @* begin : B_S0
    integer i;

    for (i = 0; i < LANES; i = i + 1) begin
        s0_xp[i] = uint8_half_to_fp32(g_x + i[7:0]);
    end

    // triangle ijk
    dy_a[0] = g_yj;   dy_b[0] = fp_neg(g_yk);   // yj - yk
    dy_a[1] = g_yk;   dy_b[1] = fp_neg(g_yi);   // yk - yi
    dy_a[2] = g_yi;   dy_b[2] = fp_neg(g_yj);   // yi - yj
    // triangle ijp
    dy_a[3] = g_yj;   dy_b[3] = fp_neg(s0_yp);  // yj - yp
    dy_a[4] = s0_yp;  dy_b[4] = fp_neg(g_yi);   // yp - yi
    // triangle jkp
    dy_a[5] = g_yk;   dy_b[5] = fp_neg(s0_yp);  // yk - yp
    dy_a[6] = s0_yp;  dy_b[6] = fp_neg(g_yj);   // yp - yj
    // triangle kip
    dy_a[7] = g_yi;   dy_b[7] = fp_neg(s0_yp);  // yi - yp
    dy_a[8] = s0_yp;  dy_b[8] = fp_neg(g_yk);   // yp - yk
end

// ----------------------------------------------------------------------------
// S1 : x * (y difference)
// ----------------------------------------------------------------------------
always @* begin : B_S1
    integer i;

    // shared
    pm_a[0] = s1_xi;  pm_b[0] = s1_dy[0];       // xi(yj-yk)
    pm_a[1] = s1_xj;  pm_b[1] = s1_dy[1];       // xj(yk-yi)
    pm_a[2] = s1_xk;  pm_b[2] = s1_dy[2];       // xk(yi-yj)
    pm_a[3] = s1_xi;  pm_b[3] = s1_dy[3];       // xi(yj-yp)
    pm_a[4] = s1_xj;  pm_b[4] = s1_dy[4];       // xj(yp-yi)
    pm_a[5] = s1_xj;  pm_b[5] = s1_dy[5];       // xj(yk-yp)
    pm_a[6] = s1_xk;  pm_b[6] = s1_dy[6];       // xk(yp-yj)
    pm_a[7] = s1_xk;  pm_b[7] = s1_dy[7];       // xk(yi-yp)
    pm_a[8] = s1_xi;  pm_b[8] = s1_dy[8];       // xi(yp-yk)

    // per lane
    for (i = 0; i < LANES; i = i + 1) begin
        lm_a[3*i]     = s1_xp[i];  lm_b[3*i]     = s1_dy[2];   // xp(yi-yj)
        lm_a[3*i + 1] = s1_xp[i];  lm_b[3*i + 1] = s1_dy[0];   // xp(yj-yk)
        lm_a[3*i + 2] = s1_xp[i];  lm_b[3*i + 2] = s1_dy[1];   // xp(yk-yi)
    end
end

// ----------------------------------------------------------------------------
// S2 : first + second product,  S3 : + third product
// ----------------------------------------------------------------------------
always @* begin : B_S23
    integer i;

    ps_a[0] = s2_pm[0];  ps_b[0] = s2_pm[1];    // ijk
    ps_a[1] = s2_pm[3];  ps_b[1] = s2_pm[4];    // ijp
    ps_a[2] = s2_pm[5];  ps_b[2] = s2_pm[6];    // jkp
    ps_a[3] = s2_pm[7];  ps_b[3] = s2_pm[8];    // kip

    for (i = 0; i < LANES; i = i + 1) begin
        es_a[3*i]     = s3_ps[1];  es_b[3*i]     = s3_lm[3*i];       // ijp
        es_a[3*i + 1] = s3_ps[2];  es_b[3*i + 1] = s3_lm[3*i + 1];   // jkp
        es_a[3*i + 2] = s3_ps[3];  es_b[3*i + 2] = s3_lm[3*i + 2];   // kip
    end
end

// ----------------------------------------------------------------------------
// S4 : coverage test -> [W] write queue -> frame memory
// ----------------------------------------------------------------------------
always @* begin : B_S4
    integer i;

    area_ijk = fp_neg(s4_area);

    for (i = 0; i < LANES; i = i + 1) begin
        area_ijp = fp_neg(s4_edge[3*i]);
        area_jkp = fp_neg(s4_edge[3*i + 1]);
        area_kip = fp_neg(s4_edge[3*i + 2]);

        covered[i] = s4_mask[i] &&
                     ((fp_is_pos(area_ijk) && !fp_is_neg(area_ijp) &&
                       !fp_is_neg(area_jkp) && !fp_is_neg(area_kip)) ||
                      (fp_is_neg(area_ijk) && !fp_is_pos(area_ijp) &&
                       !fp_is_pos(area_jkp) && !fp_is_pos(area_kip)));
    end
end

always @* begin : B_WQ
    integer i;

    for (i = 0; i < WQ_DEPTH; i = i + 1) begin
        wq_addr_n[i] = wq_addr[i];
    end

    // push covered lanes in order
    wq_push_cnt = 0;
    lane_x = 0;
    for (i = 0; i < LANES; i = i + 1) begin
        if (covered[i]) begin
            lane_x = s4_x + i[7:0];
            wq_addr_n[wq_wptr + wq_push_cnt[WQ_AW-1:0]] = {s4_y, lane_x};   // 256*y + x
            wq_push_cnt = wq_push_cnt + 1;
        end
    end
    wq_wptr_n = wq_wptr + wq_push_cnt[WQ_AW-1:0];

    // write one pixel per cycle
    wq_pop = (wq_cnt != 0);
    wq_rptr_n = wq_pop ? wq_rptr + 1 : wq_rptr;
    wq_cnt_n = wq_cnt + wq_push_cnt - wq_pop;

    addrf = 0;
    wef = 0;
    wdataf = 0;

    if (wq_pop) begin
        wef = 1;
        addrf = {4'd0, wq_addr[wq_rptr]};
        wdataf = 32'h000080FF;
    end
end

// ============================================================================
// functions
// ============================================================================

// unsigned key for fp compare, +0 and -0 are equal
function automatic [31:0] fp32_key;
    input [31:0] a;
    begin
        if (a[30:0] == 31'd0) begin
            fp32_key = 32'h00000000;
        end else begin
            fp32_key = a[31] ? ~a : (a ^ 32'h80000000);
        end
    end
endfunction

function automatic [31:0] fp_neg;
    input [31:0] a;
    begin
        fp_neg = {~a[31], a[30:0]};
    end
endfunction

function automatic fp_is_pos;               // > 0
    input [31:0] a;
    begin
        fp_is_pos = !a[31] && (a[30:0] != 31'd0);
    end
endfunction

function automatic fp_is_neg;               // < 0
    input [31:0] a;
    begin
        fp_is_neg = a[31] && (a[30:0] != 31'd0);
    end
endfunction

// floor(fp * 16), saturated : negative -> -16, >= 512 -> 8191
function automatic signed [15:0] fp32_to_fix4;
    input [31:0] fp;

    reg [7:0]  exp;
    reg [23:0] mant;
    reg [7:0]  shift;
    reg [23:0] mant_after_shift;

    begin
        exp  = fp[30:23];
        mant = {1'b1, fp[22:0]};
        shift = 8'd146 - exp;
        mant_after_shift = mant >> shift[4:0];

        if (fp[31] && (fp[30:0] != 31'd0)) begin
            fp32_to_fix4 = -16'sd16;        // negative
        end else if (exp < 8'd123) begin
            fp32_to_fix4 = 16'sd0;          // 0 <= fp < 1/16
        end else if (exp > 8'd135) begin
            fp32_to_fix4 = 16'sd8191;       // fp >= 512
        end else begin
            fp32_to_fix4 = $signed({2'b00, mant_after_shift[13:0]});
        end
    end
endfunction

// fp32 of (a + 0.5), a = 0 ~ 255 (exact)
function automatic [31:0] uint8_half_to_fp32;
    input [7:0] a;

    reg [8:0] n;                            // 2a + 1
    reg [3:0] msb;                          // position of leading one
    reg [8:0] frac;
    integer   b;

    begin
        n = {a, 1'b1};
        msb = 0;
        for (b = 0; b < 9; b = b + 1) begin
            if (n[b]) msb = b[3:0];
        end
        frac = n << (4'd9 - msb);           // drop leading one
        uint8_half_to_fp32 = {1'b0, 8'd126 + {4'd0, msb}, frac, 14'd0};
    end
endfunction

function automatic [19:0] times3;
    input [15:0] a;
    begin
        times3 = {3'd0, a, 1'b0} + {4'd0, a};
    end
endfunction

// ============================================================================
// sequential logic
// ============================================================================
always @(posedge clk or negedge rstn) begin : B_SEQ
    integer i;

    if (~rstn) begin
        state <= IDLE;

        f_active <= 0;
        f_win <= 0;
        f_slot <= 0;
        f_ibase <= 0;
        va_nxt_i <= 0;
        va_nxt_j <= 0;
        va_nxt_k <= 0;
        va_cur_i <= 0;
        va_cur_j <= 0;
        va_cur_k <= 0;
        rd_ivalid <= 0;
        rd_islot <= 0;
        rd_vvalid <= 0;
        rd_vslot <= 0;
        f_xi <= 0;
        f_yi <= 0;
        f_xj <= 0;
        f_yj <= 0;
        f_xk <= 0;
        f_yk <= 0;
        f_tri_valid <= 0;
        tri_pending <= 0;

        t_valid <= 0;
        t_xi <= 0;
        t_yi <= 0;
        t_xj <= 0;
        t_yj <= 0;
        t_xk <= 0;
        t_yk <= 0;
        t_xmin <= 0;
        t_xmax <= 0;
        t_ymin <= 0;
        t_ymax <= 0;

        for (i = 0; i < TQ_DEPTH; i = i + 1) begin
            tq_xi[i] <= 0;
            tq_yi[i] <= 0;
            tq_xj[i] <= 0;
            tq_yj[i] <= 0;
            tq_xk[i] <= 0;
            tq_yk[i] <= 0;
            tq_x0[i] <= 0;
            tq_x1[i] <= 0;
            tq_y0[i] <= 0;
            tq_y1[i] <= 0;
        end
        tq_wptr <= 0;
        tq_rptr <= 0;
        tq_cnt <= 0;

        g_valid <= 0;
        g_x <= 0;
        g_y <= 0;
        g_x0 <= 0;
        g_x1 <= 0;
        g_y1 <= 0;
        g_xi <= 0;
        g_yi <= 0;
        g_xj <= 0;
        g_yj <= 0;
        g_xk <= 0;
        g_yk <= 0;

        s1_mask <= 0;
        s1_x <= 0;
        s1_y <= 0;
        s1_xi <= 0;
        s1_xj <= 0;
        s1_xk <= 0;
        for (i = 0; i < LANES; i = i + 1) s1_xp[i] <= 0;
        for (i = 0; i < 9; i = i + 1) s1_dy[i] <= 0;

        s2_mask <= 0;
        s2_x <= 0;
        s2_y <= 0;
        for (i = 0; i < 9; i = i + 1) s2_pm[i] <= 0;
        for (i = 0; i < 3*LANES; i = i + 1) s2_lm[i] <= 0;

        s3_mask <= 0;
        s3_x <= 0;
        s3_y <= 0;
        for (i = 0; i < 4; i = i + 1) s3_ps[i] <= 0;
        s3_pm2 <= 0;
        for (i = 0; i < 3*LANES; i = i + 1) s3_lm[i] <= 0;

        s4_mask <= 0;
        s4_x <= 0;
        s4_y <= 0;
        s4_area <= 0;
        for (i = 0; i < 3*LANES; i = i + 1) s4_edge[i] <= 0;

        for (i = 0; i < WQ_DEPTH; i = i + 1) wq_addr[i] <= 0;
        wq_wptr <= 0;
        wq_rptr <= 0;
        wq_cnt <= 0;

    end else begin
        state <= state_n;

        // [F]
        f_active <= f_active_n;
        f_win <= f_win_n;
        f_slot <= f_slot_n;
        f_ibase <= f_ibase_n;
        va_nxt_i <= va_nxt_i_n;
        va_nxt_j <= va_nxt_j_n;
        va_nxt_k <= va_nxt_k_n;
        va_cur_i <= va_cur_i_n;
        va_cur_j <= va_cur_j_n;
        va_cur_k <= va_cur_k_n;
        rd_ivalid <= rd_ivalid_n;
        rd_islot <= rd_islot_n;
        rd_vvalid <= rd_vvalid_n;
        rd_vslot <= rd_vslot_n;
        f_xi <= f_xi_n;
        f_yi <= f_yi_n;
        f_xj <= f_xj_n;
        f_yj <= f_yj_n;
        f_xk <= f_xk_n;
        f_yk <= f_yk_n;
        f_tri_valid <= f_tri_valid_n;
        tri_pending <= tri_pending_n;

        // [T]
        t_valid <= t_valid_n;
        t_xi <= f_xi;
        t_yi <= f_yi;
        t_xj <= f_xj;
        t_yj <= f_yj;
        t_xk <= f_xk;
        t_yk <= f_yk;
        t_xmin <= t_xmin_n;
        t_xmax <= t_xmax_n;
        t_ymin <= t_ymin_n;
        t_ymax <= t_ymax_n;

        // [Q]
        for (i = 0; i < TQ_DEPTH; i = i + 1) begin
            tq_xi[i] <= tq_xi_n[i];
            tq_yi[i] <= tq_yi_n[i];
            tq_xj[i] <= tq_xj_n[i];
            tq_yj[i] <= tq_yj_n[i];
            tq_xk[i] <= tq_xk_n[i];
            tq_yk[i] <= tq_yk_n[i];
            tq_x0[i] <= tq_x0_n[i];
            tq_x1[i] <= tq_x1_n[i];
            tq_y0[i] <= tq_y0_n[i];
            tq_y1[i] <= tq_y1_n[i];
        end
        tq_wptr <= tq_wptr_n;
        tq_rptr <= tq_rptr_n;
        tq_cnt <= tq_cnt_n;

        // [G] = S0
        g_valid <= g_valid_n;
        g_x <= g_x_n;
        g_y <= g_y_n;
        g_x0 <= g_x0_n;
        g_x1 <= g_x1_n;
        g_y1 <= g_y1_n;
        g_xi <= g_xi_n;
        g_yi <= g_yi_n;
        g_xj <= g_xj_n;
        g_yj <= g_yj_n;
        g_xk <= g_xk_n;
        g_yk <= g_yk_n;

        // S1
        s1_mask <= g_issue ? g_mask : {LANES{1'b0}};
        s1_x <= g_x;
        s1_y <= g_y;
        s1_xi <= g_xi;
        s1_xj <= g_xj;
        s1_xk <= g_xk;
        for (i = 0; i < LANES; i = i + 1) s1_xp[i] <= s0_xp[i];
        for (i = 0; i < 9; i = i + 1) s1_dy[i] <= dy_z[i];

        // S2
        s2_mask <= s1_mask;
        s2_x <= s1_x;
        s2_y <= s1_y;
        for (i = 0; i < 9; i = i + 1) s2_pm[i] <= pm_z[i];
        for (i = 0; i < 3*LANES; i = i + 1) s2_lm[i] <= lm_z[i];

        // S3
        s3_mask <= s2_mask;
        s3_x <= s2_x;
        s3_y <= s2_y;
        for (i = 0; i < 4; i = i + 1) s3_ps[i] <= ps_z[i];
        s3_pm2 <= s2_pm[2];
        for (i = 0; i < 3*LANES; i = i + 1) s3_lm[i] <= s2_lm[i];

        // S4
        s4_mask <= s3_mask;
        s4_x <= s3_x;
        s4_y <= s3_y;
        s4_area <= as_z;
        for (i = 0; i < 3*LANES; i = i + 1) s4_edge[i] <= es_z[i];

        // [W]
        for (i = 0; i < WQ_DEPTH; i = i + 1) wq_addr[i] <= wq_addr_n[i];
        wq_wptr <= wq_wptr_n;
        wq_rptr <= wq_rptr_n;
        wq_cnt <= wq_cnt_n;
    end
end

// ============================================================================
// fp units
// ============================================================================
genvar gi;

generate
    // S0 : y differences
    for (gi = 0; gi < 9; gi = gi + 1) begin : G_DY
        fp_add U_FP_ADD_DY (
            .a(dy_a[gi]),
            .b(dy_b[gi]),
            .z(dy_z[gi])
        );
    end

    // S1 : shared products
    for (gi = 0; gi < 9; gi = gi + 1) begin : G_PM
        fp_mult U_FP_MULT_PM (
            .a(pm_a[gi]),
            .b(pm_b[gi]),
            .z(pm_z[gi])
        );
    end

    // S1 : lane products
    for (gi = 0; gi < 3*LANES; gi = gi + 1) begin : G_LM
        fp_mult U_FP_MULT_LM (
            .a(lm_a[gi]),
            .b(lm_b[gi]),
            .z(lm_z[gi])
        );
    end

    // S2 : partial sums
    for (gi = 0; gi < 4; gi = gi + 1) begin : G_PS
        fp_add U_FP_ADD_PS (
            .a(ps_a[gi]),
            .b(ps_b[gi]),
            .z(ps_z[gi])
        );
    end

    // S3 : lane edge sums
    for (gi = 0; gi < 3*LANES; gi = gi + 1) begin : G_ES
        fp_add U_FP_ADD_ES (
            .a(es_a[gi]),
            .b(es_b[gi]),
            .z(es_z[gi])
        );
    end
endgenerate

// S3 : triangle area
fp_add U_FP_ADD_AREA (
    .a(s3_ps[0]),
    .b(s3_pm2),
    .z(as_z)
);

endmodule
