# Design notes

## Frame format

Each frame is: one low start bit, 8 data bits (LSB first), optional parity, then one high stop bit. The transmitter holds every bit for `CLKS_PER_BIT` rising clock edges. The parameter must be at least 2. Example: with a 50 MHz clock and 115200 baud, `50_000_000 / 115200` is about 434 clocks per bit; integer division introduces a small baud error.

## Parity convention

`parity_mode` is sampled at transmit start and receive start detection:

| Value | Meaning | Transmitted parity |
|---|---|---|
| `2'd0` | no parity | omitted |
| `2'd1` | even | XOR of data bits |
| `2'd2` | odd | inverse XOR of data bits |

`parity_error` pulses for one clock when parity is incorrect. A parity failure does not suppress `rx_valid` if the stop bit is valid; both outputs can be inspected for that frame.

## Receiver timing

The receiver detects a low line while idle, checks the start bit near its midpoint, then samples each data/parity/stop bit one bit period apart. This keeps the design small and suitable for learning. A production receiver usually adds a two-flop input synchronizer and may use 8x/16x oversampling with noise filtering.

## Verification covered

The testbench checks 8N1 transfers (`A5`, `00`, `FF`), even parity (`3C`), odd parity (`96`), an intentionally incorrect even-parity bit, and a low stop bit. It checks data values, error pulse counts, and that a bad stop bit does not generate valid data.
