`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: top_w5500	
* @Module Name:	top_w5500	
* @Description:	W5500以太网芯片顶层模块
*                功能：1. 集成W5500控制模块
*                     2. 集成触发采样模块
*                     3. 集成SDRAM控制模块
*                     4. 集成FIFO到SDRAM的数据传输模块
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录：
//1. 优化代码格式和注释
//2. 清理注释掉的代码
//3. 统一代码风格
//4. 使用第一种存储方案，使用内部的ram做缓存，然后转存到外部的sdram中 
//5，转换为实际使用代码 
//6，在v0.4的基础上，调试和修改编码和解码程序； 
//7,在w5500模块中添加信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号
//8，后续需要考虑发送中断或者网络中断下的传输问题，即sdram_data_to_fifo的状态机需要重置，重新发射完整的一锤数据
//9，在decode_rx中添加根据存储的数据量来确认发送，如果在1和127之间，则说明有数据未发送，则可以继续发送，同时在trig_ctrl也加入这样的判断逻辑，存储满时禁止存储
//10,待调试获取设备信息 (0x02 → 0x82) 已调试完成
//11，修改协议中响应时复制请求的序列号；增加清零包索引的信号
//12，暂时不处理tcp的ack应答超时
//13,添加上位机异常断开后，根据采样状态下，没有收到数据读取请求为标志，复位socket
//14，
*********************************************************************/

module top_w5500
(
    //系统时钟和复位
    input    wire   sys_clk    ,  //系统时钟50Mhz
    input    wire   sys_rst_n  ,  //全局复位
    // W5500的SPI接口
    output   wire   spi_ce     ,  // SPI片选信号
    output   wire   spi_clk    ,  // SPI时钟信号
    output   wire   spi_mosi   ,  // SPI主出从入（Master Out Slave In）
    input    wire   spi_miso   ,  // SPI主入从出（Master In Slave Out）
    // W5500的复位信号
    output   wire   w5500_rst  ,  // W5500复位信号（低有效）
    // 状态灯
    output   wire   led_state       ,  // LED状态指示
    // SDRAM接口
    output  wire            sdram_clk   ,  // SDRAM芯片时钟
    output  wire            sdram_cke   ,  // SDRAM时钟有效
    output  wire            sdram_cs_n  ,  // SDRAM片选（低有效）
    output  wire            sdram_cas_n ,  // SDRAM列地址选通（低有效）
    output  wire            sdram_ras_n ,  // SDRAM行地址选通（低有效）
    output  wire            sdram_we_n  ,  // SDRAM写使能（低有效）
    output  wire    [1:0]   sdram_ba    ,  // SDRAM Bank地址
    output  wire    [12:0]  sdram_addr  ,  // SDRAM行/列地址
    output  wire    [1:0]   sdram_dqm   ,  // SDRAM数据掩码
    inout   wire    [15:0]  sdram_dq        // SDRAM数据总线
);

//********************************************************************//
//************************* 参数定义 *********************************//
//********************************************************************//
// 注意：2K的RAM深度，采样点数需要设置为1K
//       如果为1K的RAM深度，读取的长度不能超过1K，可以为读取800个点
// parameter ram_wr_width = 11 ;  // RAM写地址位宽，2K的RAM深度为11位（2^11=2048）
// parameter ram_rd_width = 12 ;  // RAM读地址位宽，因为输出数据位宽是16位，
//                                 // 所以读取的地址为 ram_wr_width x 2
parameter ram_wr_width = 10 ;  // RAM写地址位宽，1K的RAM深度为11位（2^10=1024）
parameter ram_rd_width = 11 ;  // RAM读地址位宽，因为输出数据位宽是16位，
                                // 所以读取的地址为 ram_wr_width x 2

 parameter sample_nb = 16'd1024 ;
//parameter sample_nb = 16'd2048 ;
//********************************************************************//
//************************* 内部信号定义 *****************************//
//********************************************************************//

// PLL时钟输出
wire pll_50M       ;  // PLL输出50MHz时钟
wire pll_50M_shift ;
wire pll_100M      ;  // PLL输出100MHz时钟

// // 触发采样数据（8通道，32位数据）
// wire [31:0] trig_data_received [7:0] ;  // 8个通道的32位数据

// 内部复位信号
wire rst_clk_50M_wire  ;  // 50MHz时钟域复位信号（wire）
wire rst_clk_100M_wire ;  // 100MHz时钟域复位信号（wire）
reg  rst_clk_50M       ;  // 50MHz时钟域复位信号（reg）
reg  rst_clk_100M      ;  // 100MHz时钟域复位信号（reg）

// SDRAM相关信号（需要从其他模块连接，当前未定义）
wire rst_n          ;  // 系统复位
// 注意：SDRAM控制器时钟已改为50MHz，使用pll_50M
wire rx_flag        ;  // 写端口FIFO写使能
wire [7:0]  rx_data ;  // 写端口FIFO写数据
wire [23:0] DATA_NUM;  // 数据数量
wire rfifo_wr_en    ;  // 读端口FIFO读使能
wire [15:0] rfifo_wr_data;  // 读端口FIFO读数据
wire [9:0]  rd_fifo_num;  // 读FIFO中的数据量
wire read_valid     ;  // SDRAM读使能

// 触发采样模块相关信号（需要从其他模块连接，当前未定义）
wire sync_cmd_ack       ;  // 同步命令应答
wire data_vald          ;  // AD数据有效信号
wire [31:0] data0_received;  // AD通道0数据
wire [31:0] data1_received;  // AD通道1数据
wire [31:0] data2_received;  // AD通道2数据
wire [31:0] data3_received;  // AD通道3数据
wire [31:0] data4_received;  // AD通道4数据
wire [31:0] data5_received;  // AD通道5数据
wire [31:0] data6_received;  // AD通道6数据
wire [31:0] data7_received;  // AD通道7数据
wire [10:0] trig_addr  ;  // 触发地址
wire [23:0] delay_addr ;  // 延迟地址
wire trig_sample_done  ;  // 采样完成信号
wire [7:0]  sample_done_signal;  // 采样完成应答数据
// 数据发送模块相关信号（需要从其他模块连接，当前未定义）
wire w5500_send_en;  // W5500发送使能
wire send_ad_data_en ; //发送ad数据
wire w5500_send_done;  // W5500发送完成信号
wire w5500_disconnect ;
wire wr_end ;
wire rd_end ;
// RAM到SDRAM模块相关信号
wire rd_ram_wr_req_1  ;  // 通道1 RAM读请求
wire rd_ram_wr_req_2  ;  // 通道2 RAM读请求
wire rd_ram_wr_req_3  ;  // 通道3 RAM读请求
wire rd_ram_wr_req_4  ;  // 通道4 RAM读请求
wire rd_ram_wr_req_5  ;  // 通道5 RAM读请求
wire rd_ram_wr_req_6  ;  // 通道6 RAM读请求
wire rd_ram_wr_req_7  ;  // 通道7 RAM读请求
wire rd_ram_wr_req_8  ;  // 通道8 RAM读请求
wire [10:0] rd_ram_addr_1;  // 通道1 RAM读地址
wire [10:0] rd_ram_addr_2;  // 通道2 RAM读地址
wire [10:0] rd_ram_addr_3;  // 通道3 RAM读地址
wire [10:0] rd_ram_addr_4;  // 通道4 RAM读地址
wire [10:0] rd_ram_addr_5;  // 通道5 RAM读地址
wire [10:0] rd_ram_addr_6;  // 通道6 RAM读地址
wire [10:0] rd_ram_addr_7;  // 通道7 RAM读地址
wire [10:0] rd_ram_addr_8;  // 通道8 RAM读地址
wire [15:0] rd_ram_data_1;  // 通道1 RAM读数据
wire [15:0] rd_ram_data_2;  // 通道2 RAM读数据
wire [15:0] rd_ram_data_3;  // 通道3 RAM读数据
wire [15:0] rd_ram_data_4;  // 通道4 RAM读数据
wire [15:0] rd_ram_data_5;  // 通道5 RAM读数据
wire [15:0] rd_ram_data_6;  // 通道6 RAM读数据
wire [15:0] rd_ram_data_7;  // 通道7 RAM读数据
wire [15:0] rd_ram_data_8;  // 通道8 RAM读数据
wire wr_fifo_wr_req    ;  // SDRAM写FIFO请求
wire [15:0] wr_fifo_wr_data;  // SDRAM写FIFO数据
wire [23:0] sdram_wr_b_addr;  // SDRAM写起始地址
wire [23:0] sdram_wr_e_addr;  // SDRAM写结束地址
wire [9:0]  wr_burst_len;  // SDRAM突发写长度
wire wr_rst            ;  // SDRAM写复位
//sdram_rd_b_addr
wire [23:0] sdram_rd_b_addr;  // SDRAM读起始地址
//
wire [7:0] tx_data ;
wire spi_send_1byte_done ;
wire  sdram_fifo_rd_en ;
wire [7:0] sdram_fifo_rdata ;
wire wr_sdram_fifo_req_wire ;
wire write_complete ;
wire [15:0] send_length ;
//decaode_rx的信号接口
wire ack_sample_set ;
wire  w5500_rx_done ;
wire start_sample ;
wire ack_heartbeat  ;
wire ack_version   ; 
wire ack_device_info   ;
wire ack_stored_hammer_count ;
wire read_data_req ;
wire [15:0]rec_serial_number ;
wire [31:0] sample_num ;
wire init_socket_sample ;
wire init_socket_heartbeat;
wire init_socket_done ;
wire established_flag ;
//sdram_data_to_fifo模块的信号接口
wire ad_data_flag ;
wire one_hammer_send_done ;
wire [6:0]stored_hammer_count ;
//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

// PLL时钟模块：将外部50MHz时钟分频/倍频
pll pll_inst (
    .inclk0   (sys_clk       ),  // 外部50MHz晶振输入
    .c0       (pll_50M       ),  // 50MHz输出
    .c1       (pll_50M_shift ),  // 50MHz输出 移相为了给sdram使用，配合时序约束
    .c2       (pll_100M      ),  // 100MHz输出
    .locked   (         )   // PLL锁定信号（未使用）
);

//********************************************************************//
//************************* 内部复位模块 *****************************//
//********************************************************************//
// 确保复位信号是同步复位，并与全局时钟同步
// 注意：仿真时，暂时使用sys_rst_n直接复位

// 50MHz时钟域复位
internal_rst u_internal_rst_clk_50M (
    .sys_clk   (pll_50M        ),  // 系统时钟（50MHz）
    .sys_rst_n (sys_rst_n      ),  // 系统复位（低有效）
    .n_rst     (rst_clk_50M_wire)  // 复位信号输出（wire）
);

always @(posedge pll_50M) begin
    rst_clk_50M <= rst_clk_50M_wire;
end

// 100MHz时钟域复位
internal_rst u_internal_rst_clk_100M (
    .sys_clk   (pll_100M        ),  // 系统时钟（100MHz）
    .sys_rst_n (sys_rst_n       ),  // 系统复位（低有效）
    .n_rst     (rst_clk_100M_wire)  // 复位信号输出（wire）
);

always @(posedge pll_100M) begin
    rst_clk_100M <= rst_clk_100M_wire;
end


// W5500控制模块：控制W5500以太网芯片的SPI通信
W5500_control W5500_control_inst (
    .clk_in    (pll_50M  ),  // 输入时钟（50MHz）
    .rst_n     (rst_clk_50M),  // 复位信号（低有效，仿真时使用sys_rst_n）
    //采样模式和非采样模式下，异常处理
	.i_init_socket_sample    ( init_socket_sample   ) , //采样模式下，异常处理   , 
	.i_init_socket_heartbeat ( init_socket_heartbeat) , //非采样模式下，异常处理  ,
    .o_init_socket_done      ( init_socket_done     ) , //复位完成，一个脉冲
    .o_established_flag      ( established_flag     ),  //建立连接成功标志，一个脉冲	
    //数据发送接口
    .w5500_send_en        (w5500_send_en   ),
    .w5500_send_done      (w5500_send_done ) ,	// input  w5500_send_done_sig
    .w5500_disconnect      (w5500_disconnect) ,
    //信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号
    .ad_data_flag (ad_data_flag) ,
     // SPI的发送控制
     .o_spi_send_1byte_done  (spi_send_1byte_done),				   
	 .i_tx_data              (  tx_data          ),//发送数据
     .i_spi_leng             (send_length),//需要传输的数据字节数
    //数据接收接口
    .rx_flag       (rx_flag),
    .rx_data       (rx_data),
    .w5500_rx_done (w5500_rx_done) ,
    //W5500的SPI接口
    .W5500_RST (w5500_rst),  // W5500复位信号输出
    .Spi_Ce    (spi_ce   ),  // SPI片选信号输出
    .Spi_Clk   (spi_clk  ),  // SPI时钟信号输出
    .Spi_Mosi  (spi_mosi ),  // SPI主出从入信号输出
    .Spi_Miso  (spi_miso )   // SPI主入从出信号输入
);

//********************************************************************//
//************************* 数据发送模块 ****************************//
//********************************************************************//
w5500_tx_encoder w5500_tx_encoder_inst
(
	.sys_clk                     (pll_50M) ,	// input  sys_clk_sig
	.sys_rst_n                   (rst_clk_50M) ,	// input  sys_rst_n_sig
    //
    .i_start_sample              (start_sample),//采样状态位
    .i_one_hammer_send_done      (one_hammer_send_done)  , //清零包索引
    .i_sample_num                (sample_num),
    .stored_hammer_count         (stored_hammer_count )  ,//  total_hammer_num 已经存储的锤子数量
	.i_send_data_en              (send_ad_data_en)       ,	// input  o_send_data_sig
   // .i_send_data_en              (o_start_sample) ,	// input  o_send_data_sig  测试用 
	.i_sample_done               () ,	// input  i_sample_done_sig
	.ack_sample_set              (ack_sample_set         ) ,	// input  cmd_ack_send_sig
    .ack_heartbeat               (ack_heartbeat          ) ,//ack_heartbeat 心跳包 
    .ack_device_info             (ack_device_info        ) , //ack_battery level 获取设备信息
    .ack_stored_hammer_count     (ack_stored_hammer_count) ,
	.i_send_fpga_time_stamp_en   () ,	// input  i_send_fpga_time_stamp_en_sig
	.i_time_stamp_ack            () ,	// input  i_time_stamp_ack_sig
	.i_channel_ack               () ,	// input  i_channel_ack_sig
	.i_send_mcu_data_en          () ,	// input  i_send_mcu_data_en_sig
	.i_send_ack_en               () ,	// input  i_send_ack_en_sig
	.ad_data_length              (sample_nb) ,	//  数据个数（1024）
	.i_eth_emit_en               () ,	// input  i_eth_emit_en_sig
	.o_uart_read_en              () ,	// output  o_uart_read_en_sig
	.o_uart_rec_data             () ,	// input [7:0] o_uart_rec_data_sig
    .rec_serial_number           (rec_serial_number), ////decode_rx模块接口的信号
    //使能w5500开始发送数据
    .o_w5500_send_en             (w5500_send_en) ,
	.o_w5500_tx_data             (tx_data            ) ,	// output [7:0] w5500_tx_data_sig
	.i_w5500_tx_data_valid       (spi_send_1byte_done) ,	// input  w5500_tx_data_valid_sig
	.w5500_send_end              () ,	// input  w5500_send_end_sig
     //发送的总长度  
    .send_length                (send_length),  
	.sdram_fifo_rd_en            (sdram_fifo_rd_en) ,	// output  sdram_fifo_rd_en_sig
	.sdram_fifo_rdata            (sdram_fifo_rdata) 	// input [7:0] sdram_fifo_rdata_sig
);


//********************************************************************//
//************************* 数据接收模块 ****************************//
//********************************************************************//
w5500_rx_decoder w5500_rx_decoder_inst
(
	.sys_clk                    (pll_50M) ,	// input  sys_clk_sig
	.sys_rst_n                  (rst_clk_50M) ,	// input  sys_rst_n_sig
    .w5500_rx_data              (rx_data) ,	// input [7:0] w5500_rx_data_sig
	.w5500_rx_data_valid        (rx_flag) ,	// input  w5500_rx_data_valid_sig 
    .w5500_rx_done              (w5500_rx_done),
    .stored_hammer_count        (stored_hammer_count )  ,//  total_hammer_num 已经存储的锤子数量
    // //应答型号
     //设置采样参数的应答
    .ack_sample_set             (ack_sample_set ) , //参数应答
    .ack_heartbeat              (ack_heartbeat  ) ,//ack_heartbeat 心跳包
    .read_data_req              (read_data_req  ) ,////读取数据 获取采样数  
    .ack_device_info            (ack_device_info) , //ack_battery level 获取设备信息
    .ack_stored_hammer_count    (ack_stored_hammer_count),
    //采样模式和非采样模式下，应用层的异常处理
	.o_init_socket_sample    ( init_socket_sample   ) , //采样模式下，异常处理   , 
	.o_init_socket_heartbeat ( init_socket_heartbeat) , //非采样模式下，异常处理  ,
    .i_init_socket_done      ( init_socket_done     ) , //复位完成，一个脉冲
    .i_established_flag     ( established_flag     ),  //建立连接成功标志，一个脉冲	
    //
	.rec_source_addr            () ,	// output [15:0] rec_source_addr_sig
	.rec_destination_addr       () ,	// output [15:0] rec_destination_addr_sig
	.rec_serial_number          (rec_serial_number) ,	// output [15:0] rec_serial_number_sig
	.o_start_sample             (start_sample) ,	// output  o_start_sample_sig
	.sample_div                 () ,	// output [31:0] sample_div_sig
	.sample_num                 (sample_num) ,	// output [31:0] sample_num_sig
	.trig_level                 () ,	// output [31:0] trig_level_sig
	.sample_mode                () ,	// output [7:0] sample_mode_sig
	.trig_mode                  () 	// output [7:0] trig_mode_sig
);


//********************************************************************//
//************************* SDRAM控制模块 ****************************//
//********************************************************************//
sdram_top sdram_top_inst (
    // 时钟和复位
    .sys_clk            (pll_50M       ),  // SDRAM控制器参考时钟（50MHz）
    .clk_out            (pll_50M_shift  ),  // 用于输出的相位偏移时钟（50MHz，如果PLL有相位偏移输出可单独连接）
   // .sys_rst_n          (rst_n         ),  // 系统复位（低有效）
     .sys_rst_n          (rst_clk_50M         ),  // 系统复位（低有效） 仿真  
    // 用户写端口
    .wr_fifo_wr_clk     (pll_50M         ),  // 写端口FIFO：写时钟（50MHz）
    .wr_fifo_wr_req     (wr_fifo_wr_req  ),  // 写端口FIFO：写使能
    .wr_fifo_wr_data    (wr_fifo_wr_data ), // 写端口FIFO：写数据（16位，高8位补0）
    .sdram_wr_b_addr    (sdram_wr_b_addr ),  // 写SDRAM的起始地址
    .sdram_wr_e_addr    (sdram_wr_e_addr ),  // 写SDRAM的结束地址
    .wr_burst_len       (512   ),  // 写SDRAM时的数据突发长度
    .wr_rst             (1'b0          ),  // 写复位
    .wr_end             (wr_end),
    // 用户读端口
    .rd_fifo_rd_clk     (pll_50M       ),  // 读端口FIFO：读时钟（50MHz）
    .rd_fifo_rd_req     (sdram_fifo_rd_en),  // 读端口FIFO：读使能
    .rd_fifo_rd_data    (sdram_fifo_rdata),  // 读端口FIFO：读数据
    .sdram_rd_b_addr    (sdram_rd_b_addr       ),  // 读SDRAM的起始地址
    .sdram_rd_e_addr    (DATA_NUM      ),  // 读SDRAM的结束地址
    // .rd_burst_len       (DATA_NUM      ),  // 从SDRAM中读数据时的突发长度
    .rd_burst_len       (512      ),  // 从SDRAM中读数据时的突发长度
    .rd_rst             (1'b0          ),  // 读复位
    .rd_fifo_num        (rd_fifo_num   ),  // 读FIFO中的数据量
    .rd_end             (rd_end),
    // 用户控制端口
    .read_valid         (read_valid    ),  // SDRAM读使能
    .init_end           (              ),  // SDRAM初始化完成标志（未使用）
    
    // SDRAM芯片接口
    .sdram_clk          (sdram_clk     ),  // SDRAM芯片时钟
    .sdram_cke          (sdram_cke     ),  // SDRAM时钟有效
    .sdram_cs_n         (sdram_cs_n    ),  // SDRAM片选（低有效）
    .sdram_ras_n        (sdram_ras_n   ),  // SDRAM行地址选通（低有效）
    .sdram_cas_n        (sdram_cas_n   ),  // SDRAM列地址选通（低有效）
    .sdram_we_n         (sdram_we_n    ),  // SDRAM写使能（低有效）
    .sdram_ba           (sdram_ba      ),  // SDRAM Bank地址
    .sdram_addr         (sdram_addr    ),  // SDRAM行/列地址
    .sdram_dq           (sdram_dq      ),  // SDRAM数据总线
    .sdram_dqm          (sdram_dqm     )   // SDRAM数据掩码
);





//********************************************************************//
//************************* 触发采样模块 ****************************//
//********************************************************************//
trig_sample_module #(
    .wr_width (ram_wr_width),  // RAM写地址位宽
    .rd_width (ram_rd_width )   // RAM读地址位宽
)
u_trig_sample_module (
    // 系统信号
    .sys_clk             (pll_50M         ),  // 系统时钟（50MHz）
    .sys_rst_n           (rst_clk_50M     ),  // 系统复位（低有效，仿真时使用sys_rst_n）
    
    // 控制信号
    // .clear_sample_signal (trig_start_sample), // 开始时清零采样标志位
    // .trig_start_sample   (trig_start_sample), // 触发后开始采样（测试用）
    .clear_sample_signal (start_sample), // 开始时清零采样标志位
    .trig_start_sample    (start_sample), // 触发后开始采样（测试用）   
    .clear_count          (sync_cmd_ack    ),  // 清零计数器   
    //.sample_nb           (16'd1024        ),  // 设置采样点数（1024点）
    .sample_nb           (sample_nb       ),  // 设置采样点数（1024点）
   // .set_freq            (4             ),  // 设置采样频率（50，对应20K采样率） 50M/4 = 12.5M
   // .set_freq            (250             ),  // 设置采样频率（50，对应20K采样率） 50M/250 = 200K  50us一个点
     .set_freq        (100             ),  // 设置采样频率（50，对应20K采样率） 50M/100 = 500K  20us
   // .set_freq           (10000             ),  // 设置采样频率（50，对应20K采样率） 50M/10000 = 500K  2000us 2ms
    .one_hammer_send_done  (one_hammer_send_done),//一锤的数据全部发送完成
    // AD原始数据输入（8通道）
    .data_vald           (data_vald       ),  // AD数据有效信号
    .pi_data0            (data0_received  ),  // AD通道0数据
    .pi_data1            (data1_received  ),  // AD通道1数据
    .pi_data2            (data2_received  ),  // AD通道2数据
    .pi_data3            (data3_received  ),  // AD通道3数据
    .pi_data4            (data4_received  ),  // AD通道4数据
    .pi_data5            (data5_received  ),  // AD通道5数据
    .pi_data6            (data6_received  ),  // AD通道6数据
    .pi_data7            (data7_received  ),  // AD通道7数据

    // 触发和采样控制
    // .ad7768_init_flag    (trig_start_sample            ),  // 等数据稳定后开始，开始触发（实际使用，固定为1）
    .ad7768_init_flag    (1'b1          ),  // 等数据稳定后开始，开始触发（实际使用，固定为1）
    .trig_addr           (trig_addr       ),  // 选取的通道的触发地址
    .sample_done         (trig_sample_done),  // 采样完成信号，用于使AD7688进入待机模式
    .sample_done_signal  (sample_done_signal), // 上位机读取采集结束信号后，FPGA的应答数据
    .wr_sdram_fifo_req   (wr_sdram_fifo_req_wire),  //写SDRAM请求信号
    .stored_hammer_count (stored_hammer_count )  ,//  total_hammer_num 已经存储的锤子数量
    // RAM模块读信号接口
    .rd_ram_rd_clk       (pll_50M  ),  // 读时钟（所有通道共用）
    // 通道1的读信号接口
    .ram_rd_en1         (rd_ram_wr_req_1  ),  // 通道1的读有效信号
    .ram_rd_addr1       (rd_ram_addr_1 ),  // 通道1的读出地址
    .ram_data_out1      (rd_ram_data_1),  // 通道1的输出数据
    // 通道2的读信号接口
    .ram_rd_en2         (rd_ram_wr_req_2   ),  // 通道2的读有效信号
    .ram_rd_addr2       (rd_ram_addr_2 ),  // 通道2的读出地址
    .ram_data_out2      (rd_ram_data_2),  // 通道2的输出数据
    // 通道3的读信号接口
    .ram_rd_en3         (rd_ram_wr_req_3   ),  // 通道3的读有效信号
    .ram_rd_addr3       (rd_ram_addr_3 ),  // 通道3的读出地址
    .ram_data_out3      (rd_ram_data_3),  // 通道3的输出数据
    // 通道4的读信号接口
    .ram_rd_en4         (rd_ram_wr_req_4   ),  // 通道4的读有效信号
    .ram_rd_addr4       (rd_ram_addr_4 ),  // 通道4的读出地址
    .ram_data_out4      (rd_ram_data_4),  // 通道4的输出数据
    // 通道5的读信号接口
    .ram_rd_en5         (rd_ram_wr_req_5   ),  // 通道5的读有效信号
    .ram_rd_addr5       (rd_ram_addr_5 ),  // 通道5的读出地址
    .ram_data_out5      (rd_ram_data_5),  // 通道5的输出数据
    // 通道6的读信号接口
    .ram_rd_en6         (rd_ram_wr_req_6   ),  // 通道6的读有效信号
    .ram_rd_addr6       (rd_ram_addr_6 ),  // 通道6的读出地址
    .ram_data_out6      (rd_ram_data_6),  // 通道6的输出数据
    // 通道7的读信号接口
    .ram_rd_en7         (rd_ram_wr_req_7   ),  // 通道7的读有效信号
    .ram_rd_addr7       (rd_ram_addr_7 ),  // 通道7的读出地址
    .ram_data_out7      (rd_ram_data_7),  // 通道7的输出数据
    // 通道8的读信号接口
    .ram_rd_en8         (rd_ram_wr_req_8   ),  // 通道8的读有效信号
    .ram_rd_addr8       (rd_ram_addr_8 ),  // 通道8的读出地址
    .ram_data_out8      (rd_ram_data_8)  // 通道8的输出数据
    
);

//********************************************************************//
//************************* RAM到SDRAM模块 **************************//
//********************************************************************//
// 功能：将8个通道的RAM数据读取并写入SDRAM
// 触发地址扩展：将11位触发地址扩展为24位
// assign trig_addr_ext = {13'd0, trig_addr};

ram_data_to_sdram u_ram_data_to_sdram (
    // 系统信号
    .sys_clk            (pll_50M        ),  // 系统时钟输入（50MHz）
    .sys_rst_n          (rst_clk_50M    ),  // 系统复位输入（低有效）仿真用
    
    // 控制信号
    .trig_sample_en          (start_sample ),   //这个信号是更新触发地址的信号 
    .end_trig_sample         (  ),  // 触发采样结束信号
    .wr_sdram_fifo_req_wire  (wr_sdram_fifo_req_wire ),  // 写sdram的fifo的触发信号
    .wr_end                  (wr_end         ),  // 突发写结束信号输入（当前固定为1）
    .trig_addr               (trig_addr),  // 触发地址（24位）
      //   .trig_addr          (8),  // 触发地址（24位）
    .delay_addr              (11'd98 ),  // 延迟地址（24位）
    .sample_done             (),
    .sample_nb               (sample_nb),
    //输出信号
    .write_complete (write_complete),
    // 8个RAM读接口输出
    .rd_ram_wr_req_1    (rd_ram_wr_req_1),  // 通道1 RAM读请求
    .rd_ram_addr_1      (rd_ram_addr_1  ),  // 通道1 RAM读地址
    .rd_ram_data_1      (rd_ram_data_1  ),  // 通道1 RAM读数据（输入）
    .rd_ram_wr_req_2    (rd_ram_wr_req_2),  // 通道2 RAM读请求
    .rd_ram_addr_2      (rd_ram_addr_2  ),  // 通道2 RAM读地址
    .rd_ram_data_2      (rd_ram_data_2  ),  // 通道2 RAM读数据（输入）
    .rd_ram_wr_req_3    (rd_ram_wr_req_3),  // 通道3 RAM读请求
    .rd_ram_addr_3      (rd_ram_addr_3  ),  // 通道3 RAM读地址
    .rd_ram_data_3      (rd_ram_data_3  ),  // 通道3 RAM读数据（输入）
    .rd_ram_wr_req_4    (rd_ram_wr_req_4),  // 通道4 RAM读请求
    .rd_ram_addr_4      (rd_ram_addr_4  ),  // 通道4 RAM读地址
    .rd_ram_data_4      (rd_ram_data_4  ),  // 通道4 RAM读数据（输入）
    .rd_ram_wr_req_5    (rd_ram_wr_req_5),  // 通道5 RAM读请求
    .rd_ram_addr_5      (rd_ram_addr_5  ),  // 通道5 RAM读地址
    .rd_ram_data_5      (rd_ram_data_5  ),  // 通道5 RAM读数据（输入）
    .rd_ram_wr_req_6    (rd_ram_wr_req_6),  // 通道6 RAM读请求
    .rd_ram_addr_6      (rd_ram_addr_6  ),  // 通道6 RAM读地址
    .rd_ram_data_6      (rd_ram_data_6  ),  // 通道6 RAM读数据（输入）
    .rd_ram_wr_req_7    (rd_ram_wr_req_7),  // 通道7 RAM读请求
    .rd_ram_addr_7      (rd_ram_addr_7  ),  // 通道7 RAM读地址
    .rd_ram_data_7      (rd_ram_data_7  ),  // 通道7 RAM读数据（输入）
    .rd_ram_wr_req_8    (rd_ram_wr_req_8),  // 通道8 RAM读请求
    .rd_ram_addr_8      (rd_ram_addr_8  ),  // 通道8 RAM读地址
    .rd_ram_data_8      (rd_ram_data_8  ),  // 通道8 RAM读数据（输入） 
    // SDRAM写FIFO的接口输出
    .wr_fifo_wr_req     (wr_fifo_wr_req   ),  // SDRAM写FIFO请求
    .wr_fifo_wr_data    (wr_fifo_wr_data  ),  // SDRAM写FIFO数据
    .sdram_wr_b_addr    (sdram_wr_b_addr  ),  // SDRAM写起始地址
    .sdram_wr_e_addr    (sdram_wr_e_addr  ),  // SDRAM写结束地址
    .wr_burst_len       (wr_burst_len     ),  // SDRAM突发写长度（10位）
    .wr_rst             (wr_rst          )   // SDRAM写复位
);


//********************************************************************//
//************************* SDRAM到fifo模块 **************************//
//********************************************************************//
// 功能：将8个通道的SDRAM数据读取到fifo后，并通知w5500_tx_encoder模块发送

sdram_data_to_fifo sdram_data_to_fifo_inst 
(  
	.clk_in                 (pll_50M) ,	// input  clk_in_sig
    .rst_n                  (rst_clk_50M) ,	// input  rst_n_sig
    .rd_end                 (rd_end) ,	// input  rd_end_sig
    //w5500接口信号
    .w5500_disconnect       (w5500_disconnect), // //如果没有等到 w5500_send_done，网络可能中断 ，需要回到初始状态重新传输当前锤的全部数据  
    .send_ad_data_en        (send_ad_data_en) ,	// output  w5500_send_en_sig  使能w5500_tx_encoder模块发送
    .w5500_send_done        (w5500_send_done) ,	// input  w5500_send_done_sig  连接到w5500_tx_encoder   
     //信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号
    .ad_data_flag           (ad_data_flag) , //
    .one_hammer_send_done   (one_hammer_send_done),//一锤的数据全部发送完成
    // .read_data_req          (write_complete) ,	// input  read_data_req_sig 这个信号在正式使用时，自动传输
    .read_data_req          (read_data_req) ,	// input  read_data_req_sig 这个信号在正式使用时，连接到decode的上位机读取信号，需要等待上位机来读取
    .channel_sel            () ,	// input  channel_sel_sig
    .data_length            () ,	// input  data_length_sig
    .no_chaof_channel_1     (4'd1) ,	// input [1:0] no_chaof_channel_1_sig
    .no_chaof_channel_2     (4'd3) ,	// input [1:0] no_chaof_channel_2_sig
    .no_chaof_channel_3     (4'd5) ,	// input [1:0] no_chaof_channel_3_sig
    .no_chaof_channel_4     (4'd7) ,	// input [1:0] no_chaof_channel_4_sig
    .sample_nb              (sample_nb) ,	// input [15:0] sample_nb_sig
    .sdram_rd_b_addr        (sdram_rd_b_addr) ,	// output [23:0] sdram_rd_b_addr_sig
    .rd_burst_len           () ,	// output [9:0] rd_burst_len_sig
    .rd_rst                 () ,	// output  rd_rst_sig
    .rd_fifo_num            (rd_fifo_num) ,	// input [9:0] rd_fifo_num_sig
    .read_valid             (read_valid) ,	// output  read_valid_sig
    .init_end               () 	// input  init_end_sig

);

//********************************************************************//
//************************* asmi模块 **************************//
//********************************************************************//
// 功能：读写flash的IP，免去操作flash的指令和时序逻辑  这个新的IP核后续有时间再编写逻辑验证，目前使用已经验证过的
	// asmi u0 (
	// 	.addr          ( ),          //          addr.addr
	// 	.bulk_erase    ( ),    //    bulk_erase.bulk_erase
	// 	.busy          ( ),          //          busy.busy
	// 	.clkin         ( ),         //         clkin.clk
	// 	.data_valid    ( ),    //    data_valid.data_valid
	// 	.datain        ( ),        //        datain.datain
	// 	.dataout       ( ),       //       dataout.dataout
	// 	.epcs_id       ( ),       //       epcs_id.epcs_id
	// 	.illegal_erase ( ), // illegal_erase.illegal_erase
	// 	.illegal_write ( ), // illegal_write.illegal_write
	// 	.rden          ( ),          //          rden.rden
	// 	.rdid_out      ( ),      //      rdid_out.rdid_out
	// 	.read          ( ),          //          read.read
	// 	.read_address  ( ),  //  read_address.read_address
	// 	.read_rdid     ( ),     //     read_rdid.read_rdid
	// 	.read_sid      ( ),      //      read_sid.read_sid
	// 	.read_status   ( ),   //   read_status.read_status
	// 	.reset         ( ),         //         reset.reset
	// 	.sector_erase  ( ),  //  sector_erase.sector_erase
	// 	.status_out    ( ),    //    status_out.status_out
	// 	.wren          ( ),          //          wren.wren
	// 	.write         ( )          //         write.write
	// );

//**********************************************flash读写控制模块****************************************************** //


//*****************************************全桥*******************************
//全桥flash读写  full_bridge
flash_ctrl u_full_flash_ctrl
(
  .i_sys_clk              (sys_pll_50M     )  ,  
  .i_sys_rst_n            (rst_clk_50M           )  ,
  .i_gmii_rx_clk          (gmii_rx_clk     ) ,  //fifo读时钟
  ////flash写入信号
  .i_flash_sector_earse   (flash_sector_earse)    , //暂时没用
  //
  //packet_decode模块的接口
  .i_flash_page_write_all (full_flash_page_write_all),
  .i_flash_page_write_0  (full_flash_page_write_0   )  ,   //flash页写信号 通道0
  .i_flash_page_write_1  (full_flash_page_write_1   )  ,   //flash页写信号 通道1
  .i_flash_page_write_2  (full_flash_page_write_2   )  ,   //flash页写信号 通道2
  .i_flash_page_write_3  (full_flash_page_write_3   )  ,   //flash页写信号 通道3
  //需要擦除和写入，读取的地址
  // .i_sector_addr     (   sector_addr),
    .i_sector_addr     (  24'h3F_00_00),  //4KB擦除  实际只用到了256 Byte  ,后续如果存储不够的话，可以优化逻辑，但是每次读出出来的数据要增加fpga的内部ram来缓存
  //写入数据 跟随写入使能信号变化
  .i_flash_write_data     (full_flash_write_data  )    ,
  //读信号和读数据
  //开始读取数据的使能信号
  .i_flash_read           (full_flash_read        )  , //开始读取spi_flash的数据

  //************************************************************
  //packet_code模块的接口
  //读取完成后，发送flash数据      //读完完成后，通知网口发射
  .o_flash_data_emit_en    (full_flash_data_emit_en   ) ,
    //网口读取信号 
  .i_flash_fifo_read_en  (full_flash_fifo_read_en   ) , //全桥的读取使能
  .o_flash_fifo_data     (full_flash_fifo_data      ) , //全桥的读取数据
    //写入完成后，给上位机应答
  .o_flash_write_done     (full_flash_write_done ) ,
  //spi_flash接口
  .i_flash_miso           (flash_miso  ) ,   //读出
  .o_flash_sck            (full_flash_sck   ) ,   //串行
  .o_flash_cs_n           (full_flash_cs_n  ) ,   //片选
  .o_flash_mosi           (full_flash_mosi  )     //主输出
);

endmodule