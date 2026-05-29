// ============================================================================
// systolic_top.v — Packed Bus Interface (ASIC friendly)
// ============================================================================
// Matrix A and B packed as single wide buses:
//   matrix_a[127:0] = {A[0][0], A[0][1], A[0][2], A[0][3],
//                      A[1][0], A[1][1], A[1][2], A[1][3],
//                      A[2][0], A[2][1], A[2][2], A[2][3],
//                      A[3][0], A[3][1], A[3][2], A[3][3]}
//   Each element = 8 bits, row-major order
//   matrix_b same format (row-major)
//   matrix_c = 16 results x 24 bits = 384 bits, row-major
//
// Total IO pins: clk(1) + rst(1) + start(1) + A(128) + B(128) + C(384) + valid(1) = 644
// But as buses they count as MUCH fewer physical ports in OpenLane
// ============================================================================

module systolic_top (
    input  wire          clk,
    input  wire          rst,
    input  wire          start,

    // Matrix A — 4x4 of 8-bit values, row-major packed
    input  wire [127:0]  matrix_a,

    // Matrix B — 4x4 of 8-bit values, row-major packed
    input  wire [127:0]  matrix_b,

    // Matrix C output — 4x4 of 24-bit results, row-major packed
    output wire [383:0]  matrix_c,

    output wire          valid_out
);

    // -------------------------------------------------------------------------
    // Unpack matrix_a into individual row elements
    // matrix_a[127:120]=A[0][0], [119:112]=A[0][1], ... [7:0]=A[3][3]
    // -------------------------------------------------------------------------
    wire [7:0] a_row0_0, a_row0_1, a_row0_2, a_row0_3;
    wire [7:0] a_row1_0, a_row1_1, a_row1_2, a_row1_3;
    wire [7:0] a_row2_0, a_row2_1, a_row2_2, a_row2_3;
    wire [7:0] a_row3_0, a_row3_1, a_row3_2, a_row3_3;

    assign a_row0_0 = matrix_a[127:120];
    assign a_row0_1 = matrix_a[119:112];
    assign a_row0_2 = matrix_a[111:104];
    assign a_row0_3 = matrix_a[103:96];
    assign a_row1_0 = matrix_a[95:88];
    assign a_row1_1 = matrix_a[87:80];
    assign a_row1_2 = matrix_a[79:72];
    assign a_row1_3 = matrix_a[71:64];
    assign a_row2_0 = matrix_a[63:56];
    assign a_row2_1 = matrix_a[55:48];
    assign a_row2_2 = matrix_a[47:40];
    assign a_row2_3 = matrix_a[39:32];
    assign a_row3_0 = matrix_a[31:24];
    assign a_row3_1 = matrix_a[23:16];
    assign a_row3_2 = matrix_a[15:8];
    assign a_row3_3 = matrix_a[7:0];

    // -------------------------------------------------------------------------
    // Unpack matrix_b into individual column elements
    // matrix_b stored row-major: B[r][c] = matrix_b[(15-(r*4+c))*8 +: 8]
    // For systolic array we need column access: B_col[c][r]
    // -------------------------------------------------------------------------
    wire [7:0] b_col0_0, b_col0_1, b_col0_2, b_col0_3;
    wire [7:0] b_col1_0, b_col1_1, b_col1_2, b_col1_3;
    wire [7:0] b_col2_0, b_col2_1, b_col2_2, b_col2_3;
    wire [7:0] b_col3_0, b_col3_1, b_col3_2, b_col3_3;

    // B[r][c] = matrix_b[(15 - (r*4 + c))*8 +: 8]
    // Col 0: B[0][0], B[1][0], B[2][0], B[3][0]
    assign b_col0_0 = matrix_b[127:120]; // B[0][0]
    assign b_col0_1 = matrix_b[95:88];   // B[1][0]
    assign b_col0_2 = matrix_b[63:56];   // B[2][0]
    assign b_col0_3 = matrix_b[31:24];   // B[3][0]
    // Col 1: B[0][1], B[1][1], B[2][1], B[3][1]
    assign b_col1_0 = matrix_b[119:112]; // B[0][1]
    assign b_col1_1 = matrix_b[87:80];   // B[1][1]
    assign b_col1_2 = matrix_b[55:48];   // B[2][1]
    assign b_col1_3 = matrix_b[23:16];   // B[3][1]
    // Col 2: B[0][2], B[1][2], B[2][2], B[3][2]
    assign b_col2_0 = matrix_b[111:104]; // B[0][2]
    assign b_col2_1 = matrix_b[79:72];   // B[1][2]
    assign b_col2_2 = matrix_b[47:40];   // B[2][2]
    assign b_col2_3 = matrix_b[15:8];    // B[3][2]
    // Col 3: B[0][3], B[1][3], B[2][3], B[3][3]
    assign b_col3_0 = matrix_b[103:96];  // B[0][3]
    assign b_col3_1 = matrix_b[71:64];   // B[1][3]
    assign b_col3_2 = matrix_b[39:32];   // B[2][3]
    assign b_col3_3 = matrix_b[7:0];     // B[3][3]

    // -------------------------------------------------------------------------
    // State machine — input skewing
    // -------------------------------------------------------------------------
    reg [3:0] step;
    reg       running;

    always @(posedge clk) begin
        if (rst) begin
            step    <= 4'd0;
            running <= 1'b0;
        end
        else if (start) begin
            step    <= 4'd0;
            running <= 1'b1;
        end
        else if (running) begin
            if (step == 4'd10) begin
                running <= 1'b0;
                step    <= 4'd0;
            end
            else
                step <= step + 4'd1;
        end
    end

    // -------------------------------------------------------------------------
    // Input skewing
    // -------------------------------------------------------------------------
    reg [7:0] a0, a1, a2, a3;
    reg [7:0] b0, b1, b2, b3;

    always @(*) begin
        // Row 0: no delay
        case (step)
            4'd0: a0 = running ? a_row0_0 : 8'd0;
            4'd1: a0 = running ? a_row0_1 : 8'd0;
            4'd2: a0 = running ? a_row0_2 : 8'd0;
            4'd3: a0 = running ? a_row0_3 : 8'd0;
            default: a0 = 8'd0;
        endcase
        // Row 1: 1 cycle delay
        case (step)
            4'd1: a1 = running ? a_row1_0 : 8'd0;
            4'd2: a1 = running ? a_row1_1 : 8'd0;
            4'd3: a1 = running ? a_row1_2 : 8'd0;
            4'd4: a1 = running ? a_row1_3 : 8'd0;
            default: a1 = 8'd0;
        endcase
        // Row 2: 2 cycle delay
        case (step)
            4'd2: a2 = running ? a_row2_0 : 8'd0;
            4'd3: a2 = running ? a_row2_1 : 8'd0;
            4'd4: a2 = running ? a_row2_2 : 8'd0;
            4'd5: a2 = running ? a_row2_3 : 8'd0;
            default: a2 = 8'd0;
        endcase
        // Row 3: 3 cycle delay
        case (step)
            4'd3: a3 = running ? a_row3_0 : 8'd0;
            4'd4: a3 = running ? a_row3_1 : 8'd0;
            4'd5: a3 = running ? a_row3_2 : 8'd0;
            4'd6: a3 = running ? a_row3_3 : 8'd0;
            default: a3 = 8'd0;
        endcase
        // Col 0: no delay
        case (step)
            4'd0: b0 = running ? b_col0_0 : 8'd0;
            4'd1: b0 = running ? b_col0_1 : 8'd0;
            4'd2: b0 = running ? b_col0_2 : 8'd0;
            4'd3: b0 = running ? b_col0_3 : 8'd0;
            default: b0 = 8'd0;
        endcase
        // Col 1: 1 cycle delay
        case (step)
            4'd1: b1 = running ? b_col1_0 : 8'd0;
            4'd2: b1 = running ? b_col1_1 : 8'd0;
            4'd3: b1 = running ? b_col1_2 : 8'd0;
            4'd4: b1 = running ? b_col1_3 : 8'd0;
            default: b1 = 8'd0;
        endcase
        // Col 2: 2 cycle delay
        case (step)
            4'd2: b2 = running ? b_col2_0 : 8'd0;
            4'd3: b2 = running ? b_col2_1 : 8'd0;
            4'd4: b2 = running ? b_col2_2 : 8'd0;
            4'd5: b2 = running ? b_col2_3 : 8'd0;
            default: b2 = 8'd0;
        endcase
        // Col 3: 3 cycle delay
        case (step)
            4'd3: b3 = running ? b_col3_0 : 8'd0;
            4'd4: b3 = running ? b_col3_1 : 8'd0;
            4'd5: b3 = running ? b_col3_2 : 8'd0;
            4'd6: b3 = running ? b_col3_3 : 8'd0;
            default: b3 = 8'd0;
        endcase
    end

    // -------------------------------------------------------------------------
    // Systolic array
    // -------------------------------------------------------------------------
    wire [23:0] c_00, c_01, c_02, c_03;
    wire [23:0] c_10, c_11, c_12, c_13;
    wire [23:0] c_20, c_21, c_22, c_23;
    wire [23:0] c_30, c_31, c_32, c_33;

    systolic_array sa (
        .clk(clk), .rst(rst), .en(running),
        .a_in_0(a0), .a_in_1(a1), .a_in_2(a2), .a_in_3(a3),
        .b_in_0(b0), .b_in_1(b1), .b_in_2(b2), .b_in_3(b3),
        .c_00(c_00),.c_01(c_01),.c_02(c_02),.c_03(c_03),
        .c_10(c_10),.c_11(c_11),.c_12(c_12),.c_13(c_13),
        .c_20(c_20),.c_21(c_21),.c_22(c_22),.c_23(c_23),
        .c_30(c_30),.c_31(c_31),.c_32(c_32),.c_33(c_33),
        .valid_out(valid_out)
    );

    // -------------------------------------------------------------------------
    // Pack results into matrix_c bus (row-major, 24 bits each)
    // -------------------------------------------------------------------------
    assign matrix_c[383:360] = c_00; assign matrix_c[359:336] = c_01;
    assign matrix_c[335:312] = c_02; assign matrix_c[311:288] = c_03;
    assign matrix_c[287:264] = c_10; assign matrix_c[263:240] = c_11;
    assign matrix_c[239:216] = c_12; assign matrix_c[215:192] = c_13;
    assign matrix_c[191:168] = c_20; assign matrix_c[167:144] = c_21;
    assign matrix_c[143:120] = c_22; assign matrix_c[119:96]  = c_23;
    assign matrix_c[95:72]   = c_30; assign matrix_c[71:48]   = c_31;
    assign matrix_c[47:24]   = c_32; assign matrix_c[23:0]    = c_33;

endmodule
