// =============================================================================
// systolic_seq_item.sv — UVM Sequence Item (Transaction)
// =============================================================================
// Represents one matrix-multiply stimulus + expected response.
// The sequence randomises A & B; the scoreboard computes the golden C.
// =============================================================================

`ifndef SYSTOLIC_SEQ_ITEM_SV
`define SYSTOLIC_SEQ_ITEM_SV

class systolic_seq_item extends uvm_sequence_item;

    `uvm_object_utils(systolic_seq_item)

    // -------------------------------------------------------------------------
    // Stimulus fields — randomisable
    // -------------------------------------------------------------------------
    rand bit [7:0] A [4][4];   // 4x4 matrix of 8-bit activations
    rand bit [7:0] B [4][4];   // 4x4 matrix of 8-bit weights

    // -------------------------------------------------------------------------
    // Response field — filled by scoreboard / monitor
    // -------------------------------------------------------------------------
    bit [23:0] C_expected [4][4];   // golden result computed by scoreboard
    bit [23:0] C_actual   [4][4];   // result captured from DUT

    // -------------------------------------------------------------------------
    // Constraints
    // -------------------------------------------------------------------------
    // Default: any 8-bit values
    constraint c_default {};

    // Useful named constraint sets (activated by derived sequences)
    constraint c_small_values {
        foreach (A[i,j]) A[i][j] inside {[0:15]};
        foreach (B[i,j]) B[i][j] inside {[0:15]};
    }

    constraint c_identity_b {
        foreach (B[i,j]) B[i][j] == (i == j ? 8'd1 : 8'd0);
    }

    constraint c_all_ones {
        foreach (A[i,j]) A[i][j] == 8'd1;
        foreach (B[i,j]) B[i][j] == 8'd1;
    }

    constraint c_max_values {
        foreach (A[i,j]) A[i][j] == 8'hFF;
        foreach (B[i,j]) B[i][j] == 8'hFF;
    }

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "systolic_seq_item");
        super.new(name);
    endfunction

    // -------------------------------------------------------------------------
    // Helper: compute golden C = A x B in software
    // -------------------------------------------------------------------------
    function void compute_expected();
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++) begin
                C_expected[i][j] = 24'd0;
                for (int k = 0; k < 4; k++)
                    C_expected[i][j] += 24'(A[i][k]) * 24'(B[k][j]);
            end
    endfunction

    // -------------------------------------------------------------------------
    // Helper: pack A into 128-bit bus (row-major, MSB first)
    // -------------------------------------------------------------------------
    function bit [127:0] pack_A();
        bit [127:0] packed = '0;
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                packed[(15 - (i*4 + j))*8 +: 8] = A[i][j];
        return packed;
    endfunction

    // -------------------------------------------------------------------------
    // Helper: pack B into 128-bit bus (row-major, MSB first)
    // -------------------------------------------------------------------------
    function bit [127:0] pack_B();
        bit [127:0] packed = '0;
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                packed[(15 - (i*4 + j))*8 +: 8] = B[i][j];
        return packed;
    endfunction

    // -------------------------------------------------------------------------
    // Helper: unpack 384-bit C bus back to 2D array
    // -------------------------------------------------------------------------
    function void unpack_C(input bit [383:0] raw);
        for (int i = 0; i < 4; i++)
            for (int j = 0; j < 4; j++)
                C_actual[i][j] = raw[(15 - (i*4 + j))*24 +: 24];
    endfunction

    // -------------------------------------------------------------------------
    // UVM field macros for printing / comparison / copy
    // -------------------------------------------------------------------------
    function string convert2string();
        string s = "\n--- systolic_seq_item ---\n";
        s = {s, "  Matrix A:\n"};
        for (int i = 0; i < 4; i++) begin
            s = {s, "    ["};
            for (int j = 0; j < 4; j++)
                s = {s, $sformatf("%4d ", A[i][j])};
            s = {s, "]\n"};
        end
        s = {s, "  Matrix B:\n"};
        for (int i = 0; i < 4; i++) begin
            s = {s, "    ["};
            for (int j = 0; j < 4; j++)
                s = {s, $sformatf("%4d ", B[i][j])};
            s = {s, "]\n"};
        end
        s = {s, "  Expected C:\n"};
        for (int i = 0; i < 4; i++) begin
            s = {s, "    ["};
            for (int j = 0; j < 4; j++)
                s = {s, $sformatf("%8d ", C_expected[i][j])};
            s = {s, "]\n"};
        end
        return s;
    endfunction

endclass : systolic_seq_item

`endif // SYSTOLIC_SEQ_ITEM_SV
