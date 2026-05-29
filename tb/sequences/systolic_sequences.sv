// =============================================================================
// systolic_sequences.sv — UVM Sequences for Systolic Array Testbench
// =============================================================================
// Contains a library of sequences, each targeting a specific test scenario.
// All sequences extend systolic_base_seq for common pre/post body hooks.
// =============================================================================

`ifndef SYSTOLIC_SEQUENCES_SV
`define SYSTOLIC_SEQUENCES_SV

// -----------------------------------------------------------------------------
// Base sequence — override pre_body / post_body for grabber if needed
// -----------------------------------------------------------------------------
class systolic_base_seq extends uvm_sequence #(systolic_seq_item);
    `uvm_object_utils(systolic_base_seq)
    function new(string name = "systolic_base_seq"); super.new(name); endfunction
endclass

// -----------------------------------------------------------------------------
// SEQ 1: Single random transaction
// -----------------------------------------------------------------------------
class systolic_rand_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_rand_seq)
    function new(string name = "systolic_rand_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        item = systolic_seq_item::type_id::create("item");
        start_item(item);
        if (!item.randomize())
            `uvm_fatal("SEQ", "Randomization failed")
        item.compute_expected();
        finish_item(item);
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 2: A × I = A  (identity check)
// -----------------------------------------------------------------------------
class systolic_identity_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_identity_seq)
    function new(string name = "systolic_identity_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        item = systolic_seq_item::type_id::create("item");
        start_item(item);
        if (!item.randomize() with { c_identity_b; })
            `uvm_fatal("SEQ", "Identity randomization failed")
        item.compute_expected();
        finish_item(item);
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 3: All-ones matrices → every C[i][j] = 4
// -----------------------------------------------------------------------------
class systolic_all_ones_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_all_ones_seq)
    function new(string name = "systolic_all_ones_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        item = systolic_seq_item::type_id::create("item");
        start_item(item);
        if (!item.randomize() with { c_all_ones; })
            `uvm_fatal("SEQ", "All-ones randomization failed")
        item.compute_expected();
        finish_item(item);
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 4: Max overflow stress — 0xFF × 0xFF accumulates to 24-bit max stress
// -----------------------------------------------------------------------------
class systolic_max_stress_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_max_stress_seq)
    function new(string name = "systolic_max_stress_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        item = systolic_seq_item::type_id::create("item");
        start_item(item);
        if (!item.randomize() with { c_max_values; })
            `uvm_fatal("SEQ", "Max-values randomization failed")
        item.compute_expected();
        finish_item(item);
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 5: Small-value burst — run N random transactions with small operands
// -----------------------------------------------------------------------------
class systolic_small_burst_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_small_burst_seq)

    int unsigned num_txns = 8;

    function new(string name = "systolic_small_burst_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        repeat (num_txns) begin
            item = systolic_seq_item::type_id::create("item");
            start_item(item);
            if (!item.randomize() with { c_small_values; })
                `uvm_fatal("SEQ", "Small-burst randomization failed")
            item.compute_expected();
            finish_item(item);
        end
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 6: Full-random burst — N fully random transactions
// -----------------------------------------------------------------------------
class systolic_random_burst_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_random_burst_seq)

    int unsigned num_txns = 20;

    function new(string name = "systolic_random_burst_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        repeat (num_txns) begin
            item = systolic_seq_item::type_id::create("item");
            start_item(item);
            if (!item.randomize())
                `uvm_fatal("SEQ", "Random burst randomization failed")
            item.compute_expected();
            finish_item(item);
        end
    endtask
endclass

// -----------------------------------------------------------------------------
// SEQ 7: Diagonal A × B (diagonal A scales rows of B)
// -----------------------------------------------------------------------------
class systolic_diag_seq extends systolic_base_seq;
    `uvm_object_utils(systolic_diag_seq)
    function new(string name = "systolic_diag_seq"); super.new(name); endfunction

    task body();
        systolic_seq_item item;
        item = systolic_seq_item::type_id::create("item");
        start_item(item);
        // Diagonal A
        void'(item.randomize() with {
            foreach (A[i,j]) A[i][j] == (i == j ? 8'(i+1) : 8'd0);
            foreach (B[i,j]) B[i][j] == 8'(i+1);
        });
        item.compute_expected();
        finish_item(item);
    endtask
endclass

`endif // SYSTOLIC_SEQUENCES_SV
