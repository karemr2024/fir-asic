
# FIR ASIC Project - Simulation Makefile

# Tools
IVERILOG = iverilog
VVP      = vvp
VIEWER   = surfer

# Directories
RTL_DIR   = rtl
TB_DIR    = tb
BUILD_DIR = build

# Compiler options
SV_FLAGS = -g2012 -Wall

# Default target
.DEFAULT_GOAL := help

# Register simulation
$(BUILD_DIR)/register8_sim: $(RTL_DIR)/register8.sv $(TB_DIR)/tb_register8.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_register8 -o $@ $^

# Accumulator simulation
$(BUILD_DIR)/accumulator_sim: $(RTL_DIR)/accumulator.sv $(TB_DIR)/tb_accumulator.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_accumulator -o $@ $^

test-accumulator: $(BUILD_DIR)/accumulator_sim
	cd $(BUILD_DIR) && $(VVP) accumulator_sim

wave-accumulator: test-accumulator
	$(VIEWER) $(BUILD_DIR)/accumulator.vcd

.PHONY: help test-register wave-register wave test-accumulator wave-accumulator clean

help:
	@echo "Available commands:"
	@echo "  make test-register  - Compile and simulate register"
	@echo "  make wave-register  - Open register waveform in Surfer"
	@echo "  make clean          - Remove generated simulation files"
	@echo "  make test-accumulator - Simulate accumulator"
	@echo "  make wave-accumulator - View accumulator waveform"
	@echo "  make wave           - Simulate and open waveform in Surfer"

test-register: $(BUILD_DIR)/register8_sim
	cd $(BUILD_DIR) && $(VVP) register8_sim

wave-register: test-register
	$(VIEWER) $(BUILD_DIR)/waveform.vcd

clean:
	rm -rf $(BUILD_DIR)

# Open the current register simulation in Surfer
wave: wave-register
