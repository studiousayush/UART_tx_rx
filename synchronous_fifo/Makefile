IVERILOG ?= iverilog
VVP ?= vvp
BUILD_DIR := build
SIM := $(BUILD_DIR)/tb_sync_fifo.vvp

.PHONY: all sim clean
all: sim

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(SIM): rtl/sync_fifo.sv tb/tb_sync_fifo.sv | $(BUILD_DIR)
	$(IVERILOG) -g2012 -Wall -s tb_sync_fifo -o $(SIM) rtl/sync_fifo.sv tb/tb_sync_fifo.sv

sim: $(SIM)
	$(VVP) $(SIM)

clean:
	rm -rf $(BUILD_DIR)
