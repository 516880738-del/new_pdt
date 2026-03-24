`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    19:24:40 03/05/2018 
// Design Name:     
// Module Name:    W5500_control 
// Project Name: 
// Target Devices: 
// Tool versions: V00.01
// Description: 
// 完成W5500的初始化设置 Socket0的初始化设置 数据的传输控制   客户端设置   该设计完成的是发射数据 TCP客户端的配置
//  根据需要后续可以不断地升级   
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//
/*
1，增加配置超时重传寄存器
2, 限制Sn_Tx_wr的地址范围，限制在16K的范围内；
3，修改s_config_Socket:begin//	配置Socket 0	的配置顺序
4,，需要修改Sn_Tx_wr_reg     <=  Sn_Tx_wr_reg  +  16'd1024;  需要更新为写入实际的字节数
5，暂时不处理tcp的ack应答超时
6,添加复位完成状态位
*/
//////////////////////////////////////////////////////////////////////////////////
module W5500_control(
    input     clk_in,
	input     rst_n   ,
	output    W5500_RST,
	//采样模式下，异常处理
	input     i_init_socket_sample      , 
	input     i_init_socket_heartbeat   ,
	output    reg  o_init_socket_done , //复位完成，一个脉冲
	output    reg  o_established_flag , //建立连接成功标志，一个脉冲	
	//非采样模式下的异常处理，根据心跳包
	//spi发送控制
	input   wire        w5500_send_en,
	output  wire        o_spi_send_1byte_done ,
	input   wire[7:0]   i_tx_data ,
	input   wire[15:0]  i_spi_leng ,
	//发送完成信号
	output  reg         w5500_send_done ,
	output  reg         w5500_disconnect ,
	////信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号
	input   wire        ad_data_flag ,
	//spi接收控制
    output  wire        rx_flag ,
	output  wire[7:0]   rx_data ,
	output   reg        w5500_rx_done ,
	//测试用
	// output   reg  [7:0]  socket_SR_reg ,
	// output   wire        neg_Rx_edone_w ,
	//
    output    Spi_Ce,
    output    Spi_Clk,
    output    Spi_Mosi,
    input     Spi_Miso //spi通信接收数据
    ); 

/////////////////以太网参数 和 W5500配置参数////////////////////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// 
//***********常量定义定义*********************//

//***********通用寄存器*********************//
//：head   偏移地址  +   控制   W5500 的帧分为 3 段：地址段，控制段，数据段。
   parameter [31:0] local_gateway          =  {8'hC0,8'hA8,8'd11,8'h01};//默认网关  192.168.11.1
 //  parameter [31:0] local_gateway          =  {8'hC0,8'hA8,8'h10,8'h01};//默认网关  192.168.16.1
//   parameter [31:0] local_gateway          =  {8'hC0,8'hA8,8'h00,8'h01};//默认网关  192.168.0.1
   parameter [23:0] local_gateway_head     =  {16'h0001,8'h04};  	
   parameter [31:0] local_subr             =  {8'hFF,8'hFF,8'hFF,8'h00};//子网掩码 255.255.255.0
   parameter [23:0] local_subr_head        =  {16'h0005,8'h04};
   parameter [47:0] local_MAC              =  {8'h00,8'h08,8'hDC,8'h01,8'h02,8'h03};//本地 MAC 
   parameter [23:0] local_MAC_head         =  {16'h0009,8'h04};
 //  parameter [31:0] local_IP               =  {8'hC0,8'hA8,8'h00,8'h02};//本地 IP 192.168.0.2
 //   parameter [31:0] local_IP               =  {8'hC0,8'hA8,8'h10,8'h66};//本地 IP 192.168.16.102
  //  parameter [31:0] local_IP               =  {8'hC0,8'hA8,8'h0B,8'h66};//本地 IP 192.168.11.102
   parameter [31:0] local_IP               =  {8'd192,8'd168,8'd11,8'd102};//本地 IP 192.168.11.102
   parameter [23:0] local_IP_head          =  {16'h000F,8'h04}; 
//超时重传寄存器
   parameter [15:0] RTR               =  {8'h27,8'h10};//默认为0x07d0 (2000 x 100us=200ms)  0x2710 1000 x 100us = 1s
   parameter [23:0] RTR_head          =  {16'h0019,8'h04};	
	/////socket 0   0X0
   parameter [15:0] local_port             =  {8'h13,8'h88};//本地端口  5000 
   parameter [23:0] local_port_head        =  {16'h0004,8'h0C};
   parameter [47:0] romate_MAC             =  {8'h6C,8'h3B,8'hE5,8'h3E,8'h2F,8'hE7};//目标 MAC 6C.3B.E5.3E.2F.E7
   parameter [23:0] romate_MAC_head        =  {16'h0006,8'h0C};
   // parameter [31:0] romate_IP              =  {8'hC0,8'hA8,8'h10,8'h67};//目标  IP 192.168.16.103
   //  parameter [31:0] romate_IP              =  {8'hC0,8'hA8,8'h10,8'h64};//目标  IP 192.168.16.100
  //  parameter [31:0] romate_IP              =  {8'hC0,8'hA8,8'h10,8'h65};//目标  IP 192.168.16.101
   parameter [31:0] romate_IP               =  {8'd192,8'd168,8'd11,8'd243};//本地 IP 192.168.11.243
   parameter [23:0] romate_IP_head         =  {16'h000C,8'h0C};
//    parameter [15:0] romate_port            =  {8'h13,8'h88};//目标端口  5000 
   parameter [15:0] romate_port            =  {8'h14,8'h51};//目标端口  5201
   parameter [23:0] romate_port_head       =  {16'h0010,8'h0C}; //w5500的偏移地址+控制头

//***********socket寄存器*********************//
   //接受指令和地址 设置接收缓存的大小
   parameter [7:0]  RX_buffer_size         =  8'h04;//接收缓存的大小  4kB  //数据段
   parameter [23:0] RX_buffer_head         =  {16'h001E,8'h0C}; //w5500的偏移地址+控制头
   //发送指令和地址 设置发射缓存的大小
   // parameter [7:0]  TX_buffer_size         =  8'h04;//发射缓存的大小  4kB  //w5500的控制命令数据 //数据段
     parameter [7:0]  TX_buffer_size         =  8'd16 ;//发射缓存的大小  16kB  //w5500的控制命令数据
   parameter [23:0] TX_buffer_head         =  {16'h001F,8'h0C}; //w5500的偏移地址+控制头 设置发射缓存的大小
   //设置socket 0 的工作模式
     parameter [7:0]  socket_mode            =  8'h21;//socket 0 的工作模式 Tcp  /**< No Delayed Ack(TCP) flag */
   //parameter [7:0]  socket_mode            =  8'h01;//socket 0 的工作模式 Tcp  关闭无延迟ACK选项 socket模式为tcp模式 0：关闭无延时 ACK 选项
   parameter [23:0] socket_mode_head       =  {16'h0000,8'h0C};
   parameter [23:0] socket_config_head     =  {16'h0001,8'h0C};//socket 0 的配置寄存器  根据需要参数不固定   open：0x01 listen:0x02  
	//connect:0x04  discon：0x08 close：0x10  send：0x20 send keep：0x22 recv：0x22
   parameter [23:0] socket_IR_head         =  {16'h0002,8'h08};// 中断寄存器 只读
   parameter [23:0] socket_SR_head         =  {16'h0003,8'h08};// 状态寄存器 只读
  //读取发送缓存区的大小 ：head   偏移地址  +   控制  W5500 的帧分为 3 段：地址段，控制段，数据段。 
   parameter [23:0] Sn_TX_FSR_head   =  {16'h0020,8'h08} ;

   //读取接收缓存区的大小 ：head   偏移地址  +   控制  W5500 的帧分为 3 段：地址段，控制段，数据段。
   parameter [23:0]  Sn_RX_RSR_head = {16'h0026,8'h08}  ; //地址段，控制段
   //读取接收读指针 Sn_RX_RD  
   parameter [23:0]  Sn_RX_RD_head = {16'h0028,8'h08}  ; //地址段，控制段 
//    parameter [23:0]  Sn_RX_RD_head = {16'h0028,8'h08}  ; //地址段，控制段    
      reg     [15:0] Sn_Rx_RD  ;// 接收缓冲区写地址   Sn_RX_RD   
   //发送缓存寄存器  ：head   偏移地址  +   控制  W5500 的帧分为 3 段：地址段，控制段，数据段。


   // 状态寄存器中的状态值
   parameter [7:0]  SR_socket_closed       =    8'h00;//关闭状态 dicon、close命令生效时 或 超时中断														
   parameter [7:0]  SR_socket_init         =    8'h13;//open 命令生效
   parameter [7:0]  SR_socket_established  =    8'h17;//建立连接     
   //*定义Socket发送缓冲区的大小，可以根据W5500_TMSR的设置修改 */
 //  parameter [15:0] S_TX_SIZE = 16'd16383 ; //16K的缓存
      parameter [15:0] S_TX_SIZE = 16'd4095 ; //4K的缓存
   //***********寄存器定义*********************//
   reg              established_flag  ;//连接初次建立标志
   reg       [15:0] Sn_Tx_wr   ;// 发送缓冲区写地址
   reg       [15:0] Sn_Tx_wr_reg ;// 发送缓冲区写地址 寄存器需要更新的实际地址

/////////////////test////////////////////////////////////
   reg      [7:0]     write_times  ;
   reg      [15:0]    count_times  ;	
/////////////////////////////////////////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// 
   reg             W5500_RST_r  ;//复位信号  低电平有效
(*KEEP = "TRUE"*)   reg     [30:0]  wait_count_r;//等待计数器  buffer_flag
   reg             tx_buffer_flag  ;//1: 发送 buffer的数据  0：发送别的数据
   reg             rx_buffer_flag ;//1: 接收 buffer的数据  0：接收别的数据
/////////////////spi_contonl////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// /////////// 
   reg                 T_flag  ;  //启动传输标志 
   reg                 W_R_flag ;  //1时写操作 0时读操作	 
   reg       [15:0]    Spi_Len;   //需要传输的数据bits数
   wire             Tx_edone_w; //本次发送数据完成标志 高有效
   reg             Tx_edone_ed ;
   wire            Rx_edone_w;  //本次接收数据完成标志 高有效
   reg             Rx_edone_ed ;
   reg  [7:0]      config_data_len ;//控制命令数据长度bits   发射和接收时共享  
   reg  [23:0]     W5500_head   ;  //w5500的偏移地址 + 控制头
   reg  [47:0]     W5500_config_data ;//w5500的控制命令数据
   reg [15:0]      rx_len ;
   reg [15:0]    rx_lenth_reg ;
   reg  [7:0]      socket_SR_reg /* synthesis preserve */;
(*KEEP = "TRUE"*)	 wire  [47:0]    W5500_RX_data;//接收的w5500的返回数据
reg [31:0] timeout ;
         
/////////////////Tx_buffer//////////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// ///////////////////////////// ///// 

	 
	 
/////////////////Tx_buffer//////////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// ///////////////////////////// /////  
	localparam	[8:0]  	 s_rst           		    =	9'b0_0000_0001,//上电硬件复位 W5500	
	                     s_config_W5500             =	9'b0_0000_0010,//初始化 设置W5500   subnet gateway  local_IP
						 s_init_socket              =   9'b0_0000_0100,
	                     s_config_Socket            =	9'b0_0000_1000,//初始化 设置socket 0
	                     s_read_data                =	9'b0_0001_0000, //等待接受上位机指令	len>0					 
						 s_wait_send                =   9'b0_0010_0000,//等待发射指令
						 s_send_data                =	9'b0_0100_0000,//建立连接后发射数据 同时检测中断标志 若连接断开则  s_config_Socket
						 s_send_done                =   9'b0_1000_0000,//等待发射完成，既上位机已经应答 len = send_length
	                     s_end                    	=	9'b1_0000_0000;
						 
   reg	[8:0]		state_reg /* synthesis preserve */; 
   reg	[7:0]	    config_state /* synthesis preserve */;
//    wire  neg_Rx_edone = (Rx_edone_ed == 1 && Rx_edone_w == 0)? 1'b1 : 1'b0  ;

/////////////////中间信号//////////////////////////////////////////////////// ///////////////////////////// ///////////////////////////// ///////////////////////////// /////  
//SPI发送完成信号的下降沿 Tx_edone_w
always @(posedge clk_in  or negedge  rst_n )
  if(!rst_n )
      Tx_edone_ed        <=  1'b0;
  else
      Tx_edone_ed        <=  Tx_edone_w;

(*KEEP = "TRUE"*)	wire neg_Tx_edone_w = ((Tx_edone_ed == 1 )&& Tx_edone_w == 0) ? 1'b1 : 1'b0 ;

////SPI接收完成信号的下降沿 Rx_edone_w
always @(posedge clk_in  or negedge  rst_n )
  if(!rst_n )
      Rx_edone_ed        <=  1'b0;
  else
      Rx_edone_ed        <=  Rx_edone_w;

// assign  neg_Rx_edone_w= ((Rx_edone_ed == 1'b1 )&& Rx_edone_w == 1'b0) ? 1'b1 : 1'b0 ;
wire  neg_Rx_edone_w= ((Rx_edone_ed == 1'b1 )&& Rx_edone_w == 1'b0) ? 1'b1 : 1'b0 ;

////////////////////////////////////////W5500初始化主程序////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
	always	@(posedge	clk_in or negedge rst_n)
	   if(!rst_n)
	    begin
			//  Tx_edone_ed               <=  Tx_edone_w;
			//  Rx_edone_ed               <=  Rx_edone_w;
			//  buffer_tx_flag_ed         <=  buffer_tx_flag;
             W5500_RST_r               <=  1'b0;
             state_reg		           <=  s_rst ; 
			 config_state              <=  8'd0 ;
			 config_data_len           <=  32;
			 W5500_head                <=  local_gateway_head ;
			 W5500_config_data         <=  48'h5555555555; 
			 W_R_flag                  <=   1'b1;  //1时写操作 0时读操作
			 T_flag	                   <=  1'b0; 
			 wait_count_r              <=   31'd0 ;
			 Sn_Tx_wr                  <=   16'd0 ;
			 Sn_Tx_wr_reg              <=   16'd0 ;
			 socket_SR_reg             <=  8'd0 ;
			  tx_buffer_flag    <= 1'b0;
			  rx_buffer_flag    <= 1'b0;
			  w5500_send_done   <= 1'b0 ;
			  w5500_rx_done     <= 1'b0 ;
			  rx_lenth_reg  <=   16'd0 ;
			  Sn_Rx_RD     <=   16'd0 ; //读取接收读指针 Sn_RX_RD 	
			  //复位完成
			  o_init_socket_done	<= 1'b0 ;
			  established_flag      <=   1'b0;	  
			  o_established_flag     <=  1'b0;	
		end 
		else 
		begin
//			1.上电复位w5500
//          2.配置w5500
//			3.配置工作的socket0
//			4.监测socket0发射区是否完成，完成后进入准备发射阶段，数据准备好后，开始发射数据，监听发射是否完成，监听是否接收数据，监测socket1发射区是否完成

            case(state_reg)
					s_rst:begin// 
								wait_count_r       <=   wait_count_r   +   31'd1;
								established_flag   <=   0;
								  if(wait_count_r  >=   31'd5000_0000)//至少要拉低500us,才能复位  设置为拉低1ms  5000w为1ms
								// if(wait_count_r  >=   31'd5)//至少要拉低500us,才能复位  设置为拉低1ms  5000w为1ms 								       					
								 begin
								  W5500_RST_r    <=  1;
								   if(wait_count_r  ==   6000_0000) //复位后等待2ms 
								//  if(wait_count_r  ==   31'd8) //复位后等待2ms //仿真用 
								  begin
								  state_reg	  <=  s_config_W5500 ;
								 //    state_reg	  <=  s_wait_send ; //仿真用
								   config_state   <=  8'd0 ;
								   wait_count_r   <=  31'd0;
								   tx_buffer_flag    <= 1'b0;//初始化
			                       rx_buffer_flag    <= 1'b0;//初始化
								  end

                                 end	
						  end	  
					s_config_W5500:begin//	配置w5500模块				
											case(config_state)
												0:  begin//默认网关
											            if(wait_count_r   <= 31'd1000)
													         wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd100)
                                                        begin
										                	W_R_flag                 <=  1;//write
	                                                        W5500_head               <=  local_gateway_head;  //w5500的偏移地址+控制头
										                	config_data_len          <=  32;//控制命令数据长度bits   发射和接收时共享  
	                                                        W5500_config_data[31:0]  <=  local_gateway;//w5500的控制命令数据
										                	T_flag                   <=  1'b1;
										                end
                                                        if(wait_count_r  == 31'd150)
										                	T_flag       <=  0;
													    if(neg_Tx_edone_w)//下降沿 neg_Tx_edone_w
													      begin
													     	config_state  <= 1;
													     	wait_count_r  <= 31'd0;
													      end
                                                    end												
												1:  begin//子网掩码
										               if(wait_count_r   <= 31'd1000)
										             		wait_count_r   <=   wait_count_r   +   31'd1;
                                                       if(wait_count_r  == 31'd100)
                                                        begin
										             		W_R_flag          <=  1;//write
	                                                        W5500_head        <=  local_subr_head;  //w5500的偏移地址+控制头
										             	    config_data_len   <=  32;//控制命令数据长度bits   发射和接收时共享  
	                                                        W5500_config_data[31:0] <=  local_subr;//w5500的控制命令数据
										             		T_flag     <=  1;
										             	end
                                                        if(wait_count_r  == 31'd150)
										             		T_flag       <=  0;
										             	if(neg_Tx_edone_w)//下降沿
										             	begin
										             	   config_state  <= 2;
										             	   wait_count_r  <= 0;
										             	end
													end
												2:  begin//本地MAC
										                if(wait_count_r   <= 31'd1000)
										          	        wait_count_r   <=   wait_count_r   +   31'd1;
                                                         if(wait_count_r  == 31'd100)
                                                         begin
										          	    	 W_R_flag          <=  1;//write
	                                                         W5500_head        <=  local_MAC_head;  //w5500的偏移地址+控制头
										          	    	 config_data_len   <=  48;//控制命令数据长度bits   发射和接收时共享  
	                                                         W5500_config_data[47:0] <=  local_MAC;//w5500的控制命令数据
										          	    	 T_flag     <=  1;
										          	      end
                                                         if(wait_count_r  == 31'd150)
										          	    	 T_flag       <=  0;
										          	     if(neg_Tx_edone_w)//下降沿
										          	     begin
										          	        config_state  <= 3;
										          	    	wait_count_r  <= 31'd0;
										          	      end
										          	  end										
												3:  begin//本地IP
											            if(wait_count_r   <= 31'd1000)
												          wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd100)
                                                        begin
												        	  W_R_flag          <=  1;//write
	                                                          W5500_head        <=  local_IP_head;  //w5500的偏移地址+控制头
												        	  config_data_len   <=  32;//控制命令数据长度bits   发射和接收时共享  
	                                                          W5500_config_data[31:0] <=  local_IP;//w5500的控制命令数据
												        	  T_flag            <=  1;
												        end
                                                         if(wait_count_r  == 31'd150)
												        	T_flag       <=  0;
												         if(neg_Tx_edone_w)//下降沿
												         begin									
									                            //config_state   <=  4; //
																config_state   <=  5;
												        		wait_count_r   <=  31'd0;
														  end
                                                    end
												4:  begin//重新配置超时重传寄存器 为1S
											            if(wait_count_r   <= 31'd1000)
												          wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 100)
                                                        begin
												        	  W_R_flag                <=  1;//write
	                                                          W5500_head              <=  RTR_head;  //w5500的偏移地址+控制头
												        	  config_data_len         <=  16;//控制命令数据长度bits   发射和接收时共享  
	                                                          W5500_config_data[15:0] <=  RTR;//w5500的控制命令数据
												        	  T_flag            <=  1;
												        end
                                                         if(wait_count_r  == 31'd150)
												        	T_flag       <=  0;
												         if(neg_Tx_edone_w)//下降沿
												         begin									
									                            config_state   <=  5;
												        		wait_count_r   <=  31'd0;
														  end
                                                    end												 
												 5: begin//读取 判断写入是否成功 
												          wait_count_r   <=   wait_count_r   +   31'd1;
                                                          if(wait_count_r  == 31'd100)
                                                           begin
													      	   W_R_flag          <=  0;//read
	                                                           W5500_head        <=  24'h000900;  //w5500的偏移地址+控制头 24'h000900
													      	   config_data_len   <=  48;//控制命令数据长度bits   发射和接收时共享  
	                                                           W5500_config_data <=  local_MAC;//w5500的控制命令数据
													      	   T_flag            <=  1;
													        end
                                                          if(wait_count_r  == 31'd150)
													          T_flag       <=  0;
													      if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
													      begin
													      	if(W5500_RX_data[47:0] == local_MAC)//写入成功
													      	begin
													      	//	state_reg		<=	 s_config_Socket;//s_config_Socket;//s_config_W5500;// 
																state_reg		<=	 s_init_socket;//s_config_Socket;//s_config_W5500;// 																
									                            config_state   <=  0;
													      		wait_count_r   <=  31'd0;
													      	end
													      	else 
													      	begin
													      	    state_reg		  <=	 s_config_W5500 ;
															//		state_reg		  <=	 s_send_data ; //仿真用
																// tx_buffer_flag       <= 1'b1;  //仿真用
													      		config_state   <=  0;
													      		wait_count_r   <=  31'd0;
													      	end
													      end 
												      end
											  endcase
							        end
				  //复位完成状态,重连socket
				  s_init_socket:begin
				                               state_reg          <= 	 s_config_Socket ;
											   o_init_socket_done <=      1'b1 ;
				  end							
	              s_config_Socket:begin//	配置Socket 0			
											case(config_state)
												0:  begin//工作 模式  Tcp
											             if(wait_count_r   <= 31'd1000)
													          wait_count_r   <=   wait_count_r   +   31'd1;
                                                         if(wait_count_r  == 31'd100)
                                                         begin
													      	    W_R_flag          <=  1;//write
	                                                            W5500_head        <=  socket_mode_head;  //w5500的偏移地址+控制头
													      	    config_data_len   <=  8;               //控制命令数据长度bits   发射和接收时共享  
	                                                            W5500_config_data[7:0] <=  socket_mode;//w5500的控制命令数据
													      	    T_flag            <=  1'b1;
																o_init_socket_done <=      1'b0 ;
													      end
                                                          if(wait_count_r  == 31'd150)
													      	T_flag       <=  0;
													    //  if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
														  if(neg_Tx_edone_w)//下降沿  
													      begin
													      	  config_state  <= 1;
													          wait_count_r  <= 0;
													      end
                                                    end	
													1:  begin//本地端口
											       	        if(wait_count_r   <= 31'd1000)
													           wait_count_r   <=   wait_count_r   +   31'd1;
                                                            if(wait_count_r  == 31'd100)
                                                             begin
										                  		 W_R_flag          <=  1;//write
	                                                             W5500_head        <=  local_port_head;  //w5500的偏移地址+控制头
										                  		 config_data_len   <=  16;               //控制命令数据长度bits   发射和接收时共享  
	                                                             W5500_config_data[15:0] <=  local_port;//w5500的控制命令数据
										                  		 T_flag            <=  1'b1;
										                  	end
                                                            if(wait_count_r  == 31'd150)
										                  		T_flag       <=  0;
										                  	if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										                  	begin
										                  	   config_state  <= 2;
										                  	   wait_count_r  <= 31'd0;
										                  	end
                                                      end

	
 												2:  begin//目标IP
											             if(wait_count_r   <= 31'd1000)
												            wait_count_r   <=   wait_count_r   +   31'd1;
                                                         if(wait_count_r  == 31'd100)
                                                         begin
												        	   W_R_flag          <=  1;//write
	                                                           W5500_head        <=  romate_IP_head;  //w5500的偏移地址+控制头
												        	   config_data_len   <=  32;               //控制命令数据长度bits   发射和接收时共享  
	                                                           W5500_config_data[31:0] <=  romate_IP;//w5500的控制命令数据
												        	   T_flag            <=  1'b1;
												         end
                                                         if(wait_count_r  == 31'd150)
												        	 T_flag       <=  0;
												         if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
												         begin
												        	    config_state  <= 3;
												        		wait_count_r  <= 31'd0;
												         end
                                                    end	
 												3:  begin//发射缓冲区大小 4KB
											             if(wait_count_r   <= 31'd1000)
												        	wait_count_r   <=   wait_count_r   +   31'd1;
                                                         if(wait_count_r  == 31'd100)
                                                         begin
												        	W_R_flag               <=  1;//write
	                                                        W5500_head             <=  TX_buffer_head;  //w5500的偏移地址+控制头
												        	config_data_len        <=  8;               //控制命令数据长度bits   发射和接收时共享  
	                                                        W5500_config_data[7:0] <=  TX_buffer_size;//w5500的控制命令数据
												        	T_flag                 <=  1'b1;
												         end
                                                         if(wait_count_r  == 31'd150)
												        	T_flag       <=  0;
												        if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
												         begin
												        	  config_state  <= 4;
												        	  wait_count_r  <= 31'd0;
												         end
                                                   end	
												 ////接受缓冲区大小 4KB


  												4:  begin//目标端口
										         	       	if(wait_count_r   <= 31'd1000)
										         			    wait_count_r   <=   wait_count_r   +   31'd1;
                                                           if(wait_count_r  == 31'd100)
                                                           begin
										         				  W_R_flag                <=  1;//write
	                                                              W5500_head              <=  romate_port_head;  //w5500的偏移地址+控制头
										         				  config_data_len         <=  16;               //控制命令数据长度bits   发射和接收时共享  
	                                                              W5500_config_data[15:0] <=  romate_port;//w5500的控制命令数据
										         				  T_flag                  <=  1'b1;
										         			end
                                                            if(wait_count_r  == 31'd150)
										         				 T_flag       <=  0;
										         			if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										         			begin
										         				config_state  <= 5;
										         				wait_count_r  <= 31'd0;
										         			end
                                                     end

													5:  begin//打开 SOCKET
											               	if(wait_count_r   <= 31'd1000)
													             wait_count_r   <=   wait_count_r   +   31'd1;
                                                             if(wait_count_r  == 31'd100)
                                                             begin
													       	     W_R_flag               <=  1;//write
	                                                             W5500_head             <=  socket_config_head;  //w5500的偏移地址+控制头
													       	     config_data_len        <=  8;                  //控制命令数据长度bits   发射和接收时共享  
	                                                             W5500_config_data[7:0] <=  8'h01;         // 打开socket
													       	     T_flag                 <=  1'b1;
													       	  end
                                                              if(wait_count_r  == 31'd150)
													       	     T_flag       <=  0;
													       	 if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
													       	 begin
													       	     config_state  <= 8;//等待2ms后 读取socket 0的状态寄存器 查看状态
													       		 wait_count_r  <= 31'd0;
													         end
                                                        end

 												6:  begin//读取socket 0的状态寄存器 查看状态	
                                                           wait_count_r   <=   wait_count_r   +   31'd1;
                                                           if(wait_count_r  == 31'd1000)
                                                           begin
										                	  W_R_flag          <=  0;//read
	                                                          W5500_head        <=  socket_SR_head;  //w5500的偏移地址+控制头
										                	  config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享  
										                	  T_flag            <=  1;
										                   end
                                                           if(wait_count_r  == 31'd1500)
										                		T_flag       <=  0;
										                   if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                    begin
																// case (W5500_RX_data[7:0]  ) :
																//                            SR_socket_init :

																// endcase
										                       if(W5500_RX_data[7:0] == SR_socket_init)//socket成功打开 open 有效后 设置为客户端
										                  	    begin
										                  	     config_state  <= 9;
										                  	     wait_count_r  <= 0;
										                  	    end
																else if(W5500_RX_data[7:0] == 8'h00)//socket  超时
										                  	    begin
										                         state_reg		 <= s_config_W5500 ;
										                         config_state  <= 0;
										                  	     wait_count_r  <= 0;
										                        end														
                                                                else if(W5500_RX_data[7:0] == 8'h1C)//socket  对方关闭连接  则继续重新连接
										                  	    begin
										                  	     state_reg		 <= s_config_W5500 ;
										                         config_state  <= 0;
										                  	     wait_count_r  <= 0;
										                        end
			                                                    else 
																begin
										                  	     config_state  <= 7;
										                  	     wait_count_r  <= 0;
										                  	    end															 
										                   end 
                                                     end
 												7: begin//查看状态寄存器前等待时间 	
											           	if(wait_count_r   <= 100000) //50Mhz 20ns 
												           wait_count_r   <=   wait_count_r   +   31'd1;
                                                        else
												         begin
												       	   config_state  <=  6;//设置完成后 读取状态 看是否成功
												       	   wait_count_r  <= 0;
												         end
                                               end														 
 												8: begin//open 有效后 设置为客户端 	
											           	 if(wait_count_r   <= 31'd1000)
										                	wait_count_r   <=   wait_count_r   +   31'd1;
                                                         if(wait_count_r  == 31'd100)
                                                          begin
										                	   W_R_flag               <=  1;//write
	                                                           W5500_head             <=  socket_config_head;  //w5500的偏移地址+控制头
										                	   config_data_len        <=  8;                  //控制命令数据长度bits   发射和接收时共享  
	                                                           W5500_config_data[7:0] <=  8'h04;         // 打开socket 客户端
										                	   T_flag                 <=  1'b1;
										                  end
                                                         if(wait_count_r  == 31'd150)
										                	  T_flag       <=  0;
										                  if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										                  begin
										                     config_state  <= 9;//设置完成后 读取状态 看是否成功
										                	 wait_count_r  <= 31'd0;
										                  end
                                                   end												 

												9:  begin//读取socket 0的状态寄存器 查看状态	
                                                           wait_count_r   <=   wait_count_r   +   31'd1;
                                                           if(wait_count_r  == 31'd100)
                                                           begin
										                	  W_R_flag          <=  0;//read
	                                                          W5500_head        <=  socket_SR_head;  //w5500的偏移地址+控制头
										                	  config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享  
										                	  T_flag            <=  1;
										                   end
                                                           if(wait_count_r  == 31'd150)
										                		T_flag       <=  0;
										                   if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                    begin
										                    //    if(W5500_RX_data[7:0] == SR_socket_init)//socket成功打开 open 有效后 设置为客户端
										                  	//     begin
										                  	//      config_state  <= 7;
										                  	//      wait_count_r  <= 0;
										                  	//     end
										                       if(W5500_RX_data[7:0] == SR_socket_established)//socket  建立连接成功 可以通信
										                  	    begin
																  state_reg		     <= s_read_data ;//建立连接后接收数据  
										                          config_state       <= 0;
										                  	      wait_count_r       <= 31'd0;
																  established_flag   <=   1;	
																  o_established_flag <=   1'b1;	
										                  	    end
																else if(W5500_RX_data[7:0] == 8'h00)//socket  超时
										                  	    begin
										                         state_reg		 <= s_config_W5500 ;
										                         config_state  <= 0;
										                  	     wait_count_r  <= 31'd0;
										                        end
																else if(W5500_RX_data[7:0] == 8'h1C)//socket  对方关闭连接  则继续重新连接
										                  	    begin
										                  	     state_reg		 <= s_config_W5500 ;
										                         config_state    <= 0;
										                  	     wait_count_r    <= 31'd0;
										                        end	
																else 
																begin
																  config_state  <= 10;
										                  	      wait_count_r  <= 31'd0;	
																end																												 
										                   end 
                                                     end											   
 												10: begin//查看状态寄存器前等待时间 	
											           	if(wait_count_r   <= 31'd100000) //50Mhz 20ns 
												           wait_count_r   <=   wait_count_r   +   31'd1;
                                                        else
												         begin
												       	   config_state  <=  9;//设置完成后 读取状态 看是否成功
												       	   wait_count_r  <= 31'd0;
												         end
                                               end	
											  endcase
							        end	

                         s_wait_send :
						 begin
							    config_state  <= 0;
							    w5500_rx_done <= 1'b0 ;
							    if(w5500_send_en)
							  //  if(1'b1) //测试用
							     state_reg <= s_send_data ;
							    else
							     state_reg <= s_wait_send ;
								//timeout 
                                // if( timeout   == 31'd10000_0000 ) //100Mhz 10ns 20x10-9   1s 等待1S
								if( timeout   == 31'd5000_0000 ) //50Mhz 20ns 50x20-9   1s 等待1S
                                    state_reg <= s_read_data ;
                                //异常断开，在应用层的处理机制 
								//采样模式下
								if(i_init_socket_sample)  
								    state_reg		<=	 s_config_W5500 ;
							    //非采样模式下
								if(i_init_socket_heartbeat) 
								    state_reg		<=	 s_config_W5500 ;
						 end

                         s_send_data:begin//建立 连接后处于发送 状态 当中断标志显示断开后，则重新进入配置状态
			                   /*
								 数据发送流程：
								 1，读取发送写指针 ；
								 2，读取空闲缓冲区大小 ，大于 0400 1024字节则可以 可以向缓冲区发送数据
								 3，判断是否需要发送数据
								 4，向socket0 的Tx buffer写数据  写缓冲数据
								 5，写发送写指针  写入缓存后 需要更新该寄存器的值
								 6，启动发送命令 
								 7，读取socket 0的中断寄存器 查看状态	
								 */
											case(config_state)//读取空闲发送缓存寄存器 建议读两次值一样 还会在发送  看一下剩余可写入的空间

												0:  begin//读取发送写指针
                                                        if(wait_count_r  == 31'd150)
										                	T_flag       <=  0;
                                                          else														  
										                	wait_count_r   <=   wait_count_r   +   31'd1;
                                                          if(wait_count_r  == 31'd100)
                                                            begin
										                	  W_R_flag          <=  0;//read
	                                                          W5500_head        <=  {16'h0024,8'h08};//& 24'hFFFFFC;  //w5500的偏移地址+控制头
										                	  config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										                	  T_flag            <=  1;
										                	 end
                
										                    if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                    begin
										                         Sn_Tx_wr       <=  W5500_RX_data[15:0];	
																//Sn_Tx_wr       <=  16'h1234;	 //仿真															
										                    	config_state   <=  1;//实际用
										                    	wait_count_r   <=  0;
															  //  config_state      <=  3; //仿真用
										                	end
										            end											
												1:  begin//读取发送读指针
                                                           if(wait_count_r  == 31'd150)
										                  		T_flag       <=  0;
                                                            else														  
										                  		wait_count_r   <=   wait_count_r   +   31'd1;
                                                           if(wait_count_r  == 31'd100)
                                                              begin
										                  		W_R_flag          <=  0;//read
	                                                            W5500_head        <=  {16'h0022,8'h08};//& 24'hFFFFFC;  //w5500的偏移地址+控制头
										                  		config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										                  		T_flag            <=  1;
										                  	 end
                  
										                  	if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                  	begin
										                  	    config_state   <=  2;
										                  	    wait_count_r   <=  31'd0;
										// 		offset1=offset; //Sn_TX_WR是逻辑地址，可以一直累加到65535然后回到0实际物理地址需要回绕处理：offset = tx_wr % buffer_size
	                                    //   offset&=(S_TX_SIZE-1);//计算实际的物理地址
										                  	end
										            end
												2:  begin	//读取空闲缓冲区 大小                                      
    											    	if(wait_count_r  == 31'd150)
														   T_flag       <=  0;
                                                        else														  
													       wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										       	       			  W_R_flag          <=  0;//read
	                                                              W5500_head        <=  {16'h0020,8'h08};//& 24'hFFFFFC;  //w5500的偏移地址+控制头
										       	       			  config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										       	       			  T_flag            <=  1;
										       	       	end
										       	       	if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										       	       	begin
										       	       			//   established_flag <=   1;										       	       			
										       	       			//if(W5500_RX_data[15:0] >= 16'h0400)//大于 0400 1024字节则可以 可以向缓冲区发送数据
																if(W5500_RX_data[15:0] >= 16'd1060)//大于 0424 1060字节则可以 可以向缓冲区发送数据
										       	       				 begin
										       	       				   config_state   <=  3;
												       			       wait_count_r   <=  31'd0;
																	   Sn_Tx_wr_reg   <= Sn_Tx_wr ;
												       			     end
												       			else
												       			begin  //此处需要处理，如果长时间缓存区没有释放，说明对方出现问题，需要断开连接或其他处理
												       			    //config_state   <=  5;
																//	config_state   <=  0; //等待发送完后，继续发送
																	config_state   <=  10; //读一下中断寄存器，看下是什么原因
												       			    wait_count_r   <=  31'd0;															  
												       			end
														end
											      end	
                                              3:  begin//判断是否需要发送数据
               								          			//   if( wait_count_r   == 31'd10000_0000 ) //100Mhz 10ns 20x10-9   1s
											                    // 	begin
											                    // 	   if(check_send_data_flag  ==  1 )//如果需要发送数据
											                    // 		  config_state   <=  4;	
																// 		  wait_count_r   <= 31'd0 ;																																				  
											                    // 	end
											                    //  else if(wait_count_r   <= 31'd10000_0000 )
											                    // 		wait_count_r   <=   wait_count_r   +   31'd1;

				                                                // //测速用
				               								         //if( wait_count_r   == 31'd1_0000  ) //100Mhz 10ns 10x10-9=10-8s 100us 发送一次
																	//if( wait_count_r   == 31'd1_00000  ) //100Mhz 10ns 10x10-9=10-8s 1000us 发送一次 1ms
																	if( wait_count_r   == 31'd1_00  ) //100Mhz 10ns 10x10-9=10-8s 1000us 发送一次 300us
											                    	begin
											                    		  config_state   <=  4;	
																		  wait_count_r   <= 31'd0 ;																																				  
											                    	end
											                        else if(wait_count_r   <= 31'd1_0000)
											                    		wait_count_r   <=   wait_count_r   +   31'd1;
											       end

                                                					 
										4:  begin//向socket0 的Tx buffer写数据  写缓冲数据
										                   
    											    if(wait_count_r  == 31'd150)
													  T_flag       <=  0;
                                                     else														  
													wait_count_r   <=   wait_count_r   +   31'd1;
													// if(wait_count_r  == 50)	
													//   Sn_Tx_wr <=  Sn_Tx_wr &  S_TX_SIZE ; //等价于计算 offset 除以S_TX_SIZE的余数，限制地址在环形缓存器的S_TX_SIZE的范围内移动
                                                    if(wait_count_r  == 31'd100)
                                                     begin
													  W_R_flag          <=  1;//write
	                                                  W5500_head        <=  {Sn_Tx_wr,8'h14};   
													//   Spi_Len           <=  8192;//512 *  16
													  Spi_Len           <=  i_spi_leng *  16'd8;//512 *  16
													  T_flag            <=  1'b1;
													  tx_buffer_flag       <=  1'b1;//从buffer中读数据标志  1: 发送 buffer的数据  0：发送别的数据
													  end
													 if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
													  begin
													    config_state  <= 5;
													    wait_count_r  <= 31'd0;
                                                        tx_buffer_flag   <= 1'b0; // 1: 发送 buffer的数据  0：发送别的数据
														// Sn_Tx_wr      <=  Sn_Tx_wr  +  1024;  //需要处理相加后的地址不超过最大缓存区的地址
														Sn_Tx_wr_reg     <=  Sn_Tx_wr_reg  +  i_spi_leng;
													  end
                                                    end	
										5:  begin//写发送写指针  写入缓存后 需要更新该寄存器的值
                                                    if(wait_count_r  == 31'd150)
										            	T_flag       <=  0;
                                                    else														  
										            	wait_count_r   <=   wait_count_r   +   31'd1;
													// if(wait_count_r  == 50)	
													//   Sn_Tx_wr <=  Sn_Tx_wr &  S_TX_SIZE ; //等价于计算 offset 除以S_TX_SIZE的余数，限制地址在环形缓存器的S_TX_SIZE的范围内移动

                                                    if(wait_count_r  == 31'd100)
                                                        begin
										            		W_R_flag          <=  1;//write
	                                                        W5500_head        <=  {16'h0024,8'h0C};//& 24'hFFFFFC;  //w5500的偏移地址+控制头
										            		config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										            		//W5500_config_data[15:0] <=  Sn_Tx_wr;
															W5500_config_data[15:0] <=  Sn_Tx_wr_reg;
										            		T_flag            <=  1;
										            	end
										            if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										            	begin
										            		config_state   <=  6;
										            		wait_count_r   <=  31'd0;
										            	end
										    end													 
										6:  begin//启动发送命令 
                                                           if(wait_count_r  == 31'd150)
										                 	   T_flag         <=  0;
										                 	else
										                 	   wait_count_r   <=   wait_count_r   +   31'd1;
                                                           if(wait_count_r  == 31'd100)
                                                             begin
										                  	  W_R_flag               <=  1;//write
	                                                          W5500_head             <=  socket_config_head;  //w5500的偏移地址+控制头
										                  	  config_data_len        <=  8;                  //控制命令数据长度bits   发射和接收时共享  
	                                                          W5500_config_data[7:0] <=  8'h20;         // send
										                  	  T_flag                 <=  1'b1;
										                  	 end
										                     if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										                     begin
										                         config_state  <= 7;
										                    	 wait_count_r  <= 31'd0;
										                    	end
                                                    end	
												 
 									   7:  begin//读取socket 0的中断寄存器 查看状态	
                                                            wait_count_r   <=   wait_count_r   +   31'd1;
                                                             if(wait_count_r  == 31'd100)
                                                               begin
										                    	   W_R_flag          <=  0;//read
	                                                               W5500_head        <=  socket_IR_head;  //w5500的偏移地址+控制头
										                    	   config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享  
										                    	   T_flag            <=  1;
										                    	end
                                                            if(wait_count_r  == 31'd150)
										                    		T_flag       <=  0;
										                    if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                    	begin
																//实际可以判断发送缓存恢复到设置大小，才能完全判断tcp发送完成并且对方已经应答
										                    	 if(W5500_RX_data[4] == 1'b1)//send ok  ，需要清除中断位  
														                                                   																 
										                    		 begin
																	   config_state    <= 9;
										                    		   wait_count_r    <= 31'd0;
																	   w5500_send_done <= 1'b1 ;
															         end
																   else
																   begin
																	 config_state  <= 7;  //继续读取
																	 wait_count_r  <= 31'd0;
																   end															   
																//异常处理     
															     if(W5500_RX_data[0] == 1'b1)//连接失败
													    	      begin
															        config_state   <= 8;
															        wait_count_r   <= 31'd0;
															      end
															    //  if(W5500_RX_data[3] == 1'b1)//tcp超时中断
													    	    //   begin
															    //     config_state  <= 8;
															    //     wait_count_r   <= 31'd0;
															    //   end
															     if(W5500_RX_data[1] == 1'b1)//对方中断
													    	      begin
															        config_state   <= 8;
															        wait_count_r   <= 31'd0;
															      end
                                                            //异常断开，在应用层的处理机制 采样状态下
															//   if(i_init_socket_sample)
															//   begin
															//      state_reg		<=	 s_config_W5500 ;
															// 	 config_state   <= 0;
															//      wait_count_r   <= 31'd0;
															//   end
														    end															 
													end 
										8:  begin//清 socket 0的中断寄存器 并切重新连接  设置某一位 而不是写中断 ，到这个状态是异常发送的状态，需要回到s_config_Socket
										                wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd150)
										                  T_flag       <=  0;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										               	    W_R_flag               <=  1;//write
	                                                        W5500_head             <=  {16'h0002,8'h0C};  //w5500的偏移地址+控制头
										               	    config_data_len        <=  8;//控制命令数据长度bits   发射和接收时共享 
	                                                        W5500_config_data[7:0] <=  8'h1F;//w5500的控制命令数据														  
										               	    T_flag                 <=  1;
										                end
										                if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										               	  begin
										               	 	   state_reg		<= s_config_W5500 ;
										               	 	   config_state     <= 0  ;
										               	 	   wait_count_r     <= 31'd0;
										               	    end															 
													 end   
										9:  begin//清 socket 0的中断寄存器 发送完成中断后，清除中断位  到这个状态是正常发送的状态
										                wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd150)
										                  T_flag       <=  0;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										               	    W_R_flag          <=  1;//write
	                                                        W5500_head        <=  {16'h0002,8'h0C};  //w5500的偏移地址+控制头
										               	    config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享 
	                                                        W5500_config_data[7:0] <=  8'h1F;//w5500的控制命令数据														  
										               	    T_flag            <=  1;
										                end
										                if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										               	  begin
															   config_state    <= 0    ;
										               	 	   wait_count_r    <= 31'd0;
															   w5500_send_done <= 1'b0 ;  
															//    state_reg	   <= s_read_data ; //仿真，实际测试时也可以使用
															   //此处需要加入判断是否是连续发送ad数据的逻辑
															   if(ad_data_flag) 
															     state_reg	   <= s_wait_send ; //
															   else
															     state_reg	   <= s_read_data ; //
										               	    end															 
													 end   
 									   10:  begin//读取socket 0的中断寄存器 查看状态	
                                                            wait_count_r   <=   wait_count_r   +   31'd1;
                                                             if(wait_count_r  == 31'd100)
                                                               begin
										                    	   W_R_flag          <=  0;//read
	                                                               W5500_head        <=  socket_IR_head;  //w5500的偏移地址+控制头
										                    	   config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享  
										                    	   T_flag            <=  1;
										                    	end
                                                            if(wait_count_r  == 31'd150)
										                    		T_flag       <=  0;
										                  //  if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
															if(neg_Rx_edone_w)//下降沿
															
										                    	begin
	                                                                socket_SR_reg <= W5500_RX_data [7:0] ;
                                                                    config_state   <= 1; 
																	wait_count_r   <= 31'd0;
														        end	
														  //缓存区写满后的处理  回到s_read 等待上位机读取
                                                              if(W5500_RX_data[0] == 1'b1)//连接失败  
													    	      begin
															        config_state   <= 8;
															        wait_count_r   <= 0;
															      end
															//   if(W5500_RX_data[3] == 1'b1)//超时 当 ARPTO或者 TCPTO 超时被触发时，此位生效。 暂时不处理
													    	//       begin
															//         config_state  <= 8;
															//         wait_count_r  <= 0;
															//       end
															  if(W5500_RX_data[1] == 1'b1)//对方中断
													    	      begin
															        config_state   <= 8;
															        wait_count_r   <= 31'd0;
															      end
													end 

												endcase
                              end

									  
					s_read_data:begin//
								      /*
								       数据发送流程：
									   1，读取Sn_RX_RD的值大小，确定从缓冲区的哪个地址开始读
								       2，读取接受缓冲区大小 ，大于 0字节则说明向缓冲区有数据
								       4，向socket0 的Rx buffer读数据 ，写入刚才读取的Sn_RX_RD的值为数据首地址。读取的长度可以随意设定
								       5，写接收读指针  读出缓存后 需要更新该寄存器的值
								       6，启动读取命令 
								       7，读取socket 0的中断寄存器 查看状态	
								       */	
									     established_flag    <= 1'b0 ;	
										 o_established_flag  <= 1'b0 ;					  
							           	 case(config_state)//读取接收缓存寄存器 

												0:  begin//读取接收读指针 Sn_RX_RD 
                                                        if(wait_count_r  == 31'd150)
										                	T_flag       <=  0;
                                                          else														  
										                	wait_count_r   <=   wait_count_r   +   31'd1;
                                                          if(wait_count_r  == 31'd100)
                                                            begin
										                	  W_R_flag          <=  0;//read 
	                                                         // W5500_head        <=  {16'h0028,8'h08};//& 24'hFFFFFC;  //w5500的偏移地址+控制头 socket 0的寄存区 
															   W5500_head        <=  Sn_RX_RD_head;//& 24'hFFFFFC;  //w5500的偏移地址+控制头 socket 0的寄存区 
										                	  config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										                	  T_flag            <=  1;
															  rx_buffer_flag    <=  1'b0;//  0：读取寄存器的数据 从buffer中读数据标志  1:读取 buffer的数据  0：读取寄存器的数据
										                	 end
                                                            // if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿 assign  neg_Rx_edone_w= ((Rx_edone_ed == 1'b1 )&& Rx_edone_w == 1'b0) ? 1'b1 : 1'b0 ;
										                    if(neg_Rx_edone_w)//下降沿
															
										                    begin
										                        Sn_Rx_RD       <=  W5500_RX_data[15:0];
										                    	config_state   <=  1;
															// 	config_state   <=  5; //轮询读取接收中断
										                    	wait_count_r   <=  31'd0;
										                	end
										            end											

												1:  begin	//读取空闲接收缓存缓 大小    Sn_RX_RSR                                    
    											    	if(wait_count_r  == 31'd150)
														   T_flag       <=  0;
                                                        else														  
													        wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										       	       			  W_R_flag          <=  0;//read
	                                                             // W5500_head        <=  {16'h0026,8'h08};//& 24'hFFFFFC;  //w5500的偏移地址+控制头 socket 0的寄存区 
																  W5500_head        <=  Sn_RX_RSR_head ;//& 24'hFFFFFC;  //w5500的偏移地址+控制头 socket 0的寄存区
										       	       			  config_data_len   <=  16;//控制命令数据长度bits   发射和接收时共享 
										       	       			  T_flag            <=  1;
										       	       	end
										       	       //	if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
														if(neg_Rx_edone_w)//下降沿
														
										       	       	begin
										       	       			//   established_flag <=   1;
                                                                  rx_lenth_reg <=  W5500_RX_data[15:0]  ;
										       	       			  if(W5500_RX_data[15:0] >  16'h0000)//大于 0 字节则可以 可以向缓冲区读取数据
										       	       				 begin
										       	       				   config_state   <=  2;
												       			       wait_count_r   <=  31'd0;
												       			     end
												       			else
												       			begin
												       			    config_state   <=  5;
												       			    wait_count_r   <=  31'd0;															  
												       			end
														end
											      end	
				 
										    2:  begin//向socket0 的Rx buffer读数据  读缓冲数据
    											    	if(wait_count_r  == 31'd150)
														  T_flag       <=  0;
                                                         else														  
													    wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
														  W_R_flag          <=  0;//read
	                                                      W5500_head        <=  {Sn_Rx_RD,8'h18};   // //w5500的偏移地址+控制头 socket 0的缓存区
														  rx_len           <=  rx_lenth_reg *  16'd8;//512 *  16
														  T_flag            <=  1'b1;
														  rx_buffer_flag    <=  1'b1;// 1:读取 buffer的数据  从buffer中读数据标志  1:读取 buffer的数据  0：读取别的数据
														  end
														  if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿  1: 发送 buffer的数据  0：发送别的数据
														  begin
														    config_state  <= 3;
														    wait_count_r   <= 31'd0;
                                                            rx_buffer_flag   <= 1'b0; //  0：读取别的数据
															Sn_Rx_RD        <=  Sn_Rx_RD  +  rx_lenth_reg; //Sn_Rx_wr
														  end
                                                    end	
										  3:  begin//写接收读指针 读完缓存后 需要更新该寄存器的值
                                                    if(wait_count_r  == 31'd150)
										            	 T_flag       <=  0;
                                                    else														  
										            	wait_count_r   <=   wait_count_r   +   31'd1;
                                                    if(wait_count_r  == 31'd100)
                                                        begin
										            		W_R_flag                <=  1;//write
	                                                        W5500_head              <=  {16'h0028,8'h0C};//& 24'hFFFFFC;  //w5500的偏移地址+控制头
										            		config_data_len         <=  16;//控制命令数据长度bits   发射和接收时共享 
										            		W5500_config_data[15:0] <=  Sn_Rx_RD;
										            		T_flag            <=  1;
										            	end
										            	if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										            	begin
										            		config_state   <=  4;
										            		wait_count_r   <=  31'd0;
										            	end
										    end													 
										4:  begin//启动读取命令 
                                                           if(wait_count_r  == 31'd150)
										                 	   T_flag         <=  0;
										                 	else
										                 	   wait_count_r   <=   wait_count_r   +   31'd1;
                                                          if(wait_count_r  == 31'd100)
                                                            begin
										                 	 W_R_flag               <=  1;//write
	                                                         W5500_head             <=  socket_config_head;  //w5500的偏移地址+控制头
										                 	 config_data_len        <=  8;                   //控制命令数据长度bits   发射和接收时共享  
	                                                         W5500_config_data[7:0] <=  8'h40;               // recv
										                 	 T_flag                 <=  1'b1;
										                 	 end
										                    if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿 读取完成
										                    begin
										                     config_state  <= 5;
										                   	 wait_count_r  <= 31'd0;
															 //接收完成
															 w5500_rx_done  <=  1'b1 ;
															 state_reg	  <=  s_wait_send ; //仿真，实际测试时也可以使用
															
										                   	end
                                                    end	
												 
 									     5:  begin//读取socket 0的中断寄存器 查看状态	
                                                            wait_count_r   <=   wait_count_r   +   31'd1;
                                                             if(wait_count_r  == 31'd100)
                                                               begin
										                    	   W_R_flag          <=  0;//read
	                                                               W5500_head        <=  socket_IR_head;  //w5500的偏移地址+控制头
										                    	   config_data_len   <=  8;//控制命令数据长度bits   发射和接收时共享  
										                    	   T_flag            <=  1;
										                    	end
                                                            if(wait_count_r  == 31'd150)
										                    		T_flag       <=  0;
										                    if(Rx_edone_ed == 1 && Rx_edone_w == 0)//下降沿
										                    	begin
										                    	 if(W5500_RX_data[2] == 1'b1)//Sn_IR(RECV) 中断   无论何时，只要接收到了对方数据，此位生效。
										                    		 begin
																	   config_state  <= 6; //先清除中断
										                    		   wait_count_r  <= 31'd0;
															         end
																else
																  begin
																	 config_state  <= 5;  //继续读取
																	 wait_count_r  <= 31'd0;
																   end
                                                            //异常断开，在应用层的处理机制 采样状态下
															 //采样状态下，接受不到上位机的读取指令后，10秒后初始化socket
															  if(i_init_socket_sample)
															  begin
															     state_reg		<=	 s_config_W5500 ;
																 config_state   <= 0;
															     wait_count_r   <= 31'd0;
															  end
														   //非采样状态下，接受不到上位机的心跳指令后，20秒后初始化socket
															  if(i_init_socket_heartbeat)
															  begin
															     state_reg		<=	 s_config_W5500 ;
																 config_state   <= 0;
															     wait_count_r   <= 31'd0;
															  end
															if(W5500_RX_data[1] == 1'b1)//对方中断
													    	 begin
															   config_state   <= 7;
															   wait_count_r   <= 31'd0;
															 end
														    end															 
													end 
										6:  begin//清 socket 0的中断寄存器 发送完成中断后，清除中断位
										                wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd150)
										                  T_flag       <=  0;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										               	    W_R_flag               <=  1;//write
	                                                        W5500_head             <=  {16'h0002,8'h0C};  //w5500的偏移地址+控制头
										               	    config_data_len        <=  8;//控制命令数据长度bits   发射和接收时共享 
	                                                        W5500_config_data[7:0] <=  8'h1F;//w5500的控制命令数据														  
										               	    T_flag                 <=  1;
										                end
										                if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										               	  begin										               	 	
															   config_state   <= 0      ; //先读取接收读指针 Sn_RX_RD  //后续可以加上读取Sn_RX_WR
										               	 	   wait_count_r   <= 31'd0  ; 
															//    //接收完成
															//    w5500_rx_done  <=  1'b1 ;
															//    state_reg	  <=  s_wait_send ; //仿真，实际测试时也可以使用
										               	    end															 
													 end 

										7:  begin//清 socket 0的中断寄存器 并切重新连接  设置某一位 而不是写中断
										                wait_count_r   <=   wait_count_r   +   31'd1;
                                                        if(wait_count_r  == 31'd150)
										                  T_flag       <=  0;
                                                        if(wait_count_r  == 31'd100)
                                                         begin
										               	    W_R_flag               <=  1;//write
	                                                        W5500_head             <=  {16'h0002,8'h0C};  //w5500的偏移地址+控制头
										               	    config_data_len        <=  8;//控制命令数据长度bits   发射和接收时共享 
	                                                        W5500_config_data[7:0] <=  8'h1F;//w5500的控制命令数据														  
										               	    T_flag                 <=  1;
										                end
										                if(Tx_edone_ed == 1 && Tx_edone_w == 0)//下降沿
										               	  begin
										               	 	   state_reg		<=	 s_config_W5500 ;
										               	 	   wait_count_r     <= 31'd0;
															   config_state     <= 0;
										               	    end															 
													 end                                        												 													 
									endcase
					end
			     endcase
          end

 //timeout
always	@(posedge	clk_in or negedge rst_n)
begin
  if (!rst_n)
    timeout <= 32'd0 ;
  else if (state_reg == s_wait_send)
    timeout <= timeout + 1'b1 ;
  else
    timeout <= 32'd0 ;
end 

//w5500_disconnect  w5500_disconnect
always	@(posedge	clk_in or negedge rst_n)
begin
  if (!rst_n)
    w5500_disconnect <= 1'b0 ;
  else if (state_reg == s_config_Socket)
     w5500_disconnect <= 1'b1 ;
  else
    w5500_disconnect <= 1'b0 ;
end 

// wire tx_buffer_flag =  buffer_flag ;

////////////////////////////////////////SPI接口驱动////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

	 W5500_SPI   W5500_SPI (
                   .clk_in                      (     clk_in                  ),	
				    .rst_n                      (     rst_n                   )  ,
                   .clk_div                     (                      ),//时钟分频系数 
                   .reset                       (     W5500_RST_r             ),//复位信号
                   .T_flag                      (     T_flag                  ),//启动传输标志
                   .W_R_flag                    (     W_R_flag                ),//1时写操作 0时读操作
				   .config_data_len             (     config_data_len         ),//config_data_len [7:0]控制命令数据长度bits   发射和接收时共享 
				   .W5500_head                  (     W5500_head              ),//[31:0]  w5500的偏移地址  +  控制头
				   .W5500_config_data           (     W5500_config_data       ),//[47:0]//w5500的控制命令数据 W5500_config_data
                   // SPI的发送控制
                   .Spi_send_1byte_done         (o_spi_send_1byte_done),	
				   .spi_tx_len                  (     Spi_Len                 ),//[15:0]    Spi_Len,   //需要传输的数据bits数	
				   .tx_buffer_flag              (    tx_buffer_flag           ),//1: 发送buffer的数据  0：发送别的数据		   
	 			   .Tx_data                     (     i_tx_data               ),//发送数据bit 
                   .Tx_edone                    (     Tx_edone_w              ),//Tx_edone,  //本次发送数据完成标志 高有效
				   //SPI的接收控制
                   .spi_rx_len                  (      rx_len      ),//[15:0]    Spi_Len,   //需要接收的数据bits数
				   .rx_buffer_flag              (   rx_buffer_flag     ), //1: 接收buffer的数据  0：读取寄存器的数据	
				   //读取缓存的数据
                   .po_flag                    (  rx_flag   ),
				   .po_data                    (  rx_data   ),
				   //读取寄存器的数据
                   .Rx_edone                    (     Rx_edone_w              ),////本次接收数据完成标志 高有效 寄存器数据
				   .W5500_RX_data               (     W5500_RX_data           ),//[47:0]接收的w5500的返回数	   寄存器数据               
				   //spi接口
                   .Spi_Ce                      (     Spi_Ce                  ),//Spi_Ce,    //spi通信片选信号    低有效
                   .Spi_Clk                     (     Spi_Clk                 ),//Spi_Clk,   //spi通信时钟信号
                   .Spi_Mosi                    (     Spi_Mosi                ),//Spi_Mosi,  //spi通信发送数据
                   .Spi_Miso                    (     Spi_Miso                )//Spi_Miso   //spi通信接收数据
                                                                              );


//对外输出接口//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
      assign W5500_RST   =   W5500_RST_r;

endmodule
