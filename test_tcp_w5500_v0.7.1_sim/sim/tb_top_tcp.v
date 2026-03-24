`timescale 1ns/1ps

module tb_top_tcp;

//产生测试信号
reg sys_clk ;
reg sys_rst_n ;
//接收逻辑的测试信号
reg [2:0] cnt_send   ;
reg [7:0] cnt_rec    ;
reg       data_valid ;
reg [7:0] data_in    ;
//
reg trig_start_sample_sig ;
//观测仿真信号
wire  spi_ce ;
wire  spi_clk ;
wire  spi_mosi ;
wire  spi_miso ;
wire  w5500_rst ;
//wire  define
wire    Spi_Clk     ;
wire    Spi_Mosi    ;
wire    Spi_Miso    ;
wire     Spi_Ce     ;

//sdram
wire            sdram_clk       ;   //SDRAM时钟
wire            sdram_cke       ;   //SDRAM时钟使能信号
wire            sdram_cs_n      ;   //SDRAM片选信号
wire            sdram_ras_n     ;   //SDRAM行选通信号
wire            sdram_cas_n     ;   //SDRAM列选题信号
wire            sdram_we_n      ;   //SDRAM写使能信号
wire    [1:0]   sdram_ba        ;   //SDRAM L-Bank地址
wire    [12:0]  sdram_addr      ;   //SDRAM地址总线
wire    [15:0]  sdram_dq        ;   //SDRAM数据总线
wire            sdram_dqm       ;   //SDRAM数据总线

//defparam
//重定义仿真模型中的相关参数
defparam sdram_model_plus_inst.addr_bits = 13;          //地址位宽
defparam sdram_model_plus_inst.data_bits = 16;          //数据位宽
defparam sdram_model_plus_inst.col_bits  = 9;           //列地址位宽
defparam sdram_model_plus_inst.mem_sizes = 2*1024*1024; //L-Bank容量

//重定义自动刷新模块自动刷新间隔时间计数最大值
defparam top_w5500_inst.sdram_top_inst.sdram_ctrl_inst.sdram_a_ref_inst.CNT_REF_MAX = 40;


//********************************************************************/
//***************************** Main Code ****************************//
//********************************************************************//
//初始化系统时钟、全局复位
initial 
begin
    sys_clk   <= 1'b1 ;
    sys_rst_n <= 1'b0 ;
    #20
    sys_clk  <= 1'b0 ;
    #500
    sys_rst_n <= 1'b1;  
end
//测试信号
initial 
begin
    trig_start_sample_sig   <= 1'b0 ;
  #205000
    trig_start_sample_sig   <= 1'b1 ; 
	#2000
    trig_start_sample_sig   <= 1'b0 ; 
	#2605000
    trig_start_sample_sig   <= 1'b0 ; 
	#2000
    trig_start_sample_sig   <= 1'b0 ; 
end

//sys_clk:模拟系统时钟，每10ns电平翻转一次，周期为20ns，频率为50Mhz
always #10 sys_clk  = ~ sys_clk ;

//接收逻辑的测试信号
always @(posedge sdram_clk or negedge sys_rst_n)
begin
    if(!sys_rst_n)
    begin
        cnt_send   <= 3'd0 ;
        cnt_rec    <= 8'd0 ;
		data_valid <= 1'b0 ;
        data_in    <= 8'd0 ;
    end 
    else if(cnt_send == 3'd7)
    begin
        cnt_send   <= 3'd0 ;
		data_valid <= 1'b1 ;
        cnt_rec <= cnt_rec + 1'b1 ;
		case(cnt_rec)
		              8'd0 : data_in <= 8'ha5 ;
		              8'd1 : data_in <= 8'h5a ;
		              8'd2 : data_in <= 8'h12 ;
		              8'd3 : data_in <= 8'h34 ;
		              8'd4 : data_in <= 8'h55 ;
		              8'd5 : data_in <= 8'hAA ;
		              8'd6 : data_in <= 8'h78 ;
		              8'd7 : data_in <= 8'h90 ;
		endcase
    end
    else
    begin
		data_valid <= 1'b0 ;
        cnt_send <= cnt_send + 1'b1 ;
    end
end





//********************************************************************//
//*************************** Instantiation **************************//
//********************************************************************//
// top_w5500 top_w5500_inst
// (
// 	.sys_clk    (sys_clk)   ,	// input  sys_clk_sig
// 	.sys_rst_n  (sys_rst_n) ,	// input  sys_rst_n_sig
// 	.spi_ce     (spi_ce)   ,	// output  spi_ce_sig
// 	.spi_clk    (spi_clk) ,	// output  spi_clk_sig
// 	.spi_mosi   (spi_mosi) ,	// output  spi_mosi_sig
// 	.spi_miso   (spi_miso) ,	// input  spi_miso_sig
// 	.w5500_rst  (w5500_rst) ,	// output  w5500_rst_sig
// 	.led_state() 	// output  led_state_sig
// );


top_w5500 top_w5500_inst
(
	.sys_clk(sys_clk) ,	// input  sys_clk_sig
	.sys_rst_n(sys_rst_n) ,	// input  sys_rst_n_sig
	.spi_ce() ,	// output  spi_ce_sig
	.spi_clk() ,	// output  spi_clk_sig
	.spi_mosi() ,	// output  spi_mosi_sig
	.spi_miso() ,	// input  spi_miso_sig
	.w5500_rst() ,	// output  w5500_rst_sig
	.led_state() ,	// output  led_state_sig
	.trig_start_sample(trig_start_sample_sig) ,	// input  trig_start_sample_sig
	// //接受逻辑的测试信号
	// .data_valid(data_valid) ,	// input  data_valid_sig
	// .data_in(data_in) ,	// input  data_in_sig
//SDRAM 芯片接口
    .sdram_clk          (sdram_clk      ),  //SDRAM 芯片时钟
    .sdram_cke          (sdram_cke      ),  //SDRAM 时钟有效
    .sdram_cs_n         (sdram_cs_n     ),  //SDRAM 片选
    .sdram_ras_n        (sdram_ras_n    ),  //SDRAM 行有效
    .sdram_cas_n        (sdram_cas_n    ),  //SDRAM 列有效
    .sdram_we_n         (sdram_we_n     ),  //SDRAM 写有效
    .sdram_ba           (sdram_ba       ),  //SDRAM Bank地址
    .sdram_addr         (sdram_addr     ),  //SDRAM 行/列地址
    .sdram_dq           (sdram_dq       ),  //SDRAM 数据
    .sdram_dqm          (sdram_dqm      )   //SDRAM 数据掩码
);


//-------------sdram_model_plus_inst-------------
sdram_model_plus    sdram_model_plus_inst(
    .Dq     (sdram_dq       ),
    .Addr   (sdram_addr     ),
    .Ba     (sdram_ba       ),
    .Clk    (sdram_clk      ),
    .Cke    (sdram_cke      ),
    .Cs_n   (sdram_cs_n     ),
    .Ras_n  (sdram_ras_n    ),
    .Cas_n  (sdram_cas_n    ),
    .We_n   (sdram_we_n     ),
    .Dqm    (2'b0           ),
    .Debug  (1'b1           )

);


endmodule