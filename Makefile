# =============================================================================
# Makefile — Systolic Array UVM Testbench
# =============================================================================
# Supports: VCS, Xcelium (xrun), QuestaSim/ModelSim, Icarus Verilog (iverilog)
#           (iverilog has limited UVM support; use VCS/Xcelium for full UVM)
#
# Usage:
#   make vcs          — compile & run with Synopsys VCS
#   make xrun         — compile & run with Cadence Xcelium
#   make questa       — compile & run with Mentor QuestaSim
#   make TESTNAME=test_random_regression vcs   — run specific test
#   make clean        — remove build artefacts
# =============================================================================

TESTNAME ?= test_comprehensive
WAVES    ?= 0

RTL_DIR  = rtl
TB_DIR   = tb
UVM_DIR  = $(TB_DIR)/uvm_tb
SEQ_DIR  = $(TB_DIR)/sequences
TST_DIR  = $(TB_DIR)/tests
TOP      = systolic_tb_top

RTL_FILES = $(RTL_DIR)/pe.v \
            $(RTL_DIR)/systolic_array.v \
            $(RTL_DIR)/systolic_top.v

TB_TOP    = $(TB_DIR)/systolic_tb_top.sv

# UVM include dirs (adjust to your simulator's UVM installation)
UVM_HOME  ?= $(VCS_HOME)/etc/uvm-1.2
UVM_INC   = -incdir $(UVM_HOME)/src $(UVM_HOME)/src/uvm_pkg.sv

# Common plusargs
PLUSARGS  = +UVM_TESTNAME=$(TESTNAME) \
            +UVM_VERBOSITY=UVM_MEDIUM \
            $(if $(filter 1,$(WAVES)),+WAVES,)

# =============================================================================
# VCS
# =============================================================================
.PHONY: vcs
vcs:
	vcs -full64 -sverilog -timescale=1ns/1ps \
	    +incdir+$(UVM_DIR) +incdir+$(SEQ_DIR) +incdir+$(TST_DIR) \
	    $(UVM_INC) \
	    $(RTL_FILES) $(TB_TOP) \
	    -o simv_$(TESTNAME) \
	    -l compile_vcs.log
	./simv_$(TESTNAME) $(PLUSARGS) -l run_vcs_$(TESTNAME).log

# =============================================================================
# Xcelium / xrun
# =============================================================================
.PHONY: xrun
xrun:
	xrun -64bit -sv -uvm \
	    +incdir+$(UVM_DIR) +incdir+$(SEQ_DIR) +incdir+$(TST_DIR) \
	    -timescale 1ns/1ps \
	    $(RTL_FILES) $(TB_TOP) \
	    $(PLUSARGS) \
	    -log xrun_$(TESTNAME).log

# =============================================================================
# QuestaSim / ModelSim
# =============================================================================
.PHONY: questa
questa:
	vlib work
	vmap work work
	vlog -sv -timescale 1ns/1ps \
	    +incdir+$(UVM_DIR) +incdir+$(SEQ_DIR) +incdir+$(TST_DIR) \
	    $(RTL_FILES) $(TB_TOP) \
	    -l compile_questa.log
	vsim -c work.$(TOP) \
	    $(PLUSARGS) \
	    -do "run -all; quit -f" \
	    -l run_questa_$(TESTNAME).log

# =============================================================================
# Run all named tests in sequence (VCS example)
# =============================================================================
.PHONY: regress
regress:
	$(MAKE) vcs TESTNAME=test_identity
	$(MAKE) vcs TESTNAME=test_all_ones
	$(MAKE) vcs TESTNAME=test_max_stress
	$(MAKE) vcs TESTNAME=test_small_burst
	$(MAKE) vcs TESTNAME=test_diagonal
	$(MAKE) vcs TESTNAME=test_random_regression
	$(MAKE) vcs TESTNAME=test_comprehensive

# =============================================================================
# Clean
# =============================================================================
.PHONY: clean
clean:
	rm -rf simv* csrc* *.log *.vcd *.vpd DVEfiles xcelium.d \
	       work/ transcript *.wlf *.ucdb .simvision/
