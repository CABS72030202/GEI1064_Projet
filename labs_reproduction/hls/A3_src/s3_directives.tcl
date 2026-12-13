############################################################
## This file is generated automatically by Vitis HLS.
## Please DO NOT edit it.
## Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
############################################################
set_directive_top -name fir_LMS "fir_LMS"
set_directive_pipeline -II 4 "fir_LMS"
set_directive_array_partition -type complete -dim 1 "fir_LMS" updated_c
set_directive_array_partition -type complete -dim 1 "fir_LMS" input
set_directive_array_partition -type complete -dim 1 "fir" shift_reg
set_directive_inline "fir"
set_directive_array_partition -type complete -dim 1 "LMS" c
set_directive_inline "LMS"
