# RISC-32 — a 5-stage pipelined RV32I CPU in SystemVerilog

A classic 5-stage (IF / ID / EX / MEM / WB) RISC-V processor implementing the full
RV32I base integer instruction set, with data forwarding, load-use stall and branch/jump
flush — verified by an automated, self-checking regression and implemented on a
Xilinx Artix-7 FPGA (post-route timing).

| | |
|---|---|
| **ISA** | RV32I — all 37 base integer instructions (`ecall` halts the core) |
| **Pipeline** | 5 stages, in-order, Harvard (4 KB IMEM + 4 KB DMEM) |
| **Hazards** | EX/MEM + MEM/WB forwarding, write-first register file, 1-cycle load-use stall, 2-cycle branch/jump flush |
| **CPI** | 1.0 on back-to-back dependent ALU instructions |
| **Verification** | generic self-checking testbench, 27 tests / 175 automatic checks, nop-padding at 4 hazard distances |
| **FPGA (post-route)** | **~96 MHz** on Artix-7 `xc7a35tcpg236-1` · 1,580 LUTs · 517 FFs · 1 BRAM · 0 DSP |

---

## Architecture

```
          ┌────────┐   ┌────────┐   ┌────────┐   ┌────────┐   ┌────────┐
   PC ──► │   IF   │──►│   ID   │──►│   EX   │──►│  MEM   │──►│   WB   │
          │  IMEM  │   │ decode │   │  ALU   │   │  DMEM  │   │ WbSel  │
          │  PC+4  │   │regfile │   │ branch │   │load_ext│   │  mux   │
          └────────┘   │control │   │ compare│   └────────┘   └────────┘
              ▲        │ hazard │   │forward │       │             │
              │        └────────┘   └────────┘       │             │
              │            │  ▲        │  ▲  ▲       │             │
              │   stall ◄──┘  │        │  │  └── mem_fwd_data ◄────┘ (EX/MEM → EX)
              │               │        │  └───── wb_data ◄──────────── (MEM/WB → EX, → regfile)
              └─ taken / target / flush ◄┘
```

- **IF** — PC register, instruction memory (BRAM), PC+4, next-PC mux (PC+4 or branch/jump target).
- **ID** — field decode, immediate generation, register file (2 read / 1 write, write-first), control unit, hazard (stall) unit.
- **EX** — forwarding unit and muxes, ALU (10 operations), branch comparator, target computation (`jalr` clears bit 0).
- **MEM** — data memory with byte enables (`sb`/`sh`/`sw`), load extension (`lb`/`lbu`/`lh`/`lhu`/`lw`).
- **WB** — write-back mux: ALU result, load data, or PC+4 (`jal`/`jalr`).

### Hazard handling

| Hazard | Mechanism | Cost |
|---|---|---|
| ALU result needed by the next instruction | forwarding from EX/MEM (`mem_fwd_data`) | 0 cycle |
| result needed two instructions later | forwarding from MEM/WB (`wb_data`) | 0 cycle |
| result needed three instructions later | write-first register file (read returns the value being written) | 0 cycle |
| load followed by a dependent instruction | hazard unit freezes PC and IF/ID, inserts a bubble in ID/EX | 1 cycle |
| taken branch, `jal`, `jalr` (resolved in EX) | flush of IF/ID and ID/EX | 2 cycles |
| write to `x0` | ignored by register file, forwarding and write-first logic | — |

---

## Verification

Every test is a pair of files in [`tests/`](tests/):

- `tN_name.mem` — the program (hex, one instruction per line);
- `tN_name.exp` — the expected final state:

```
x3 0000002A        # register x3 must hold 0x2A
mem 8 0000002A     # data memory at byte address 8 must hold 0x2A
cycles 11          # the program must take 11 cycles
```

A single **generic testbench** ([`tb/tb_cpu.sv`](tb/tb_cpu.sv)) receives the test name at launch
(`+TEST=t3_sw_lw`), loads the program into the IMEM, runs the CPU until `halt`, then reads the
`.exp` file line by line and compares registers, memory and cycle count.
**Adding a test means adding two files** — the testbench never changes.

[`scripts/run_regression.py`](scripts/run_regression.py) compiles the design once with Vivado's
command-line simulator (`xvlog` / `xelab`) and runs every test with `xsim` in batch mode.

### Test list

