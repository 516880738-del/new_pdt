## Generated SDC file "tcp_w5500.out.sdc"

## Copyright (C) 2018  Intel Corporation. All rights reserved.
## Your use of Intel Corporation's design tools, logic functions 
## and other software and tools, and its AMPP partner logic 
## functions, and any output files from any of the foregoing 
## (including device programming or simulation files), and any 
## associated documentation or information are expressly subject 
## to the terms and conditions of the Intel Program License 
## Subscription Agreement, the Intel Quartus Prime License Agreement,
## the Intel FPGA IP License Agreement, or other applicable license
## agreement, including, without limitation, that your use is for
## the sole purpose of programming logic devices manufactured by
## Intel and sold by Intel or its authorized distributors.  Please
## refer to the applicable agreement for further details.


## VENDOR  "Altera"
## PROGRAM "Quartus Prime"
## VERSION "Version 18.1.0 Build 625 09/12/2018 SJ Standard Edition"

## DATE    "Fri Feb 27 11:22:46 2026"

##
## DEVICE  "EP4CE10F17C8"
##


#**************************************************************
# Time Information
#**************************************************************

set_time_format -unit ns -decimal_places 3



#**************************************************************
# Create Clock
#**************************************************************

create_clock -name {altera_reserved_tck} -period 100.000 -waveform { 0.000 50.000 } [get_ports {altera_reserved_tck}]
create_clock -name {sys_clk_50M} -period 20.000 -waveform { 0.000 10.000 } [get_ports {sys_clk}]


#**************************************************************
# Create Generated Clock
#**************************************************************

create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[0]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 1 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] 
create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[1]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 1 -phase -20.000 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[1]}] 
create_generated_clock -name {sdram_clk} -source [get_nets {pll_inst|altpll_component|auto_generated|wire_pll1_clk[1]}] -master_clock {pll_inst|altpll_component|auto_generated|pll1|clk[1]} [get_ports {sdram_clk}] 


#**************************************************************
# Set Clock Latency
#**************************************************************



#**************************************************************
# Set Clock Uncertainty
#**************************************************************

set_clock_uncertainty -rise_from [get_clocks {sdram_clk}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.110  
set_clock_uncertainty -rise_from [get_clocks {sdram_clk}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.110  
set_clock_uncertainty -fall_from [get_clocks {sdram_clk}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.110  
set_clock_uncertainty -fall_from [get_clocks {sdram_clk}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.110  
set_clock_uncertainty -rise_from [get_clocks {sys_clk_50M}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.010  
set_clock_uncertainty -rise_from [get_clocks {sys_clk_50M}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.010  
set_clock_uncertainty -fall_from [get_clocks {sys_clk_50M}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.010  
set_clock_uncertainty -fall_from [get_clocks {sys_clk_50M}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.010  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {sdram_clk}]  0.110  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {sdram_clk}]  0.110  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {sys_clk_50M}]  0.010  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {sys_clk_50M}]  0.010  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.020  
set_clock_uncertainty -rise_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.020  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {sdram_clk}]  0.110  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {sdram_clk}]  0.110  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {sys_clk_50M}]  0.010  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {sys_clk_50M}]  0.010  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -rise_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.020  
set_clock_uncertainty -fall_from [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] -fall_to [get_clocks {pll_inst|altpll_component|auto_generated|pll1|clk[0]}]  0.020  
set_clock_uncertainty -rise_from [get_clocks {altera_reserved_tck}] -rise_to [get_clocks {altera_reserved_tck}]  0.020  
set_clock_uncertainty -rise_from [get_clocks {altera_reserved_tck}] -fall_to [get_clocks {altera_reserved_tck}]  0.020  
set_clock_uncertainty -fall_from [get_clocks {altera_reserved_tck}] -rise_to [get_clocks {altera_reserved_tck}]  0.020  
set_clock_uncertainty -fall_from [get_clocks {altera_reserved_tck}] -fall_to [get_clocks {altera_reserved_tck}]  0.020  


#**************************************************************
# Set Input Delay
#**************************************************************

set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[0]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[1]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[2]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[3]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[4]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[5]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[6]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[7]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[8]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[9]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[10]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[11]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[12]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[13]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[14]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_dq[15]}]
set_input_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_miso}]
set_input_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {sys_rst_n}]


#**************************************************************
# Set Output Delay
#**************************************************************

set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {led_state}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[2]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[3]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[4]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[5]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[6]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[7]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[8]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[9]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[10]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[11]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_addr[12]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_ba[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_ba[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_cas_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_cke}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_cs_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_ras_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk}]  0.100 [get_ports {sdram_we_n}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_ce}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_clk}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_mosi}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {w5500_rst}]


#**************************************************************
# Set Clock Groups
#**************************************************************

set_clock_groups -asynchronous -group [get_clocks {altera_reserved_tck}] 
set_clock_groups -asynchronous -group [get_clocks {altera_reserved_tck}] 


#**************************************************************
# Set False Path
#**************************************************************

set_false_path -from [get_keepers {*delayed_wrptr_g*}] -to [get_keepers {*rs_dgwp|dffpipe_qe9:dffpipe13|dffe14a*}]
set_false_path -from [get_keepers {*rdptr_g*}] -to [get_keepers {*ws_dgrp|dffpipe_ue9:dffpipe12|dffe13a*}]


#**************************************************************
# Set Multicycle Path
#**************************************************************



#**************************************************************
# Set Maximum Delay
#**************************************************************



#**************************************************************
# Set Minimum Delay
#**************************************************************



#**************************************************************
# Set Input Transition
#**************************************************************

