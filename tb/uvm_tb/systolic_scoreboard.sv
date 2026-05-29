// =============================================================================
// systolic_scoreboard.sv — UVM Scoreboard
// =============================================================================
// Receives captured transactions from the monitor. For each transaction it
// re-computes the golden C = A×B, compares with the DUT output element by
// element, and tracks pass/fail statistics reported at end_of_elaboration.
// =============================================================================

`ifndef SYSTOLIC_SCOREBOARD_SV
`define SYSTOLIC_SCOREBOARD_SV

class systolic_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(systolic_scoreboard)

    // Analysis export — connected to monitor's ap
    uvm_analysis_imp #(systolic_seq_item, systolic_scoreboard) analysis_export;

    // Statistics
    int unsigned pass_count = 0;
    int unsigned fail_count = 0;
    int unsigned txn_count  = 0;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        analysis_export = new("analysis_export", this);
    endfunction

    // -------------------------------------------------------------------------
    // write(): called by analysis port whenever monitor publishes a transaction
    // -------------------------------------------------------------------------
    function void write(systolic_seq_item item);
        bit [23:0] golden [4][4];
        bit        txn_pass = 1'b1;

        txn_count++;

        // Compute golden result
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++) begin
                golden[i][j] = 24'd0;
                for (int k = 0; k < 4; k++)
                    golden[i][j] += 24'(item.A[i][k]) * 24'(item.B[k][j]);
            end

        // Compare element by element
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++) begin
                if (item.C_actual[i][j] !== golden[i][j]) begin
                    `uvm_error("SB",
                        $sformatf("MISMATCH @ C[%0d][%0d]: got=%0d  expected=%0d  (TXN#%0d)",
                            i, j, item.C_actual[i][j], golden[i][j], txn_count))
                    txn_pass = 1'b0;
                    fail_count++;
                end else begin
                    pass_count++;
                    `uvm_info("SB",
                        $sformatf("PASS C[%0d][%0d]=%0d (TXN#%0d)",
                            i, j, item.C_actual[i][j], txn_count), UVM_HIGH)
                end
            end

        if (txn_pass)
            `uvm_info("SB", $sformatf("TXN #%0d: ALL 16 ELEMENTS PASS", txn_count), UVM_MEDIUM)
        else
            `uvm_error("SB", $sformatf("TXN #%0d: FAILURES DETECTED", txn_count))
    endfunction

    // -------------------------------------------------------------------------
    // report_phase: print summary
    // -------------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        `uvm_info("SB", "============================================", UVM_NONE)
        `uvm_info("SB", "           SCOREBOARD SUMMARY               ", UVM_NONE)
        `uvm_info("SB", "============================================", UVM_NONE)
        `uvm_info("SB", $sformatf("  Transactions : %0d", txn_count),  UVM_NONE)
        `uvm_info("SB", $sformatf("  Element PASS : %0d", pass_count), UVM_NONE)
        `uvm_info("SB", $sformatf("  Element FAIL : %0d", fail_count), UVM_NONE)
        if (fail_count == 0)
            `uvm_info("SB", "  STATUS       : ** ALL TESTS PASSED **",  UVM_NONE)
        else
            `uvm_error("SB", $sformatf("  STATUS       : %0d FAILURES", fail_count))
        `uvm_info("SB", "============================================", UVM_NONE)
    endfunction

endclass : systolic_scoreboard

`endif // SYSTOLIC_SCOREBOARD_SV
