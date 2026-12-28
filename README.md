# Synchronous FIFO Design and Verification (Verilog)

A single-clock, synchronous FIFO designed using Verilog HDL and verified with a self-checking testbench. The design supports 8-bit data, a storage capacity of 8 entries, and simultaneous read/write operations with proper handling of full and empty conditions.

## 1. Project Overview

A FIFO (First-In, First-Out) is a memory structure in which data is read in the same order it was written. FIFOs are commonly used in digital systems for buffering data and transferring information between different functional blocks.

This project focuses on RTL design, control logic implementation, and functional verification through directed and randomized testing.

## 2. Design Specifications

| Parameter | Description | Value |
|---|---|---|
| DATA_WIDTH | Data bus width | 8 bits |
| ADDR_WIDTH | Pointer width | 3 bits |
| FIFO Depth | Storage capacity | 8 entries |
| Clock | Clock domain | Single clock |
| Reset | Reset type | Synchronous, active-high |
| Read Output | Output behavior | Registered |
| Full Flag | FIFO full indication | `full` |
| Empty Flag | FIFO empty indication | `empty` |

**Read latency:** When a read request is accepted, `dout` is updated after the active rising clock edge.

## 3. FIFO Architecture

The FIFO consists of the following components:

- **Memory Array:** Stores eight entries, each 8 bits wide.
- **Write Pointer (`wr_ptr`):** Tracks the next memory location for writing.
- **Read Pointer (`rd_ptr`):** Tracks the next memory location for reading.
- **Occupancy Counter (`count`):** Tracks the number of valid entries, from 0 to 8.
- **Status Flags:** Indicates whether the FIFO is full or empty.

### Block Diagram

```text
                 SYNCHRONOUS FIFO
          +--------------------------------+
          |                                |
  din --->|       Memory (8 x 8)            |---> dout
          |          ^          ^          |
          |          |          |          |
          |       wr_ptr      rd_ptr       |
          |          |          |          |
 wr_en -->|     Write Control  Read Control|<--- rd_en
          |          \          /          |
          |           \        /           |
  clk --->|          Occupancy Counter     |
  rst --->|              count             |
          |                 |              |
          +-----------------|--------------+
                            |
                       full / empty
```

## 4. Read and Write Operations

The FIFO accepts requests only when the corresponding operation is legal.

```verilog
do_write = wr_en && !full;
do_read  = rd_en && !empty;
```

### Simultaneous Read and Write Behavior

When both `wr_en` and `rd_en` are asserted, the FIFO behaves according to its current state.

| FIFO State | Read Operation | Write Operation | Count |
|---|---|---|---|
| Partial | Accepted | Accepted | Unchanged |
| Full | Accepted | Rejected | Decreases by 1 |
| Empty | Rejected | Accepted | Increases by 1 |

### Status Flag Generation

- `empty` is asserted when `count == 0`.
- `full` is asserted when `count == 8`.

### Pointer Management

Both pointers are 3 bits wide and naturally wrap around from address 7 to address 0 through binary overflow.

### Reset Behavior

The design uses a synchronous, active-high reset.

When reset is asserted:

- Read pointer is cleared.
- Write pointer is cleared.
- Occupancy counter is cleared.
- Registered output `dout` is cleared.
- Memory contents are not reset.

The memory is intentionally left unchanged during reset. The pointers and occupancy counter determine which entries are valid.

## 5. RTL Implementation

The design is implemented in Verilog HDL using the following principles:

- Parameterized data width and address width.
- Independent read and write control logic.
- Correct full and empty flag generation.
- Simultaneous read/write handling.
- Read and write pointer wraparound.
- Registered read output.
- Protection against FIFO overflow and underflow.

## 6. Verification Environment

A self-checking testbench is developed to verify the FIFO functionality automatically.

### Testbench Methodology

1. Inputs are driven on the falling edge of the clock.
2. The DUT processes accepted requests on the rising edge.
3. A reference queue models the expected FIFO behavior.
4. Expected outputs and internal state are compared against the DUT.
5. Any mismatch is reported as a verification error.

