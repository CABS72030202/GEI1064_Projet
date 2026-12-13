## GEI1064 - Lab B3 : clock constraint of the FIR-LMS
## 10 ns period (100 MHz) on the top-level port clk
create_clock -period 10.000 -name clk [get_ports clk]
