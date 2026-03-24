`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: trig_sample_module	
* @Module Name:	trig_sample_module
* @Description:	本模块包含触发采样控制模块和ram模块,用于存储触发采样的数据到ram中,然后写入sdram中
    1,环形ram模块用于循环存储触发前的数据,触发后根据触发地址转存到sdram中,然后再循环存储下一锤的触发前的数据
    2,触发后一定要及时将ram的1KB既256个点数据转存到sdram中,一直循环转存,等到固定点数后,ram会再循环存储下一锤的触发前的数据
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
1，修改sample_num_cnt的清零条件，否则sample_end获取不到使能条件；
2，start_sample打拍同步，解决跨时域的信号同步（亚稳态），
触发器的建立时间和保持时间在时钟上升沿左右定义了一个时间窗口，如果触发器的数据输入端口上数据在这个时间窗口内发生变化（或者数据更新），那么就会产生时序违规。
3, 修改po_addr的写入使能；
4，修改trig_addr的位数由[12:0]trig_addr 为[11:0]trig_addr ，否则仿真不通过
*********************************************************************/
module trig_sample_module
#(
    parameter wr_width = 11,  //ram的写地址位宽  2K的ram深度为11位 2的11次方等于2048
    parameter rd_width = 12   //ram的读地址位宽 因为输出是数据位宽是16位，所以读取的地址为 ram_wr_width x 2
)
(
    //系统信号
    input   wire                sys_clk             ,  //系统时钟
    input   wire                sys_rst_n           ,  //系统复位信号
    
    //trig_sample_ctrl 输入接口
    input   wire                one_hammer_send_done,//一锤的数据全部发送完成
    input   wire                trig_start_sample   ,  //触发后采样
    input   wire                clear_sample_signal ,  //开始时清零采样标志位
    input   wire                clear_count         ,  //清零计数器
    input   wire [15:0]         sample_nb           ,  //设置采样点数
    input   wire [31:0]         set_freq            ,  //设置采样频率
    input   wire                data_vald           ,  //AD数据有效信号
    input   wire [31:0]         pi_data0            ,  //AD通道0数据
    input   wire [31:0]         pi_data1            ,  //AD通道1数据
    input   wire [31:0]         pi_data2            ,  //AD通道2数据
    input   wire [31:0]         pi_data3            ,  //AD通道3数据
    input   wire [31:0]         pi_data4            ,  //AD通道4数据
    input   wire [31:0]         pi_data5            ,  //AD通道5数据
    input   wire [31:0]         pi_data6            ,  //AD通道6数据
    input   wire [31:0]         pi_data7            ,  //AD通道7数据
    input   wire                ad7768_init_flag    ,  //等数据稳定后开始，开始触发
    
    //trig_sample_ctrl 输出接口
    output  wire [11:0]         trig_addr              ,  //选取的通道的触发地址
    output  wire                sample_done            ,  //采样完成信号，用于使AD7688进入待机模式
    output  wire [7:0]          sample_done_signal     ,  //上位机读取采集结束信号后，FPGA的应答数据
    output  wire                wr_sdram_fifo_req      ,  //写SDRAM请求信号
    output  wire [6:0 ]         stored_hammer_count    ,  
    //ram_module 读信号接口
    input   wire                rd_ram_rd_clk          ,  //读时钟
    //通道1 的读信号接口
    input   wire                ram_rd_en1             ,  //通道1 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr1           ,  //通道1 的读出地址
    output  wire [15:0]         ram_data_out1          ,  //通道1 的输出数据
    //通道2 的读信号接口
    input   wire                ram_rd_en2           ,  //通道2 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr2         ,  //通道2 的读出地址
    output  wire [15:0]         ram_data_out2        ,  //通道2 的输出数据
    //通道3 的读信号接口
    input   wire                ram_rd_en3           ,  //通道3 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr3         ,  //通道3 的读出地址
    output  wire [15:0]         ram_data_out3        ,  //通道3 的输出数据
    //通道4 的读信号接口
    input   wire                ram_rd_en4           ,  //通道4 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr4         ,  //通道4 的读出地址
    output  wire [15:0]         ram_data_out4        ,  //通道4 的输出数据
    //通道5 的读信号接口
    input   wire                ram_rd_en5           ,  //通道5 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr5         ,  //通道5 的读出地址
    output  wire [15:0]         ram_data_out5        ,  //通道5 的输出数据
    //通道6 的读信号接口
    input   wire                ram_rd_en6           ,  //通道6 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr6         ,  //通道6 的读出地址
    output  wire [15:0]         ram_data_out6        ,  //通道6 的输出数据
    //通道7 的读信号接口
    input   wire                ram_rd_en7           ,  //通道7 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr7         ,  //通道7 的读出地址
    output  wire [15:0]         ram_data_out7        ,  //通道7 的输出数据
    //通道8 的读信号接口
    input   wire                ram_rd_en8           ,  //通道8 的读有效信号
    input   wire [rd_width-1:0] ram_rd_addr8         ,  //通道8 的读出地址
    output  wire [15:0]         ram_data_out8          //通道8 的输出数据
);

//**************************************************************************************************** //
//************************* 内部信号定义 ************************************************************** //
//**************************************************************************************************** //

// 参数定义（用于trig_sample_ctrl和ram_module实例化）
 localparam ram_wr_width = wr_width ;  // RAM写地址位宽（与模块参数一致）

// trig_sample_ctrl输出信号（内部连接）
wire [31:0] trig_data_received [7:0] ; // 8通道数据输出（32位，来自trig_sample_ctrl的po_data0~7）
wire        tirg_ad_ram_wr_en        ;         // RAM写使能信号（来自trig_sample_ctrl的po_flag_ram）
wire [wr_width-1:0] ad_ram_wr_addr   ;   // RAM写地址（来自trig_sample_ctrl的po_addr）
// wire        wr_sdram_fifo_req_wire;    // 写SDRAM请求信号（来自trig_sample_ctrl的wr_sdram_fifo_req）

//**************************************************************************************************** //
//************************************** 接口连接说明 ************************************************** //
//**************************************************************************************************** //
// trig_sample_ctrl_inst 输出信号连接：
//   - po_flag_ram      -> ram_module_inst 的 ram_wr_en1~8 (通过tirg_ad_ram_wr_en)
//   - po_addr          -> ram_module_inst 的 ram_wr_addr1~8 (通过ad_ram_wr_addr)
//   - po_data0~7       -> ram_module_inst 的 ram_data_in1~8 (通过trig_data_received[0~7])
//   - po_data0~7       -> trig_fifo_module 的 wr_fifo1~8_wr_data (通过trig_data_received[0~7])
//   - wr_sdram_fifo_req -> wr_sdram_fifo_req_wire (写SDRAM请求信号)
//
// trig_sample_ctrl_inst 输入信号连接：
//   - ad7768_init_flag <- trig_flag (AD7688初始化完成标志，等数据稳定后开始)
//
// 模块接口组织方式：
//   - ram_module_inst: 先读接口，后写接口
//   - trig_fifo_module_inst: 先写接口，后读接口（与ram_module保持一致的结构）
//**************************************************************************************************** //


//**************************************************************************************************** //
//**********************************************触发采样采样通道****************************************************** //

//------------------------trig_ctrl_inst------------------------ //触发采样采样
//------------------------test_data_inst------------------------ //AD信号
trig_sample_ctrl #(
               .wr_width (ram_wr_width),
               .rd_width (rd_width)
              )
trig_sample_ctrl_inst
(
    //********************************************************************//
    //************************* 系统信号 *********************************//
    //********************************************************************//
    .sys_clk             (sys_clk          )  , // 系统时钟（使用模块输入）
    .sys_rst_n           (sys_rst_n        )  , // 系统复位信号（低有效）
    
    //********************************************************************//
    //************************* 控制信号 *********************************//
    //********************************************************************//
    .one_hammer_send_done  (one_hammer_send_done),//一锤的数据全部发送完成
    .trig_start_sample   (trig_start_sample)  , // 触发后采样使能（上升沿触发采样）
    .clear_sample_signal (clear_sample_signal), // 清零采样标志信号（高有效）
    .clear_count         (clear_count       )  , // 清零计数器（高有效）
    .sample_nb           (sample_nb         )  , // 设置采样点数（触发后需要采样的点数）
    .set_freq            (set_freq          )  , // 设置采样频率（用于生成采样时钟）
    .data_vald           (data_vald         )  , // AD数据有效信号（来自AD7688）
    .ad7768_init_flag    (ad7768_init_flag )  , // AD7688初始化完成标志（等数据稳定后开始，给触发模块信号）
    
    //********************************************************************//
    //************************* AD原始数据输入（8通道） ******************//
    //********************************************************************//
    .pi_data0            (pi_data0          )  , // AD通道0原始数据（32位）
    .pi_data1            (pi_data1          )  , // AD通道1原始数据（32位）
    .pi_data2            (pi_data2          )  , // AD通道2原始数据（32位）
    .pi_data3            (pi_data3          )  , // AD通道3原始数据（32位）
    .pi_data4            (pi_data4          )  , // AD通道4原始数据（32位）
    .pi_data5            (pi_data5          )  , // AD通道5原始数据（32位）
    .pi_data6            (pi_data6          )  , // AD通道6原始数据（32位）
    .pi_data7            (pi_data7          )  , // AD通道7原始数据（32位）
    
    //********************************************************************//
    //************************* RAM写接口 ********************************//
    //********************************************************************//
    .po_flag_ram         (tirg_ad_ram_wr_en     )  , // 写RAM的有效信号（使能信号，与po_data0~7同步）
    .po_addr             (ad_ram_wr_addr        )  , // 地址循环计数器，写RAM的有效地址（0-2047），11位地址
    
    //********************************************************************//
    //************************* 数据输出（8通道） ************************//
    //********************************************************************//
    // 说明：8通道数据输出，同时连接到RAM和FIFO
    .po_data0            (trig_data_received[0])  , // 通道0数据输出（32位）- 通道1的两路ad 原始ad
    .po_data1            (trig_data_received[1])  , // 通道1数据输出（32位）- 通道1的两路ad 激励源ad
    .po_data2            (trig_data_received[2])  , // 通道2数据输出（32位）- 通道2的两路ad 原始ad
    .po_data3            (trig_data_received[3])  , // 通道3数据输出（32位）- 通道2的两路ad 激励源ad
    .po_data4            (trig_data_received[4])  , // 通道4数据输出（32位）- 通道3的两路ad 原始ad
    .po_data5            (trig_data_received[5])  , // 通道5数据输出（32位）- 通道3的两路ad 激励源ad
    .po_data6            (trig_data_received[6])  , // 通道6数据输出（32位）- 通道4的两路ad 原始ad
    .po_data7            (trig_data_received[7])  , // 通道7数据输出（32位）- 通道4的两路ad 激励源ad
    
    //********************************************************************//
    //************************* 状态输出信号 *****************************//
    //********************************************************************//
    .stored_hammer_count (stored_hammer_count )  ,//  total_hammer_num 已经存储的锤子数量
    .trig_addr           (trig_addr           )  , // 触发地址（保存触发时刻的RAM地址，用于后续读取触发前的数据）
    .sample_done         (sample_done         )  , // 采样完成信号（高有效，采样完成后拉高）
    .sample_done_signal  (sample_done_signal  )  , // 采样完成应答数据（0x00:未完成，0x01:已完成）
    .wr_sdram_fifo_req   (wr_sdram_fifo_req)  // 写SDRAM请求信号（触发后采样数据写入SDRAM的请求）

);



//8个通道  每个通道的缓存初始化分为4KB，既1K个点数，存储满1KB后转换到sdram中，既这个模式的话，最低采样点是为256个
//如果存储满2KB后转换到sdram中，既这个模式的话，最低采样点是为512个
//------------------------ram_module_inst------------------------
ram_module #(
               .wr_width        (ram_wr_width  ) ,
               .rd_width        (rd_width  ) 
            )
ram_module_inst
(
    .sync_sample    (     ) ,  //异步清零信号
    // .sync_sample    (start_trig    ) ,  //异步清零信号
    //读ram 接口
    // .usb_clk_60m   (rd_ram_rd_clk      ) ,  //读时钟
    .rd_ram_rd_clk   (rd_ram_rd_clk      ) ,  //读时钟
    //通道1  的读信号接口  
    .ram_rd_en1    (ram_rd_en1       ) ,  //通道1 的读有效信号
    .ram_rd_addr1  (ram_rd_addr1     ) ,  //通道1 的读出地址
    .ram_data_out1 (ram_data_out1    ) ,  //通道1 的输出数据
    //通道2  的读信号接口  
    .ram_rd_en2    (ram_rd_en2       ) ,  //通道2 的读有效信号
    .ram_rd_addr2  (ram_rd_addr2     ) ,  //通道2 的读出地址
    .ram_data_out2 (ram_data_out2    ) ,  //通道2 的输出数据
    //通道3  的读信号接口  
    .ram_rd_en3    (ram_rd_en3       ) ,  //通道3 的读有效信号
    .ram_rd_addr3  (ram_rd_addr3     ) ,  //通道3 的读出地址
    .ram_data_out3 (ram_data_out3    ) ,  //通道3 的输出数据
    //通道4  的读信号接口  
    .ram_rd_en4    (ram_rd_en4       ) ,  //通道4 的读有效信号
    .ram_rd_addr4  (ram_rd_addr4     ) ,  //通道4 的读出地址
    .ram_data_out4 (ram_data_out4    ) ,  //通道4 的输出数据
    //通道5  的读信号接口  
    .ram_rd_en5    (ram_rd_en5       ) ,  //通道5 的读有效信号
    .ram_rd_addr5  (ram_rd_addr5     ) ,  //通道5 的读出地址
    .ram_data_out5 (ram_data_out5    ) ,  //通道5 的输出数据
    //通道6  的读信号接口  
    .ram_rd_en6    (ram_rd_en6       ) ,  //通道6 的读有效信号
    .ram_rd_addr6  (ram_rd_addr6     ) ,  //通道6 的读出地址
    .ram_data_out6 (ram_data_out6    ) ,  //通道6 的输出数据
    //通道7  的读信号接口  
    .ram_rd_en7    (ram_rd_en7       ) ,  //通道7 的读有效信号
    .ram_rd_addr7  (ram_rd_addr7     ) ,  //通道7 的读出地址
    .ram_data_out7 (ram_data_out7    ) ,  //通道7 的输出数据
    //通道8  的读信号接口  
    .ram_rd_en8    (ram_rd_en8       ) ,  //通道8 的读有效信号
    .ram_rd_addr8  (ram_rd_addr8     ) ,  //通道8 的读出地址
    .ram_data_out8 (ram_data_out8    ) ,  //通道8 的输出数据

    //写ram 接口  实际AD数据（来自trig_sample_ctrl_inst）
    .rd_ram_wr_clk       (rd_ram_rd_clk      ) ,  //写时钟（与trig_sample_ctrl使用相同的时钟） 
     //通道1 的写信号接口
    .ram_wr_en1    (tirg_ad_ram_wr_en) ,  //通道1 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr1  (ad_ram_wr_addr   ) ,  //通道1 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in1  (trig_data_received[1] ) ,  //通道1 的输入数据（来自trig_sample_ctrl的po_data6）
    //.ram_data_in1  (32'h11223344 ) ,  //通道1 的输入数据 测试
    //通道2 的写信号接口
    .ram_wr_en2    (tirg_ad_ram_wr_en     ) ,  //通道2 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr2  (ad_ram_wr_addr   ) ,  //通道2 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in2  (trig_data_received[1]) ,  //通道2 的输入数据（来自trig_sample_ctrl的po_data7）
    //通道3 的写信号接口
    .ram_wr_en3    (tirg_ad_ram_wr_en     ) ,  //通道3 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr3  (ad_ram_wr_addr   ) ,  //通道3 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in3  (trig_data_received[2]) ,  //通道3 的输入数据（来自trig_sample_ctrl的po_data4）
    //通道4 的写信号接口
    .ram_wr_en4    (tirg_ad_ram_wr_en     ) ,  //通道4 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr4  (ad_ram_wr_addr   ) ,  //通道4 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in4  (trig_data_received[3] ) ,   //通道4 的输入数据（来自trig_sample_ctrl的po_data5）
    //通道5 的写信号接口
    .ram_wr_en5    (tirg_ad_ram_wr_en) ,        //通道5 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr5  (ad_ram_wr_addr   ) ,        //通道5 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in5  (trig_data_received[4] ) ,  //通道5 的输入数据（来自trig_sample_ctrl的po_data1）
    //通道6 的写信号接口
    .ram_wr_en6    (tirg_ad_ram_wr_en     ) ,  //通道6 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr6  (ad_ram_wr_addr   ) ,       //通道6 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in6  (trig_data_received[5]) ,  //通道6 的输入数据（来自trig_sample_ctrl的po_data0）
    //通道7 的写信号接口
    .ram_wr_en7    (tirg_ad_ram_wr_en     ) ,  //通道7 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr7  (ad_ram_wr_addr   ) ,  //通道7 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in7  (trig_data_received[6]) ,  //通道7 的输入数据（来自trig_sample_ctrl的po_data3）
    //通道8 的写信号接口
    .ram_wr_en8    (tirg_ad_ram_wr_en     ) ,  //通道8 的写有效信号（来自trig_sample_ctrl的po_flag_ram）
    .ram_wr_addr8  (ad_ram_wr_addr   ) ,  //通道8 的写入地址（来自trig_sample_ctrl的po_addr）
    .ram_data_in8  (trig_data_received[7] )    //通道8 的输入数据（来自trig_sample_ctrl的po_data2）
);


endmodule