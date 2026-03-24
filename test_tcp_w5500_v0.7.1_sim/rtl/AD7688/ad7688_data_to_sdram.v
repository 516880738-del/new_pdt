`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: ad7688_data_to_sdram	
* @Module Name:	ad7688_data_to_sdram
* @Description:	4个AD7688的转到sdram中去，每次采样一个数据后，依次写入到sdram中
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录

*********************************************************************/
module ad7688_data_to_sdram
(
     input     wire          sys_clk            ,
     input     wire          sys_rst_n          ,
     //输入信号
    input     wire          sample_en ,
     input     wire          write_en ,
     input     wire          sample_over ,
     input     wire          wr_end             ,
    // 4个通道的输入数据
    input      wire [15:0]   data_1     ,  // 通道1的输入数据
    input      wire [15:0]   data_2     ,  // 通道2的输入数据
    input      wire [15:0]   data_3     ,  // 通道3的输入数据
    input      wire [15:0]   data_4     ,  // 通道4的输入数据

    // SDRAM的FIFO写入接口
    output     reg            wr_fifo_wr_req     ,  // 写端口FIFO: 写使能
    output     reg  [15:0]    wr_fifo_wr_data    ,  // 写端口FIFO: 写数据
    output     reg  [23:0]    sdram_wr_b_addr    ,  // 写SDRAM的起始地址
    output     reg  [23:0]    sdram_wr_e_addr    ,  // 写SDRAM的结束地址
    output     reg  [9:0]     wr_burst_len       ,  // 写SDRAM时的数据突发长度
    output     reg            wr_rst                 // 写复位（暂时没用到）

);


 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//


// 状态定义
parameter idle             =  12'b0000_0000_0001 ;  // 空闲状态：开始采样后，初始化各个FIFO的写入初始地址
parameter wait_to_write    =  12'b0000_0000_0010 ;  // 等待写入：等待缓存数达到阈值
parameter data_1_to_sdram  =  12'b0000_0000_0100 ;  // 通道1写入：开始读取通道1的数据到SDRAM中
parameter data_2_to_sdram  =  12'b0000_0000_1000 ;  // 通道2写入：开始读取通道2的数据到SDRAM中
parameter data_3_to_sdram  =  12'b0000_0001_0000 ;  // 通道3写入：开始读取通道3的数据到SDRAM中
parameter data_4_to_sdram  =  12'b0000_0010_0000 ;  // 通道4写入：开始读取通道4的数据到SDRAM中
parameter write_done       =  12'b0100_0000_0000 ;  // 写入完成：写完4个通道后，回到初始状态继续等待
parameter all_write_done   =  12'b1000_0000_0000 ;  // 全部完成：全部写完后，清空SDRAM的地址寄存器，等待下一次开始

/*
1,一行有512列  共同0-12行 0-8列   8192 行 × 512 列 的矩阵 ;
2,每个通道缓存4K个数据，每个数据为4B，共16KB 
3，sdram的数据为16Bit既2Byte,存储16KB的地址为 8K
*/
//一共写入的数据总数(按照写入sdram的方式计数) 4K个 (4K X 4)/2 = 8192  
parameter  wr_num = 14'd8191 ;
// 突发写入长度（单位：16bit words）
// 注意：当前设置为2，如需256需要修改为 11'd256
// 采集128个点后突发写入：(128 x 4)/2 = 256
parameter  burst_num = 11'd2 ;  // 突发长度，地址增加后的下一次写地址增量 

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
//写请求计数器
reg  [6:0]  wr_req_cnt_1 ;
reg  [6:0]  wr_req_cnt_2 ;
reg  [6:0]  wr_req_cnt_3 ;
reg  [6:0]  wr_req_cnt_4 ;
// 每个通道独立的复位计数器
reg   [6:0]  cnt_rst_1 ;
reg   [6:0]  cnt_rst_2 ;
reg   [6:0]  cnt_rst_3 ;
reg   [6:0]  cnt_rst_4 ;

// 每个通道独立的地址寄存器
reg  [23:0]  sdram_wr_addr_1 ;  // 通道1的SDRAM写地址
reg  [23:0]  sdram_wr_addr_2 ;  // 通道2的SDRAM写地址
reg  [23:0]  sdram_wr_addr_3 ;  // 通道3的SDRAM写地址
reg  [23:0]  sdram_wr_addr_4 ;  // 通道4的SDRAM写地址



 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

//********************************************************************//
//************************** 状态机控制 *****************************//
//********************************************************************//

always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
        state <= idle;
    else
        case(state)
            idle:  // 空闲状态：等待采样使能
                begin
                    if(sample_en)
                        state <= wait_to_write;
                    else
                        state <= idle;
                end
            wait_to_write:  // 等待写入：等待写使能信号
                begin
                    if(write_en)
                        state <= data_1_to_sdram;
                    else
                        state <= wait_to_write;
                end
                
            data_1_to_sdram:  // 通道1写入：等待一次突发写结束
                begin
                    if(wr_end)  // 一次突发写结束
                        state <= data_2_to_sdram;
                    else
                        state <= data_1_to_sdram;
                end
                
            data_2_to_sdram:  // 通道2写入：等待一次突发写结束
                begin
                    if(wr_end)  // 一次突发写结束
                        state <= data_3_to_sdram;
                    else
                        state <= data_2_to_sdram;
                end
                
            data_3_to_sdram:  // 通道3写入：等待一次突发写结束
                begin
                    if(wr_end)  // 一次突发写结束
                        state <= data_4_to_sdram;
                    else
                        state <= data_3_to_sdram;
                end
                
            data_4_to_sdram:  // 通道4写入：等待一次突发写结束
                begin
                    if(wr_end)  // 一次突发写结束
                        state <= write_done;
                    else
                        state <= data_4_to_sdram;
                end
                
            write_done:  // 写入完成：检查是否全部完成
                begin
                    if(sample_over)  // 如果全部写完成，则结束
                        state <= all_write_done;
                    else
                        state <= wait_to_write;  // 继续等待下一次写入
                end
                
            all_write_done:  // 全部完成：回到空闲状态
                begin
                    state <= idle;
                end
                
            default:
                state <= idle;
        endcase

//********************************************************************//
//************************** 数据输出控制 ***************************//
//********************************************************************//

// 产生FIFO的写入信号和SDRAM地址控制
always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
         wr_req_cnt_1 <= 7'd0;
         wr_req_cnt_2 <= 7'd0;
         wr_req_cnt_3 <= 7'd0;
         wr_req_cnt_4 <= 7'd0;
 
       cnt_rst_1           <= 7'd0  ;
       cnt_rst_2           <= 7'd0  ;
       cnt_rst_3           <= 7'd0  ;
       cnt_rst_4           <= 7'd0  ;

       //每个通道独立的地址寄存器复位
       sdram_wr_addr_1     <= sdram_1_wr_addr_b ;
       sdram_wr_addr_2     <= sdram_2_wr_addr_b ;
       sdram_wr_addr_3     <= sdram_3_wr_addr_b ;
       sdram_wr_addr_4     <= sdram_4_wr_addr_b ;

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
            idle:  // 空闲状态：初始化所有通道的地址和计数器
                begin
                    wr_burst_len <= burst_num;
                    wr_rst       <= 1'b1;
                    
                    // 初始化所有通道的复位计数器
                    cnt_rst_1 <= 7'd0;
                    cnt_rst_2 <= 7'd0;
                    cnt_rst_3 <= 7'd0;
                    cnt_rst_4 <= 7'd0;
                    
                    // 初始化所有通道的地址寄存器
                    sdram_wr_addr_1 <= sdram_1_wr_addr_b;
                    sdram_wr_addr_2 <= sdram_2_wr_addr_b;
                    sdram_wr_addr_3 <= sdram_3_wr_addr_b;
                    sdram_wr_addr_4 <= sdram_4_wr_addr_b;
                end
            data_1_to_sdram:  // 通道1写入：控制通道1的数据写入
                begin
                    // 复位计数器：只产生一次地址复位信号
                    if(cnt_rst_1 == 7'd10)
                        cnt_rst_1 <= 7'd10;
                    else if(wr_rst == 1'b1)
                        cnt_rst_1 <= cnt_rst_1 + 1'b1;
                    
                    // 在开始采样时，只产生一次初始地址
                    if(cnt_rst_1 == 7'd2)
                        sdram_wr_b_addr <= sdram_1_wr_addr_b;
                    else
                        sdram_wr_b_addr <= sdram_wr_addr_1;  // 使用通道1的地址寄存器
                    
                    sdram_wr_e_addr <= sdram_1_wr_addr_e;  // 设置结束地址（暂时没用到）
                    
                    // 地址更新：一次突发写结束后，更改写地址
                    if(wr_end == 1'b1)
                        begin
                            if(sdram_wr_addr_1 < (sdram_1_wr_addr_e - wr_burst_len))
                                // 未达到末地址，写地址累加
                                sdram_wr_addr_1 <= sdram_wr_addr_1 + wr_burst_len;
                            else
                                // 到达末地址，回到写起始地址
                                sdram_wr_addr_1 <= sdram_1_wr_addr_b;
                        end
                    
                    // 写请求计数器：手动产生一个时钟的写FIFO信号
                    if(wr_req_cnt_1 <= 7'd10)
                        wr_req_cnt_1 <= wr_req_cnt_1 + 1'b1;
                    else
                        wr_req_cnt_1 <= wr_req_cnt_1;
                    
                    // 写进FIFO：在计数器为8时产生写使能
                    if(wr_req_cnt_1 == 7'd8)
                        begin
                            wr_fifo_wr_req  <= 1'b1;
                            wr_fifo_wr_data <= data_1;
                        end
                    else
                        begin
                            wr_fifo_wr_req  <= 1'b0;
                            wr_fifo_wr_data <= data_1;
                        end
                end
            data_2_to_sdram:  // 通道2写入：控制通道2的数据写入
                begin
                    // 复位计数器：只产生一次地址复位信号
                    if(cnt_rst_2 == 7'd10)
                        cnt_rst_2 <= 7'd10;
                    else if(wr_rst == 1'b1)
                        cnt_rst_2 <= cnt_rst_2 + 1'b1;
                    
                    // 在开始采样时，只产生一次初始地址
                    if(cnt_rst_2 == 7'd2)
                        sdram_wr_b_addr <= sdram_2_wr_addr_b;
                    else
                        sdram_wr_b_addr <= sdram_wr_addr_2;  // 使用通道2的地址寄存器
                    
                    sdram_wr_e_addr <= sdram_2_wr_addr_e;  // 设置结束地址（暂时没用到）
                    
                    // 地址更新：一次突发写结束后，更改写地址
                    if(wr_end == 1'b1)
                        begin
                            if(sdram_wr_addr_2 < (sdram_2_wr_addr_e - wr_burst_len))
                                // 未达到末地址，写地址累加
                                sdram_wr_addr_2 <= sdram_wr_addr_2 + wr_burst_len;
                            else
                                // 到达末地址，回到写起始地址
                                sdram_wr_addr_2 <= sdram_2_wr_addr_b;
                        end
                    
                    // 写请求计数器：手动产生一个时钟的写FIFO信号
                    if(wr_req_cnt_2 <= 7'd10)
                        wr_req_cnt_2 <= wr_req_cnt_2 + 1'b1;
                    else
                        wr_req_cnt_2 <= wr_req_cnt_2;
                    
                    // 写进FIFO：在计数器为8时产生写使能
                    if(wr_req_cnt_2 == 7'd8)
                        begin
                            wr_fifo_wr_req  <= 1'b1;
                            wr_fifo_wr_data <= data_2;
                        end
                    else
                        begin
                            wr_fifo_wr_req  <= 1'b0;
                            wr_fifo_wr_data <= data_2;
                        end
                end
                
            data_3_to_sdram:  // 通道3写入：控制通道3的数据写入
                begin
                    // 复位计数器：只产生一次地址复位信号
                    if(cnt_rst_3 == 7'd10)
                        cnt_rst_3 <= 7'd10;
                    else if(wr_rst == 1'b1)
                        cnt_rst_3 <= cnt_rst_3 + 1'b1;
                    
                    // 在开始采样时，只产生一次初始地址
                    if(cnt_rst_3 == 7'd2)
                        sdram_wr_b_addr <= sdram_3_wr_addr_b;
                    else
                        sdram_wr_b_addr <= sdram_wr_addr_3;  // 使用通道3的地址寄存器
                    
                    sdram_wr_e_addr <= sdram_3_wr_addr_e;  // 设置结束地址（暂时没用到）
                    
                    // 地址更新：一次突发写结束后，更改写地址
                    if(wr_end == 1'b1)
                        begin
                            if(sdram_wr_addr_3 < (sdram_3_wr_addr_e - wr_burst_len))
                                // 未达到末地址，写地址累加
                                sdram_wr_addr_3 <= sdram_wr_addr_3 + wr_burst_len;
                            else
                                // 到达末地址，回到写起始地址
                                sdram_wr_addr_3 <= sdram_3_wr_addr_b;
                        end
                    
                    // 写请求计数器：手动产生一个时钟的写FIFO信号
                    if(wr_req_cnt_3 <= 7'd10)
                        wr_req_cnt_3 <= wr_req_cnt_3 + 1'b1;
                    else
                        wr_req_cnt_3 <= wr_req_cnt_3;
                    
                    // 写进FIFO：在计数器为8时产生写使能
                    if(wr_req_cnt_3 == 7'd8)
                        begin
                            wr_fifo_wr_req  <= 1'b1;
                            wr_fifo_wr_data <= data_3;
                        end
                    else
                        begin
                            wr_fifo_wr_req  <= 1'b0;
                            wr_fifo_wr_data <= data_3;
                        end
                end  
            data_4_to_sdram:  // 通道4写入：控制通道4的数据写入
                begin
                    // 复位计数器：只产生一次地址复位信号
                    if(cnt_rst_4 == 7'd10)
                        cnt_rst_4 <= 7'd10;
                    else if(wr_rst == 1'b1)
                        cnt_rst_4 <= cnt_rst_4 + 1'b1;
                    
                    // 在开始采样时，只产生一次初始地址
                    if(cnt_rst_4 == 7'd2)
                        sdram_wr_b_addr <= sdram_4_wr_addr_b;
                    else
                        sdram_wr_b_addr <= sdram_wr_addr_4;  // 使用通道4的地址寄存器
                    
                    sdram_wr_e_addr <= sdram_4_wr_addr_e;  // 设置结束地址（暂时没用到）
                    
                    // 地址更新：一次突发写结束后，更改写地址
                    if(wr_end == 1'b1)
                        begin
                            if(sdram_wr_addr_4 < (sdram_4_wr_addr_e - wr_burst_len))
                                // 未达到末地址，写地址累加
                                sdram_wr_addr_4 <= sdram_wr_addr_4 + wr_burst_len;
                            else
                                // 到达末地址，回到写起始地址
                                sdram_wr_addr_4 <= sdram_4_wr_addr_b;
                        end
                    
                    // 写请求计数器：手动产生一个时钟的写FIFO信号
                    if(wr_req_cnt_4 <= 7'd10)
                        wr_req_cnt_4 <= wr_req_cnt_4 + 1'b1;
                    else
                        wr_req_cnt_4 <= wr_req_cnt_4;
                    
                    // 写进FIFO：在计数器为8时产生写使能
                    if(wr_req_cnt_4 == 7'd8)
                        begin
                            wr_fifo_wr_req  <= 1'b1;
                            wr_fifo_wr_data <= data_4;
                        end
                    else
                        begin
                            wr_fifo_wr_req  <= 1'b0;
                            wr_fifo_wr_data <= data_4;
                        end
                end
                
            wait_to_write:  // 等待写入：保持所有信号不变
                begin
                    wr_fifo_wr_req <= 1'b0;
                end
                
            write_done:  // 写入完成：复位写请求计数器和写复位信号
                begin
                    wr_rst      <= 1'b0;
                    wr_req_cnt_1 <= 7'd0;
                    wr_req_cnt_2 <= 7'd0;
                    wr_req_cnt_3 <= 7'd0;
                    wr_req_cnt_4 <= 7'd0;
                    wr_fifo_wr_req <= 1'b0;
                end
                
            all_write_done:  // 全部完成：复位写请求计数器
                begin
                    wr_req_cnt_1 <= 7'd0;
                    wr_req_cnt_2 <= 7'd0;
                    wr_req_cnt_3 <= 7'd0;
                    wr_req_cnt_4 <= 7'd0;
                    wr_fifo_wr_req <= 1'b0;
                end
                
            default:  // 默认状态：复位写请求计数器
                begin
                    wr_req_cnt_1 <= 7'd0;
                    wr_req_cnt_2 <= 7'd0;
                    wr_req_cnt_3 <= 7'd0;
                    wr_req_cnt_4 <= 7'd0;
                    wr_fifo_wr_req <= 1'b0;
                end
        endcase



endmodule