### Signals and State Checked

- `dout`
- `full`
- `empty`
- `count`
- `wr_ptr`
- `rd_ptr`

### Verification Scenarios

| Test Scenario | Verification Objective |
|---|---|
| Reset | Verify initial state |
| Single write/read | Verify basic FIFO functionality |
| Consecutive writes/reads | Verify sequential operations |
| Full condition | Verify full flag and write rejection |
| Empty condition | Verify empty flag and read rejection |
| Overflow attempt | Ensure writes are rejected when full |
| Underflow attempt | Ensure reads are rejected when empty |
| Simultaneous read/write | Verify behavior in full, empty and partial states |
| Pointer wraparound | Verify correct pointer rollover |
| Random testing | Exercise different operation sequences |
| Reset during operation | Verify recovery after reset |

**Randomized testing:** 2,000 cycles with occasional reset operations.

## 7. Simulation Results

<badge color="success">PASS</badge> **12,410 checks completed with 0 errors.**

| Simulation Platform | Simulator | Version | Result |
|---|---|---|---|
| EDA Playground | Verilator | 5.044 | PASS |

The testbench was additionally validated by deliberately introducing an off-by-one error in the `full` flag logic. The checker successfully detected the injected bug, demonstrating its ability to identify design errors.

**Detailed Simulation Log:** [View Simulation Log](docs/sim_log.txt)

## 8. Waveform Analysis

The following waveforms are generated from the Verilator simulation VCD output and illustrate the important FIFO operating conditions.

| Waveform | Description |
|---|---|
| [01 – Write and Read](docs/01_write_read.png) | Basic FIFO write and read operations |
| [02 – Full Condition](docs/02_full.png) | FIFO reaching maximum capacity |
| [03 – Empty Condition](docs/03_empty.png) | FIFO becoming empty after read operations |
| [04 – Simultaneous Operations](docs/04_simultaneous.png) | Concurrent read and write behavior |
| [05 – Pointer Wraparound](docs/05_wraparound.png) | Read and write pointer rollover |

## 9. Project Structure

```text
Synchronous-FIFO-Verilog/
│
├── rtl/
│   └── fifo.v
│
├── tb/
│   └── fifo_tb.v
│
├── docs/
│   ├── sim_log.txt
│   ├── 01_write_read.png
│   ├── 02_full.png
│   ├── 03_empty.png
│   ├── 04_simultaneous.png
│   └── 05_wraparound.png
│
└── README.md
```

## 10. Running the Simulation

The design was simulated using **EDA Playground with Verilator 5.044**.

### Steps to Reproduce

1. Open [EDA Playground](https://www.edaplayground.com/).
2. Select Verilog as the design language.
3. Select Verilator 5.044 as the simulator.
4. Add the RTL source file and testbench.
5. Run the simulation.
6. Review the console output and generated waveforms.

## 11. Tools and Technologies

| Tool / Technology | Purpose |
|---|---|
| Verilog HDL | RTL design |
| EDA Playground | Simulation environment |
| Verilator 5.044 | HDL simulation |
| VCD | Waveform generation and analysis |
| Git and GitHub | Version control and project documentation |

## 12. Limitations and Future Enhancements

The current implementation provides a functional baseline. Potential improvements include:

- Add almost-full and almost-empty status flags.
- Extend verification to support configurable FIFO depths.
- Develop a SystemVerilog-based testbench.
- Add SystemVerilog Assertions (SVA) for design checks.
- Implement functional coverage to measure verification completeness.
- Develop a reusable UVM-based verification environment.

## 13. Learning Outcomes

This project provides practical experience in:

- FIFO architecture and memory management.
- RTL design using Verilog HDL.
- Read/write pointer management and wraparound.
- Full and empty flag generation.
- Simultaneous read/write handling.
- Self-checking testbench development.
- Reference-model-based verification.
- Directed and randomized testing.
- Simulation debugging and waveform analysis.

---

**Project Focus:** RTL Design | Functional Verification | Verilog HDL | Self-Checking Testbench
