//1,设置短接信号，供上位机使用
module ad7768_ctrl
(     
    input   wire          ad7688_clk_100M ,
    input   wire          sys_clk        ,
    input   wire          sys_rst_n      ,
    input   wire          pi_flag        ,
    input   wire [15:0]   pi_data        ,
    //spi接口
    input   wire          miso           ,
    output  wire          cs_n           ,
    output  wire          sck            ,
    output  wire          mosi           ,
    output  wire          po_flag        , //SPI的接收有效信号
    output  wire [15:0]   po_data        , //SPI的接收数据
    //触发通道选择
    input   wire [3:0 ]  set_trig_channel ,
    output  wire [31:0]  trig_channel     ,
    input   wire [31:0]  trig_level       ,  //上位机输入的触发电平
    //根据短接信号来设置ad的最高8位，供上位机使用
    input   wire [7:0]   i_short_circuit_signal ,    
    //AD7768的数据接口
    input   wire          ad7768_drdy    ,
    input   wire          ad7768_dclk    ,
    input   wire          ad7768_dout0   ,
    input   wire          ad7768_dout1   ,
    input   wire          ad7768_dout2   ,
    input   wire          ad7768_dout3   ,
    input   wire          ad7768_dout4   ,
    input   wire          ad7768_dout5   ,
    input   wire          ad7768_dout6   ,
    input   wire          ad7768_dout7   ,
    //转换后的32位数据输出
    output  wire          data_vald      ,
    output  wire [31:0]   data0_received ,
    output  wire [31:0]   data1_received ,
    output  wire [31:0]   data2_received ,
    output  wire [31:0]   data3_received ,
    output  wire [31:0]   data4_received ,
    output  wire [31:0]   data5_received ,
    output  wire [31:0]   data6_received ,
    output  wire [31:0]   data7_received ,
    //
    input    wire         end_trig       ,  //结束触发信号 一个时钟
    input   wire          sample_done    ,
    output  wire          trig_flag    //等数据稳定后开始，给触发模块型号
);

wire [31:0] data0_received_0 ;
wire [31:0] data1_received_1 ;
wire [31:0] data2_received_2 ;
wire [31:0] data3_received_3 ;
wire [31:0] data4_received_4 ;
wire [31:0] data5_received_5 ;
wire [31:0] data6_received_6 ;
wire [31:0] data7_received_7 ;


//------------------------spi_cmd_inst------------------------
spi_cmd spi_cmd_inst
(
    .sys_clk    (sys_clk   ) ,
    .sys_rst_n  (sys_rst_n ) ,
    //
    .set_freq   (pi_data  ),
    .set_en     (pi_flag  ),
    .sample_done(sample_done),
    //SPI接口
    .miso       (miso      ) ,
    .cs_n       (cs_n      ) ,
    .sck        (sck       ) ,
    .mosi       (mosi      ) ,
    .trig_flag  (trig_flag)
);



//------------------------spi_ctrl_inst------------------------
data_capture_8 data_capture_8_inst
(
    // .sys_clk           (sys_clk        )  ,
    .sys_clk           (ad7688_clk_100M)  ,
    .sys_rst_n         (sys_rst_n      )  ,
     //AD7768的数据接口
    .ad7768_drdy       (ad7768_drdy    )  ,
    .ad7768_dclk       (ad7768_dclk    )  ,
    .ad7768_dout0      (ad7768_dout0   )  ,
    .ad7768_dout1      (ad7768_dout1   )  ,
    .ad7768_dout2      (ad7768_dout2   )  ,
    .ad7768_dout3      (ad7768_dout3   )  ,
    .ad7768_dout4      (ad7768_dout4   )  ,
    .ad7768_dout5      (ad7768_dout5   )  ,
    .ad7768_dout6      (ad7768_dout6   )  ,
    .ad7768_dout7      (ad7768_dout7   )  ,
    //转换后的数据输出
    .data_vald         (data_vald      ) ,
    .data0_received    (data0_received_0 ) ,
    .data1_received    (data1_received_1 ) ,
    .data2_received    (data2_received_2 ) ,
    .data3_received    (data3_received_3 ) ,
    .data4_received    (data4_received_4 ) ,
    .data5_received    (data5_received_5 ) ,
    .data6_received    (data6_received_6 ) ,
    .data7_received    (data7_received_7 ) 
);




//------------------------trig_channel_set------------------------

trig_channel_set trig_channel_set_inst
(
   .set_trig_channel   (set_trig_channel),
   .data0_received     (data0_received  ),
   .data1_received     (data1_received  ),
   .data2_received     (data2_received  ),
   .data3_received     (data3_received  ),
   .trig_channel       (trig_channel    )
);


//AD数据前8位清零
// assign   data0_received ={8'h0,data0_received_0[23:0]};
// assign   data1_received ={8'h0,data1_received_1[23:0]};
// assign   data2_received ={8'h0,data2_received_2[23:0]};
// assign   data3_received ={8'h0,data3_received_3[23:0]};
// assign   data4_received ={8'h0,data4_received_4[23:0]};
// assign   data5_received ={8'h0,data5_received_5[23:0]};
// assign   data6_received ={8'h0,data6_received_6[23:0]};
// assign   data7_received ={8'h0,data7_received_7[23:0]};


   //根据短接信号来设置ad的最高8位，供上位机使用
assign   data0_received ={i_short_circuit_signal,data0_received_0[23:0]};
assign   data1_received ={i_short_circuit_signal,data1_received_1[23:0]};
assign   data2_received ={i_short_circuit_signal,data2_received_2[23:0]};
assign   data3_received ={i_short_circuit_signal,data3_received_3[23:0]};
assign   data4_received ={i_short_circuit_signal,data4_received_4[23:0]};
assign   data5_received ={i_short_circuit_signal,data5_received_5[23:0]};
assign   data6_received ={i_short_circuit_signal,data6_received_6[23:0]};
assign   data7_received ={i_short_circuit_signal,data7_received_7[23:0]};


endmodule