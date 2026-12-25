# Synchronous FIFO

A parameterized, single-clock FIFO written in SystemVerilog. This project is built for learning RTL design and verification: the interface, corner-case behavior, architecture, and simulation are documented together.

![Simulation status](https://github.com/studiousayush/UART_tx_rx/actions/workflows/rtl-simulation.yml/badge.svg) ![SystemVerilog](https://img.shields.io/badge/RTL-SystemVerilog-5B8FF9) ![License](https://img.shields.io/badge/license-MIT-green)

## Try it

You need [Icarus Verilog](https://steveicarus.github.io/iverilog/) and `make`.

```sh
cd synchronous_fifo
make sim
```

Expected ending:

```text
RESULT: 21 passed, 0 failed
```

The test writes `build/sync_fifo.vcd`. Open it with GTKWave or another VCD viewer to inspect the actual simulation signals. The committed file is included so you can explore the waveform without first running the test.

## Architecture

![Synchronous FIFO architecture](docs/fifo-architecture.svg)

## Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | input | FIFO clock; all reads and writes happen on its rising edge |
| `rst_n` | input | Asynchronous active-low reset; clears pointers, count, and status |
| `wr_en` | input | Request to write `wr_data` |
| `wr_data` | input | Data word to enqueue |
| `rd_en` | input | Request to dequeue one word |
| `rd_data` | output | Registered data from the most recently accepted read |
| `full`, `empty` | output | Current occupancy flags |
| `count` | output | Number of stored words, from 0 through `DEPTH` |
| `overflow` | output | One-cycle pulse for a write rejected while full |
| `underflow` | output | One-cycle pulse for a read rejected while empty |

Parameters are `DATA_WIDTH` and `DEPTH`. The pointer wraps explicitly at `DEPTH - 1`, so depths that are not powers of two work too. `PTR_WIDTH` and `COUNT_WIDTH` have sensible defaults and can be overridden if needed.

## Simultaneous operation rules

- **Not empty:** read and write are both accepted; occupancy stays the same.
- **Full:** a simultaneous read and write returns the old head and replaces it with the new word; no overflow is raised.
- **Empty:** a simultaneous read and write accepts the write, flags the read with `underflow`, and does not bypass the new word to `rd_data`.
- A read produces `rd_data` after the accepting rising edge. `rd_data` holds its value when no read is accepted.

## Verification

The self-checking testbench uses immediate SystemVerilog assertions and checks reset, empty/full flags, ordered reads, rejected operations, one-cycle error pulses, simultaneous read/write behavior, and pointer wraparound. The checked-in [simulation log](docs/simulation-results.md) records the run; the committed [VCD waveform](build/sync_fifo.vcd) contains the signal-level trace.

## Files

- [`rtl/sync_fifo.sv`](rtl/sync_fifo.sv) — FIFO implementation
- [`tb/tb_sync_fifo.sv`](tb/tb_sync_fifo.sv) — self-checking testbench
- [`docs/fifo-architecture.svg`](docs/fifo-architecture.svg) — architecture diagram
- [`docs/fifo-waveform.svg`](docs/fifo-waveform.svg) — readable timing example
- [`docs/simulation-results.md`](docs/simulation-results.md) — expected test summary
- [`build/sync_fifo.vcd`](build/sync_fifo.vcd) — real simulator waveform
- [`Makefile`](Makefile) — build and simulation commands

## Scope

This is a single-clock FIFO for study and small RTL exercises. It has no ready/valid protocol wrapper, memory macro inference guarantees, or cross-clock-domain support. Use an asynchronous FIFO for unrelated read and write clocks.
