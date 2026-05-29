// ============================================================================
// systolic_array.v — 4x4 Systolic Array for Matrix Multiplication
// ============================================================================
// Computes C = A x B where A, B are 4x4 matrices of 8-bit integers
//
// INTERFACE:
//   Inputs stream in one column/row per clock cycle:
//     a_in[i] = row i of matrix A, fed left edge, one element per cycle
//     b_in[j] = col j of matrix B, fed top edge, one element per cycle
//
//   Inputs are skewed (staggered) to align correctly in the array:
//     a_in row 0 starts at cycle 0
//     a_in row 1 starts at cycle 1  (1 cycle delay)
//     a_in row 2 starts at cycle 2  (2 cycle delay)
//     a_in row 3 starts at cycle 3  (3 cycle delay)
//     same staggering for b_in columns
//
//   After (N + 2*N - 1) = 11 cycles, all results are in acc[i][j]
//
// OUTPUT:
//   c_out[i][j] = 24-bit result of row i dot col j
//   valid_out   = high when all 16 results are ready
// ============================================================================

module systolic_array (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,

    // Matrix A inputs — row by row, pre-skewed by top module
    input  wire [7:0]  a_in_0,   // row 0
    input  wire [7:0]  a_in_1,   // row 1
    input  wire [7:0]  a_in_2,   // row 2
    input  wire [7:0]  a_in_3,   // row 3

    // Matrix B inputs — col by col, pre-skewed by top module
    input  wire [7:0]  b_in_0,   // col 0
    input  wire [7:0]  b_in_1,   // col 1
    input  wire [7:0]  b_in_2,   // col 2
    input  wire [7:0]  b_in_3,   // col 3

    // Results — C matrix (row-major)
    output wire [23:0] c_00, c_01, c_02, c_03,
    output wire [23:0] c_10, c_11, c_12, c_13,
    output wire [23:0] c_20, c_21, c_22, c_23,
    output wire [23:0] c_30, c_31, c_32, c_33,

    output reg         valid_out   // results ready
);

    // -------------------------------------------------------------------------
    // Internal wires — horizontal (a) and vertical (b) connections
    // a_wire[row][col] : activation passing right through row
    // b_wire[row][col] : weight passing down through col
    // -------------------------------------------------------------------------

    // a connections: 4 rows, 5 columns (0=input, 1-4=between PEs)
    wire [7:0] a_wire [0:3][0:4];
    // b connections: 5 rows (0=input, 1-4=between PEs), 4 cols
    wire [7:0] b_wire [0:4][0:3];

    // Connect external inputs to wire array
    assign a_wire[0][0] = a_in_0;
    assign a_wire[1][0] = a_in_1;
    assign a_wire[2][0] = a_in_2;
    assign a_wire[3][0] = a_in_3;

    assign b_wire[0][0] = b_in_0;
    assign b_wire[0][1] = b_in_1;
    assign b_wire[0][2] = b_in_2;
    assign b_wire[0][3] = b_in_3;

    // -------------------------------------------------------------------------
    // 4x4 PE array instantiation
    // pe_acc[row][col] : accumulated result at each PE
    // -------------------------------------------------------------------------
    wire [23:0] pe_acc [0:3][0:3];

    // Row 0
    pe pe_00 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[0][0]),.b_in(b_wire[0][0]),
              .a_out(a_wire[0][1]),.b_out(b_wire[1][0]),.acc(pe_acc[0][0]));
    pe pe_01 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[0][1]),.b_in(b_wire[0][1]),
              .a_out(a_wire[0][2]),.b_out(b_wire[1][1]),.acc(pe_acc[0][1]));
    pe pe_02 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[0][2]),.b_in(b_wire[0][2]),
              .a_out(a_wire[0][3]),.b_out(b_wire[1][2]),.acc(pe_acc[0][2]));
    pe pe_03 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[0][3]),.b_in(b_wire[0][3]),
              .a_out(a_wire[0][4]),.b_out(b_wire[1][3]),.acc(pe_acc[0][3]));

    // Row 1
    pe pe_10 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[1][0]),.b_in(b_wire[1][0]),
              .a_out(a_wire[1][1]),.b_out(b_wire[2][0]),.acc(pe_acc[1][0]));
    pe pe_11 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[1][1]),.b_in(b_wire[1][1]),
              .a_out(a_wire[1][2]),.b_out(b_wire[2][1]),.acc(pe_acc[1][1]));
    pe pe_12 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[1][2]),.b_in(b_wire[1][2]),
              .a_out(a_wire[1][3]),.b_out(b_wire[2][2]),.acc(pe_acc[1][2]));
    pe pe_13 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[1][3]),.b_in(b_wire[1][3]),
              .a_out(a_wire[1][4]),.b_out(b_wire[2][3]),.acc(pe_acc[1][3]));

    // Row 2
    pe pe_20 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[2][0]),.b_in(b_wire[2][0]),
              .a_out(a_wire[2][1]),.b_out(b_wire[3][0]),.acc(pe_acc[2][0]));
    pe pe_21 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[2][1]),.b_in(b_wire[2][1]),
              .a_out(a_wire[2][2]),.b_out(b_wire[3][1]),.acc(pe_acc[2][1]));
    pe pe_22 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[2][2]),.b_in(b_wire[2][2]),
              .a_out(a_wire[2][3]),.b_out(b_wire[3][2]),.acc(pe_acc[2][2]));
    pe pe_23 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[2][3]),.b_in(b_wire[2][3]),
              .a_out(a_wire[2][4]),.b_out(b_wire[3][3]),.acc(pe_acc[2][3]));

    // Row 3
    pe pe_30 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[3][0]),.b_in(b_wire[3][0]),
              .a_out(a_wire[3][1]),.b_out(b_wire[4][0]),.acc(pe_acc[3][0]));
    pe pe_31 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[3][1]),.b_in(b_wire[3][1]),
              .a_out(a_wire[3][2]),.b_out(b_wire[4][1]),.acc(pe_acc[3][1]));
    pe pe_32 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[3][2]),.b_in(b_wire[3][2]),
              .a_out(a_wire[3][3]),.b_out(b_wire[4][2]),.acc(pe_acc[3][2]));
    pe pe_33 (.clk(clk),.rst(rst),.en(en),
              .a_in(a_wire[3][3]),.b_in(b_wire[3][3]),
              .a_out(a_wire[3][4]),.b_out(b_wire[4][3]),.acc(pe_acc[3][3]));

    // -------------------------------------------------------------------------
    // Connect PE outputs to module outputs
    // -------------------------------------------------------------------------
    assign c_00 = pe_acc[0][0]; assign c_01 = pe_acc[0][1];
    assign c_02 = pe_acc[0][2]; assign c_03 = pe_acc[0][3];
    assign c_10 = pe_acc[1][0]; assign c_11 = pe_acc[1][1];
    assign c_12 = pe_acc[1][2]; assign c_13 = pe_acc[1][3];
    assign c_20 = pe_acc[2][0]; assign c_21 = pe_acc[2][1];
    assign c_22 = pe_acc[2][2]; assign c_23 = pe_acc[2][3];
    assign c_30 = pe_acc[3][0]; assign c_31 = pe_acc[3][1];
    assign c_32 = pe_acc[3][2]; assign c_33 = pe_acc[3][3];

    // -------------------------------------------------------------------------
    // Valid signal: results ready after (N-1 skew + N compute) = 7 cycles
    // We use cycle counter, reset on rst
    // -------------------------------------------------------------------------
    reg [3:0] cycle_count;

    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 4'd0;
            valid_out   <= 1'b0;
        end
        else if (en) begin
            if (cycle_count < 4'd7)
                cycle_count <= cycle_count + 4'd1;
            // valid after 7 cycles (0-indexed: cycle 7 = 8th posedge)
            valid_out <= (cycle_count >= 4'd6) ? 1'b1 : 1'b0;
        end
    end

endmodule
