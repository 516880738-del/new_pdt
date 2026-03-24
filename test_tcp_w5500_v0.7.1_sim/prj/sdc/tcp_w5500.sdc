## Generated SDC file "F:/Fpga_Prj/Module/Eth/tcp_test/tcp_w5500_v0.3/prj/sdc/tcp_w5500.out.sdc"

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

## DATE    "Wed Dec 17 17:18:17 2025"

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

# create_clock -name {altera_reserved_tck} -period 100.000 -waveform { 0.000 50.000 } [get_ports {altera_reserved_tck}]
create_clock -name {sys_clk_50M} -period 20.000 -waveform { 0.000 10.000 } [get_ports {sys_clk}]


#**************************************************************
# Create Generated Clock
#**************************************************************
derive_pll_clocks
#create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[0]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 1 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] 
#create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[1]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 2 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[1]}] 
#create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[0]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 1 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[0]}] 
#create_generated_clock -name {pll_inst|altpll_component|auto_generated|pll1|clk[1]} -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|inclk[0]}] -duty_cycle 50/1 -multiply_by 1 -phase -20.000 -master_clock {sys_clk_50M} [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[1]}] 
# create_generated_clock -name {sdram_clk} -source [get_nets {pll_inst|altpll_component|auto_generated|wire_pll1_clk[1]}] -master_clock {pll_inst|altpll_component|auto_generated|pll1|clk[1]} [get_ports {sdram_clk}]
#create_generated_clock -name {132_sdram} -source [get_nets {pll_inst|altpll_component|auto_generated|wire_pll1_clk[1]}] -duty_cycle 50.000 -multiply_by 1  -phase -20.000 -master_clock {pll_inst|altpll_component|auto_generated|pll1|clk[1]} [get_ports {sdram_clk}] 
#create_clock -name SDRAM_CLK 
create_clock -name VIR_CLK -period 10.000 -waveform {0.000 5.000}
#create_generated_clock -name {132_sdram} -source [get_ports {sdram_clk}] 
#create_generated_clock -name sdram_clk_gen \
    -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[1]}] \
    -master_clock clk_50 \
    -divide_by 1 \
    [get_ports {sdram_clk}]
create_generated_clock -name sdram_clk_gen -source [get_pins {pll_inst|altpll_component|auto_generated|pll1|clk[1]}] [get_ports {sdram_clk}]
#**************************************************************
# Set Clock Latency
#**************************************************************



#**************************************************************
# Set Clock Uncertainty
#**************************************************************
derive_clock_uncertainty


#**************************************************************
# Set Input Delay
#**************************************************************
# input max = <ext2fpga delay max> - < destination reg clk delay - source reg clk delay > + ext_Tco
# input min = < ext2fpga delay min > - < destination reg clk delay - source reg clk delay > + ext_Tco
#w5500 计算公式  建 立时间set_input_delay( max) = - T c2Lpch ( min) +T m ( max) +T <pcb ( max)    保 持时间 set_input_delay( min) = - T c2Lpch ( min)+ T m ( max) +T d_pcl)( min)
# set_input_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {int_n}]
set_input_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_miso}]
set_input_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {sys_rst_n}]
#sdram SDRAM 输入时序约束（SDRAM → FPGA）
# 数据信号 -max set_up  数据最晚到达: clock 后 5.4ns 之内
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[0]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[1]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[2]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[3]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[4]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[5]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[6]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[7]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[8]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[9]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[10]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[11]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[12]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[13]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[14]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 5.4 [get_ports {sdram_dq[15]}]
# 数据信号 -min    hold  数据最早到达: 可能在 clock 前 3ns 就到达（提前），用负值表示
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[0]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[1]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[2]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[3]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[4]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[5]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[6]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[7]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[8]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[9]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[10]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[11]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[12]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[13]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[14]}]
set_input_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min 3.0 [get_ports {sdram_dq[15]}]

#**************************************************************
# Set Output Delay  建立时间要求 (clock 到 输出信号到达 SDRAM 引脚的最大延时)
#**************************************************************
#output max = <fpga2ext delay max> - < destination reg clk delay - source reg clk delay > + ext_Tsu
#output min = < fpga2ext delay min > - < destination reg clk delay - source reg clk delay > - ext_Th
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {led_state}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_ce}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_clk}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {spi_mosi}]
set_output_delay -add_delay  -clock [get_clocks {sys_clk_50M}]  1.000 [get_ports {w5500_rst}]
#sdram SDRAM 输出时序约束（FPGA → SDRAM）
# 控制信号和地址信号 -max  set_up  建立时间要求 (clock 到 输出信号到达 SDRAM 引脚的最大延时)
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[2]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[3]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[4]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[5]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[6]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[7]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[8]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[9]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[10]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[11]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_addr[12]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_ba[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_ba[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_cas_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_cke}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_cs_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_ras_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_we_n}]
# 控制信号和地址信号 -min  hold  保持时间要求 -> 用负号表示数据在 clock 之后至少保持 0.8ns
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[2]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[3]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[4]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[5]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[6]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[7]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[8]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[9]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[10]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[11]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_addr[12]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_ba[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_ba[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_cas_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_cke}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_cs_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_ras_n}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8  [get_ports {sdram_we_n}]

# 数据信号 -max
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[2]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[3]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[4]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[5]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[6]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[7]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[8]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[9]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[10]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[11]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[12]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[13]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[14]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -max 1.5 [get_ports {sdram_dq[15]}]
# 数据信号 -min
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[0]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[1]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[2]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[3]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[4]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[5]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[6]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[7]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[8]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[9]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[10]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[11]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[12]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[13]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[14]}]
set_output_delay -add_delay  -clock [get_clocks {sdram_clk_gen}]  -min -0.8 [get_ports {sdram_dq[15]}]

#**************************************************************
# Set Clock Groups
#**************************************************************

# set_clock_groups -asynchronous -group [get_clocks {altera_reserved_tck}] 


#**************************************************************
# Set False Path
#**************************************************************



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

