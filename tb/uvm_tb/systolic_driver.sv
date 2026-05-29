// =============================================================================
// systolic_driver.sv — UVM Driver
// =============================================================================
// Pulls sequence items off the sequencer, drives them onto the virtual
// interface, then waits for valid_out before signalling item_done.
// =============================================================================

`ifndef SYSTOLIC_DRIVER_SV
`define SYSTOLIC_DRIVER_SV

class systolic_driver extends uvm_driver #(systolic_seq_item);
    `uvm_component_utils(systolic_driver)

    // Virtual interface handle — set by the test via config_db
    virtual systolic_if vif;

    // Configurable timeout (in clock cycles) waiting for valid_out
    int unsigned valid_timeout = 50;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase: fetch virtual interface from config_db
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual systolic_if)::get(this, "", "vif", vif))
            `uvm_fatal("DRV", "Virtual interface not found in config_db")
    endfunction

    // -------------------------------------------------------------------------
    // run_phase: main driver loop
    // -------------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        systolic_seq_item item;

        // De-assert reset at startup
        vif.driver_cb.rst     <= 1'b1;
        vif.driver_cb.start   <= 1'b0;
        vif.driver_cb.matrix_a <= '0;
        vif.driver_cb.matrix_b <= '0;
        repeat (3) @(vif.driver_cb);
        vif.driver_cb.rst <= 1'b0;
        @(vif.driver_cb);

        forever begin
            seq_item_port.get_next_item(item);
            drive_item(item);
            seq_item_port.item_done();
        end
    endtask

    // -------------------------------------------------------------------------
    // drive_item: assert reset, load matrices, pulse start, wait for valid
    // -------------------------------------------------------------------------
    task drive_item(systolic_seq_item item);
        // Reset the DUT between transactions so accumulators clear
        vif.driver_cb.rst     <= 1'b1;
        vif.driver_cb.start   <= 1'b0;
        repeat (2) @(vif.driver_cb);
        vif.driver_cb.rst <= 1'b0;
        @(vif.driver_cb);

        // Load matrix buses
        vif.driver_cb.matrix_a <= item.pack_A();
        vif.driver_cb.matrix_b <= item.pack_B();
        @(vif.driver_cb);

        // Pulse start for one cycle
        vif.driver_cb.start <= 1'b1;
        @(vif.driver_cb);
        vif.driver_cb.start <= 1'b0;

        // Wait for valid_out with timeout
        begin
            int cyc = 0;
            while (!vif.monitor_cb.valid_out) begin
                @(vif.driver_cb);
                cyc++;
                if (cyc >= valid_timeout) begin
                    `uvm_error("DRV", "Timeout waiting for valid_out")
                    return;
                end
            end
        end

        // Extra cycle so monitor can sample stable data
        @(vif.driver_cb);
    endtask

endclass : systolic_driver

`endif // SYSTOLIC_DRIVER_SV
