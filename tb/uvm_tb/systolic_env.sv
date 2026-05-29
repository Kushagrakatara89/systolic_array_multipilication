// =============================================================================
// systolic_env.sv — UVM Environment
// =============================================================================
// Top-level environment: instantiates the agent, scoreboard, and coverage
// collector, then wires their analysis ports together.
// =============================================================================

`ifndef SYSTOLIC_ENV_SV
`define SYSTOLIC_ENV_SV

class systolic_env extends uvm_env;
    `uvm_component_utils(systolic_env)

    systolic_agent      agent;
    systolic_scoreboard scoreboard;
    systolic_coverage   coverage;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent      = systolic_agent::type_id::create("agent", this);
        scoreboard = systolic_scoreboard::type_id::create("scoreboard", this);
        coverage   = systolic_coverage::type_id::create("coverage", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        // Agent monitor → scoreboard
        agent.ap.connect(scoreboard.analysis_export);
        // Agent monitor → coverage
        agent.ap.connect(coverage.analysis_export);
    endfunction

endclass : systolic_env

`endif // SYSTOLIC_ENV_SV
