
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

# $(1)=W_S $(2)=W_H $(3)=tag
define MULT_CFG_RULE
$(BUILD_DIR)/tb_multiplier_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_multiplier_$(3);' \
	  '  tb_multiplier_cfg #(.W_S($(1)), .W_H($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/multiplier_$(3)_sim: $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_multiplier_cfg.sv $(BUILD_DIR)/tb_multiplier_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_multiplier_$(3) -o $$@ $$^

test-multiplier-$(3): $(BUILD_DIR)/multiplier_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) multiplier_$(3)_sim

PARAM_TESTS += test-multiplier-$(3)
endef

$(eval $(call MULT_CFG_RULE,8,8,w8))
$(eval $(call MULT_CFG_RULE,16,16,w16))
$(eval $(call MULT_CFG_RULE,8,16,w8x16))

test-multiplier-cfg: test-multiplier-w8 test-multiplier-w16 test-multiplier-w8x16

# $(1)=N $(2)=W $(3)=tag. ACC_W stays at the module default.
define MAC_CFG_RULE
$(BUILD_DIR)/tb_mac_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_mac_$(3);' \
	  '  tb_mac_cfg #(.N($(1)), .W_S($(2)), .W_H($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/mac_$(3)_sim: $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_mac_cfg.sv $(BUILD_DIR)/tb_mac_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_mac_$(3) -o $$@ $$^

test-mac-$(3): $(BUILD_DIR)/mac_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) mac_$(3)_sim

PARAM_TESTS += test-mac-$(3)
endef

$(eval $(call MAC_CFG_RULE,4,8,n4w8))
$(eval $(call MAC_CFG_RULE,8,8,n8w8))
$(eval $(call MAC_CFG_RULE,16,16,n16w16))
$(eval $(call MAC_CFG_RULE,64,16,n64w16))

$(BUILD_DIR)/tb_mac_n4w8_acc32.sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_mac_n4w8_acc32;' \
	  '  tb_mac_cfg #(.N(4), .W_S(8), .W_H(8), .ACC_W(32)) u();' \
	  'endmodule' > $@

$(BUILD_DIR)/mac_n4w8_acc32_sim: $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_mac_cfg.sv $(BUILD_DIR)/tb_mac_n4w8_acc32.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_mac_n4w8_acc32 -o $@ $^

test-mac-n4w8-acc32: $(BUILD_DIR)/mac_n4w8_acc32_sim
	cd $(BUILD_DIR) && $(VVP) mac_n4w8_acc32_sim

test-mac-cfg: test-mac-n4w8 test-mac-n8w8 test-mac-n16w16 test-mac-n64w16 test-mac-n4w8-acc32

# MAC simulation
$(BUILD_DIR)/mac_sim: $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv $(TB_DIR)/tb_mac.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_mac -o $@ $^

test-mac: $(BUILD_DIR)/mac_sim
	cd $(BUILD_DIR) && $(VVP) mac_sim

wave-mac: test-mac
	$(VIEWER) $(BUILD_DIR)/mac.vcd

# $(1)=N $(2)=W_S $(3)=tag
define HIST_CFG_RULE
$(BUILD_DIR)/tb_hist_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_hist_$(3);' \
	  '  tb_sample_history_cfg #(.N($(1)), .W_S($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/hist_$(3)_sim: $(RTL_DIR)/sample_history.sv $(TB_DIR)/tb_sample_history_cfg.sv $(BUILD_DIR)/tb_hist_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_hist_$(3) -o $$@ $$^

test-sample-history-$(3): $(BUILD_DIR)/hist_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) hist_$(3)_sim

PARAM_TESTS += test-sample-history-$(3)
endef

$(eval $(call HIST_CFG_RULE,4,8,n4w8))
$(eval $(call HIST_CFG_RULE,8,8,n8w8))
$(eval $(call HIST_CFG_RULE,16,16,n16w16))
$(eval $(call HIST_CFG_RULE,64,16,n64w16))
$(eval $(call HIST_CFG_RULE,6,8,n6w8))

