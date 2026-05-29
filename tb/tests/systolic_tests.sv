// =============================================================================
// systolic_tests.sv — UVM Base Test + All Scenario Tests
// =============================================================================

`ifndef SYSTOLIC_TESTS_SV
`define SYSTOLIC_TESTS_SV

// -----------------------------------------------------------------------------
// BASE TEST — sets up env, virtual interface, and run-time overrides
// -----------------------------------------------------------------------------
class systolic_base_test extends uvm_test;
    `uvm_component_utils(systolic_base_test)

    systolic_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = systolic_env::type_id::create("env", this);
    endfunction

    // Convenience: run any sequence on the agent's sequencer
    task run_seq(systolic_base_seq seq);
        seq.start(env.agent.sequencer);
    endtask

    function void end_of_elaboration_phase(uvm_phase phase);
        uvm_top.print_topology();
    endfunction
endclass

// -----------------------------------------------------------------------------
// TEST 1: Sanity — A × I = A
// -----------------------------------------------------------------------------
class test_identity extends systolic_base_test;
    `uvm_component_utils(test_identity)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_identity_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_identity: A x I = A ===", UVM_NONE)
        seq = systolic_identity_seq::type_id::create("seq");
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 2: All-ones check → every C[i][j] = 4
// -----------------------------------------------------------------------------
class test_all_ones extends systolic_base_test;
    `uvm_component_utils(test_all_ones)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_all_ones_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_all_ones: 1s x 1s = 4 everywhere ===", UVM_NONE)
        seq = systolic_all_ones_seq::type_id::create("seq");
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 3: Max-value stress
// -----------------------------------------------------------------------------
class test_max_stress extends systolic_base_test;
    `uvm_component_utils(test_max_stress)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_max_stress_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_max_stress: 0xFF x 0xFF ===", UVM_NONE)
        seq = systolic_max_stress_seq::type_id::create("seq");
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 4: Small-value burst (8 transactions, A,B ∈ [0:15])
// -----------------------------------------------------------------------------
class test_small_burst extends systolic_base_test;
    `uvm_component_utils(test_small_burst)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_small_burst_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_small_burst: 8 small-value transactions ===", UVM_NONE)
        seq = systolic_small_burst_seq::type_id::create("seq");
        seq.num_txns = 8;
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 5: Diagonal matrix scaling
// -----------------------------------------------------------------------------
class test_diagonal extends systolic_base_test;
    `uvm_component_utils(test_diagonal)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_diag_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_diagonal: diag(1,2,3,4) x rows of [1,2,3,4] ===", UVM_NONE)
        seq = systolic_diag_seq::type_id::create("seq");
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 6: Full random regression (20 random transactions)
// -----------------------------------------------------------------------------
class test_random_regression extends systolic_base_test;
    `uvm_component_utils(test_random_regression)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        systolic_random_burst_seq seq;
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_random_regression: 20 fully-random transactions ===", UVM_NONE)
        seq = systolic_random_burst_seq::type_id::create("seq");
        seq.num_txns = 20;
        run_seq(seq);
        phase.drop_objection(this);
    endtask
endclass

// -----------------------------------------------------------------------------
// TEST 7: Comprehensive — runs ALL sequences in order
// -----------------------------------------------------------------------------
class test_comprehensive extends systolic_base_test;
    `uvm_component_utils(test_comprehensive)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        `uvm_info("TEST", "=== test_comprehensive: all scenarios ===", UVM_NONE)

        begin
            systolic_identity_seq   s1 = systolic_identity_seq::type_id::create("s1");
            systolic_all_ones_seq   s2 = systolic_all_ones_seq::type_id::create("s2");
            systolic_max_stress_seq s3 = systolic_max_stress_seq::type_id::create("s3");
            systolic_diag_seq       s4 = systolic_diag_seq::type_id::create("s4");
            systolic_small_burst_seq s5 = systolic_small_burst_seq::type_id::create("s5");
            systolic_random_burst_seq s6 = systolic_random_burst_seq::type_id::create("s6");
            s5.num_txns = 5;
            s6.num_txns = 10;
            run_seq(s1);
            run_seq(s2);
            run_seq(s3);
            run_seq(s4);
            run_seq(s5);
            run_seq(s6);
        end

        phase.drop_objection(this);
    endtask
endclass

`endif // SYSTOLIC_TESTS_SV
