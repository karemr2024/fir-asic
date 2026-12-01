create_clock -name clk -period 20.0 [get_ports clk]
set_clock_uncertainty 0.4 [get_clocks clk]
set_input_delay  0.5 -clock clk [get_ports {rst start sample_en sample_in* coeff_we coeff_addr* coeff_in*}]
set_output_delay 0.5 -clock clk [all_outputs]
