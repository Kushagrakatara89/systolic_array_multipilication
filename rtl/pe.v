// ============================================================================
// pe.v — Processing Element (PE) for 4x4 Systolic Array
// ============================================================================
// Each PE performs: acc = acc + (a_in * b_in)
// a_in  : 8-bit input activation — passes through horizontally (left to right)
// b_in  : 8-bit weight          — passes through vertically   (top to bottom)
// acc   : 24-bit accumulated result (8x8=16 bits, x4 adds = 18 bits, safe at 24)
//
// Dataflow: Output Stationary
//   - Weights flow top to bottom
//   - Activations flow left to right
//   - Each PE accumulates its partial sum locally
// ============================================================================

module pe (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,          // enable: high when valid data flowing

    // Data inputs
    input  wire [7:0]  a_in,        // activation from left
    input  wire [7:0]  b_in,        // weight from top

    // Pass-through outputs (to next PE)
    output reg  [7:0]  a_out,       // activation to right
    output reg  [7:0]  b_out,       // weight to bottom

    // Accumulated result
    output reg  [23:0] acc          // partial sum (stays in this PE)
);

    always @(posedge clk) begin
        if (rst) begin
            a_out <= 8'd0;
            b_out <= 8'd0;
            acc   <= 24'd0;
        end
        else if (en) begin
            // Pass data to neighbours
            a_out <= a_in;
            b_out <= b_in;
            // Multiply and accumulate
            acc   <= acc + ({{16{1'b0}}, a_in} * {{16{1'b0}}, b_in});
        end
    end

endmodule
