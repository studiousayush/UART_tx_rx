# UART transmitter and receiver (Verilog)

A compact 8-bit UART TX/RX pair with configurable clock divider and optional even or odd parity. This learning project runs with Icarus Verilog and GNU Make.

## Features

- 8 data bits, least significant bit first, one stop bit
- Parameterized `CLKS_PER_BIT`
- `parity_mode`: `2'd0` none, `2'd1` even, `2'd2` odd
- Receiver checks the start bit near its center
- One-clock `rx_valid`, `parity_error`, and `framing_error` pulses
- Invalid stop bits do not produce `rx_valid`
- Self-checking simulation covers normal frames, both parity types, bad parity, and bad stop bit

## Run

```sh
make sim
```

The test prints PASS/FAIL lines and creates `build/uart.vcd` for waveform inspection. Use `make clean` to remove generated files.

## Source layout

- `rtl/uart_tx.v` — transmitter
- `rtl/uart_rx.v` — receiver
- `tb/tb_uart.v` — testbench and serial-line fault injection
- `docs/design.md` — interface, timing, and design notes

## Interface notes

`tx_start` is sampled while `tx_busy` is low. The transmitter captures `tx_data` and `parity_mode` then. Hold the chosen `parity_mode` through a receive frame; the receiver latches it when it detects the start bit. `tx_serial` idles high. There is no input synchronizer or oversampling filter; for hardware use, synchronize the asynchronous RX pin to `clk` and validate the divider against the clock and baud-rate tolerance.
