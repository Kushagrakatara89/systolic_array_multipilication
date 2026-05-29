// =============================================================================
// systolic_monitor.sv — UVM Monitor
// =============================================================================
// Passively observes the DUT interface. When valid_out rises it captures
// matrix_a, matrix_b, matrix_c and broadcasts a transaction on the analysis
// port for the scoreboard and coverage collector.
// =============================================================================

`ifndef SYSTOLIC_MONITOR_SV
`define SYSTOLIC_MONITOR_SV

class systolic_monitor extends uvm_monitor;
    `uvm_component_utils(systolic_monitor)

    // Analysis port → scoreboard + coverage
    uvm_analysis_port #(systolic_seq_item) ap;

    // Virtual interface
    virtual systolic_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap = new("ap", this);
        if (!uvm_config_db #(virtual systolic_if)::get(this, "", "vif", vif))
            `uvm_fatal("MON", "Virtual interface not found in config_db")
    endfunction

    // -------------------------------------------------------------------------
    // run_phase: watch for valid_out rising edge, then capture transaction
    // -------------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        systolic_seq_item item;
        logic prev_valid = 1'b0;

        forever begin
            @(vif.monitor_cb);

            // Detect rising edge of valid_out
            if (vif.monitor_cb.valid_out && !prev_valid) begin
                item = systolic_seq_item::type_id::create("mon_item");

                // Unpack A
                for (int i = 0; i < 4; i++)
                    for (int j = 0; j < 4; j++)
                        item.A[i][j] = vif.monitor_cb.matrix_a[(15-(i*4+j))*8 +: 8];

                // Unpack B
                for (int i = 0; i < 4; i++)
                    for (int j = 0; j < 4; j++)
                        item.B[i][j] = vif.monitor_cb.matrix_b[(15-(i*4+j))*8 +: 8];

                // Unpack C
                item.unpack_C(vif.monitor_cb.matrix_c);

                `uvm_info("MON", $sformatf("Captured transaction:%s", item.convert2string()), UVM_HIGH)

                ap.write(item);
            end

            prev_valid = vif.monitor_cb.valid_out;
        end
    endtask

endclass : systolic_monitor

`endif // SYSTOLIC_MONITOR_SV
