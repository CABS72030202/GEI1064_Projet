# run_B3.tcl - Reproduction of Lab B3 (hand-written VHDL FIR-LMS) on the project part
# Usage (from labs_reproduction\vhdl_B3): vivado -mode batch -source run_B3.tcl
# Same flow as the Model Composer synthesis: OOC synth, 10 ns clock on port clk.
set here [file dirname [file normalize [info script]]]
set PART xc7k160tfbg676-3
set rep  $here/reports
file mkdir $rep

read_vhdl [glob $here/RTL/*.vhd]
read_xdc  $here/CONSTRAINTS/B3_clock.xdc
synth_design -top fir_lms_rtl -part $PART -mode out_of_context
report_timing_summary -max_paths 10 -file $rep/timing_summary_synth.rpt
report_timing -max_paths 10 -sort_by slack -file $rep/timing_synth.rpt
report_utilization -file $rep/utilization_synth.rpt
report_utilization -hierarchical -file $rep/utilization_hier_synth.rpt
file mkdir $here/dcp
write_checkpoint -force $here/dcp/B3_synth.dcp

# Implementation (OOC, no pin assignment needed)
opt_design
place_design
route_design
report_timing_summary -max_paths 10 -file $rep/timing_summary_impl.rpt
report_timing -max_paths 10 -sort_by slack -file $rep/timing_impl.rpt
report_utilization -file $rep/utilization_impl.rpt
write_checkpoint -force $here/dcp/B3_impl.dcp
