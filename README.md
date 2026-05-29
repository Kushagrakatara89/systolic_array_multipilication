# Systolic Array — UVM / SystemVerilog Testbench

## Project Structure

```
systolic_uvm/
├── Makefile
├── rtl/                        ← Original Verilog RTL (unchanged)
│   ├── pe.v
│   ├── systolic_array.v
│   └── systolic_top.v
└── tb/
    ├── systolic_tb_top.sv      ← Top-level SV testbench module
    ├── uvm_tb/                 ← Core UVM components
    │   ├── systolic_if.sv          Interface + clocking blocks
    │   ├── systolic_seq_item.sv    Transaction / sequence item
    │   ├── systolic_driver.sv      UVM Driver
    │   ├── systolic_monitor.sv     UVM Monitor
    │   ├── systolic_scoreboard.sv  Self-checking scoreboard
    │   ├── systolic_coverage.sv    Functional coverage collector
    │   ├── systolic_agent.sv       UVM Agent
    │   └── systolic_env.sv         UVM Environment
    ├── sequences/
    │   └── systolic_sequences.sv   Sequence library
    └── tests/
        └── systolic_tests.sv       All test classes
```

## UVM Architecture

```
uvm_test_top (test_*)
  └── systolic_env
        ├── systolic_agent
        │     ├── uvm_sequencer
        │     ├── systolic_driver  ──→ systolic_if (DUT)
        │     └── systolic_monitor ──→ analysis_port
        ├── systolic_scoreboard  ←── analysis_export
        └── systolic_coverage    ←── analysis_export
```

## Available Tests

| Test Class                  | Description                                  |
|-----------------------------|----------------------------------------------|
| `test_identity`             | A × I = A (sanity)                           |
| `test_all_ones`             | 1s × 1s → every C[i][j] = 4                 |
| `test_max_stress`           | 0xFF × 0xFF (max accumulator stress)         |
| `test_small_burst`          | 8 transactions, operands in [0:15]           |
| `test_diagonal`             | diag(1,2,3,4) × known B                      |
| `test_random_regression`    | 20 fully-random 4×4 matrix multiplications   |
| `test_comprehensive`        | All of the above, in sequence (default)      |

## Running Simulations

### Synopsys VCS
```bash
make vcs                                    # default test_comprehensive
make vcs TESTNAME=test_random_regression    # specific test
make regress                                # full regression
```

### Cadence Xcelium
```bash
make xrun TESTNAME=test_comprehensive
```

### Mentor QuestaSim
```bash
make questa TESTNAME=test_comprehensive
```

### Enable Waveform Dump
```bash
make vcs WAVES=1
```

## Key Design Decisions

### SystemVerilog Interface (`systolic_if.sv`)
- Two **clocking blocks**: `driver_cb` (1ns setup skew) and `monitor_cb` (1ns sample skew)
- Eliminates race conditions between driver and DUT
- Passed to all UVM components via `uvm_config_db`

### Sequence Item (`systolic_seq_item.sv`)
- Randomisable `A[4][4]` and `B[4][4]` with named constraint sets
- `compute_expected()` calculates the golden C in pure software
- `pack_A()` / `pack_B()` convert to the DUT's 128-bit packed bus format
- `unpack_C()` decodes the 384-bit output bus back to a 2D array

### Scoreboard (`systolic_scoreboard.sv`)
- Independently recomputes C = A × B from the observed A and B
- Reports per-element PASS/FAIL with transaction index
- Summarises totals in `report_phase`

### Coverage (`systolic_coverage.sv`)
- **`cg_operand_values`**: bins for zero / small / mid / large / max operands, plus A×B cross
- **`cg_matrix_patterns`**: identity, uniform, zero-matrix pattern flags
- **`cg_result_magnitude`**: bins on output magnitude from zero to near-24-bit-max

### RTL is unchanged
The original `pe.v`, `systolic_array.v`, and `systolic_top.v` are compiled as-is.
Only the testbench is replaced/upgraded; no RTL modifications required.
