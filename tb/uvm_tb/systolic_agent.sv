// =============================================================================
// systolic_agent.sv — UVM Agent
// =============================================================================
// Active agent: bundles the sequencer, driver, and monitor into one reusable
// block. Set is_active = UVM_PASSIVE to disable the driver/sequencer.
// =============================================================================

`ifndef SYSTOLIC_AGENT_SV
`define SYSTOLIC_AGENT_SV

class systolic_agent extends uvm_agent;
    `uvm_component_utils(systolic_agent)

    // Sub-components
    systolic_driver    driver;
    systolic_monitor   monitor;
    uvm_sequencer #(systolic_seq_item) sequencer;

    // Analysis port forwarded from monitor
    uvm_analysis_port #(systolic_seq_item) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap      = new("ap", this);
        monitor = systolic_monitor::type_id::create("monitor", this);
        if (get_is_active() == UVM_ACTIVE) begin
            sequencer = uvm_sequencer #(systolic_seq_item)::type_id::create("sequencer", this);
            driver    = systolic_driver::type_id::create("driver", this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        if (get_is_active() == UVM_ACTIVE)
            driver.seq_item_port.connect(sequencer.seq_item_export);
        monitor.ap.connect(ap);
    endfunction

endclass : systolic_agent

`endif // SYSTOLIC_AGENT_SV
