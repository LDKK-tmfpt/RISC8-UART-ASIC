# RISC-8 CPU + UART SoC (Memory-Mapped I/O Baseline)

![Process](https://img.shields.io/badge/PDK-SkyWater%20130nm%20(Sky130A)-blue)
![Architecture](https://img.shields.io/badge/Architecture-5--Stage%20RISC--8%20Harvard-informational)
![Bus](https://img.shields.io/badge/Interconnect-Memory--Mapped%20I%2FO%20(MMIO)-orange)
![Status](https://img.shields.io/badge/Verification-RTL%20%26%20Synthesis%20Verified-brightgreen)

A foundational 8-bit RISC System-on-Chip (SoC) integrating a 5-stage pipelined RISC-8 processor with a full-duplex UART controller over a **Memory-Mapped I/O (MMIO)** data and control bus. Built on the **SkyWater 130nm (`sky130A`)** process, this project serves as the architectural stepping stone before scaling to a multi-peripheral AMBA AXI4-Lite & APB SoC in **P5**.

---

## 1. System Architecture

The design follows a **Harvard architecture** with separate instruction and data paths, allowing concurrent instruction fetches and MMIO peripheral/memory accesses:

* **RISC-8 CPU Core:** 5-stage pipelined processor (`IF`, `ID`, `EX`, `MEM`, `WB`) with hazard detection, forwarding logic, and branch flushing, fetching 16-bit instruction words over a dedicated **Instruction Bus**.
* **Program ROM:** Read-only instruction memory storing the firmware binary (`uart_tx` banner and echo/control routines).
* **Data & Control Bus (MMIO):** Unified memory-mapped address decoder routing CPU `LD` (Load) and `ST` (Store) operations between on-chip Data RAM and the UART peripheral registers.
* **Data RAM:** Byte-addressable scratchpad memory for stack and runtime variables.
* **UART Controller:** Full-duplex serial transceiver (`uart_tx`, `uart_rx`) featuring dedicated **TX/RX Buffers**, a programmable **Baud Rate Generator**, and **Control/Status Registers**.

### Memory-Mapped I/O (MMIO) Space

| Region / Register | Address Range | Access | Description |
| :--- | :--- | :--- | :--- |
| **Data RAM** | `0x00 – 0x7F` | R/W | On-chip scratchpad data memory |
| **UART TX Buffer** | `0xF0` | W | Transmit data holding register (`uart_tx`) |
| **UART Status Reg** | `0xF4` | R | Flags for `tx_busy`, `tx_done`, `rx_done`, and `rx_error` |
| **UART RX Buffer** | `0xF8` | R | Received byte buffer (`uart_rx`) |
| **UART Control / Baud** | `0xFC` | R/W | Baud rate divisor and transceiver enable bits |

---

## 2. Repository Structure

```text
p4-risc8-uart-soc/
├── src/                # Synthesizable Verilog RTL (RISC-8 Core, ROM, RAM, MMIO Decoder, UART)
├── tb/                 # Self-checking SystemVerilog/Verilog testbench (tb_soc.v)
├── constraints/        # Timing constraints (.sdc / .xdc)
├── scripts/            # Simulation and synthesis scripts (Icarus Verilog / Yosys / Vivado)
├── Makefile            # Automated simulation, waveform, and synthesis targets
└── README.md           # Project documentation
```

---

## 3. Quick Start & Commands

| Command | Description |
| :--- | :--- |
| `make sim` | Compile RTL and testbench with Icarus Verilog and run functional UART TX/RX verification. |
| `make wave` | Open **GTKWave** to inspect instruction fetches, MMIO `LD/ST` transactions, and serial `uart_tx`/`uart_rx` frames. |
| `make synth` | Run gate-level synthesis targeting the **Sky130A** standard cell library via Yosys. |
| `make clean` | Remove generated simulation binaries and `.vcd` waveform dumps. |

---

## 4. Verification & Architectural Takeaways

* **Functional Verification:** Verified CPU boot execution, memory load/store integrity, baud-rate timing accuracy, and full-duplex UART loopback/character transmission with zero framing errors.
* **Motivation for P5 Upgrade:** While a simple single-master MMIO bus works cleanly for a single UART peripheral, scaling up to high-speed real-time peripherals (SAR ADC, Timer/PWM) alongside low-power I/O requires decoupled handshakes (`VALID`/`READY`), standardized error responses (`DECERR`), and clock/area isolation—motivating the transition to **AMBA AXI4-Lite + APB** in **P5**.

---

## Author

* **Hoàng Ngọc Long** (`SE204586`) — Semiconductor IC Design, FPT University Ho Chi Minh City