test-sample-history-cfg: test-sample-history-n4w8 test-sample-history-n8w8 \
        test-sample-history-n16w16 test-sample-history-n64w16 \
        test-sample-history-n6w8

# Sample-history simulation
$(BUILD_DIR)/sample_history_sim: $(RTL_DIR)/sample_history.sv $(TB_DIR)/tb_sample_history.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_sample_history -o $@ $^

test-sample-history: $(BUILD_DIR)/sample_history_sim
	cd $(BUILD_DIR) && $(VVP) sample_history_sim

wave-sample-history: test-sample-history
	$(VIEWER) $(BUILD_DIR)/sample_history.vcd

# $(1)=N $(2)=W_H $(3)=tag
define COEFF_CFG_RULE
$(BUILD_DIR)/tb_coeff_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_coeff_$(3);' \
	  '  tb_coefficient_bank_cfg #(.N($(1)), .W_H($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/coeff_$(3)_sim: $(RTL_DIR)/coefficient_bank.sv $(TB_DIR)/tb_coefficient_bank_cfg.sv $(BUILD_DIR)/tb_coeff_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_coeff_$(3) -o $$@ $$^

test-coefficient-bank-$(3): $(BUILD_DIR)/coeff_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) coeff_$(3)_sim

PARAM_TESTS += test-coefficient-bank-$(3)
endef

$(eval $(call COEFF_CFG_RULE,4,8,n4w8))
$(eval $(call COEFF_CFG_RULE,8,8,n8w8))
$(eval $(call COEFF_CFG_RULE,16,16,n16w16))
$(eval $(call COEFF_CFG_RULE,64,16,n64w16))
$(eval $(call COEFF_CFG_RULE,6,8,n6w8))

test-coefficient-bank-cfg: test-coefficient-bank-n4w8 test-coefficient-bank-n8w8 \
        test-coefficient-bank-n16w16 test-coefficient-bank-n64w16 \
        test-coefficient-bank-n6w8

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

# $(1)=N $(2)=tag
define CTRL_CFG_RULE
$(BUILD_DIR)/tb_ctrl_$(2).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_ctrl_$(2);' \
	  '  tb_fir_controller_cfg #(.N($(1))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/ctrl_$(2)_sim: $(RTL_DIR)/fir_controller.sv $(TB_DIR)/tb_fir_controller_cfg.sv $(BUILD_DIR)/tb_ctrl_$(2).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_ctrl_$(2) -o $$@ $$^

test-fir-controller-$(2): $(BUILD_DIR)/ctrl_$(2)_sim
	cd $(BUILD_DIR) && $(VVP) ctrl_$(2)_sim

PARAM_TESTS += test-fir-controller-$(2)
endef

$(eval $(call CTRL_CFG_RULE,4,n4))
$(eval $(call CTRL_CFG_RULE,8,n8))
$(eval $(call CTRL_CFG_RULE,16,n16))
$(eval $(call CTRL_CFG_RULE,64,n64))
$(eval $(call CTRL_CFG_RULE,6,n6))

test-fir-controller-cfg: test-fir-controller-n4 test-fir-controller-n8 \
        test-fir-controller-n16 test-fir-controller-n64 test-fir-controller-n6

# $(1)=N $(2)=W $(3)=tag. ACC_W stays at the formula default.
define DP_CFG_RULE
$(BUILD_DIR)/tb_dp_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_dp_$(3);' \
	  '  tb_fir_datapath_cfg #(.N($(1)), .W_S($(2)), .W_H($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/dp_$(3)_sim: $(RTL_DIR)/fir_datapath.sv $(RTL_DIR)/sample_history.sv \
        $(RTL_DIR)/coefficient_bank.sv $(RTL_DIR)/mac.sv $(RTL_DIR)/multiplier.sv \
        $(TB_DIR)/tb_fir_datapath_cfg.sv $(BUILD_DIR)/tb_dp_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_dp_$(3) -o $$@ $$^

