# VLSI Projects · RTL Design & Verification

Small, documented digital-design projects built from RTL through self-checking simulation. Each project includes source, testbench, run instructions, and verification evidence.

![RTL simulation](https://github.com/studiousayush/UART_tx_rx/actions/workflows/rtl-simulation.yml/badge.svg) ![SystemVerilog](https://img.shields.io/badge/HDL-Verilog%20%2F%20SystemVerilog-5B8FF9) ![Projects](https://img.shields.io/badge/projects-2-059669)

## Projects

### 1. UART transmitter and receiver

8-bit UART TX/RX with a configurable clock divider, no/even/odd parity, framing detection, and a self-checking testbench.

- [Project guide and interface](README-uart.md) <!-- replaced by source guide link below -->
- [Transmitter RTL](rtl/uart_tx.v) · [Receiver RTL](rtl/uart_rx.v) · [Testbench](tb/tb_uart.v)
- Run it from this repository root with `make sim`.

### 2. Synchronous FIFO

Parameterized single-clock FIFO with simultaneous read/write behavior, full/empty status, overflow/underflow pulses, assertions, and a committed waveform.

- [FIFO project guide](synchronous_fifo/README.md)
- [Architecture diagram](synchronous_fifo/docs/fifo-architecture.svg) · [Timing diagram](synchronous_fifo/docs/fifo-waveform.svg)
- [SystemVerilog RTL](synchronous_fifo/rtl/sync_fifo.sv) · [Testbench](synchronous_fifo/tb/tb_sync_fifo.sv)
- Run it with `make -C synchronous_fifo sim`.

## Quick start

Install [Icarus Verilog](https://steveicarus.github.io/iverilog/) and GNU Make, then run both simulations:

```sh
make sim
make -C synchronous_fifo sim
```

Both testbenches print a PASS/FAIL summary. GitHub Actions runs them automatically on relevant pushes and pull requests.

## Repository map

```text
.
├── rtl/                      # UART transmitter and receiver
├── tb/                       # UART self-checking testbench
├── docs/                     # UART design notes
└── synchronous_fifo/
    ├── rtl/                  # Parameterized FIFO
    ├── tb/                   # FIFO assertions and test scenarios
    ├── docs/                 # Architecture, timing, and results
    └── build/sync_fifo.vcd   # Captured simulator waveform
```

These are educational RTL examples, not production-ready silicon IP. See each project's guide for implementation limits and behavior details.
