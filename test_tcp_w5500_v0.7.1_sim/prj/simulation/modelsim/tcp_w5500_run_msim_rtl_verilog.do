transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/crc_modbus {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/crc_modbus/crc16_parallel.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_packet {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_packet/w5500_tx_encoder.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_packet {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_packet/w5500_rx_decoder.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl/sdram_data_to_fifo.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/ram_module {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/ram_module/ram_module.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688 {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688/trig_sample_module.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688 {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688/trig_sample_ctrl.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688 {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/AD7688/ram_data_to_sdram.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_write.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_top.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_read.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_init.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_ctrl.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_arbit.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/sdram_a_ref.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/sdram/fifo_ctrl.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/internal_rst.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl/W5500_SPI.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/w5500_ctrl/W5500_control.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/rtl/top_w5500.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/pll.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sdram_fifo_data {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sdram_fifo_data/fifo_data.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sample_ram {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sample_ram/sample_ram.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sdram_fifo_data {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/ip_core/sdram_fifo_data/spi_send_fifo.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/db {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/db/pll_altpll.v}

vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/../sim {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/../sim/tb_top_tcp.v}
vlog -vlog01compat -work work +incdir+F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/../sim {F:/Fpga_Prj/Module/Eth/tcp_test/cursor_ai/sim/tcp_w5500_v0.2_sim/prj/../sim/sdram_model_plus.v}

vsim -t 1ps -L altera_ver -L lpm_ver -L sgate_ver -L altera_mf_ver -L altera_lnsim_ver -L cycloneive_ver -L rtl_work -L work -voptargs="+acc"  tb_top_tcp

add wave *
view structure
view signals
run 500 us