| Test | What it checks | Cycles |
|---|---|---|
| `t1_simple` | basic flow through the 5 stages | 8 |
| `t2_forward` | forwarding from MEM and WB, write-first read | 9 |
| `t3_sw_lw` | store then load | 11 |
| `t4_load_use` | load-use stall (1 bubble) | 13 |
| `t5_byte_half` | `sb`/`sh`, `lb`/`lbu`/`lh`/`lhu`, sign/zero extension, byte lanes | 18 |
| `t6_branch` | `beq` taken / not taken, flush | 16 |
| `t7_jump` | `jal`/`jalr`, return address (PC+4), `jalr` target `& ~1` | 17 |
| `t8_x0` | writes to `x0` are ignored by regfile and forwarding paths | 9 |
| `t9_all_instr` | all 37 instructions, all 6 branch types taken and not taken | 81 |

### Nop-padding

[`scripts/pad.py`](scripts/pad.py) generates variants of each test with 1, 2 and 3 `nop`s inserted
after every instruction. Depending on the distance, a dependent value travels through a different
path (MEM forwarding → WB forwarding → write-first → register file), but **the final state must be
identical**. The expected cycle count is recomputed, including the load-use stall that disappears
as soon as one `nop` separates the load from its consumer (`t4_load_use`: 13 → 19, not 20).
Padding is applied to the tests without branches (t1–t5, t8): 9 base tests + 18 variants = **27 tests, 175 checks**.

![Regression output](docs/images/regression.png)

---

## FPGA results

Out-of-context synthesis and implementation in Vivado 2024.1, target `xc7a35tcpg236-1`
(Artix-7 35T, the Basys 3 device), clock constraint 100 MHz.
Debug outputs (`dbg_wb_data`, `dbg_wb_rd`, `dbg_wb_we`, `dbg_pc`) expose the write-back port so that
the whole datapath is kept by the optimizer, and the IMEM is initialized with the 37-instruction test.

### Timing

| | |
|---|---|
| Target | 10.0 ns (100 MHz) |
| Worst setup slack (WNS) | −0.440 ns |
| **Fmax** | **1000 / 10.44 ≈ 95.8 MHz** |
| Worst hold slack (WHS) | +0.099 ns (met) |

**Critical path** (13 logic levels, ~77 % routing delay):
EX/MEM `rd` → forwarding comparison → rs2 forwarding mux → branch comparator (CARRY4 chain)
→ `taken` → flush of the ID/EX register (fanout 192).

![Timing summary](docs/images/timing_summary.png)

### Utilization (post-implementation)

| Stage | LUTs | of which LUTRAM | FFs |
|---|---|---|---|
| IF | 1 | 0 | 95 |
| ID | 671 | 44 | 192 |
| EX | 257 | 0 | 125 |
| MEM | 651 | 512 | 105 |
| **Total** | **1,580** (7.6 %) | **556** | **517** (1.2 %) |

Plus 1 RAMB36 (instruction memory) and 0 DSP.

![Utilization](docs/images/utilization.png)

### Placement

![Placement on the Artix-7](docs/images/device_placement.png)

*Post-route placement — yellow: MEM (data memory), purple: ID (register file, decode, ID/EX),
red: EX (ALU, forwarding), green: IF. The core uses about 7 % of the device.*

---

## Running the regression

Requirements: Vivado 2024.1 (its `xsim` simulator) on Linux or WSL, Python 3.

```bash
source <vivado_install_dir>/2024.1/settings64.sh
python3 scripts/run_regression.py
```

To generate padded variants of a test:

```bash
cd tests
python3 ../scripts/pad.py t1_simple t2_forward
```

To reproduce the FPGA results: create a Vivado project with the files of `rtl/` and
`constraints/cpu_timing.xdc`, set `CPU_TOP` as top, add `-mode out_of_context` to the synthesis
options, then run synthesis and implementation.

---

## Repository structure

```
rtl/            CPU source (25 SystemVerilog modules, top: CPU_TOP) + program.mem
tb/             generic self-checking testbench (tb_cpu.sv)
tests/          test programs (.mem) and expected results (.exp)
scripts/        run_regression.py, pad.py
constraints/    timing constraint (100 MHz clock)
docs/           specification, RV32I encoding reference, images
```

---

## Limitations

- Results are from simulation and post-route timing analysis; the design has not yet been run on a physical board.
- No CSRs, interrupts or exceptions (`ecall`/`ebreak` simply halt the core); no misaligned access support.
- Nop-padding is not applied to tests with branches (offsets would need to be re-assembled).

## Roadmap

- [ ] RISC-V GNU toolchain: write tests in assembly and C
- [ ] Official `riscv-tests` compliance suite
- [ ] Shorten the critical path to reach 100 MHz
- [ ] UART + GPIO (small microcontroller), then a framebuffer
- [ ] Long-term goal: run DOOM

## License

[MIT](LICENSE)
