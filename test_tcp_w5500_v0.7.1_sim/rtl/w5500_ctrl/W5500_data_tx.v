`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2024/01/01
// Design Name: W5500_data_tx
// Module Name: W5500_data_tx
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//   基于W5500_control的数据发送模块
//   功能：
//   1. 支持多通道数据发送（通道1-8）
//   2. 从SDRAM读取数据到发送FIFO
//   3. 从RAM读取触发地址数据
//   4. 先发送RAM数据，再发送FIFO数据
//   5. 根据W5500_control的状态控制发送流程
// 
// Dependencies: 
//   - 需要FIFO IP核（或使用altera_mf库中的FIFO）
//
// Revision: 

// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module W5500_data_tx (
    // 系统信号
    input  wire        clk_in,              // 系统时钟（50MHz，与W5500_control同步）
    input  wire        rst_n,               // 复位信号（低有效）
    
    // RAM接口（通道1数据）
    input  wire [10:0] trig_addr,           // 触发地址（用于读取RAM第一个数据）
    input  wire [7:0]  ram_data_out1,       // 通道1 RAM读数据（8位）
    output reg         ram_rd_en1,          // 通道1 RAM读使能
    output reg  [12:0] ram_rd_addr1,        // 通道1 RAM读地址
    
    // SDRAM接口（从SDRAM读取数据到发送FIFO）（通道1数据）
    // SDRAM读fifo的接口输出
    output     reg         read_valid        ,  // SDRAM读使能
    output     reg         rd_fifo_rd_req     ,  // SDRAM读FIFO请求
    input      wire [7:0]  rd_fifo_rd_data     ,  // SDRAM读FIFO数据
    output     reg         sdram_rd_b_addr    ,  // SDRAM读起始地址
    output     reg         sdram_rd_e_addr    ,  // SDRAM读结束地址
    output     reg         rd_burst_len       ,  // SDRAM突发读长度
    output     reg         rd_rst             ,  // SDRAM读复位
    
    // W5500_control接口
    output reg  [7:0]  send_data,           // 发送给W5500_control的数据
    output reg         send_data_valid,     // 发送数据有效信号
    input  wire        socket_established,  // Socket连接建立标志（从W5500_control引出）
    input  wire        check_send_flag,     // 发送标志（从W5500_control引出，表示可以发送）
    
    // 控制信号
    input  wire        tx_enable,           // 发送使能
    input  wire        tx_start,            // 启动发送（脉冲信号）
    input  wire [2:0]  channel_sel,         // 通道选择（0-7对应通道1-8）
    input  wire [15:0] send_data_length,    // 发送数据总长度（需要发送的数据量）
    
    output reg         tx_busy,             // 发送忙标志
    output reg         tx_done,             // 发送完成标志
    output reg         tx_start_signal,     // 开始发送信号（用于通知W5500_control）
    
    // 状态信号
    output wire [10:0] fifo_data_count,     // FIFO中的数据量
    output wire        fifo_full,            // FIFO满标志
    output wire        fifo_empty            // FIFO空标志
);

//********************************************************************//
//************************* 参数定义 *********************************//
//********************************************************************//
// FIFO参数
parameter FIFO_DEPTH = 2048;        // FIFO深度（2K，可存储2K个16位数据）
parameter FIFO_WIDTH = 16;           // FIFO位宽（16位）
parameter RAM_SEND_LENGTH = 1024;   // RAM数据发送长度（可根据需求调整）

// 状态机定义
localparam [4:0] IDLE              = 5'b00000;  // 1. 空闲状态
localparam [4:0] SEL_CHANNEL       = 5'b00001;  // 2. 选择需要发送的通道
localparam [4:0] RD1_SDRAM_TO_FIFO = 5'b00010;  // 3. 读取通道1的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [4:0] RD2_SDRAM_TO_FIFO = 5'b00111;  // 8. 读取通道2的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [4:0] RD3_SDRAM_TO_FIFO = 5'b01000;  // 9. 读取通道3的SDRAM数据到发送FIFO，设置SDRAM地址
localparam [4:0] RD4_SDRAM_TO_FIFO = 5'b01001;  // 10. 读取通道4的SDRAM数据到发送FIFO，设置SDRAM地址
// localparam [4:0] RD_RAM_FIRST      = 5'b00011;  // 4. 把RAM的第一个数据读出来，根据触发地址读取，产生开始发送信号 暂时不用
localparam [4:0] SEND_SDRAM_DATA     = 5'b00100;  // 5. 发送RAM的通道1的数据
localparam [4:0] WAIT_SEND_DONE    = 5'b00110;  // 7. 发送通道1，等待发送完成
localparam [4:0] CHECK_DATA_COUNT  = 5'b00111;  // 8. 等待是否到达发送的数据量
localparam [4:0] TX_END            = 5'b01000;  // 9. 发送结束

//********************************************************************//
//************************* 内部信号定义 *****************************//
//********************************************************************//
reg  [4:0]  state_reg;              // 状态机寄存器
reg  [15:0] send_counter;           // 发送计数器（已发送数据量）
reg  [15:0] ram_send_counter;       // RAM数据发送计数器
reg  [15:0] fifo_send_counter;      // FIFO数据发送计数器
reg         tx_start_ed;            // tx_start的边沿检测
reg         tx_start_pos;           // tx_start的上升沿
reg  [2:0]  current_channel;        // 当前选择的通道
reg  [7:0]  ram_first_data;         // RAM第一个数据（触发地址处）
reg         ram_data_ready;         // RAM数据准备好标志
reg         fifo_data_ready;        // FIFO数据准备好标志
reg         sdram_rd_done;          // SDRAM读完成标志
reg  [10:0] wait_counter;           // 等待计数器




//********************************************************************//
//************************* 信号连接 *********************************//
//********************************************************************//
// FIFO写使能：当SDRAM数据有效且FIFO未满时，写入FIFO
assign fifo_wr_en   = (state_reg == RD_SDRAM_TO_FIFO) && sdram_rd_valid && !fifo_wr_full;
assign fifo_wr_data = sdram_rd_data;
assign fifo_full    = fifo_wr_full;
assign fifo_empty   = fifo_rd_empty;
assign fifo_data_count = fifo_wr_count;

//********************************************************************//
//************************* tx_start边沿检测 ************************//
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        tx_start_ed <= 1'b0;
    end else begin
        tx_start_ed <= tx_start;
    end
end

assign tx_start_pos = (tx_start_ed == 1'b0) && (tx_start == 1'b1);


//********************************************************************//
//************************* 主状态机 ********************************// 
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        state_reg         <= IDLE;

    end else begin
        
        case (state_reg)
            // 1. 空闲状态
            IDLE: begin             
               if (tx_start) 
                    state_reg <= SEL_CHANNEL;   
                else 
                    state_reg <= IDLE;
               
            end
            
            // 2. 选择需要发送的通道
            SEL_CHANNEL: begin
                if(channel_sel  == 3'd0)
                  state_reg <= RD1_SDRAM_TO_FIFO ;
                else if(channel_sel  == 3'd1)
                  state_reg <= RD2_SDRAM_TO_FIFO ;
                else if(channel_sel  == 3'd2)
                  state_reg <= RD3_SDRAM_TO_FIFO ;
                else if(channel_sel  == 3'd3)
                  state_reg <= RD4_SDRAM_TO_FIFO ;

            end          
            // 3. 读取通道1的SDRAM数据到发送FIFO中，设置好SDRAM地址 每次读取一个，防止突发时地址回绕问题
            RD1_SDRAM_TO_FIFO: begin
                if (rd_end) begin
                    state_reg <= SEND_RAM_DATA;
            end
            end
            
            // 5. 发送RAM的通道1的数据  使能W5500的SPI发送
            SEND_SDRAM_DATA: begin

                end
           
            // 7. 发送通道1，等待发送完成
            WAIT_SEND_DONE: begin
                send_data_valid <= 1'b0;
                wait_counter <= wait_counter + 1'b1;
                
                // 等待W5500_control完成发送（可以通过check_send_flag或专门的完成信号判断）
                // 这里使用计数器等待，实际应该使用W5500_control的发送完成信号
                if (wait_counter >= 11'd1000) begin  // 等待1000个时钟周期
                    state_reg <= CHECK_DATA_COUNT;
                    wait_counter <= 11'd0;
                end
            end
          RD2_SDRAM_TO_FIFO:            
            // 8. 等待是否到达发送的数据量
            CHECK_DATA_COUNT: begin
                if (send_counter >= send_data_length) begin
                    // 已到达发送数据量，发送结束
                    state_reg <= TX_END;
                end else if (check_send_flag && socket_established) begin
                    // 未到达，继续发送
                    state_reg <= SEND_FIFO_DATA;
                end else begin
                    // 等待就绪
                    state_reg <= WAIT_SEND_DONE;
                end
            end
            
            // 9. 发送结束
            TX_END: begin
                state_reg <= IDLE;
                tx_busy   <= 1'b0;
                tx_done   <= 1'b1;
            end
            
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
    
    end
    else 
    case (state_reg)
                    IDLE :
                    begin
                    end
                    SEL_CHANNEL :
                    begin
                    end
                    RD1_SDRAM_TO_FIFO : //通道1的SDRAM读到fifo
                    begin
                         //第一次读出2K的数据量，后续spi发送完1K后触发再读取1K
                    end
                    // RD_RAM_FIRST :
                    // begin
                    //      // 根据触发地址读取RAM第一个数据
                    //         ram_rd_addr1 <= {3'd0, trig_addr};  // 触发地址（10位，补零到13位）
                    //         ram_rd_en1   <= 1'b1;
                    //         wait_counter <= wait_counter + 1'b1;
                            
                    //         if (wait_counter >= 2) begin  // 等待RAM读取完成（假设2个时钟周期）
                    //             ram_first_data  <= ram_data_out1;
                    //             ram_data_ready  <= 1'b1;
                    //             tx_start_signal <= 1'b1;  // 产生开始发送信号
                    //             state_reg <= SEND_RAM_DATA;
                    //             wait_counter <= 11'd0;
                    //             ram_rd_addr1 <= {3'd0, trig_addr} + 1'b1;  // 准备读取下一个RAM数据
                    //         end
                    // end
                    SEND_RAM_DATA  :
                    begin
                        // 先读出第一个ram的（根据触发地址读），然后产生W5500的数据开始发送信号 和
                    end
                    SEND_FIFO_DATA :
                    begin
                        //发送完1K数据后，产生读取sdram的数据，突发读取到fifo中
                    end
                    WAIT_SEND_DONE :
                    CHECK_DATA_COUNT :
                    begin
                    end
                    TX_END :
                    begin
                    end
                    default :
                    begin
                    end
                    endcase

end






//********************************************************************//
//************************* FIFO读使能控制 **************************//
//********************************************************************//
assign fifo_rd_en = (state_reg == SEND_FIFO_DATA) && 
                     check_send_flag && 
                     !fifo_rd_empty && 
                     !send_data_valid;  // 避免连续读取

//********************************************************************//
//************************* SDRAM读完成监控 *************************//
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        sdram_rd_done <= 1'b0;
    end else begin
        // 当SDRAM读取的数据量达到所需长度时，标记读完成
        if (state_reg == RD_SDRAM_TO_FIFO) begin
            if (fifo_wr_count >= send_data_length && !sdram_rd_valid) begin
                sdram_rd_done <= 1'b1;
            end
        end else begin
            sdram_rd_done <= 1'b0;
        end
    end
end

//********************************************************************//
//************************* 发送完成标志复位 ************************//
//********************************************************************//
always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        tx_done <= 1'b0;
    end else begin
        if (tx_start_pos) begin
            tx_done <= 1'b0;  // 新的发送开始时，清除完成标志
        end
    end
end

endmodule

