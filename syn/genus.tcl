# fir_top synthesis. N=64, W_S=16, W_H=16, ACC_W=40. clk period 20 ns.
# rst is a synchronous data input. It is not declared as an async reset.

set ::env(PATH) "/ECEnet/Apps1/linux/Cadence/DDI261/GENUS261/bin:/ECEnet/Apps1/linux/Cadence/DDI261/INNOVUS261/bin:$::env(PATH)"

set DESIGN fir_top
set SYN_DIR [file dirname [file normalize [info script]]]
set RTL_DIR [file normalize [file join $SYN_DIR .. rtl]]
set OUT_DIR [file join $SYN_DIR out]

set LIB_FILE /Users/Grad/ekarabay/EECE7353/sky130_fd_sc_hd_lib/sky130_fd_sc_hd__tt_025C_1v80.lib
set LEF_FILE /Users/Grad/ekarabay/EECE7353/sky130_fd_sc_hd_lib/sky130_fd_sc_hd.lef
set TLEF_FILE /Users/Grad/ekarabay/EECE7353/skywater-pdk-libs-sky130_fd_sc_hd-main/tech/sky130_fd_sc_hd.tlef

set RTL_FILES [list \
    [file join $RTL_DIR multiplier.sv] \
    [file join $RTL_DIR mac.sv] \
    [file join $RTL_DIR sample_history.sv] \
    [file join $RTL_DIR coefficient_bank.sv] \
    [file join $RTL_DIR fir_datapath.sv] \
    [file join $RTL_DIR fir_controller.sv] \
    [file join $RTL_DIR fir_top.sv] \
]

file mkdir $OUT_DIR

set_db init_lib_search_path [list \
    [file dirname $LIB_FILE] \
    [file dirname $LEF_FILE] \
    [file dirname $TLEF_FILE] \
]
set_db init_hdl_search_path $RTL_DIR

read_libs $LIB_FILE
set_db lef_library [list $TLEF_FILE $LEF_FILE]

read_hdl -language sv $RTL_FILES
elaborate $DESIGN -parameters {{N 64} {W_S 16} {W_H 16} {ACC_W 40}}
check_design -unresolved > [file join $OUT_DIR check_design.rpt]

read_sdc [file join $SYN_DIR fir_top.sdc]
set_db auto_ungroup none

syn_generic
syn_map
syn_opt

report_qor    > [file join $OUT_DIR qor.rpt]
report_timing > [file join $OUT_DIR timing.rpt]
report_area   > [file join $OUT_DIR area.rpt]
report_gates  > [file join $OUT_DIR gates.rpt]
report_power  > [file join $OUT_DIR power.rpt]

write_hdl > [file join $OUT_DIR fir_top_netlist.v]
write_sdc > [file join $OUT_DIR fir_top_syn.sdc]
write_sdf -timescale ns -setuphold split -recrem split > [file join $OUT_DIR fir_top.sdf]
exit
