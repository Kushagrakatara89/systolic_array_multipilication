// =============================================================================
// systolic_tb_top.sv — UVM Top-Level Testbench
// =============================================================================
// Instantiates:
//   1. Clock generator
//   2. systolic_if interface (SystemVerilog interface with clocking blocks)
//   3. systolic_top DUT (original Verilog RTL — unchanged)
//   4. Passes virtual interface to UVM config_db and calls run_test()
// =============================================================================

`timescale 1ns/1ps

// UVM macros & base classes
`include "uvm_macros.svh"
import uvm_pkg::*;

// Project source files
`include "systolic_if.sv"
`include "systolic_seq_item.sv"
`include "systolic_sequences.sv"
`include "systolic_driver.sv"
`include "systolic_monitor.sv"
`include "systolic_scoreboard.sv"
`include "systolic_coverage.sv"
`include "systolic_agent.sv"
`include "systolic_env.sv"
`include "systolic_tests.sv"

module systolic_tb_top;

    // -------------------------------------------------------------------------
    // Clock generation — 20 ns period (50 MHz)
    // -------------------------------------------------------------------------
    logic clk = 1'b0;
    always #10 clk = ~clk;

    // -------------------------------------------------------------------------
    // Interface instance
    // -------------------------------------------------------------------------
    systolic_if dut_if(.clk(clk));

    // -------------------------------------------------------------------------
    // DUT instance — original Verilog RTL, untouched
    // -------------------------------------------------------------------------
    systolic_top dut (
        .clk      (clk),
        .rst      (dut_if.rst),
        .start    (dut_if.start),
        .matrix_a (dut_if.matrix_a),
        .matrix_b (dut_if.matrix_b),
        .matrix_c (dut_if.matrix_c),
        .valid_out(dut_if.valid_out)
    );

    // -------------------------------------------------------------------------
    // UVM start-up
    // -------------------------------------------------------------------------
    initial begin
        // Register virtual interface in config_db so driver & monitor can find it
        uvm_config_db #(virtual systolic_if)::set(
            null,               // from root
            "uvm_test_top.*",   // path pattern matching all components
            "vif",              // key name
            dut_if              // the interface handle
        );

        // Start the test selected via +UVM_TESTNAME=<test_name>
        // Default: test_comprehensive if not specified
        run_test("test_comprehensive");
    end

    // -------------------------------------------------------------------------
    // Watchdog — kill simulation if it hangs
    // -------------------------------------------------------------------------
    initial begin
        #1_000_000;  // 1 ms at this timescale
        `uvm_fatal("WATCHDOG", "Simulation timeout! Check for hung sequences.")
    end

    // -------------------------------------------------------------------------
    // Optional: dump waves
    // -------------------------------------------------------------------------
    initial begin
        if ($test$plusargs("WAVES")) begin
            $dumpfile("systolic_uvm.vcd");
            $dumpvars(0, systolic_tb_top);
        end
    end

endmodule : systolic_tb_top
