# run_hls.tcl - Controlled reproduction of Lab A2 / A3 HLS solutions on the project part
# Usage (from labs_reproduction\hls):  set HLS_JOB=<job> & vitis_hls -f run_hls.tcl
#   jobs: A2_orig_csim | A2_dataset_csim | A2 | A3_S3 | A3_S1
# Common settings: Vitis HLS 2022.2, xc7k160tfbg676-3, 10 ns clock target.
# Synthesis jobs: csynth_design + export_design -flow syn -rtl vhdl (Vivado OOC synthesis).

set PART   xc7k160tfbg676-3
set PERIOD 10
set here   [file dirname [file normalize [info script]]]
set job    $::env(HLS_JOB)

proc common_solution {name} {
    global PART PERIOD
    open_solution -reset $name -flow_target vivado
    set_part $PART
    create_clock -period $PERIOD -name default
}

switch $job {
    A2_orig_csim {
        # Original Lab A2 testbench and MATLAB data (N_TRAIN = 300)
        open_project -reset prj_A2_orig_csim
        set_top fir_lms
        add_files $here/A2_src/fir_lms.cpp
        add_files -tb $here/A2_src/fir_lms_test.cpp
        add_files -tb "$here/A2_src/yn.txt $here/A2_src/inp.txt $here/A2_src/inpest.txt"
        common_solution sol
        csim_design
    }
    A2_dataset_csim {
        # Lab A2 function on the project dataset (N_TRAIN = 2000 copy), compared with A1_ref.mat
        open_project -reset prj_A2_dataset_csim
        set_top fir_lms
        add_files $here/A2_dataset_src/fir_lms.cpp
        add_files -tb $here/A2_dataset_src/tb_dataset.cpp
        add_files -tb "$here/A2_dataset_src/x.txt $here/A2_dataset_src/d.txt $here/A2_dataset_src/y_ref.txt $here/A2_dataset_src/e_ref.txt"
        common_solution sol
        csim_design
    }
    A2 {
        # Lab A2 validated solution: ap_fixed<16,2>, mu 0.25, no directives
        open_project -reset prj_A2
        set_top fir_lms
        add_files $here/A2_src/fir_lms.cpp
        common_solution sol
        csynth_design
        export_design -flow syn -rtl vhdl
    }
    A3_S3 - A3_S1 {
        # Lab A3 solutions: int types (macro INTEGER), lab directives, pipeline_loops 0 as in the lab
        set s [string tolower [string range $job 3 end]]
        open_project -reset prj_$job
        set_top fir_LMS
        add_files $here/A3_src/LMS.cpp -cflags "-DINTEGER"
        common_solution sol
        config_compile -pipeline_loops 0
        source $here/A3_src/${s}_directives.tcl
        csynth_design
        export_design -flow syn -rtl vhdl
    }
    default { error "unknown HLS_JOB $job" }
}
exit
