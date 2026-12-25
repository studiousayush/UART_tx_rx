IVERILOG ?= iverilog
VVP ?= vvp
BUILD_DIR := build
SIM := $(BUILD_DIR)/tb_uart.vvp

.PHONY: all sim clean
all: sim

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(SIM): rtl/uart_tx.v rtl/uart_rx.v tb/tb_uart.v | $(BUILD_DIR)
	$(IVERILOG) -g2012 -Wall -s tb_uart -o $(SIM) rtl/uart_tx.v rtl/uart_rx.v tb/tb_uart.v

sim: $(SIM)
	$(VVP) $(SIM)

clean:
	rm -rf $(BUILD_DIR)
