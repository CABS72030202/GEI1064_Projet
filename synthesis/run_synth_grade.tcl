# run_synth_grade.tcl - Same flow as run_synth.tcl, with the part and output folder as arguments
#   vivado -mode batch -source run_synth_grade.tcl -tclargs <ARCH> <MODEL> <NETLIST|-> <PART> <OUTDIR>
#   e.g. -tclargs A1 A1_LMS - xc7k160tfbg676-1 grade1/A1
#   NETLIST: netlist dir relative to model_composer, or "-" for <MODEL>/netlist
#   OUTDIR : relative to synthesis/
set arch  [lindex $argv 0]
set model [lindex $argv 1]
set nlarg [lindex $argv 2]
set part  [lindex $argv 3]
set here  [file dirname [file normalize [info script]]]
set root  [file dirname $here]
if {$nlarg ne "-"} {
    set nl [file join $root model_composer $nlarg sysgen]
} else {
    set nl [file join $root model_composer $model netlist sysgen]
}
set out [file join $here [lindex $argv 4]]
file mkdir $out

proc find_files {dir pat} {
    set res [glob -nocomplain -directory $dir -types f $pat]
    foreach d [glob -nocomplain -directory $dir -types d *] { set res [concat $res [find_files $d $pat]] }
    return $res
}
# Project in a local temp folder (Vivado refuses OneDrive folders as work dirs)
set work [file join $::env(TEMP) gei1064_synth_grade "${arch}_$part"]
file delete -force $work
create_project -force synth_$arch $work -part $part
set vhd {}
foreach f [find_files $nl *.vhd] { if {![string match *_stub.vhd $f]} { lappend vhd $f } }
if {[llength $vhd] == 0} { error "No VHDL found in $nl" }
add_files -norecurse $vhd
set_property library xil_defaultlib [get_files $vhd]
# Sysgen IP cores, regenerated for the project part
source [file join $nl vivado_ip.tcl]
if {[llength [get_ips]] > 0} {
    foreach ip [get_ips] { set_property generate_synth_checkpoint false [get_files [get_property IP_FILE $ip]] }
    upgrade_ip -quiet [get_ips]
    generate_target all [get_ips]
}
puts "IP cores: [llength [get_ips]]"
puts "Part: [get_property PART [current_project]]"

set top [string tolower $model]
synth_design -top $top -part $part -mode out_of_context

set clk [get_ports -quiet clk]
if {[llength $clk] == 0} { set clk [lindex [get_ports -quiet *clk*] 0] }
create_clock -name clk -period 10.000 $clk

report_timing_summary -file [file join $out timing_summary.rpt]
report_timing -max_paths 10 -nworst 1 -delay_type max -sort_by slack -file [file join $out timing_paths.rpt]
report_utilization -file [file join $out utilization.rpt]
set p   [get_timing_paths -max_paths 1 -delay_type max]
set wns [get_property SLACK $p]
puts "RESULT $arch PART=$part WNS=$wns DATAPATH=[get_property DATAPATH_DELAY $p] Fmax=[expr {1000.0 / (10.0 - $wns)}] MHz"
