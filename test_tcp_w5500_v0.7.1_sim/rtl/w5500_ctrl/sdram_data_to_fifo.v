`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/01/20
// Design Name: sdram_data_to_fifo
// Module Name: sdram_data_to_fifo
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//   从SDRAM读取数据到sdram的发送FIFO，依次根据选择的通道号来发送
//   功能：
// 1,从SDRAM读取数据到sdram的发送FIFO中
// 2,由上位机来选择发送的通道,没有超幅的通道,FPGA告知上位机哪个通道没有超幅;
// 3,按照顺序一锤一锤的读取,每锤4包的数据（1024的数据量），共16包，如果上位机没有结束触发,就按照顺序发送锤数,如果上位机结束触发,就重新开始重第一锤开始发,和ram_data_to_sdram模块的地址一样
//////////////////////////////////////////////////////////////////////////////////
module sdram_data_to_fifo (
    // 系统信号
    input  wire        clk_in            ,   // 系统时钟（50MHz，与W5500_control同步）
    input  wire        rst_n             ,   // 复位信号（低有效）
    //sdram的信号
    input  wire        rd_end            ,  //突发读结束信号
    //w5500的信号
    output  wire       send_ad_data_en     ,  //发送使能encode_tx  数据从sdram读出到fifo后，使能encode_tx发送 w5500_send_en
    input   wire       w5500_send_done   ,  //W5500发送完成信号
    output  reg        ad_data_flag  ,       //信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号 
    output  reg        one_hammer_send_done ,
    input   wire       w5500_disconnect      ,
    //上位机的读取数据信号
    input   wire       read_data_req     ,  //上位机读取数据请求
    input   wire       channel_sel       ,  //通道选择
    input   wire       data_length       ,  //数据长度
    //没有超幅的通道标志 后续添加模块来实现
    input   wire [3:0]      no_chaof_channel_1 ,  //没有超幅的通道标志
    input   wire [3:0]      no_chaof_channel_2 ,  //没有超幅的通道标志
    input   wire [3:0]      no_chaof_channel_3 ,  //没有超幅的通道标志
    input   wire [3:0]      no_chaof_channel_4 ,  //没有超幅的通道标志
    input   wire [15:0]     sample_nb        ,  //采样数
    // SDRAM读fifo的接口输出
    output   reg    [23:0]  sdram_rd_b_addr ,   //读SDRAM首地址
    output   reg    [9:0]   rd_burst_len    ,   //读SDRAM数据突发长度
    output   reg            rd_rst          ,   //读复位信号 //暂时没用
    input    wire    [9:0]  rd_fifo_num     ,   //读fifo中的数据量

    output   reg            read_valid      ,   //SDRAM读使能
    input    wire           init_end           //SDRAM初始化完成标志
    
);

//********************************************************************//
//************************* 参数定义 *********************************//
//********************************************************************//


// 状态机定义
localparam [22:0] IDLE                = 23'b000_0000_0000_0000_0000_0001;  // 1. 空闲状态,等待上位机读取数据请求，并根据锤号发送具体的锤号数据
localparam [22:0] SEL_CHANNEL_1       = 23'b000_0000_0000_0000_0000_0010;  // 2. 选择需要发送的通道1,没有超幅的通道,根据上位机读取数据请求选择通道
localparam [22:0] RD1_SDRAM_TO_FIFO   = 23'b000_0000_0000_0000_0000_0100;  // 3. 读取通道1的SDRAM数据到发送FIFO，设置SDRAM地址,读取完1K后使能W5500发送,rd_end 
localparam [22:0] RD2_SDRAM_TO_FIFO   = 23'b000_0000_0000_0000_0000_1000;  // 4. 读取通道2的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] SEND_FIFO_DATA_1    = 23'b000_0000_0000_0000_0001_0000;  // 4. 发送通道1的数据  使能W5500的SPI发送
localparam [22:0] WAIT_SEND_DONE_1    = 23'b000_0000_0000_0000_0010_0000;  // 5. 等待通道1的数据全部发送完成,否则一直发送这个通道的数据
localparam [22:0] SEL_CHANNEL_2       = 23'b000_0000_0000_0000_0100_0000;  // 3. 选择需要发送的通道2,没有超幅的通道,根据上位机读取数据请求选择通道
localparam [22:0] RD3_SDRAM_TO_FIFO   = 23'b000_0000_0000_0000_1000_0000;   //5. 读取通道3的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] RD4_SDRAM_TO_FIFO   = 23'b000_0000_0000_0001_0000_0000;   //6. 读取通道4的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] SEND_FIFO_DATA_2    = 23'b000_0000_0000_0010_0000_0000;  // 4. 发送通道2的数据  使能W5500的SPI发送
localparam [22:0] WAIT_SEND_DONE_2    = 23'b000_0000_0000_0100_0000_0000;  // 5. 等待通道2的数据全部发送完成,否则一直发送这个通道的数据
localparam [22:0] SEL_CHANNEL_3       = 23'b000_0000_0000_1000_0000_0000;  // 4. 选择需要发送的通道3,没有超幅的通道,根据上位机读取数据请求选择通道
localparam [22:0] RD5_SDRAM_TO_FIFO   = 23'b000_0000_0001_0000_0000_0000;  // 7. 读取通道5的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] RD6_SDRAM_TO_FIFO   = 23'b000_0000_0010_0000_0000_0000;  // 8. 读取通道6的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] SEND_FIFO_DATA_3    = 23'b000_0000_0100_0000_0000_0000;  // 8. 发送通道3的数据  使能W5500的SPI发送
localparam [22:0] WAIT_SEND_DONE_3    = 23'b000_0000_1000_0000_0000_0000;  // 9. 等待通道3的数据全部发送完成,否则一直发送这个通道的数据
localparam [22:0] SEL_CHANNEL_4       = 23'b000_0001_0000_0000_0000_0000;  // 4. 选择需要发送的通道4,没有超幅的通道,根据上位机读取数据请求选择通道
localparam [22:0] RD7_SDRAM_TO_FIFO   = 23'b000_0010_0000_0000_0000_0000;  // 7. 读取通道5的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] RD8_SDRAM_TO_FIFO   = 23'b000_0100_0000_0000_0000_0000;  // 8. 读取通道6的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [22:0] SEND_FIFO_DATA_4    = 23'b000_1000_0000_0000_0000_0000;  // 8. 发送通道3的数据  使能W5500的SPI发送
localparam [22:0] WAIT_SEND_DONE_4    = 23'b001_0000_0000_0000_0000_0000;  // 9. 等待通道5的数据全部发送完成,否则一直发送这个通道的数据
localparam [22:0] UPDATE_ROW_ADDR_REG = 23'b010_0000_0000_0000_0000_0000;  // 9. 等待通道5的数据全部发送完成,否则一直发送这个通道的数据
localparam [22:0] ALL_SEND_OVER       = 23'b100_0000_0000_0000_0000_0000;  // 10.数据全部发送完成
//********************************************************************//
//************************* 内部信号定义 *****************************//
//********************************************************************//
reg  [22:0]  state_reg;              // 状态机寄存器

//sdram的bank地址和列地址寄存器
reg [1:0] bank_addr_reg ; //bank地址寄存器
reg [8:0] col_addr_reg ; //列地址寄存器
//sdram的行地址寄存器
reg [11:0] row_addr_reg_1 ;
reg [11:0] row_addr_reg_2 ;
reg [11:0] row_addr_reg_3 ;
reg [11:0] row_addr_reg_4 ;
reg [11:0] row_addr_reg_5 ;
reg [11:0] row_addr_reg_6 ;
reg [11:0] row_addr_reg_7 ;
reg [11:0] row_addr_reg_8 ;
// 11位写入数据数量计数器实现
reg [15:0] rd_data_count_reg;  // 内部计数寄存器
//保存当前的通道的起始行数
reg [11:0] current_hammer_row_addr ;

//********************************************************************//
//************************* 信号连接 *********************************//
//********************************************************************//

//********************************************************************//
//************************* 主状态机 ********************************// 
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        state_reg         <= IDLE;
        rd_data_count_reg <= 16'd0;
    end else begin
        
        case (state_reg)
            // 1. 空闲状态
            IDLE: begin             
               if (read_data_req) 
                    state_reg <= SEL_CHANNEL_1;   
                else 
                    state_reg <= IDLE;               
            end    
            // choose_channel_logic: 后续如果需要上位机来选择，则需要添加一个状态来选择
//*******************************************************************************************************//
//*****************选择需要发送的通道 没有超幅的通道 1和2之间的一个通道***************************************//
            //这个逻辑是按照顺序依次发送4个通道的数据       
            // 2. 选择需要发送的通道 没有超幅的通道 1和2之间的一个通道
            SEL_CHANNEL_1: 
            begin
              if(rd_data_count_reg== sample_nb) //如果发送完一个通道的数据，则选择下一个通道
              begin
                state_reg <= SEL_CHANNEL_2;
                rd_data_count_reg <= 16'd0;
              end           
              else  if(no_chaof_channel_1  == 4'd1)            
                  state_reg <= RD1_SDRAM_TO_FIFO ;
              else if(no_chaof_channel_1  == 4'd2)
                  state_reg <= RD2_SDRAM_TO_FIFO ;
            end 
            // 3. 读取通道1的SDRAM数据到发送FIFO，设置SDRAM地址
            RD1_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_1    ;
                        else
                            state_reg <= RD1_SDRAM_TO_FIFO ;
            end
            // 4. 读取通道2的SDRAM数据到发送FIFO，设置SDRAM地址
            RD2_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_1    ;
                        else
                            state_reg <= RD2_SDRAM_TO_FIFO ;
            end            
            // 3. 发送通道1的数据  使能W5500的SPI发送
            SEND_FIFO_DATA_1 :
            begin
              state_reg <= WAIT_SEND_DONE_1;
              rd_data_count_reg <= rd_data_count_reg + 16'd256;  // 计数256个数据   也就是一行的数据，为1KB
            end
            WAIT_SEND_DONE_1: //等待通道1的数据全部发送完成,否则一直发送这个通道的数据
            begin
              if(w5500_send_done)
                  state_reg <= SEL_CHANNEL_1;
              else
                  state_reg <= WAIT_SEND_DONE_1;  
             //如果没有等到 w5500_send_done，网络可能中断 ，需要回到初始状态重新传输当前锤的全部数据  
              if(w5500_disconnect)
                 state_reg <= IDLE;

            end    
//*******************************************************************************************************//
//*****************选择需要发送的通道 没有超幅的通道 3和4之间的一个通道***************************************//
            // 4. 选择需要发送的通道 没有超幅的通道 3和4之间的一个通道
            SEL_CHANNEL_2: 
            begin
              if(rd_data_count_reg== sample_nb) //如果发送完一个通道的数据，则选择下一个通道
              begin
                state_reg <= SEL_CHANNEL_3;
                rd_data_count_reg <= 16'd0;
              end           
              else  if(no_chaof_channel_2  == 4'd3)            
                  state_reg <= RD3_SDRAM_TO_FIFO ;
              else if(no_chaof_channel_2  == 4'd4)
                  state_reg <= RD4_SDRAM_TO_FIFO ;  //读取通道4的SDRAM数据到发送FIFO，设置SDRAM地址
            end 
            // 5. 读取通道3的SDRAM数据到发送FIFO，设置SDRAM地址
            RD3_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_2    ;
                        else
                            state_reg <= RD3_SDRAM_TO_FIFO ;
            end
            // 6. 读取通道4的SDRAM数据到发送FIFO，设置SDRAM地址
            RD4_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_2    ;
                        else
                            state_reg <= RD4_SDRAM_TO_FIFO ;
            end            
            // 7. 发送通道3的数据  使能W5500的SPI发送
            SEND_FIFO_DATA_2 :
            begin
              state_reg <= WAIT_SEND_DONE_2;
              rd_data_count_reg <= rd_data_count_reg + 16'd256;  // 计数256个数据   
            end
            WAIT_SEND_DONE_2: //等待通道3的数据全部发送完成,否则一直发送这个通道的数据
            begin
              if(w5500_send_done)
                  state_reg <= SEL_CHANNEL_2;
              else
                  state_reg <= WAIT_SEND_DONE_2;   
              //如果没有等到 w5500_send_done，网络可能中断 ，需要回到初始状态重新传输当前锤的全部数据  
              if(w5500_disconnect)
                 state_reg <= IDLE;                        
            end        
  //********************************************************************************************************//
  //*****************选择需要发送的通道 没有超幅的通道 5和6之间的一个通道***************************************//
              // 5. 选择需要发送的通道 没有超幅的通道 5和6之间的一个通道
            SEL_CHANNEL_3: 
            begin
              if(rd_data_count_reg== sample_nb) //如果发送完一个通道的数据，则选择下一个通道
              begin
                state_reg <= SEL_CHANNEL_4;
                rd_data_count_reg <= 16'd0;
              end           
              else  if(no_chaof_channel_3  == 4'd5)            
                  state_reg <= RD5_SDRAM_TO_FIFO ;
              else if(no_chaof_channel_3  == 4'd6)
                  state_reg <= RD6_SDRAM_TO_FIFO ;
            end 
            // 8. 读取通道5的SDRAM数据到发送FIFO，设置SDRAM地址
            RD5_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_3    ;
                        else
                            state_reg <= RD5_SDRAM_TO_FIFO ;
            end
            // 9. 读取通道6的SDRAM数据到发送FIFO，设置SDRAM地址
            RD6_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_3    ;
                        else
                            state_reg <= RD6_SDRAM_TO_FIFO ;
            end            
            // 7. 发送通道3的数据  使能W5500的SPI发送
            SEND_FIFO_DATA_3 :
            begin
              state_reg <= WAIT_SEND_DONE_3;
              rd_data_count_reg <= rd_data_count_reg + 16'd256;  // 计数256个数据   
            end
            WAIT_SEND_DONE_3: //等待通道3的数据全部发送完成,否则一直发送这个通道的数据
            begin
              if(w5500_send_done)
                  state_reg <= SEL_CHANNEL_3;
              else
                  state_reg <= WAIT_SEND_DONE_3; 
              //如果没有等到 w5500_send_done，网络可能中断 ，需要回到初始状态重新传输当前锤的全部数据  
              if(w5500_disconnect)
                 state_reg <= IDLE;                             
            end              
//********************************************************************************************************//
 //*****************选择需要发送的通道 没有超幅的通道 7和8之间的一个通道***************************************//
            // 6. 选择需要发送的通道 没有超幅的通道 7和8之间的一个通道
            SEL_CHANNEL_4: 
            begin
              if(rd_data_count_reg== sample_nb)//全部发送完，则回到初始状态，等待上位机读取数据请求
              begin
                // state_reg <= ALL_SEND_OVER;
                state_reg <= UPDATE_ROW_ADDR_REG;
                rd_data_count_reg <= 16'd0;
              end           
              else  if(no_chaof_channel_4  == 4'd7)            
                  state_reg <= RD7_SDRAM_TO_FIFO ;
              else if(no_chaof_channel_4  == 4'd8)
                  state_reg <= RD8_SDRAM_TO_FIFO ;
            end                                            
            // 10. 读取通道7的SDRAM数据到发送FIFO，设置SDRAM地址
            RD7_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_4    ;
                        else
                            state_reg <= RD7_SDRAM_TO_FIFO ;
            end
            // 11. 读取通道8的SDRAM数据到发送FIFO，设置SDRAM地址
            RD8_SDRAM_TO_FIFO: 
            begin                        
                       if (rd_end) 
                            state_reg <= SEND_FIFO_DATA_4    ;
                        else
                            state_reg <= RD8_SDRAM_TO_FIFO ;
            end            
            // 7. 发送通道3的数据  使能W5500的SPI发送
            SEND_FIFO_DATA_4 :
            begin
              state_reg <= WAIT_SEND_DONE_4;
              rd_data_count_reg <= rd_data_count_reg + 16'd256;  // 计数256个数据   
            end
            WAIT_SEND_DONE_4: //等待通道3的数据全部发送完成,否则一直发送这个通道的数据
            begin
              if(w5500_send_done)
                  state_reg <= SEL_CHANNEL_4;
              else
                  state_reg <= WAIT_SEND_DONE_4;   
              //如果没有等到 w5500_send_done，网络可能中断 ，需要回到初始状态重新传输当前锤的全部数据  
              if(w5500_disconnect)
                 state_reg <= IDLE;                           
            end  
            UPDATE_ROW_ADDR_REG :
            begin
                state_reg <= ALL_SEND_OVER;
            end
            //全部发送完成
            ALL_SEND_OVER :  state_reg <= IDLE;
            default: begin
                state_reg <= IDLE;
            end
        endcase
    end
end


//********************************************************************//
//***************产生fifo的读出信号和写入信号 **************************//
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
           //初始化所有通道的行地址寄存器
       //通道1和2的sdram的行地址
       row_addr_reg_1  <= 12'd0;
       row_addr_reg_2  <= 12'd0; 
       //通道1和2的sdram的行地址
       row_addr_reg_3  <= 12'd0;
       row_addr_reg_4  <= 12'd0; 
       //通道5和6的sdram的行地址
       row_addr_reg_5  <= 12'd0;
       row_addr_reg_6  <= 12'd0; 
       //通道7和8的sdram的行地址
       row_addr_reg_7  <= 12'd0;
       row_addr_reg_8  <= 12'd0;  
       //
       current_hammer_row_addr <=  12'd0; 
       //    
        read_valid  <=  1'b0;
        bank_addr_reg <= 2'd0; //bank0
    end
    else 
    case (state_reg)
                    IDLE :
                    begin
                     //初始化所有通道的行地址寄存器  从保存的之前未发送完成的锤开始发送
                      //通道1和2的sdram的行地址
                      row_addr_reg_1  <= current_hammer_row_addr;
                      row_addr_reg_2  <= current_hammer_row_addr; 
                      //通道1和2的sdram的行地址
                      row_addr_reg_3  <= current_hammer_row_addr;
                      row_addr_reg_4  <= current_hammer_row_addr; 
                      //通道5和6的sdram的行地址
                      row_addr_reg_5  <= current_hammer_row_addr;
                      row_addr_reg_6  <= current_hammer_row_addr; 
                      //通道7和8的sdram的行地址
                      row_addr_reg_7  <= current_hammer_row_addr;
                      row_addr_reg_8  <= current_hammer_row_addr;   
                    end
                    RD1_SDRAM_TO_FIFO : //bank0
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd0; //bank0
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_1}, 9'd0}; //在0行和4095行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_1  <=    row_addr_reg_1 + 12'd1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD2_SDRAM_TO_FIFO : //bank0
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd0; //bank0
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_2}, 9'd0}; //在4096行和8191行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_2  <=    row_addr_reg_2 +  12'd1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD3_SDRAM_TO_FIFO :  //bank1
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd1; //bank1
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_3}, 9'd0}; //在0行和4095行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_3  <=    row_addr_reg_3 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD4_SDRAM_TO_FIFO : //bank1
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd1; //bank1
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_4}, 9'd0}; //在4096行和8191行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_4  <=    row_addr_reg_4 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD5_SDRAM_TO_FIFO : //bank2
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd2; //bank2
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_5}, 9'd0}; //在0行和4095行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_5  <=    row_addr_reg_5 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD6_SDRAM_TO_FIFO : //bank2
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd2; //bank2
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_6}, 9'd0}; //在4096行和8191行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                           
                                row_addr_reg_6  <=    row_addr_reg_6 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD7_SDRAM_TO_FIFO : //bank3
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd3; //bank3
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_7}, 9'd0}; //在0行和4095行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                          
                                row_addr_reg_7  <=    row_addr_reg_7 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1;   
                    end
                    RD8_SDRAM_TO_FIFO : //bank3
                    begin
                      //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd3; //bank3
                              sdram_rd_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_8}, 9'd0}; //在4096行和8191行之间循环
                             //读完后增加sdram地址
                              if(rd_end)
                              begin                           
                                row_addr_reg_8  <=    row_addr_reg_8 + 1'b1; //读完一行后,行地址加1
                              end
                              if(rd_fifo_num == 10'd512)
                                read_valid  <=  1'b0;
                              else    if(rd_fifo_num < 10'd512)
                                read_valid  <=  1'b1; 

                    end
                    UPDATE_ROW_ADDR_REG : //只有当前锤的所有数据发送完成，才会更新下一锤新的行数
                    begin
                      if(no_chaof_channel_4  == 4'd7)   
                        current_hammer_row_addr <=  row_addr_reg_7; 
                      else if(no_chaof_channel_4  == 4'd8)  
                        current_hammer_row_addr <=  row_addr_reg_8;
                    end
                    // SEND_FIFO_DATA :
                    // begin
                    //     //读取完1K数据后，使能W5500发送
                        
                    // end
   
                    default :
                    begin
                    end
                    endcase

end

assign send_ad_data_en = rd_end; //else if(i_send_data_en &&(stored_hammer_count <=7'd126)&&(stored_hammer_count >=7'd1)) //开始采样   当前已经有数据时，可以发送，

 //信号发送使能信号，用于区分是连续发送数据还是只是发送一次应答信号 ad_data_flag  
 always @(posedge clk_in or negedge rst_n)
       if(!rst_n)     
          ad_data_flag <= 1'b0 ;
       else if(send_ad_data_en) //        
          ad_data_flag <= 1'b1 ;
       else if(state_reg == ALL_SEND_OVER)
          ad_data_flag <= 1'b0 ;

//一锤的数据全部发送完成 one_hammer_send_done
 always @(posedge clk_in or negedge rst_n)
       if(!rst_n)     
          one_hammer_send_done <= 1'b0 ;
       else if(state_reg == ALL_SEND_OVER)
          one_hammer_send_done <= 1'b1 ;
       else 
          one_hammer_send_done <= 1'b0 ;

//保存当前的通道的起始行数 current_hammer_row_addr ; 保存时，以第一个通道的传输完成保存，然后以全部通道的传输完成后更新；
// always @(posedge clk_in or negedge rst_n )
//      if(!rst_n)
//          current_hammer_row_addr <=  12'd0; 
//      else if (state_reg == ALL_SEND_OVER)
//          current_hammer_row_addr <=  row_addr_reg_8;  




endmodule

