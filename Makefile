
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

# MAC simulation
$(BUILD_DIR)/mac_sim: $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_mac.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_mac -o $@ $^

test-mac: $(BUILD_DIR)/mac_sim
	cd $(BUILD_DIR) && $(VVP) mac_sim

wave-mac: test-mac
	$(VIEWER) $(BUILD_DIR)/mac.vcd

# Sample-history simulation
$(BUILD_DIR)/sample_history_sim: $(RTL_DIR)/sample_history.sv $(TB_DIR)/tb_sample_history.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_sample_history -o $@ $^

test-sample-history: $(BUILD_DIR)/sample_history_sim
	cd $(BUILD_DIR) && $(VVP) sample_history_sim

wave-sample-history: test-sample-history
	$(VIEWER) $(BUILD_DIR)/sample_history.vcd

# Coefficient-bank simulation
$(BUILD_DIR)/coefficient_bank_sim: $(RTL_DIR)/coefficient_bank.sv $(TB_DIR)/tb_coefficient_bank.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_coefficient_bank -o $@ $^

test-coefficient-bank: $(BUILD_DIR)/coefficient_bank_sim
	cd $(BUILD_DIR) && $(VVP) coefficient_bank_sim

wave-coefficient-bank: test-coefficient-bank
	$(VIEWER) $(BUILD_DIR)/coefficient_bank.vcd

# FIR datapath simulation
$(BUILD_DIR)/fir_datapath_sim: $(RTL_DIR)/fir_datapath.sv \
        $(RTL_DIR)/sample_history.sv $(RTL_DIR)/coefficient_bank.sv \
        $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv \
        $(TB_DIR)/tb_fir_datapath.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_fir_datapath -o $@ $^

test-fir-datapath: $(BUILD_DIR)/fir_datapath_sim
	cd $(BUILD_DIR) && $(VVP) fir_datapath_sim

wave-fir-datapath: test-fir-datapath
	$(VIEWER) $(BUILD_DIR)/fir_datapath.vcd

# FIR controller simulation
$(BUILD_DIR)/fir_controller_sim: $(RTL_DIR)/fir_controller.sv $(TB_DIR)/tb_fir_controller.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_fir_controller -o $@ $^

test-fir-controller: $(BUILD_DIR)/fir_controller_sim
	cd $(BUILD_DIR) && $(VVP) fir_controller_sim

wave-fir-controller: test-fir-controller
	$(VIEWER) $(BUILD_DIR)/fir_controller.vcd

# FIR top simulation
$(BUILD_DIR)/fir_top_sim: $(RTL_DIR)/fir_top.sv $(RTL_DIR)/fir_controller.sv \
        $(RTL_DIR)/fir_datapath.sv $(RTL_DIR)/sample_history.sv \
        $(RTL_DIR)/coefficient_bank.sv $(RTL_DIR)/mac.sv \
        $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_fir_top.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_fir_top -o $@ $^

test-fir-top: $(BUILD_DIR)/fir_top_sim
	cd $(BUILD_DIR) && $(VVP) fir_top_sim

wave-fir-top: test-fir-top
	$(VIEWER) $(BUILD_DIR)/fir_top.vcd

.PHONY: help test-register wave-register wave test-accumulator wave-accumulator \
        test-multiplier wave-multiplier test-mac wave-mac \
        test-sample-history wave-sample-history \
        test-coefficient-bank wave-coefficient-bank \
        test-fir-datapath wave-fir-datapath \
        test-fir-controller wave-fir-controller \
        test-fir-top wave-fir-top clean

help:
	@echo "Available commands:"
	@echo "  make test-register          - Compile and simulate register"
	@echo "  make wave-register          - Open register waveform in Surfer"
	@echo "  make test-accumulator       - Simulate accumulator"
	@echo "  make wave-accumulator       - View accumulator waveform"
	@echo "  make test-multiplier        - Simulate multiplier"
	@echo "  make wave-multiplier        - View multiplier waveform"
	@echo "  make test-mac               - Simulate MAC datapath"
	@echo "  make wave-mac               - View MAC waveform"
	@echo "  make test-sample-history    - Simulate sample history"
	@echo "  make wave-sample-history    - View sample-history waveform"
	@echo "  make test-coefficient-bank  - Simulate coefficient bank"
	@echo "  make wave-coefficient-bank  - View coefficient-bank waveform"
	@echo "  make test-fir-datapath      - Simulate 4-tap FIR datapath"
	@echo "  make wave-fir-datapath      - View FIR datapath waveform"
	@echo "  make test-fir-controller    - Simulate FIR controller"
	@echo "  make wave-fir-controller    - View FIR controller waveform"
	@echo "  make test-fir-top           - Simulate 4-tap FIR top"
	@echo "  make wave-fir-top           - View FIR top waveform"
	@echo "  make wave                   - Alias for make wave-register"
	@echo "  make clean                  - Remove generated simulation files"

test-register: $(BUILD_DIR)/register8_sim
	cd $(BUILD_DIR) && $(VVP) register8_sim

wave-register: test-register
	$(VIEWER) $(BUILD_DIR)/waveform.vcd

clean:
	rm -rf $(BUILD_DIR)

# Open the current register simulation in Surfer
wave: wave-register
