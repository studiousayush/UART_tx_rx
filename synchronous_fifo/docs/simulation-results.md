# Simulation results

Simulator: Icarus Verilog (`iverilog -g2012`)  
Command: `make sim` from `synchronous_fifo/`  
Result: **21 passed, 0 failed**

The testbench verifies:

- Reset state and empty/full status
- Read on empty and write on full behavior
- One-cycle overflow and underflow indicators
- FIFO ordering through fill and drain
- Simultaneous read/write at full and empty
- Wraparound of both pointers

The signal trace is available at [`../build/sync_fifo.vcd`](../build/sync_fifo.vcd). The full captured console output is in [`simulation-output.txt`](simulation-output.txt).