test-fir-datapath-$(3): $(BUILD_DIR)/dp_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) dp_$(3)_sim

PARAM_TESTS += test-fir-datapath-$(3)
endef

$(eval $(call DP_CFG_RULE,4,8,n4w8))
$(eval $(call DP_CFG_RULE,8,8,n8w8))
$(eval $(call DP_CFG_RULE,16,16,n16w16))
$(eval $(call DP_CFG_RULE,64,16,n64w16))
$(eval $(call DP_CFG_RULE,6,8,n6w8))

test-fir-datapath-cfg: test-fir-datapath-n4w8 test-fir-datapath-n8w8 \
        test-fir-datapath-n16w16 test-fir-datapath-n64w16 test-fir-datapath-n6w8

# FIR controller simulation
$(BUILD_DIR)/fir_controller_sim: $(RTL_DIR)/fir_controller.sv $(TB_DIR)/tb_fir_controller.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_fir_controller -o $@ $^

test-fir-controller: $(BUILD_DIR)/fir_controller_sim
	cd $(BUILD_DIR) && $(VVP) fir_controller_sim

wave-fir-controller: test-fir-controller
	$(VIEWER) $(BUILD_DIR)/fir_controller.vcd

TOP_RTL := $(RTL_DIR)/fir_top.sv $(RTL_DIR)/fir_controller.sv \
        $(RTL_DIR)/fir_datapath.sv $(RTL_DIR)/sample_history.sv \
        $(RTL_DIR)/coefficient_bank.sv $(RTL_DIR)/mac.sv \
        $(RTL_DIR)/multiplier.sv

# $(1)=N $(2)=W $(3)=tag. ACC_W stays at the formula default.
define TOP_CFG_RULE
$(BUILD_DIR)/tb_top_$(3).sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_top_$(3);' \
	  '  tb_fir_top_cfg #(.N($(1)), .W_S($(2)), .W_H($(2))) u();' \
	  'endmodule' > $$@

$(BUILD_DIR)/top_$(3)_sim: $(TOP_RTL) $(TB_DIR)/tb_fir_top_cfg.sv $(BUILD_DIR)/tb_top_$(3).sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_top_$(3) -o $$@ $$^

test-fir-top-$(3): $(BUILD_DIR)/top_$(3)_sim
	cd $(BUILD_DIR) && $(VVP) top_$(3)_sim

PARAM_TESTS += test-fir-top-$(3)
endef

$(eval $(call TOP_CFG_RULE,4,8,n4w8))
$(eval $(call TOP_CFG_RULE,8,8,n8w8))
$(eval $(call TOP_CFG_RULE,16,16,n16w16))
$(eval $(call TOP_CFG_RULE,64,16,n64w16))
$(eval $(call TOP_CFG_RULE,6,8,n6w8))

$(BUILD_DIR)/tb_top_n64w16_acc40.sv:
	mkdir -p $(BUILD_DIR)
	printf '%s\n' 'module tb_top_n64w16_acc40;' \
	  '  tb_fir_top_cfg #(.N(64), .W_S(16), .W_H(16), .ACC_W(40)) u();' \
	  'endmodule' > $@

$(BUILD_DIR)/top_n64w16_acc40_sim: $(TOP_RTL) $(TB_DIR)/tb_fir_top_cfg.sv $(BUILD_DIR)/tb_top_n64w16_acc40.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_top_n64w16_acc40 -o $@ $^

test-fir-top-n64w16-acc40: $(BUILD_DIR)/top_n64w16_acc40_sim
	cd $(BUILD_DIR) && $(VVP) top_n64w16_acc40_sim

