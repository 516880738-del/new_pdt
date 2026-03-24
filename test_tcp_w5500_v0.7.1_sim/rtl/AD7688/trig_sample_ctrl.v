`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: trig_sample_ctrl	
* @Module Name:	trig_sample_ctrl
* @Description:	触发采样控制模块
*               功能：1. 控制触发前后的数据采样
*                     2. 将触发前数据写入RAM（循环缓冲）
*                     3. 将触发后数据写入FIFO
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
1，修改sample_num_cnt的清零条件，否则sample_end获取不到使能条件；
2，start_sample打拍同步，解决跨时域的信号同步（亚稳态），
触发器的建立时间和保持时间在时钟上升沿左右定义了一个时间窗口，如果触发器的数据输入端口上数据在这个时间窗口内发生变化（或者数据更新），那么就会产生时序违规。
3, 修改po_addr的写入使能；
4，将trig_sample_ctrl的data_generate初始化为32'd1，否则时序违例
5，调换原始ad和激励ad的通道顺序
*********************************************************************/
module trig_sample_ctrl 
#(
    parameter wr_width = 10 , // RAM写地址位宽，2K深度为11位（2^10=1024）
    parameter rd_width = 11  // RAM读地址位宽，2K深度为11位（2^11=2048） 
)
( 
    //********************************************************************//
    //************************* 系统信号 *********************************//
    //********************************************************************//
    input   wire                 sys_clk             ,  // 系统时钟
    input   wire                 sys_rst_n           ,  // 系统复位信号（低有效）
    
    //********************************************************************//
    //************************* 控制信号 *********************************//
    //********************************************************************//
    input   wire                 one_hammer_send_done,//一锤的数据全部发送完成
    input   wire                 trig_start_sample   ,  // 触发后采样使能（上升沿触发采样）
    input   wire                 clear_sample_signal ,  // 清零采样标志信号（高有效）
    input   wire                 clear_count         ,  // 清零计数器（高有效）
    input   wire [15:0]          sample_nb           ,  // 设置采样点数（触发后需要采样的点数）
    input   wire [31:0]          set_freq            ,  // 设置采样频率（用于生成采样时钟）
    input   wire                 data_vald           ,  // AD数据有效信号（来自AD7688）
    input   wire                 ad7768_init_flag    ,  // AD7688初始化完成标志（等数据稳定后开始，给触发模块信号）
                                 
    //********************************************************************//
    //************************* AD原始数据输入（8通道） ******************//
    //********************************************************************//
    input   wire [31:0]          pi_data0            ,  // AD通道0原始数据（32位）
    input   wire [31:0]          pi_data1            ,  // AD通道1原始数据（32位）
    input   wire [31:0]          pi_data2            ,  // AD通道2原始数据（32位）
    input   wire [31:0]          pi_data3            ,  // AD通道3原始数据（32位）
    input   wire [31:0]          pi_data4            ,  // AD通道4原始数据（32位）
    input   wire [31:0]          pi_data5            ,  // AD通道5原始数据（32位）
    input   wire [31:0]          pi_data6            ,  // AD通道6原始数据（32位）
    input   wire [31:0]          pi_data7            ,  // AD通道7原始数据（32位）
    
    //********************************************************************//
    //************************* RAM写接口 ********************************//
    //********************************************************************//
    // 说明：RAM用于存储触发前的数据（循环缓冲），RAM深度必须大于采样点数
    output  reg                  po_flag_ram         ,  // 写RAM的有效信号（使能信号，与po_data0~7同步）
    output  reg  [wr_width-1:0]  po_addr             ,  // 地址循环计数器，写RAM的有效地址（0-2047），11位地址
                                                         // RAM的长度要比采样的长度大，否则无法完全存储到触发前的 
    
    //********************************************************************//
    //************************* 数据输出（8通道） ************************//
    //********************************************************************//
    // 说明：8通道数据输出，同时连接到RAM和FIFO
    output  wire [31:0]          po_data0            ,  // 通道0数据输出（32位）
    output  wire [31:0]          po_data1            ,  // 通道1数据输出（32位）
    output  wire [31:0]          po_data2            ,  // 通道2数据输出（32位）
    output  wire [31:0]          po_data3            ,  // 通道3数据输出（32位）
    output  wire [31:0]          po_data4            ,  // 通道4数据输出（32位）
    output  wire [31:0]          po_data5            ,  // 通道5数据输出（32位）
    output  wire [31:0]          po_data6            ,  // 通道6数据输出（32位）
    output  wire [31:0]          po_data7            ,  // 通道7数据输出（32位）

    //********************************************************************//
    //************************* 状态输出信号 *****************************//
    //********************************************************************//
    output  reg  [6:0]           stored_hammer_count   , //  total_hammer_num 已经存储的锤子数量
    output  reg  [rd_width-1:0]  trig_addr           ,  // 触发地址（保存触发时刻的RAM地址，用于后续读取触发前的数据）
    output  wire                 sample_done         ,  // 采样完成信号（高有效，采样完成后拉高）
    output  reg  [7:0]           sample_done_signal  ,  // 采样完成应答数据（0x00:未完成，0x01:已完成）
    output  reg                  wr_sdram_fifo_req     // 写SDRAM请求信号（触发后采样数据写入SDRAM的请求）
);

//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//

// 状态机状态定义
localparam  Idle          = 6'b00_0001 ;  // 等待AD7688稳定后
localparam  wait_to_trig  = 6'b00_0010 ;  // 一直往环形RAM存储数据，等待触发信号的到来
localparam  sampling      = 6'b00_0100 ;  // 采样中
localparam  sample_over   = 6'b01_0000 ;  // 采样完成


// parameter   test_num   = 45'd5_000_000; //100ms 
//parameter   test_num = 50'd11_0000_00; //220ms  20ns x 11的6次方=220ms  
//parameter   test_num = 50'd13_0000_00; //220ms  20ns x 13的6次方=260ms   
localparam    test_num = 46'd5000_0000  ;////50Mhz 20ns 50x20-9   1s 等待1S
// 寄存器定义
reg  [5:0]   state                ;  // 状态机状态
reg  [31:0]  count                ;  // 抽样时钟计数器
reg  [15:0]  sample_nb_count      ;  // 采样点数计数器
reg  [31:0]  data_generate0        ;  // 通道0数据生成器
reg  [31:0]  data_generate1        ;  // 通道1数据生成器
reg  [31:0]  data_generate2        ;  // 通道2数据生成器
reg  [31:0]  data_generate3        ;  // 通道3数据生成器
reg  [31:0]  data_generate4        ;  // 通道4数据生成器
reg  [31:0]  data_generate5        ;  // 通道5数据生成器
reg  [31:0]  data_generate6        ;  // 通道6数据生成器
reg  [31:0]  data_generate7        ;  // 通道7数据生成器
reg  [1:0]   sample_clk_reg        ;  // 采样时钟寄存器（用于边沿检测）
reg  [1:0]   extract_sample_reg    ;  // 提取采样信号寄存器（用于边沿检测）
reg          wr_en                 ;  // 写使能信号
reg  [39:0]  delay_cnt1            ;  // 延时计数器（当前未使用）
reg          trig_start_sample_dly ;  // trig_start_sample打拍同步（解决亚稳态）
reg          ad7768_init_flag_dly ;  // ad7768_init_flag打拍同步（解决亚稳态）
reg          wr_en_ram             ;  // RAM写使能
reg          wr_en_fifo            ;  // FIFO写使能
reg         trig_stored ;
//测试用
reg [45:0]  test_time ;
wire  start_test ;
// 线网定义
wire sample_end            ;  // 采样结束信号
wire sample_clk_pos        ;  // 采样时钟上升沿
wire sample_clk_neg        ;  // 采样时钟下降沿
wire sample_clk            ;  // 采样时钟（未使用）
wire extract_sample        ;  // 提取采样信号
wire extract_sample_pos    ;  // 提取采样信号上升沿
wire extract_sample_neg    ;  // 提取采样信号下降沿
wire extract_sample_clk    ;  // 提取采样时钟使能
wire ram_extract_sample_clk;  // RAM提取采样时钟使能
wire fifo_extract_sample_clk; // FIFO提取采样时钟使能

//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

// 提取采样信号的边沿检测
assign extract_sample_pos = extract_sample_reg[0] && ~extract_sample_reg[1];
assign extract_sample_neg = ~extract_sample_reg[0] && extract_sample_reg[1];

// 提取采样时钟使能：AD7688一开始工作后，就往RAM里面循环存储数据
// assign extract_sample_clk = extract_sample_pos && (wr_en == 1'b1);
assign extract_sample_clk =  extract_sample_pos && (wr_en_ram == 1'b1);

// 写循环RAM的采样时钟使能信号
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        wr_en_ram <= 1'b0;
    // else if (state == wait_to_trig || state == sampling)
    else if ( state == sampling) //测试用，自加数据测试
        wr_en_ram <= 1'b1;
    else if(sample_done)
        wr_en_ram <= 1'b0;
end

assign ram_extract_sample_clk = extract_sample_pos && (wr_en_ram == 1'b1);



// trig_start_sample打拍同步（解决跨时钟域亚稳态问题）
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        trig_start_sample_dly <= 1'b0;
    else
        trig_start_sample_dly <= trig_start_sample;
end

// trig_flag打拍同步（解决跨时钟域亚稳态问题）
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        ad7768_init_flag_dly <= 1'b0;
    else    
        ad7768_init_flag_dly <= ad7768_init_flag;
end

// 状态机：控制采样流程
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        state <= Idle;
    else begin
        case (state)
            Idle: begin
                if (ad7768_init_flag_dly)
                    state <= wait_to_trig;
                else
                    state <= Idle;
            end
            
            wait_to_trig: begin
                // if (trig_start_sample_dly)  // 触发信号到来后，开始采样 trig_stored
                if (trig_stored)  // 触发信号到来后，开始采样 trig_stored
                    state <= sampling;
                else
                    state <= wait_to_trig;
            end
            
            sampling: begin
                if (sample_end)
                    state <= sample_over;
                else
                    state <= sampling;
            end
            
            sample_over: begin
                state <= Idle;
            end
            
            default: begin
                state <= Idle;
            end
        endcase
    end
end

// sample_clk_reg：保存时钟信号，然后产生时钟信号的上升沿
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        sample_clk_reg <= 2'b00;
    else
        sample_clk_reg <= {sample_clk_reg[0], data_vald};
end

// 采样时钟边沿检测
assign sample_clk_pos = sample_clk_reg[0] && ~sample_clk_reg[1];
assign sample_clk_neg = ~sample_clk_reg[0] && sample_clk_reg[1];

//*************************************************************************************************************************
// AD数据生成模块（8通道）
//*************************************************************************************************************************

//******************************************************************通道1的两路AD
// data_generate0：产生自加数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
         data_generate0 <= 32'd1;
       // data_generate0 <= 32'h78563412;
    else if (extract_sample_clk)  // 测试用
      data_generate0 <= data_generate0 + 1'b1;
      //    data_generate0 <= 32'h78563412;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate0 <= pi_data7;  // 实际AD数据 原始ad
end

// data_generate1：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
       data_generate1 <= 32'd1;
      //   data_generate1 <= 32'h78563412;  
    else if (extract_sample_clk)  // 测试用
       data_generate1 <= data_generate1 + 1'b1;
      //   data_generate1 <= 32'h78563412;    
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate1 <= pi_data6;  // 实际AD数据 激励源ad
end

//******************************************************************通道2的两路AD
// data_generate2：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
         data_generate2 <= 32'd1;
       // data_generate2 <= 32'h78563412; 
    else if (extract_sample_clk)  // 测试用
       data_generate2 <= data_generate2 + 1'b1;
       // data_generate2 <= 32'h78563412;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate2 <= pi_data5;  // 实际AD数据 原始ad
end

// data_generate3：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        data_generate3 <= 32'd1;
       // data_generate3 <=  32'h55aa55aa;
    else if (extract_sample_clk)  // 测试用
      data_generate3 <= data_generate3 + 1'b1;
      //    data_generate3 <=  32'h55aa55aa;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate3 <= pi_data4;  // 实际AD数据 激励源ad
end

//******************************************************************通道3的两路AD
// data_generate4：产生自加数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        data_generate4 <= 32'd1;
       //  data_generate4 <=  32'h55aa55aa;
    else if (extract_sample_clk)  // 测试用
        data_generate4 <= data_generate4 + 1'b1;
     //  data_generate4 <=  32'h55aa55aa;        
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate4 <= pi_data0;  // 实际AD数据
end

// data_generate5：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        data_generate5 <= 32'd1;
       //  data_generate5 <=  32'h55aa55aa;
    else if (extract_sample_clk)  // 测试用
        data_generate5 <= data_generate5 + 1'b1;
     //    data_generate5 <=  32'h55aa55aa;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate5 <= pi_data1;  // 实际AD数据 激励源ad
end

//******************************************************************通道4的两路AD
// data_generate6：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        data_generate6 <= 32'd1;
     //   data_generate6 <=  32'h55aa55aa;
    else if (extract_sample_clk)  // 测试用
        data_generate6 <= data_generate6 + 1'b1;
     //   data_generate6 <=  32'h55aa55aa;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate6 <= pi_data2;  // 实际AD数据
end

// data_generate7：产生测试数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        data_generate7 <= 32'd1;
      //   data_generate7 <=  32'h55aa55aa;
    else if (extract_sample_clk)  // 测试用
       data_generate7 <= data_generate7 + 1'b1;
      //    data_generate7 <=  32'h55aa55aa;
    // 实际使用时，取消注释下面这行，并注释掉上面的测试代码
    // else if (sample_clk_pos)
    //     data_generate7 <= pi_data3;  // 实际AD数据 激励源ad
end

//*************************************************************************************************************************
// RAM写接口控制
//*************************************************************************************************************************

// po_flag_ram：将ram_extract_sample_clk打一拍，与po_data同步，写入RAM的使能信号
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        po_flag_ram <= 1'b0;
    else
        po_flag_ram <= ram_extract_sample_clk;
end

// po_addr：写入RAM的地址，地址从11位，从0到2047，往复循环存储数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        po_addr <= 'd0;
    else if (po_flag_ram)
        po_addr <= po_addr + 1'b1;
end


// trig_addr：保存触发时刻地址 ,需要注意在本次的采样周期内不能变化,因为在any_trigger模块中,不停止触发的后,trig_start_sample会一直有,会导致trig_addr一直变化
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        trig_addr <= 'd0;
    else if (trig_start_sample_dly && (state == wait_to_trig)) //只有在采样完成后才能更新触发地址,否则会导致触发地址一直变化
        trig_addr <= po_addr;
end


// sample_done_signal：采样完成应答信号
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        sample_done_signal <= 8'h00;
    else if (clear_sample_signal)
        sample_done_signal <= 8'h00;
    else if (sample_done)
        sample_done_signal <= 8'h01;
end

// // wr_en：需要滞后AD7688的sample_clk_pos开始存储，提前在AD7688的sample_clk_pos结束存储
// // 由wr_en控制，否则会存储到错误数据
// always @(posedge sys_clk or negedge sys_rst_n) begin
//     if (!sys_rst_n)
//         wr_en <= 1'b0;
//     else if (trig_flag_dly)
//         wr_en <= 1'b1;
//     else if (sample_end)
//         wr_en <= 1'b0;
// end

//*************************************************************************************************************************
// 抽样时钟生成模块
//*************************************************************************************************************************

// count：抽样时钟计数器
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        count <= 32'd0;
    else if (clear_count)
        count <= 32'd0;
    else if (count == set_freq)  // 200K: 20ns x 250 = 5000ns = 5us，在开始触发前清零计数器
        count <= 32'd0;
    else  // 开始计数，与AD7688的时钟在开始计数时对齐
        count <= count + 1'b1;
end

// extract_sample：产生采样脉冲（抽样时钟）
assign extract_sample = (count < (set_freq / 2)) ? 1'b0 : 1'b1;

// extract_sample_reg：提取采样信号寄存器（用于边沿检测）
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        extract_sample_reg <= 2'b00;
    else
        extract_sample_reg <= {extract_sample_reg[0], extract_sample};
end

// sample_nb_count：计数采样点数
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        sample_nb_count <= 16'd0;
    else if (sample_nb_count == sample_nb && extract_sample_neg)
        sample_nb_count <= 16'd0;
    else if (extract_sample_pos && state == sampling)
        sample_nb_count <= sample_nb_count + 1'b1;
end

// sample_end：采样结束信号
assign sample_end = (sample_nb_count == sample_nb) && extract_sample_neg && (state == sampling);

// wr_sdram_fifo_req：写SDRAM请求信号
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        wr_sdram_fifo_req <= 1'b0;
   // else if (sample_nb_count ==16'd256) //采样1KB数据后，通知其他模块存储到sdram中
   // else if (po_addr[7:0] ==8'hff) //采样1KB数据后，通知其他模块存储到sdram中
      else if (sample_nb_count[7:0] ==8'hff) //采样1KB数据后，通知其他模块存储到sdram中
        wr_sdram_fifo_req <= 1'b1;
    else
        wr_sdram_fifo_req <= 1'b0;
end

//stored_hammer_count  按照8K数据点，最多存储127锤数据
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        stored_hammer_count <= 7'd0;
    else if (sample_done)
        stored_hammer_count <= stored_hammer_count + 1'd1;
    else if(one_hammer_send_done) //读取一次后减一
         stored_hammer_count <= stored_hammer_count - 1'd1;       
end

//trig_stored   如果存储满则静止存储，需要等待上位机来读取 trig_stored
always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n)
        trig_stored <= 1'b0;
    // else if (stored_hammer_count <=7'd126 && trig_start_sample_dly )
    else if (stored_hammer_count <=7'd126 && trig_start_sample_dly && start_test )  //测试用 1秒钟存储一次数据  
         trig_stored <= 1'b1;
    else 
         trig_stored <= 1'b0;      
end

//*************************************************************************************************************************
// 输出信号赋值
//*************************************************************************************************************************

// po_data：8通道数据输出
assign po_data0 = data_generate0;
assign po_data1 = data_generate1;
assign po_data2 = data_generate2;
assign po_data3 = data_generate3;
assign po_data4 = data_generate4;
assign po_data5 = data_generate5;
assign po_data6 = data_generate6;
assign po_data7 = data_generate7;

// sample_done：采样完成信号
assign sample_done = (state == sample_over);


//测试用
//测试信号，上电后自己产生开始信号  test_time
// always @(posedge sys_clk or negedge sys_rst_n)
//         if(!sys_rst_n)
//         begin
//           test_time    <= 45'd1 ;
//         end   
//         else if(test_time == test_num)
//          begin
//            test_time <= 45'd0 ;
//          end 
//         else 
//           test_time <= test_time + 1'b1 ;

always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
        begin
          test_time    <= 45'd1 ;
        end   
        else if(test_time == test_num)
         begin
           test_time <= 45'd0 ;
         end 
        else  if(trig_start_sample_dly)
          test_time <= test_time + 1'b1 ;
        else
          test_time <= 45'd0 ;

assign start_test = (test_time == test_num) ? 1'b1 : 1'b0 ; 

endmodule
