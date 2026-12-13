open_checkpoint B3_synth.dcp
opt_design
place_design
route_design
report_timing_summary -max_paths 10 -file timing_summary_impl.rpt
report_timing -max_paths 10 -sort_by slack -file timing_impl.rpt
report_utilization -file utilization_impl.rpt