test-fir-top-cfg: test-fir-top-n4w8 test-fir-top-n8w8 test-fir-top-n16w16 \
        test-fir-top-n64w16 test-fir-top-n6w8 test-fir-top-n64w16-acc40

# FIR top simulation
$(BUILD_DIR)/fir_top_sim: $(TOP_RTL) $(TB_DIR)/tb_fir_top.sv
	mkdir -p $(BUILD_DIR)
	$(IVERILOG) $(SV_FLAGS) -s tb_fir_top -o $@ $^

test-fir-top: $(BUILD_DIR)/fir_top_sim
	cd $(BUILD_DIR) && $(VVP) fir_top_sim

wave-fir-top: test-fir-top
	$(VIEWER) $(BUILD_DIR)/fir_top.vcd

test-regression: test-register test-accumulator \
        test-multiplier test-multiplier-cfg \
        test-mac test-mac-cfg \
        test-sample-history test-sample-history-cfg \
        test-coefficient-bank test-coefficient-bank-cfg \
        test-fir-datapath test-fir-datapath-cfg \
        test-fir-controller test-fir-controller-cfg \
        test-fir-top test-fir-top-cfg

.PHONY: help test-register wave-register wave test-accumulator wave-accumulator \
        test-multiplier wave-multiplier test-mac wave-mac \
        test-sample-history wave-sample-history test-sample-history-cfg \
        test-coefficient-bank wave-coefficient-bank test-coefficient-bank-cfg \
        test-fir-datapath wave-fir-datapath test-fir-datapath-cfg \
        test-fir-controller wave-fir-controller test-fir-controller-cfg \
        test-fir-top wave-fir-top test-fir-top-cfg test-regression \
        test-multiplier-cfg test-mac-cfg \
        test-mac-n4w8 test-mac-n8w8 test-mac-n16w16 test-mac-n64w16 \
        test-mac-n4w8-acc32 clean

help:
	@echo "Available commands:"
	@echo "  make test-register          - Compile and simulate register"
	@echo "  make wave-register          - Open register waveform in Surfer"
	@echo "  make test-accumulator       - Simulate accumulator"
	@echo "  make wave-accumulator       - View accumulator waveform"
	@echo "  make test-multiplier        - Simulate default 8 x 8 multiplier"
	@echo "  make wave-multiplier        - View multiplier waveform"
	@echo "  make test-multiplier-cfg   - Multiplier widths 8, 16, and 8x16"
	@echo "  make test-mac               - Simulate default MAC (N=4, W=8, ACC_W=18)"
	@echo "  make test-mac-cfg           - MAC configs N=4/8/16/64 plus ACC_W=32"
	@echo "  make wave-mac               - View MAC waveform"
	@echo "  make test-sample-history    - Simulate default 4-tap 8-bit history"
	@echo "  make test-sample-history-cfg - History N=4/8/16/64 and N=6"
	@echo "  make wave-sample-history    - View sample-history waveform"
	@echo "  make test-coefficient-bank  - Simulate default 4-entry 8-bit bank"
	@echo "  make test-coefficient-bank-cfg - Bank N=4/8/16/64 and N=6"
	@echo "  make wave-coefficient-bank  - View coefficient-bank waveform"
	@echo "  make test-fir-datapath      - Simulate default 4-tap 8-bit datapath"
	@echo "  make test-fir-datapath-cfg  - Datapath N=4/8/16/64 and N=6"
	@echo "  make wave-fir-datapath      - View FIR datapath waveform"
	@echo "  make test-fir-controller    - Simulate default 4-tap controller"
	@echo "  make test-fir-controller-cfg - Controller N=4/8/16/64 and N=6"
	@echo "  make wave-fir-controller    - View FIR controller waveform"
	@echo "  make test-fir-top           - Simulate default 4-tap 8-bit top"
	@echo "  make test-fir-top-cfg       - Top N=4/8/16/64, N=6, and ACC_W=40"
	@echo "  make test-regression        - Every existing test and every config"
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
