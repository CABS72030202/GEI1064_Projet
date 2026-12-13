# run_synth.tcl - Out-of-context synthesis of a Model Composer netlist (Vivado 2022.2)
#   vivado -mode batch -source run_synth.tcl -tclargs <ARCH> <MODEL>
#   e.g. -tclargs A0 A0_FIR  -> reads model_composer/A0_FIR/netlist/sysgen, writes synthesis/A0/*.rpt
#   optional 3rd arg: netlist directory relative to model_composer (e.g. A3_precision/A3_P0_netlist)
set arch  [lindex $argv 0]
set model [lindex $argv 1]
set here  [file dirname [file normalize [info script]]]
set root  [file dirname $here]
if {[llength $argv] > 2} {
    set nl [file join $root model_composer [lindex $argv 2] sysgen]
} else {
    set nl [file join $root model_composer $model netlist sysgen]
}
set out   [file join $here $arch]
file mkdir $out
set part xc7k160tfbg676-3

# Collect generated sources (VHDL, IP .xci, .coe) recursively
proc find_files {dir pat} {
    set res [glob -nocomplain -directory $dir -types f $pat]
    foreach d [glob -nocomplain -directory $dir -types d *] { set res [concat $res [find_files $d $pat]] }
    return $res
}
# Sysgen IP cores (c_addsub, mult_gen, ...) are created by sysgen/vivado_ip.tcl: they need a project.
# The project lives in a local temp folder (Vivado refuses OneDrive folders as writable work dirs).
set work [file join $::env(TEMP) gei1064_synth $arch]
file delete -force $work
create_project -force synth_$arch $work -part $part
# Only the Sysgen sources (hdl_netlist/ holds a Vivado project copy); skip the black-box stub
set vhd {}
foreach f [find_files $nl *.vhd] { if {![string match *_stub.vhd $f]} { lappend vhd $f } }
if {[llength $vhd] == 0} { error "No VHDL found in $nl" }
add_files -norecurse $vhd
set_property library xil_defaultlib [get_files $vhd]
source [file join $nl vivado_ip.tcl]
if {[llength [get_ips]] > 0} {
    foreach ip [get_ips] { set_property generate_synth_checkpoint false [get_files [get_property IP_FILE $ip]] }
    generate_target all [get_ips]
}
puts "IP cores: [llength [get_ips]]"

# Top = generated top-level entity (model name in lower case)
set top [string tolower $model]
synth_design -top $top -part $part -mode out_of_context

# 10 ns clock on the generated clock port
set clk [get_ports -quiet clk]
if {[llength $clk] == 0} { set clk [lindex [get_ports -quiet *clk*] 0] }
puts "Clock port: $clk"
create_clock -name clk -period 10.000 $clk

report_timing_summary -file [file join $out timing_summary.rpt]
report_timing -max_paths 10 -nworst 1 -delay_type max -sort_by slack -file [file join $out timing_paths.rpt]
report_utilization -file [file join $out utilization.rpt]
report_utilization -hierarchical -file [file join $out utilization_hier.rpt]
set wns [get_property SLACK [get_timing_paths -max_paths 1 -delay_type max]]
puts "RESULT $arch WNS=$wns Fmax=[expr {1000.0 / (10.0 - $wns)}] MHz"
# Many endpoints, one path each: used to find the 2nd/3rd distinct worst paths
report_timing -max_paths 300 -nworst 1 -delay_type max -sort_by slack -file [file join $out timing_paths_300.rpt]
