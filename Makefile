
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

# Multiplier simulation
$(BUILD_DIR)/multiplier_sim: $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_multiplier.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_multiplier -o $@ $^

test-multiplier: $(BUILD_DIR)/multiplier_sim
	cd $(BUILD_DIR) && $(VVP) multiplier_sim

wave-multiplier: test-multiplier
	$(VIEWER) $(BUILD_DIR)/multiplier.vcd

.PHONY: help test-register wave-register wave test-accumulator wave-accumulator \
        test-multiplier wave-multiplier clean

help:
	@echo "Available commands:"
	@echo "  make test-register      - Compile and simulate register"
	@echo "  make wave-register      - Open register waveform in Surfer"
	@echo "  make test-accumulator   - Simulate accumulator"
	@echo "  make wave-accumulator   - View accumulator waveform"
	@echo "  make test-multiplier    - Simulate multiplier"
	@echo "  make wave-multiplier    - View multiplier waveform"
	@echo "  make wave               - Alias for make wave-register"
	@echo "  make clean              - Remove generated simulation files"

test-register: $(BUILD_DIR)/register8_sim
	cd $(BUILD_DIR) && $(VVP) register8_sim

wave-register: test-register
	$(VIEWER) $(BUILD_DIR)/waveform.vcd

clean:
	rm -rf $(BUILD_DIR)

# Open the current register simulation in Surfer
wave: wave-register
