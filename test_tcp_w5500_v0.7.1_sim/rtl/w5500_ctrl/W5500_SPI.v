`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    18:45:09 03/05/2018 
// Design Name: 
// Module Name:    W5500_SPI 
// Project Name:   MeiC 
// Target Devices: 
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//1.0 添加判断接收寄存器数据还是接收缓存区的数据(s_Rx_data_buffer);
//////////////////////////////////////////////////////////////////////////////////
module W5500_SPI(    
    input            clk_in,
	input            rst_n ,
    input  [7:0]     clk_div,   //时钟分频系数  
	input            reset,//复位信号
    input            T_flag,    //启动传输标志 
    input            W_R_flag,  //1时写操作 0时读操作		 
    input  [7:0]     config_data_len,//控制命令数据长度bits   发射和接收时共享  
	input  [23:0]    W5500_head,  //w5500的偏移地址 +   控制头  16位地址 + 8位控制头
	input  [47:0]    W5500_config_data,//w5500的控制命令数据
    //SPI的发送控制
	input  [15:0]    spi_tx_len,   //需要传输的数据bits数	
	input            tx_buffer_flag,//1: 发送 buffer的数据  0：发送别的数据
    output  reg      Spi_send_1byte_done ,		
    input  wire [7:0 ]    Tx_data,   //发送数据
    output           Tx_edone,  //本次发送数据完成标志 高有效
	//SPI的接收控制
	input            rx_buffer_flag,//1: 接收 buffer的数据  0：接收别的数据		
	input  [15:0]    spi_rx_len     ,   //需要接收的数据bits数
	//读取缓存的数据
    output  reg       po_flag ,
    output  reg[7:0] po_data ,
	//读取寄存器的数据
	output           Rx_edone,  //本次接收数据完成标志 高有效
	output [47:0]    W5500_RX_data,//接收的w5500的返回数据
	//SPI接口
	output           Spi_Ce,    //spi通信片选信号    低有效
    output           Spi_Clk,   //spi通信时钟信号
    output           Spi_Mosi,  //spi通信发送数据
    input            Spi_Miso   //spi通信接收数据
    );
    reg           Spi_Ce_r     ;  //spi通信片选信号    低有效
    reg           Spi_Clk_r    ; //spi通信时钟信号
    reg           Spi_Mosi_r ;       //spi通信发送数据    
	reg           T_flag_ed    ;
	reg           Tx_edone_r  ;
	reg           Rx_edone_r   ;	 
	reg   [7:0]	count1_r      ;
	reg   [7:0]	count2_r      ;	 
 	reg   [15:0]	count3_r      ;   
	reg   [3:0]     count4_r  ;
    reg   [7:0 ]    test_data ;	 
// 数据输出寄存器
   reg spi_rx_1byte_done_d0 ;
   reg  spi_rx_1byte_done;
   reg[7:0] rx_buffer_data ;
	 
(*KEEP = "TRUE"*)	 reg  [47:0]    W5500_RX_data_r; //接收的w5500的返回数据
(*KEEP = "TRUE"*)	 reg  [47:0]    W5500_RX_data_1r;//接收的w5500的返回数据 
	 
	localparam	[7:0]  	s_idle           		   =	8'b0000_0001,	
	                    s_wait                     =	8'b0000_0010,
						s_Tx_head                  =	8'b0000_0100,
	                    s_Tx_data                  =	8'b0000_1000,
						s_Tx_data_buffer           =	8'b0001_0000,
	                    s_Rx_data                  =	8'b0010_0000,
						s_Rx_data_buffer           =	8'b0100_0000,
	                    s_end                      =	8'b1000_0000;					
								
   reg	[7:0]		   	state_reg/* synthesis preserve */			 ; 

 //T_flag的上升沿
 always @(posedge clk_in or negedge rst_n)
    if(!rst_n)
	    T_flag_ed <= 1'b0 ;
	 else 
	   T_flag_ed <= T_flag ;

wire  pos_T_flag =((T_flag_ed == 1'b0 )&& T_flag  == 1'b1) ?1'b1 : 1'b0 ;


	always	@	(posedge	clk_in or negedge rst_n )
	    if( !rst_n)
			begin
			    //  T_flag_ed  <=  T_flag ;
			     state_reg		 <=	   s_idle ;
				 Spi_Ce_r        <=    1'b1   ;//片选信号拉低发送数据
				 count1_r        <=    8'd0   ;
				 count2_r        <=    8'd0   ;
				 count3_r        <=    16'd0  ;	
				 count4_r	     <=    4'd0   ;	 //数据发送计数器	 
				 Spi_Clk_r       <=    1'b0   ;	
				 Spi_Mosi_r      <=    1'b0   ;
				 Tx_edone_r      <=    1'b0   ;
				 Rx_edone_r      <=    1'b0   ;
				 rx_buffer_data  <=    8'd0   ;
			  end 
			 else
			  begin
				case(state_reg)
					s_idle:begin// 空闲状态 检测数据传输命令
					    //    if(T_flag_ed  == 0  && T_flag  ==  1)	// 需要传输和接收数据
						 if(pos_T_flag)
					       begin
					         Spi_Ce_r     <=     0;//片选信号拉低准备发送数据
					         count1_r     <=     0;
					         count3_r     <=     16'd0;// 发送bits数计数器
					         state_reg		<=     s_wait;
						 end
							   end
					s_wait:begin// 片选拉低后等待若干时钟 
					            count1_r     <=    count1_r  +  8'd1;
								if(count1_r == 20)	
								begin
								  count1_r     <=     0;
								  count2_r     <=     0;// 时钟计数器
								  count3_r     <=     16'd24;// 发送bits数计数器
								  Spi_Clk_r    <=     0;
								  Spi_Ce_r     <=     0;//片选信号拉低准备发送数据
								  state_reg	   <=     s_Tx_head;
								end
							   end
					s_Tx_head:begin//// 发送16位偏移地址  和  8 位控制命令  
										  if(count2_r ==  2'd1)  //在下降沿检测发送的数据量和更新数据
					                         count2_r  <=  2'd0 ;
										  else if(count2_r <=  2'd1)
											 count2_r  <=  count2_r  +  1'b1;												 
										  case(count2_r)
												0:  begin													 
													 Spi_Mosi_r   <=     W5500_head[count3_r-1]; //W5500的数据帧定义的MSB（先发高位）
													 Spi_Clk_r    <=     0;   
													 if(count3_r == 16'd0 )//发送命令则继续发送数据 完成
													     begin
														   count2_r      <=     0  ;
														   count3_r      <=     config_data_len;
														  if(W_R_flag)
														  begin
														    if(tx_buffer_flag)
														        begin
														        state_reg	  <=     s_Tx_data_buffer;//发送buffer中的数据
															    count3_r      <=     16'd0;
														        end
														     else
														       state_reg	  <=     s_Tx_data;													   
														   end
														   else
														    begin
															  if(rx_buffer_flag)
															  begin
																 count3_r     <=    spi_rx_len ;   
																state_reg	  <=    s_Rx_data_buffer;
															  end
															  else
															    state_reg	  <=     s_Rx_data;
															    
														   end
														      
														end	
													 end												                                 												
												1: begin 
													    Spi_Clk_r    <=     1; 
														count3_r     <=     count3_r   -   16'd1;    //发送完
																																					 	
													end
												default:	count2_r	  <=	   1;	
											  endcase
							   end
					s_Tx_data:begin//// 发送数据段
										  if(count2_r ==  2'd1)  
					                         count2_r  <=  2'd0 ;
										  else if(count2_r <=  2'd1)
											 count2_r  <=  count2_r  +  1'b1;					 
										case(count2_r) 
												0: begin  //在下降沿检测发送的数据量和更新数据
													Spi_Clk_r     <=     0;
													Spi_Mosi_r   <=     W5500_config_data[count3_r-1]; 
													if(count3_r == 0 )//发送命令则继续发送数据 完成
													   begin													  
														state_reg	  <=     s_end;
														count2_r      <=     0  ;
														Tx_edone_r    <=     1;													
														end												
													end
												1:  begin 
														Spi_Clk_r    <=     1; 
														count3_r     <=     count3_r   -   16'd1;    //发送完 													
																									
													 end
												default:	count2_r	  <=	   0;	
											  endcase
							   end
					s_Tx_data_buffer:begin  // 发送buffer缓冲的数据
										 if(count2_r ==  2'd1)  //在下降沿检测发送的数据量和更新数据
					                         count2_r  <=  2'd0 ;
										  else if(count2_r <=  2'd1)
											 count2_r  <=  count2_r  +  1'b1;						 
										case(count2_r)
												0: begin 
													Spi_Clk_r     <=     0;
										             Spi_Mosi_r   <=     Tx_data[3'd7-count4_r];  //先发送高位
													//Spi_Mosi_r   <=     Tx_data[count4_r];  //先发送低位
													 if(count4_r == 4'd8 ) //根据时序图，count4_r已经加一个了
					                 				   begin
                                                             count4_r <= 4'd0 ;
					                 				   end	
													if(count3_r == spi_tx_len  )//发送命令则继续发送数据 完成
													      begin													  
													     	state_reg	  <=     s_end;
													     	count2_r      <=     0  ;
													     	Tx_edone_r    <=     1;													
													   	end	
													end
												1:  begin 
														Spi_Clk_r     <=  1; 
														count3_r     <=     count3_r   +   16'd1;  													
													    count4_r      <=  count4_r +  1'b1;													
													    end
												default:	count2_r	  <=	   0;	
											  endcase
							    end							
								
								
								
					 s_Rx_data:begin// 读数据 读取状态寄存器的数据
									if(count2_r ==  2'd1)  //在下降沿检测发送的数据量和更新数据
					                    count2_r  <=  2'd0 ;
									else if(count2_r <=  2'd1)
										count2_r  <=  count2_r  +  1'b1;						                      
									case(count2_r)
												0:begin
                                                 Spi_Clk_r          <=     0; 
												 W5500_RX_data_r[count3_r]  <=     Spi_Miso; ////接收完放在最高位，此时count3_r <= config_data_len;												 
												 if(count3_r ==  0 )//读取数据结束
												   begin
													   state_reg	  <=     s_end;
														count2_r      <=     0  ;
														Rx_edone_r    <=     1;
												   end
												end												
                                                1: begin
     												count3_r     <=     count3_r   -   16'd1;  //接收完 												
													Spi_Clk_r    <=     1; 

													end
												default:	count2_r	  <=	   0;	
									 endcase
							       end

					  s_Rx_data_buffer:begin// 读数据	 读取缓存区的数据
					                  if(count2_r ==  2'd1)  //在下降沿检测发送的数据量和更新数据
					                                    count2_r  <=  2'd0 ;
					                 				else if(count2_r <=  2'd1)
					                 					count2_r  <=  count2_r  +  1'b1;						                      
					                 				case(count2_r)
					                 							0:begin
                                                                  Spi_Clk_r                       <=     0        ; 
					                 							//   rx_buffer_data[3'd7-count4_r]   <=     Spi_Miso ;  //接收完放在最高位	
																    rx_buffer_data[4'd8-count4_r]   <=     Spi_Miso ;  //接收完放在最高位	
																// rx_buffer_data[count4_r]  <=     Spi_Miso ;  //接收完放在最低位		
																 if(count4_r == 4'd8 ) //根据时序图，count4_r已经加一个了
					                 							   begin
                                                                         count4_r <= 4'd0 ;
					                 							   end			                 							 
					                 							  if(count3_r ==  0 )//读取数据结束
					                 							   begin
					                 								   state_reg	  <=     s_end;
					                 									count2_r      <=     0  ;
					                 									Rx_edone_r    <=     1;
					                 							   end
					                 							end												
                                                                1: begin
     				                 								count3_r     <=     count3_r   -   16'd1;  //接收完   需要修改
					                 							    count4_r     <=  count4_r +  1'b1;	
					                 								Spi_Clk_r    <=     1; 

					                 								end
					                 							default:	count2_r	  <=	   0;	
					                 				 endcase
					  end	   
					 s_end:begin// 本次传输数据结束
					               W5500_RX_data_1r <=   W5500_RX_data_r;
 					               count1_r        <=     count1_r  +  8'd1 ;
								   if(count1_r == 10 )	//等待时钟后片选信号拉高 
											begin                               
                                             Spi_Ce_r     <=     1;
											 count1_r     <=     0; 
											 Rx_edone_r   <=     0;
                                             Tx_edone_r   <=     0;
											 state_reg	  <=	 s_idle;
										   end
							       end
 					   default:		state_reg	  <=	   s_idle;		
					endcase
									
				end
				
// reg spi_send_1byte_done ;				
//SPI发送完一个字节
always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	Spi_send_1byte_done <=1'b0 ;
	// else if(count4_r == 3'd7 && count2_r == 2'd1)	
	else if(count4_r == 3'd6 && count2_r == 2'd0)	 	 
		Spi_send_1byte_done <=1'b1 ;
	 else
        Spi_send_1byte_done <=1'b0 ;

// assign 		Spi_send_1byte_done = (count4_r == 3'd7 && count2_r == 2'd1) ? 1'b1 : 1'b0 ;
//test_data   test_data
always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	test_data   <=  8'd0 ;
	else if(Spi_send_1byte_done)	 
		test_data   <=  test_data + 1'b1 ;				 

// always @ (posedge clk_in or negedge  rst_n)	
//     if(!rst_n)	
// 	  	test_data <=8'd0 ;
// 	else if(count2_r == 2'd0)	 
// 		test_data <=8'h55 ;		
// 	else if(count2_r == 2'd1)	 
// 		test_data <=8'haa ;	
//spi接口
	 assign           Spi_Ce    =   Spi_Ce_r ;   //spi通信片选信号    低有效
    assign           Spi_Clk   =   Spi_Clk_r  ; //spi通信时钟信号
    assign           Spi_Mosi  =   Spi_Mosi_r;  //spi通信发送数据 
    assign           Tx_edone  =  Tx_edone_r ;
// 读数据 读取状态寄存器的数据
    assign           Rx_edone  =  Rx_edone_r ;	 
    assign           W5500_RX_data  =  W5500_RX_data_1r;      
// 读数据	 读取缓存区的数据
// reg spi_rx_1byte_done ;				
//SPI接收完一个字节
always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	spi_rx_1byte_done <=1'b0 ;
	else if(count4_r == 3'd7 && count2_r == 2'd1)	 	 
		spi_rx_1byte_done <=1'b1 ;
	 else
        spi_rx_1byte_done <=1'b0 ;

always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	spi_rx_1byte_done_d0  <=  1'd0 ;
	else 
		spi_rx_1byte_done_d0   <=  spi_rx_1byte_done ;

always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	po_data   <=  8'd0 ;
	else if(spi_rx_1byte_done_d0)	 
		po_data   <=  rx_buffer_data ;	

always @ (posedge clk_in or negedge  rst_n)	
    if(!rst_n)	
	  	po_flag  <=  1'd0 ;
	else 
		po_flag   <=  spi_rx_1byte_done_d0 ;


//  assign  po_flag = spi_rx_1byte_done ;


endmodule
