############################################################
## This file is generated automatically by Vitis HLS.
## Please DO NOT edit it.
## Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
############################################################
set_directive_top -name fir_LMS "fir_LMS"
set_directive_pipeline -II 1 "fir/Shift_Accum_Loop"
set_directive_unroll "LMS/lms_coef_calc"
set_directive_array_partition -dim 1 -type complete "fir_LMS" input
set_directive_array_partition -dim 1 -type complete "fir_LMS" updated_c
set_directive_array_partition -dim 1 -type complete "LMS" c
