// =============================================================================
// systolic_coverage.sv — Functional Coverage Collector
// =============================================================================
// Collects functional coverage on the systolic array testbench.
// Covers: operand value ranges, matrix patterns, and result magnitude bins.
// Connected as a second subscriber on the monitor's analysis port.
// =============================================================================

`ifndef SYSTOLIC_COVERAGE_SV
`define SYSTOLIC_COVERAGE_SV

class systolic_coverage extends uvm_subscriber #(systolic_seq_item);
    `uvm_component_utils(systolic_coverage)

    // Most-recently received item — used inside covergroups
    systolic_seq_item curr_item;

    // -------------------------------------------------------------------------
    // Covergroup 1: Operand Value Bins
    // -------------------------------------------------------------------------
    covergroup cg_operand_values;
        // Sample one representative element (A[0][0], B[0][0]) for range coverage
        cp_a00: coverpoint curr_item.A[0][0] {
            bins zero        = {0};
            bins small       = {[1:15]};
            bins mid         = {[16:127]};
            bins large       = {[128:254]};
            bins max_val     = {255};
        }
        cp_b00: coverpoint curr_item.B[0][0] {
            bins zero        = {0};
            bins small       = {[1:15]};
            bins mid         = {[16:127]};
            bins large       = {[128:254]};
            bins max_val     = {255};
        }
        // Cross: both zero, both max, mixed
        cx_ab: cross cp_a00, cp_b00;
    endgroup

    // -------------------------------------------------------------------------
    // Covergroup 2: Matrix Patterns
    // -------------------------------------------------------------------------
    covergroup cg_matrix_patterns;
        // Is A the identity matrix?
        cp_a_identity: coverpoint (is_identity(curr_item.A)) {
            bins is_id  = {1};
            bins not_id = {0};
        }
        // Is B the identity matrix?
        cp_b_identity: coverpoint (is_identity(curr_item.B)) {
            bins is_id  = {1};
            bins not_id = {0};
        }
        // Are all elements of A equal?
        cp_a_uniform: coverpoint (is_uniform(curr_item.A)) {
            bins uniform     = {1};
            bins not_uniform = {0};
        }
        // Is A a zero matrix?
        cp_a_zero: coverpoint (is_zero(curr_item.A)) {
            bins zero     = {1};
            bins not_zero = {0};
        }
        cp_b_zero: coverpoint (is_zero(curr_item.B)) {
            bins zero     = {1};
            bins not_zero = {0};
        }
    endgroup

    // -------------------------------------------------------------------------
    // Covergroup 3: Result Magnitude
    // -------------------------------------------------------------------------
    covergroup cg_result_magnitude;
        // C[0][0] result magnitude bins
        cp_c00: coverpoint curr_item.C_actual[0][0] {
            bins zero        = {0};
            bins small       = {[1:255]};
            bins mid         = {[256:65535]};
            bins large       = {[65536:16776960]};
            bins max_stress  = {[16776961:$]};  // near 24-bit max
        }
    endgroup

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name, uvm_component parent);
        super.new(name, parent);
        cg_operand_values  = new();
        cg_matrix_patterns = new();
        cg_result_magnitude = new();
    endfunction

    // -------------------------------------------------------------------------
    // write(): called by analysis port
    // -------------------------------------------------------------------------
    function void write(systolic_seq_item t);
        curr_item = t;
        cg_operand_values.sample();
        cg_matrix_patterns.sample();
        cg_result_magnitude.sample();
    endfunction

    // -------------------------------------------------------------------------
    // report_phase: print coverage summary
    // -------------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        `uvm_info("COV",
            $sformatf("Operand-value coverage   : %.1f%%", cg_operand_values.get_coverage()),
            UVM_NONE)
        `uvm_info("COV",
            $sformatf("Matrix-pattern coverage  : %.1f%%", cg_matrix_patterns.get_coverage()),
            UVM_NONE)
        `uvm_info("COV",
            $sformatf("Result-magnitude coverage: %.1f%%", cg_result_magnitude.get_coverage()),
            UVM_NONE)
    endfunction

    // -------------------------------------------------------------------------
    // Helper functions used inside covergroups
    // -------------------------------------------------------------------------
    function automatic bit is_identity(bit [7:0] m[4][4]);
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                if (m[i][j] !== (i == j ? 8'd1 : 8'd0)) return 0;
        return 1;
    endfunction

    function automatic bit is_uniform(bit [7:0] m[4][4]);
        bit [7:0] ref_val = m[0][0];
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                if (m[i][j] !== ref_val) return 0;
        return 1;
    endfunction

    function automatic bit is_zero(bit [7:0] m[4][4]);
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                if (m[i][j] !== 8'd0) return 0;
        return 1;
    endfunction

endclass : systolic_coverage

`endif // SYSTOLIC_COVERAGE_SV
