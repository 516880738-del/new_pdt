`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: fifo_data_to_sdram	
* @Module Name:	fifo_data_to_sdram
* @Description:	8个Fifo里面的转到sdram中去，每个fifo建议大小为512 Byte(因为sdram的一行为256个16位 512Byte)
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录

*********************************************************************/
module fifo_data_to_sdram
(
     input     wire          sys_clk            ,
     input     wire          sys_rst_n          ,
     //输入信号
     input     wire          sample_en ,
     input     wire [7:0]    fifo_wr_num        ,
     input     wire          wr_end             ,
    //8个fifo的读取接口
    //通道1的fifo读接口
    output     reg           rd_fifo_wr_req_1   ,
    input      wire [15:0]   rd_fifo_data_1     ,
    //通道2的fifo读接口
    output     reg           rd_fifo_wr_req_2   ,
    input      wire [15:0]   rd_fifo_data_2     ,
    //通道3的fifo读接口
    output     reg           rd_fifo_wr_req_3   ,
    input      wire [15:0]   rd_fifo_data_3     ,
    //通道4的fifo读接口
    output     reg           rd_fifo_wr_req_4   ,
    input      wire [15:0]   rd_fifo_data_4     ,
    //通道5的fifo读接口
    output     reg           rd_fifo_wr_req_5   ,
    input      wire [15:0]   rd_fifo_data_5     ,
    //通道6的fifo读接口
    output     reg           rd_fifo_wr_req_6   ,
    input      wire [15:0]   rd_fifo_data_6     ,
    //通道7的fifo读接口
    output     reg           rd_fifo_wr_req_7   ,
    input      wire [15:0]   rd_fifo_data_7     ,
    //通道8的fifo读接口
    output     reg          rd_fifo_wr_req_8   ,
    input      wire [15:0]   rd_fifo_data_8     ,

     //sdram的fifo写入接口
    // input     wire          wr_fifo_wr_clk     ,  //写端口FIFO: 写时钟
    output     reg            wr_fifo_wr_req     ,  //写端口FIFO: 写使能
    output     reg  [15:0]    wr_fifo_wr_data    ,  //写端口FIFO: 写数据
    output     reg  [23:0]    sdram_wr_b_addr    ,  //写SDRAM的起始地址
    output     reg  [23:0]    sdram_wr_e_addr    ,  //写SDRAM的结束地址
    output     reg  [9:0]     wr_burst_len       ,  //写SDRAM时的数据突发长度
    output     reg            wr_rst               //写复位

);


 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//


parameter idle             =  12'b0000_0000_0001 ; //开始采样后，初始化各个fifo的写入初始地址
parameter wait_to_burst    =  12'b0000_0000_0010 ; //等待缓存数达到56个或者128个
parameter fifo_1_to_sdram  =  12'b0000_0000_0100 ; //开始读取通道1的fifo数据到sdram中，起始地址为0
parameter fifo_2_to_sdram  =  12'b0000_0000_1000 ; //开始读取通道2的fifo数据到sdram中，起始地址为0
parameter fifo_3_to_sdram  =  12'b0000_0001_0000 ; //开始读取通道3的fifo数据到sdram中，起始地址为0
parameter fifo_4_to_sdram  =  12'b0000_0010_0000 ; //开始读取通道4的fifo数据到sdram中，起始地址为0
parameter fifo_5_to_sdram  =  12'b0000_0100_0000 ; //开始读取通道5的fifo数据到sdram中，起始地址为0
parameter fifo_6_to_sdram  =  12'b0000_1000_0000 ; //开始读取通道6的fifo数据到sdram中，起始地址为0
parameter fifo_7_to_sdram  =  12'b0001_0000_0000 ; //开始读取通道7的fifo数据到sdram中，起始地址为0
parameter fifo_8_to_sdram  =  12'b0010_0000_0000 ; //开始读取通道8的fifo数据到sdram中，起始地址为0
parameter write_done       =  12'b0100_0000_0000 ; // 写完8个通道后，回到初始状态继续等待，增加sdram的地址寄存器，
parameter all_write_done   =  12'b1000_0000_0000 ; //全部写完后，清空sdram的地址寄存器，等待下一次开始的地址写入

/*
1,一行有512列  共同0-12行 0-8列   8192 行 × 512 列 的矩阵 ;
2,每个通道缓存4K个数据，每个数据为4B，共16KB 
3，sdram的数据为16Bit既2Byte,存储16KB的地址为 8K
*/
//一共写入的数据总数(按照写入sdram的方式计数) 4K个 (4K X 4)/2 = 8192  
parameter  wr_num = 13'd8191 ;
//突发写入长度 个 （2B * 256） 采集128个点后突发写入 (128 x 4)/2 = 256
parameter  burst_num = 11'd256 ;  //这个地址增加后的下一次写地址为256 

//通道1的写入初始地址和结束地址
parameter sdram_1_wr_addr_b = 24'd0    ;
parameter sdram_1_wr_addr_e = 24'd8192   ;
//通道2的写入初始地址和结束地址 
parameter sdram_2_wr_addr_b = 24'd8192 * 4'd1 ;
parameter sdram_2_wr_addr_e = 24'd8192 * 4'd2 ;
//通道3的写入初始地址和结束地址 
parameter sdram_3_wr_addr_b = 24'd8192 * 4'd2 ;
parameter sdram_3_wr_addr_e = 24'd8192 * 4'd3 ;
//通道4的写入初始地址和结束地址 
parameter sdram_4_wr_addr_b = 24'd8192 * 4'd3 ;
parameter sdram_4_wr_addr_e = 24'd8192 * 4'd4 ;
//通道5的写入初始地址和结束地址 
parameter sdram_5_wr_addr_b = 24'd8192 * 4'd4 ;
parameter sdram_5_wr_addr_e = 24'd8192 * 4'd5 ;
//通道6的写入初始地址和结束地址 
parameter sdram_6_wr_addr_b = 24'd8192 * 4'd5 ;
parameter sdram_6_wr_addr_e = 24'd8192 * 4'd6 ;
//通道7的写入初始地址和结束地址 
parameter sdram_7_wr_addr_b = 24'd8192 * 4'd6 ;
parameter sdram_7_wr_addr_e = 24'd8192 * 4'd7 ;
//通道8的写入初始地址和结束地址 
parameter sdram_8_wr_addr_b = 24'd8192 * 4'd7 ;
parameter sdram_8_wr_addr_e = 24'd8192 * 4'd8 ;



//reg define 
reg  [11:0]  state  ;
//每个通道独立的计数器
reg  [10:0]  wr_count_burst_1 ;
reg  [10:0]  wr_count_burst_2 ;
reg  [10:0]  wr_count_burst_3 ;
reg  [10:0]  wr_count_burst_4 ;
reg  [10:0]  wr_count_burst_5 ;
reg  [10:0]  wr_count_burst_6 ;
reg  [10:0]  wr_count_burst_7 ;
reg  [10:0]  wr_count_burst_8 ;
//每个通道独立的复位计数器
reg   [6:0]  cnt_rst_1 ;
reg   [6:0]  cnt_rst_2 ;
reg   [6:0]  cnt_rst_3 ;
reg   [6:0]  cnt_rst_4 ;
reg   [6:0]  cnt_rst_5 ;
reg   [6:0]  cnt_rst_6 ;
reg   [6:0]  cnt_rst_7 ;
reg   [6:0]  cnt_rst_8 ;
//每个通道独立的地址寄存器
reg  [23:0]  sdram_wr_addr_1 ;
reg  [23:0]  sdram_wr_addr_2 ;
reg  [23:0]  sdram_wr_addr_3 ;
reg  [23:0]  sdram_wr_addr_4 ;
reg  [23:0]  sdram_wr_addr_5 ;
reg  [23:0]  sdram_wr_addr_6 ;
reg  [23:0]  sdram_wr_addr_7 ;
reg  [23:0]  sdram_wr_addr_8 ;
// 11位写入数据数量计数器实现
reg [10:0] write_data_count_reg;  // 内部计数寄存器
//wire define



 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
          write_data_count_reg <= 11'd0;  // 复位时清零
          state <= idle ;
    end
      
    else
      case(state)
                   idle            :  //开始采样后，初始化各个fifo的写入初始地址，只需要初始化一次
                   begin
                                      write_data_count_reg <= 11'd0; 
                                       if(sample_en)
                                           state <=  wait_to_burst ;
                                        else
                                           state <= idle ;
                   end

                   wait_to_burst            :
                   begin
                                       if(fifo_wr_num > 8'd125)
                                           state <=  fifo_1_to_sdram ;
                                        else
                                           state <= wait_to_burst ;
                   end
                   fifo_1_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_2_to_sdram ;
                                        else
                                           state <= fifo_1_to_sdram ;
                   end
                   fifo_2_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_3_to_sdram ;
                                        else
                                           state <= fifo_2_to_sdram ;                    
                   end
                   fifo_3_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_4_to_sdram ;
                                        else
                                           state <= fifo_3_to_sdram ;                      
                   end                   
                   fifo_4_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_5_to_sdram ;
                                        else
                                           state <= fifo_4_to_sdram ;                      
                   end                   
                   fifo_5_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_6_to_sdram ;
                                        else
                                           state <= fifo_5_to_sdram ;                      
                   end                   
                   fifo_6_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_7_to_sdram ;
                                        else
                                           state <= fifo_6_to_sdram ;                      
                   end                   
                   fifo_7_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  fifo_8_to_sdram ;
                                        else
                                           state <= fifo_7_to_sdram ;                      
                   end                   
                   fifo_8_to_sdram :
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  write_done ;
                                        else
                                           state <= fifo_8_to_sdram ;                      
                   end                   
                   write_done      :
                   begin
                                       write_data_count_reg <= write_data_count_reg + 1'b1;  // 计数+1
                                        if(write_data_count_reg == 2048) //如果全部写完成，则结束
                                           state <=  all_write_done ;
                                        else
                                           state <= wait_to_burst ;                                           
                   end                   
                   all_write_done  :
                   begin
                                           state <= idle ; 
                   end   
                   default :      state <= idle ;            
      endcase

//产生fifo的读出信号和写入信号
always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
       //读出fifo的信号
       rd_fifo_wr_req_1    <= 1'b0  ;
       rd_fifo_wr_req_2    <= 1'b0  ;
       rd_fifo_wr_req_3    <= 1'b0  ;
       rd_fifo_wr_req_4    <= 1'b0  ;
       rd_fifo_wr_req_5    <= 1'b0  ;
       rd_fifo_wr_req_6    <= 1'b0  ;
       rd_fifo_wr_req_7    <= 1'b0  ;
       rd_fifo_wr_req_8    <= 1'b0  ;  
       //每个通道独立的计数器复位
       wr_count_burst_1    <= 11'd0 ;  
       wr_count_burst_2    <= 11'd0 ;  
       wr_count_burst_3    <= 11'd0 ;  
       wr_count_burst_4    <= 11'd0 ;  
       wr_count_burst_5    <= 11'd0 ;  
       wr_count_burst_6    <= 11'd0 ;  
       wr_count_burst_7    <= 11'd0 ;  
       wr_count_burst_8    <= 11'd0 ;  
       cnt_rst_1           <= 7'd0  ;
       cnt_rst_2           <= 7'd0  ;
       cnt_rst_3           <= 7'd0  ;
       cnt_rst_4           <= 7'd0  ;
       cnt_rst_5           <= 7'd0  ;
       cnt_rst_6           <= 7'd0  ;
       cnt_rst_7           <= 7'd0  ;
       cnt_rst_8           <= 7'd0  ;
       //每个通道独立的地址寄存器复位
       sdram_wr_addr_1     <= sdram_1_wr_addr_b ;
       sdram_wr_addr_2     <= sdram_2_wr_addr_b ;
       sdram_wr_addr_3     <= sdram_3_wr_addr_b ;
       sdram_wr_addr_4     <= sdram_4_wr_addr_b ;
       sdram_wr_addr_5     <= sdram_5_wr_addr_b ;
       sdram_wr_addr_6     <= sdram_6_wr_addr_b ;
       sdram_wr_addr_7     <= sdram_7_wr_addr_b ;
       sdram_wr_addr_8     <= sdram_8_wr_addr_b ;
       //写进sdram的fifo信号
       wr_fifo_wr_req      <= 1'b0  ; 
       wr_fifo_wr_data     <= 16'd0 ;
       sdram_wr_b_addr     <= 24'd0 ; //写SDRAM的起始地址
       sdram_wr_e_addr     <= 24'd0 ; //写SDRAM的结束地址
       wr_burst_len        <= 10'd0 ;  //写SDRAM时的数据突发长度
       wr_rst              <= 1'b0  ; //写复位
    end
    else
           case(state)
                       idle            : //只需要初始化一次
                       begin
                              wr_burst_len     <= burst_num ;
                              wr_rst           <= 1'b1;
                              //初始化所有通道的计数器
                              cnt_rst_1        <= 7'd0;
                              cnt_rst_2        <= 7'd0;
                              cnt_rst_3        <= 7'd0;
                              cnt_rst_4        <= 7'd0;
                              cnt_rst_5        <= 7'd0;
                              cnt_rst_6        <= 7'd0;
                              cnt_rst_7        <= 7'd0;
                              cnt_rst_8        <= 7'd0;
                              //初始化所有通道的地址寄存器
                              sdram_wr_addr_1  <= sdram_1_wr_addr_b;
                              sdram_wr_addr_2  <= sdram_2_wr_addr_b;
                              sdram_wr_addr_3  <= sdram_3_wr_addr_b;
                              sdram_wr_addr_4  <= sdram_4_wr_addr_b;
                              sdram_wr_addr_5  <= sdram_5_wr_addr_b;
                              sdram_wr_addr_6  <= sdram_6_wr_addr_b;
                              sdram_wr_addr_7  <= sdram_7_wr_addr_b;
                              sdram_wr_addr_8  <= sdram_8_wr_addr_b;
                       end
                       fifo_1_to_sdram :
                       begin
                             if(cnt_rst_1 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_1 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_1  <=   cnt_rst_1 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_1 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_1_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_1 ; //使用通道1的地址寄存器
                             sdram_wr_e_addr  <=   sdram_1_wr_addr_e ; //设置结束地址
                              
                             //产生读取存储数据的fifo信号 ，然后直接赋值给wr_fifo_wr_req，写进sdram的fifo中
                              if( wr_count_burst_1 < burst_num &&(cnt_rst_1 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_1      <=  wr_count_burst_1 + 1'b1 ;
                                rd_fifo_wr_req_1    <= 1'b1  ;
                              end
                              else if(wr_count_burst_1 >= burst_num) 
                              begin                               
                                 wr_count_burst_1    <=  burst_num  ;
                                 rd_fifo_wr_req_1  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_1   <= 11'd0;
                                cnt_rst_1        <= 7'd0; 
                                sdram_wr_addr_1  <=   sdram_wr_addr_1 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道1的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_1 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_1   ;
                       end
                       fifo_2_to_sdram :
                       begin
                             if(cnt_rst_2 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_2 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_2  <=   cnt_rst_2 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_2 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_2_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_2 ; //使用通道2的地址寄存器
                             sdram_wr_e_addr  <=   sdram_2_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_2 < burst_num &&(cnt_rst_2 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_2      <=  wr_count_burst_2 + 1'b1 ;
                                rd_fifo_wr_req_2    <= 1'b1  ;
                              end
                              else if(wr_count_burst_2 >= burst_num) 
                              begin                               
                                 wr_count_burst_2    <=  burst_num  ;
                                 rd_fifo_wr_req_2  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_2   <= 11'd0;
                                cnt_rst_2        <= 7'd0; 
                                sdram_wr_addr_2  <=   sdram_wr_addr_2 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道2的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_2 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_2   ;
                       end 
                       fifo_3_to_sdram :
                       begin
                             if(cnt_rst_3 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_3 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_3  <=   cnt_rst_3 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_3 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_3_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_3 ; //使用通道3的地址寄存器
                             sdram_wr_e_addr  <=   sdram_3_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_3 < burst_num &&(cnt_rst_3 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_3      <=  wr_count_burst_3 + 1'b1 ;
                                rd_fifo_wr_req_3    <= 1'b1  ;
                              end
                              else if(wr_count_burst_3 >= burst_num) 
                              begin                               
                                 wr_count_burst_3    <=  burst_num  ;
                                 rd_fifo_wr_req_3  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_3   <= 11'd0;
                                cnt_rst_3        <= 7'd0; 
                                sdram_wr_addr_3  <=   sdram_wr_addr_3 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道3的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_3 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_3   ;
                       end  
                       fifo_4_to_sdram :
                       begin
                             if(cnt_rst_4 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_4 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_4  <=   cnt_rst_4 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_4 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_4_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_4 ; //使用通道4的地址寄存器
                             sdram_wr_e_addr  <=   sdram_4_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_4 < burst_num &&(cnt_rst_4 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_4      <=  wr_count_burst_4 + 1'b1 ;
                                rd_fifo_wr_req_4    <= 1'b1  ;
                              end
                              else if(wr_count_burst_4 >= burst_num) 
                              begin                               
                                 wr_count_burst_4    <=  burst_num  ;
                                 rd_fifo_wr_req_4  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_4   <= 11'd0;
                                cnt_rst_4        <= 7'd0; 
                                sdram_wr_addr_4  <=   sdram_wr_addr_4 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道4的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_4 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_4   ;
                       end
                       fifo_5_to_sdram :
                       begin
                             if(cnt_rst_5 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_5 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_5  <=   cnt_rst_5 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_5 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_5_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_5 ; //使用通道5的地址寄存器
                             sdram_wr_e_addr  <=   sdram_5_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_5 < burst_num &&(cnt_rst_5 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_5      <=  wr_count_burst_5 + 1'b1 ;
                                rd_fifo_wr_req_5    <= 1'b1  ;
                              end
                              else if(wr_count_burst_5 >= burst_num) 
                              begin                               
                                 wr_count_burst_5    <=  burst_num  ;
                                 rd_fifo_wr_req_5  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_5   <= 11'd0;
                                cnt_rst_5        <= 7'd0; 
                                sdram_wr_addr_5  <=   sdram_wr_addr_5 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道5的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_5 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_5   ;
                       end 
                       fifo_6_to_sdram :
                       begin
                             if(cnt_rst_6 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_6 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_6  <=   cnt_rst_6 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_6 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_6_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_6 ; //使用通道6的地址寄存器
                             sdram_wr_e_addr  <=   sdram_6_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_6 < burst_num &&(cnt_rst_6 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_6      <=  wr_count_burst_6 + 1'b1 ;
                                rd_fifo_wr_req_6    <= 1'b1  ;
                              end
                              else if(wr_count_burst_6 >= burst_num) 
                              begin                               
                                 wr_count_burst_6    <=  burst_num  ;
                                 rd_fifo_wr_req_6  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_6   <= 11'd0;
                                cnt_rst_6        <= 7'd0; 
                                sdram_wr_addr_6  <=   sdram_wr_addr_6 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道6的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_6 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_6   ;
                       end  
                       fifo_7_to_sdram :
                       begin
                             if(cnt_rst_7 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_7 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_7  <=   cnt_rst_7 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_7 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_7_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_7 ; //使用通道7的地址寄存器
                             sdram_wr_e_addr  <=   sdram_7_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_7 < burst_num &&(cnt_rst_7 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_7      <=  wr_count_burst_7 + 1'b1 ;
                                rd_fifo_wr_req_7    <= 1'b1  ;
                              end
                              else if(wr_count_burst_7 >= burst_num) 
                              begin                               
                                 wr_count_burst_7    <=  burst_num  ;
                                 rd_fifo_wr_req_7  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_7   <= 11'd0;
                                cnt_rst_7        <= 7'd0; 
                                sdram_wr_addr_7  <=   sdram_wr_addr_7 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道7的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_7 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_7   ;
                       end
                       fifo_8_to_sdram :
                       begin
                             if(cnt_rst_8 == 7'd10) //只产生一次地址复位信号
                               cnt_rst_8 <= 7'd10;
                             else if(wr_rst == 1'b1 ) 
                                cnt_rst_8  <=   cnt_rst_8 + 1'b1 ;
                             //在开始采样时，只产生一次初始地址    
                             if(cnt_rst_8 == 7'd5) 
                                sdram_wr_b_addr  <=   sdram_8_wr_addr_b ;
                             else
                                sdram_wr_b_addr  <=   sdram_wr_addr_8 ; //使用通道8的地址寄存器
                             sdram_wr_e_addr  <=   sdram_8_wr_addr_e ; //设置结束地址
                              
                             //产生读取fifo信号
                              if( wr_count_burst_8 < burst_num &&(cnt_rst_8 == 7'd10) ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_8      <=  wr_count_burst_8 + 1'b1 ;
                                rd_fifo_wr_req_8    <= 1'b1  ;
                              end
                              else if(wr_count_burst_8 >= burst_num) 
                              begin                               
                                 wr_count_burst_8    <=  burst_num  ;
                                 rd_fifo_wr_req_8  <= 1'b0 ;   
                              end
                              //写完后清零计数器，并增加地址
                              if(wr_end)
                              begin
                                wr_count_burst_8   <= 11'd0;
                                cnt_rst_8        <= 7'd0; 
                                sdram_wr_addr_8  <=   sdram_wr_addr_8 + burst_num; //后续的地址一直自加
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道8的数据
                               wr_fifo_wr_req   <=   rd_fifo_wr_req_8 ; 
                               wr_fifo_wr_data  <=   rd_fifo_data_8   ;
                       end 
                       wait_to_burst   :
                       begin
                            //等待状态，保持所有信号不变
                            wr_fifo_wr_req  <= 1'b0;
                       end
                       write_done      :
                       begin
                            wr_rst <= 1'b0;
                            wr_fifo_wr_req  <= 1'b0;
                            //清零所有通道的读请求
                            rd_fifo_wr_req_1 <= 1'b0;
                            rd_fifo_wr_req_2 <= 1'b0;
                            rd_fifo_wr_req_3 <= 1'b0;
                            rd_fifo_wr_req_4 <= 1'b0;
                            rd_fifo_wr_req_5 <= 1'b0;
                            rd_fifo_wr_req_6 <= 1'b0;
                            rd_fifo_wr_req_7 <= 1'b0;
                            rd_fifo_wr_req_8 <= 1'b0;
                       end
                       all_write_done  :
                       begin
                            wr_fifo_wr_req  <= 1'b0;
                            //清零所有通道的读请求
                            rd_fifo_wr_req_1 <= 1'b0;
                            rd_fifo_wr_req_2 <= 1'b0;
                            rd_fifo_wr_req_3 <= 1'b0;
                            rd_fifo_wr_req_4 <= 1'b0;
                            rd_fifo_wr_req_5 <= 1'b0;
                            rd_fifo_wr_req_6 <= 1'b0;
                            rd_fifo_wr_req_7 <= 1'b0;
                            rd_fifo_wr_req_8 <= 1'b0;
                       end
                       default         :
                       begin
                            wr_fifo_wr_req  <= 1'b0;
                            rd_fifo_wr_req_1 <= 1'b0;
                            rd_fifo_wr_req_2 <= 1'b0;
                            rd_fifo_wr_req_3 <= 1'b0;
                            rd_fifo_wr_req_4 <= 1'b0;
                            rd_fifo_wr_req_5 <= 1'b0;
                            rd_fifo_wr_req_6 <= 1'b0;
                            rd_fifo_wr_req_7 <= 1'b0;
                            rd_fifo_wr_req_8 <= 1'b0;
                       end

           endcase



endmodule