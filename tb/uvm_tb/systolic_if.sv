// =============================================================================
// systolic_if.sv — SystemVerilog Interface for 4x4 Systolic Array
// =============================================================================
// Wraps all DUT ports into a single virtual interface that the UVM
// driver, monitor, and scoreboard share through the config database.
// =============================================================================

`ifndef SYSTOLIC_IF_SV
`define SYSTOLIC_IF_SV

interface systolic_if (input logic clk);

    // -------------------------------------------------------------------------
    // DUT control / data signals
    // -------------------------------------------------------------------------
    logic         rst;
    logic         start;
    logic [127:0] matrix_a;
    logic [127:0] matrix_b;
    logic [383:0] matrix_c;
    logic         valid_out;

    // -------------------------------------------------------------------------
    // Clocking block — driver side (inputs to DUT driven 1ns before posedge)
    // -------------------------------------------------------------------------
    clocking driver_cb @(posedge clk);
        default input #1 output #1;
        output rst;
        output start;
        output matrix_a;
        output matrix_b;
        input  matrix_c;
        input  valid_out;
    endclocking

    // -------------------------------------------------------------------------
    // Clocking block — monitor side (samples 1ns after posedge)
    // -------------------------------------------------------------------------
    clocking monitor_cb @(posedge clk);
        default input #1;
        input rst;
        input start;
        input matrix_a;
        input matrix_b;
        input matrix_c;
        input valid_out;
    endclocking

    // -------------------------------------------------------------------------
    // Modports
    // -------------------------------------------------------------------------
    modport drv_mp  (clocking driver_cb,  input clk, output rst);
    modport mon_mp  (clocking monitor_cb, input clk);

endinterface : systolic_if

`endif // SYSTOLIC_IF_SV
