# Markhor

**A 5-stage pipelined RV32 scalar processor core in SystemVerilog, with CSR-based interrupts and a memory-mapped UART.**

[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
![HDL](https://img.shields.io/badge/HDL-SystemVerilog-informational)
![ISA](https://img.shields.io/badge/ISA-RV32I%20%2B%20Zicsr%20(subset)-green)
![Simulator](https://img.shields.io/badge/simulator-ModelSim-lightgrey)

Markhor is an in-order, single-issue RISC-V core built for study, verification and extension. It is the scalar host for a planned RISC-V vector co-processor (see [Roadmap](#roadmap)).

## Contents

[Overview](#overview) · [Architecture](#architecture) · [Memory map](#memory-map) · [Repository layout](#repository-layout) · [Quick start](#quick-start) · [Conventions](#conventions) · [Status](#status) · [Roadmap](#roadmap) · [Contributing](#contributing) · [License](#license)

## Overview

| | |
|---|---|
| **Pipeline** | 5 stages: Fetch, Decode, Execute, Memory, Write-back |
| **ISA** | RV32I (R, I, S, B, U, J formats; byte, half and word loads and stores) plus Zicsr |
| **Hazards** | EX/MEM and MEM/WB forwarding, load-use stall, flush on taken branches and jumps |
| **Traps** | `mstatus`, `mie`, `mtvec` (direct and vectored), `mepc`, `mcause`, `mip`; `MRET`; timer and external interrupts |
| **Peripheral** | Memory-mapped UART with configurable baud rate, one or two stop bits, and TX-done and RX-done interrupts |
| **Reset** | Active-low, asynchronous (`rst_ni`) |
| **Memories** | 512-word instruction and data memories (parameter `depth` in `mkr_pkg`) |

## Architecture

```mermaid
flowchart LR
    IF["IF<br/>PC, instr mem"] --> ID["ID<br/>decode, regfile,<br/>imm gen"]
    ID --> EX["EX<br/>ALU, branch<br/>compare"]
    EX --> MEM["MEM<br/>LSU, data mem,<br/>UART, CSR"]
    MEM --> WB["WB<br/>result mux"]
    HZ["Hazard unit<br/>+ forwarding"] -.-> IF
    HZ -.-> ID
    HZ -.-> EX
    CSR["CSR file<br/>traps, interrupts"] -.-> IF
    WB -.-> ID
```

| Block | Module(s) | Role |
|---|---|---|
| Core top | `mkr_core` | Wires the datapath, control unit and interrupt sources |
| Datapath | `mkr_datapath` | Stage logic, pipeline registers, memory, UART and CSR instances |
| Control | `mkr_control_unit` | Instruction decode into control signals |
| Fetch | `mkr_if_stage`, `mkr_pc_reg`, `mkr_instr_mem` | Program counter, next-PC select, instruction memory |
| Decode | `mkr_id_stage`, `mkr_regfile`, `mkr_imm_gen` | Register file (x0 hard-wired to zero), immediates |
| Execute | `mkr_ex_stage`, `mkr_alu`, `mkr_branch_comp` | ALU and branch resolution |
| Memory | `mkr_lsu`, `mkr_data_mem` | Load/store unit, sub-word access, address decode |
| Write-back | `mkr_wb_stage` | Result select: memory, ALU, PC+4 or CSR |
| Hazards | `mkr_hazard_unit`, `mkr_forwarding_mux` | Forwarding, stalls, flushes |
| CSR and traps | `mkr_csr_regfile` | CSRs, interrupt entry, `MRET` |
| UART | `mkr_uart_*` | Registers, baud generator, TX and RX paths |

## Memory map

| Address | Register | Description |
|---|---|---|
| `0x8000_0000` | `UART_TX_DATA` | Transmit data. Bit 31 is the *full* flag. |
| `0x8000_0004` | `UART_BAUD` | Baud divisor |
| `0x8000_0008` | `UART_CTRL` | Bit 0: TX start. Bit 1: 0 = one stop bit, 1 = two. |
| `0x8000_000C` | `UART_RX_DATA` | Receive data. Bit 31 is set while no data is ready. |
| `0x8000_0010` | `UART_INTERRUPT_EN` | Bit 0: TX-done enable. Bit 1: RX-done enable. |
| `0x8000_0014` | `UART_INTERRUPT_PEN` | Pending flags, same bit layout |

## Repository layout

```
.
├── rtl/
│   ├── pkg/            Packages: mkr_pkg, mkr_csr_pkg, mkr_pipe_pkg, mkr_uart_pkg
│   ├── core/           Pipeline stages, control, hazards, forwarding, CSR file
│   ├── mem/            Instruction and data memory models
│   └── periph/uart/    UART peripheral
├── dv/tb/              Testbench (tb_mkr_core)
├── sw/programs/        Program images (imem.hex, dmem.hex)
├── filelists/          mkr_core.f: compile order, packages first
├── util/               svcheck.py: slang elaboration check
├── docs/               RENAME_MAP.md and design notes
├── Makefile            ModelSim flow
├── LICENSE
└── README.md
```

## Quick start

**Requirements:** ModelSim or Questa (tested with ModelSim Intel FPGA Edition 2020.1). Optional: Python 3.9+ and `pyslang` for the elaboration check.

```bash
git clone git@github.com:Zawaher-Bin-Asim/RISCV-Processor.git
cd RISCV-Processor
make            # compile, then run the testbench in batch mode
```

| Command | Action |
|---|---|
| `make compile` | Compile only |
| `make sim` | Batch simulation (after a compile) |
| `make gui` | Open ModelSim with waves |
| `make lint` | Compile with extra lint checks |
| `make clean` | Remove build output |

Select a different program, or dump data memory:

```bash
make IMEM=sw/programs/other/imem.hex DMEM=sw/programs/other/dmem.hex
make DMEM_DUMP=build/dmem_out.hex
```

Memories load through the plusargs `+MKR_IMEM_INIT`, `+MKR_DMEM_INIT` and `+MKR_DMEM_DUMP`, or through the `INIT_FILE` parameter. No absolute paths are built into the RTL.

**Elaboration check (no simulator needed):**

```bash
pip install pyslang
python3 util/svcheck.py --top mkr_core --filelist filelists/mkr_core.f
```

**Vivado:** add the files in `filelists/mkr_core.f` (packages first) and `dv/tb/tb_mkr_core.sv`, set `tb_mkr_core` as the simulation top, and set `INIT_FILE` on the memories or pass the plusargs to load a program.

## Conventions

- **Files and modules:** one module per file, with the filename equal to the module name and a `mkr_` prefix.
- **Ports:** inputs end in `_i` and outputs in `_o`. The clock is `clk_i` and the reset is `rst_ni` (active-low).
- **Shared definitions** live in packages, not `` `include `` headers.
- The mapping from the original flat layout is in [`docs/RENAME_MAP.md`](docs/RENAME_MAP.md).

## Status

| Area | State |
|---|---|
| Elaboration (slang) | Clean, 0 errors |
| Compilation (ModelSim) | Clean after the register-file and UART single-driver fixes |
| Simulation | Short smoke test of reset and the demo program |
| ISA compliance (`riscv-arch-test`) | Not yet run |
| Formal checks (`riscv-formal`) | Not yet run |
| FPGA / synthesis results | Not yet available |

The core is functional but not yet verified for compliance. Closing those gaps is the first item on the roadmap.

## Roadmap

1. **Verification:** `riscv-arch-test` and `riscv-formal` integration, a self-checking testbench, and continuous integration.
2. **Implementation results:** area, timing and power from an open flow (Yosys and OpenROAD) and an FPGA build.
3. **SoC refactor:** move the memories and UART out of the core into an `mkr_soc_top`, leaving `mkr_core` as a reusable pipeline with clean instruction and data buses.
4. **Vector co-processor:** attach a RISC-V vector unit through a decoupled offload interface modelled on the OpenHW CV-X-IF issue, commit and result channels, with its own AXI4 memory port.
5. **ISA growth:** the `M` extension, performance counters and a branch predictor, with Embench and CoreMark results.

## Contributing

Issues and pull requests are welcome. Please keep changes small, run `make lint` and `util/svcheck.py` before opening a pull request, and keep whitespace-only reformatting in separate commits from logic changes.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) for the full text.

## Author

**Zawaher Bin Asim**, embedded systems and computer architecture engineer.
GitHub: [@Zawaher-Bin-Asim](https://github.com/Zawaher-Bin-Asim)