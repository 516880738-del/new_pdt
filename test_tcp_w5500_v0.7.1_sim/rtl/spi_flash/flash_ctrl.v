`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: flash_ctrl	
* @Module Name:	flash_ctrl
* @Description:	flash_ctrl
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
*********************************************************************/

module flash_ctrl
(
    input   wire            i_sys_clk             ,   //系统时钟，频率50MHz
    input   wire            i_sys_rst_n           ,   //复位信号,低电平有效
    input   wire            i_gmii_rx_clk         ,
    //控制接口  暂时没用到
    input   wire            i_flash_sector_earse  ,     //flash扇区擦除信号
    //写信号和写数据
    input   wire            i_flash_page_write_all ,
    input   wire            i_flash_page_write_0    ,   //flash页写信号 通道0
    input   wire            i_flash_page_write_1    ,   //flash页写信号 通道1
    input   wire            i_flash_page_write_2    ,   //flash页写信号 通道2
    input   wire            i_flash_page_write_3    ,   //flash页写信号 通道3
    input   wire            i_flash_page_write_4    ,   //flash页写信号 通道4
    input   wire            i_flash_page_write_5    ,   //flash页写信号 通道5
    input   wire            i_flash_page_write_6    ,   //flash页写信号 通道6
    input   wire            i_flash_page_write_7    ,   //flash页写信号 通道7
    input   wire            i_flash_page_write_8    ,   //flash页写信号 通道8
    input   wire            i_flash_page_write_9    ,   //flash页写信号 通道9
    input   wire            i_flash_page_write_10    ,   //flash页写信号 通道10
    input   wire            i_flash_page_write_11    ,   //flash页写信号 通道11
    input   wire            i_flash_page_write_12    ,   //flash页写信号 通道12
    input   wire            i_flash_page_write_13    ,   //flash页写信号 通道13
    input   wire            i_flash_page_write_14    ,   //flash页写信号 通道14
    input   wire            i_flash_page_write_15    ,   //flash页写信号 通道15
    input   wire            i_flash_page_write_16    ,   //flash页写信号 通道16
    input   wire            i_flash_page_write_17    ,   //flash页写信号 通道17
    input   wire            i_flash_page_write_18    ,   //flash页写信号 通道18
    input   wire            i_flash_page_write_19    ,   //flash页写信号 通道19
    input   wire            i_flash_page_write_20    ,   //flash页写信号 通道20
    input   wire            i_flash_page_write_21    ,   //flash页写信号 通道21
    input   wire            i_flash_page_write_22    ,   //flash页写信号 通道22
    input   wire            i_flash_page_write_23    ,   //flash页写信号 通道23
    input   wire            i_flash_page_write_24    ,   //flash页写信号 通道24
    input   wire            i_flash_page_write_25    ,   //flash页写信号 通道25
    input   wire            i_flash_page_write_26    ,   //flash页写信号 通道26
    input   wire            i_flash_page_write_27    ,   //flash页写信号 通道27
    input   wire            i_flash_page_write_28    ,   //flash页写信号 通道28
    input   wire            i_flash_page_write_29    ,   //flash页写信号 通道29
    input   wire            i_flash_page_write_30    ,   //flash页写信号 通道30
    input   wire            i_flash_page_write_31    ,   //flash页写信号 通道31
    //需要擦除和写入和读取的地址
    input  wire  [23:0]   i_sector_addr ,
    //写入的数据
    input   wire [63:0]     i_flash_write_data      ,   //flash页写数据 通道0
    //写入完成后，给上位机应答
     output  wire           o_flash_write_done    , 
//*****************************************************************************************
    //读信号和读数据
    input   wire            i_flash_read            ,   //flash读信号  
    //**************************
    //pocked模块
    //读取完成后，发送flash数据     //读完完成后，通知网口发射
    output  wire           o_flash_data_emit_en  ,
    //网口读取信号
    input   wire            i_flash_fifo_read_en  ,
    output  wire  [7:0]     o_flash_fifo_data     ,

    //spi_flash接口
    input   wire            i_flash_miso            ,   //读出flash数据
    output  wire            o_flash_sck             ,   //串行时钟
    output  wire            o_flash_cs_n            ,   //片选信号
    output  wire            o_flash_mosi                //主输出从输入数据
  
);

wire  sync_flash_page_write_all ;
wire sync_flash_page_write_0 ;
wire sync_flash_page_write_1 ;
wire sync_flash_page_write_2 ;
wire sync_flash_page_write_3 ;
wire sync_flash_page_write_4 ;
wire sync_flash_page_write_5 ;
wire sync_flash_page_write_6 ;
wire sync_flash_page_write_7 ;
wire sync_flash_page_write_8 ;
wire sync_flash_page_write_9 ;
wire sync_flash_page_write_10 ;
wire sync_flash_page_write_11 ;
wire sync_flash_page_write_12 ;
wire sync_flash_page_write_13 ;
wire sync_flash_page_write_14 ;
wire sync_flash_page_write_15 ;
wire sync_flash_page_write_16 ;
wire sync_flash_page_write_17 ;
wire sync_flash_page_write_18 ;
wire sync_flash_page_write_19 ;
wire sync_flash_page_write_20 ;
wire sync_flash_page_write_21 ;
wire sync_flash_page_write_22 ;
wire sync_flash_page_write_23 ;
wire sync_flash_page_write_24 ;
wire sync_flash_page_write_25 ;
wire sync_flash_page_write_26 ;
wire sync_flash_page_write_27 ;
wire sync_flash_page_write_28 ;
wire sync_flash_page_write_29 ;
wire sync_flash_page_write_30 ;
wire sync_flash_page_write_31 ;

wire sync_flash_sector_earse ;
wire sync_flash_read ;
wire write_flash_ack ;
wire flash_data_emit_en ;
wire flash_write_done  ;
//写模块的读取信号
wire  flash_fifo_read  ;
wire  flash_fifo_read_en ;

//更新数据写入
wire  update_ram_write_en ;
wire[7:0]  update_ram_data     ;
wire [7:0] update_write_ram_addr ;

//ran数据全部读取
wire flash_ram_read_en_all ;
wire  [7:0] flash_ram_data_all ;


//信号同步
sync_signal u_sync_signal
(
    .gmii_rx_clk               (i_gmii_rx_clk          ) ,
    .rst_n                     (i_sys_rst_n            ) ,
    .clk_50m                   (i_sys_clk              ) ,
    .sys_rst_n                 (i_sys_rst_n            ) ,
    //擦除信号
    .i_flash_sector_earse      (i_flash_sector_earse   ) ,
    //读取系数的使能
    .i_flash_read                (i_flash_read),
        //输出的flash读取信号同步 o_flash_data_emit_en
    .i_flash_data_emit_en  ( flash_data_emit_en),
    //// //写入完成后，给上位机应答 o_flash_write_done
    .i_flash_write_done   (flash_write_done) ,
    //输入的信号
    // .i_flash_page_write_0     (i_flash_page_write_0    ) ,
    // .i_flash_page_write_1     (i_flash_page_write_1    ) ,
    // .i_flash_page_write_2     (i_flash_page_write_2    ) ,
    // .i_flash_page_write_3     (i_flash_page_write_3    ) ,
       . i_flash_page_write_all (i_flash_page_write_all),
       .i_flash_page_write_0  (i_flash_page_write_0  ),   //flash页写信号 通道0
       .i_flash_page_write_1  (i_flash_page_write_1  ),   //flash页写信号 通道1
       .i_flash_page_write_2  (i_flash_page_write_2  ),   //flash页写信号 通道2
       .i_flash_page_write_3  (i_flash_page_write_3  ),   //flash页写信号 通道3
       .i_flash_page_write_4  (i_flash_page_write_4  ),   //flash页写信号 通道4
       .i_flash_page_write_5  (i_flash_page_write_5  ),   //flash页写信号 通道5
       .i_flash_page_write_6  (i_flash_page_write_6  ),   //flash页写信号 通道6
       .i_flash_page_write_7  (i_flash_page_write_7  ),   //flash页写信号 通道7
       .i_flash_page_write_8  (i_flash_page_write_8  ),   //flash页写信号 通道8
       .i_flash_page_write_9  (i_flash_page_write_9  ),   //flash页写信号 通道9
       .i_flash_page_write_10 (i_flash_page_write_10 )   ,   //flash页写信号 通道10
       .i_flash_page_write_11 (i_flash_page_write_11 )   ,   //flash页写信号 通道11
       .i_flash_page_write_12 (i_flash_page_write_12 )   ,   //flash页写信号 通道12
       .i_flash_page_write_13 (i_flash_page_write_13 )   ,   //flash页写信号 通道13
       .i_flash_page_write_14 (i_flash_page_write_14 )   ,   //flash页写信号 通道14
       .i_flash_page_write_15 (i_flash_page_write_15 )   ,   //flash页写信号 通道15
       .i_flash_page_write_16 (i_flash_page_write_16 )   ,   //flash页写信号 通道16
       .i_flash_page_write_17 (i_flash_page_write_17 )   ,   //flash页写信号 通道17
       .i_flash_page_write_18 (i_flash_page_write_18 )   ,   //flash页写信号 通道18
       .i_flash_page_write_19 (i_flash_page_write_19 )   ,   //flash页写信号 通道19
       .i_flash_page_write_20 (i_flash_page_write_20 )   ,   //flash页写信号 通道20
       .i_flash_page_write_21 (i_flash_page_write_21 )   ,   //flash页写信号 通道21
       .i_flash_page_write_22 (i_flash_page_write_22 )   ,   //flash页写信号 通道22
       .i_flash_page_write_23 (i_flash_page_write_23 )   ,   //flash页写信号 通道23
       .i_flash_page_write_24 (i_flash_page_write_24 )   ,   //flash页写信号 通道24
       .i_flash_page_write_25 (i_flash_page_write_25 )   ,   //flash页写信号 通道25
       .i_flash_page_write_26 (i_flash_page_write_26 )   ,   //flash页写信号 通道26
       .i_flash_page_write_27 (i_flash_page_write_27 )   ,   //flash页写信号 通道27
       .i_flash_page_write_28 (i_flash_page_write_28 )   ,   //flash页写信号 通道28
       .i_flash_page_write_29 (i_flash_page_write_29 )   ,   //flash页写信号 通道29
       .i_flash_page_write_30 (i_flash_page_write_30 )   ,   //flash页写信号 通道30
       .i_flash_page_write_31 (i_flash_page_write_31 )   ,   //flash页写信号 通道31
    //同步后的信号
    .o_sync_flash_page_write_all (sync_flash_page_write_all),
    .o_sync_flash_page_write_0  (sync_flash_page_write_0  ) ,
    .o_sync_flash_page_write_1  (sync_flash_page_write_1  ) ,
    .o_sync_flash_page_write_2  (sync_flash_page_write_2  ) ,
    .o_sync_flash_page_write_3  (sync_flash_page_write_3  ) ,
    .o_sync_flash_page_write_4  (sync_flash_page_write_4  ) ,
    .o_sync_flash_page_write_5  (sync_flash_page_write_5  ) ,
    .o_sync_flash_page_write_6  (sync_flash_page_write_6  ) ,
    .o_sync_flash_page_write_7  (sync_flash_page_write_7  ) ,
    .o_sync_flash_page_write_8  (sync_flash_page_write_8  ) ,
    .o_sync_flash_page_write_9  (sync_flash_page_write_9  ) ,
    .o_sync_flash_page_write_10 (sync_flash_page_write_10 ) ,
    .o_sync_flash_page_write_11 (sync_flash_page_write_11 ) ,
    .o_sync_flash_page_write_12 (sync_flash_page_write_12 ) ,
    .o_sync_flash_page_write_13 (sync_flash_page_write_13 ) ,
    .o_sync_flash_page_write_14 (sync_flash_page_write_14 ) ,
    .o_sync_flash_page_write_15 (sync_flash_page_write_15 ) ,
    .o_sync_flash_page_write_16 (sync_flash_page_write_16 ) ,
    .o_sync_flash_page_write_17 (sync_flash_page_write_17 ) ,
    .o_sync_flash_page_write_18 (sync_flash_page_write_18 ) ,
    .o_sync_flash_page_write_19 (sync_flash_page_write_19 ) ,
    .o_sync_flash_page_write_20 (sync_flash_page_write_20 ) ,
    .o_sync_flash_page_write_21 (sync_flash_page_write_21 ) ,
    .o_sync_flash_page_write_22 (sync_flash_page_write_22 ) ,
    .o_sync_flash_page_write_23 (sync_flash_page_write_23 ) ,
    .o_sync_flash_page_write_24 (sync_flash_page_write_24 ) ,
    .o_sync_flash_page_write_25 (sync_flash_page_write_25 ) ,
    .o_sync_flash_page_write_26 (sync_flash_page_write_26 ) ,
    .o_sync_flash_page_write_27 (sync_flash_page_write_27 ) ,
    .o_sync_flash_page_write_28 (sync_flash_page_write_28 ) ,
    .o_sync_flash_page_write_29 (sync_flash_page_write_29 ) ,
    .o_sync_flash_page_write_30 (sync_flash_page_write_30 ) ,
    .o_sync_flash_page_write_31 (sync_flash_page_write_31 ) ,
    //
    .o_sync_flash_sector_earse (sync_flash_sector_earse ) ,
    .o_sync_flash_read         (sync_flash_read         ) ,
    //
    .o_sync_flash_data_emit_en (o_flash_data_emit_en    ) ,
    .o_sync_flash_write_done   (o_flash_write_done      )

);

//flash写入控制
// flash_write_ctrl u_flash_write_ctrl
// (
//   .i_sys_clk    (i_sys_clk    ),  //系统时钟，频率50MHz
//   .i_sys_rst_n  (i_sys_rst_n  ),  //复位信号,低电平有效
//   //通道0 写入使能
//   .i_flash_page_write_0   (sync_flash_page_write_0)    , 
//   //通道1
//   .i_flash_page_write_1   (sync_flash_page_write_1)    , 
//   //通道2
//   .i_flash_page_write_2   (sync_flash_page_write_2)    , 
//   //通道3
//   .i_flash_page_write_3   (sync_flash_page_write_3)    , 
//   //写入数据 跟随写入使能信号变化
//   .i_flash_write_data     (i_flash_write_data     )    ,
//   //    //写入完成后，给上位机应答
//   .o_flash_write_done     (flash_write_done       )    ,
//   //读取flash的使能信号
//   .o_flash_fifo_read      (flash_fifo_read        ),
//   .i_write_flash_ack   (write_flash_ack),
//   //读取的数据
//   .o_flash_fifo_read_en   (flash_fifo_read_en),
//   .i_flash_fifo_data      (o_flash_fifo_data),

//   //spi_flash接口
//   .i_flash_miso           (i_flash_miso     ) ,   //读出
//   .o_flash_sck            (write_flash_sck  ) ,   //串行
//   .o_flash_cs_n           (write_flash_cs_n ) ,   //片选
//   .o_flash_mosi           (write_flash_mosi )     //主输出

// );
wire [7:0] write_flash_ram_data ;
//flash写入控制
flash_write_ctrl u_flash_write_ctrl
(
  .i_sys_clk    (i_sys_clk    ),  //系统时钟，频率50MHz
  .i_sys_rst_n  (i_sys_rst_n  ),  //复位信号,低电平有效
  //通道0 写入使能
//   .i_flash_page_write_0   (sync_flash_page_write_0)    , 
//   .i_flash_page_write_1   (sync_flash_page_write_1)    , 
//   .i_flash_page_write_2   (sync_flash_page_write_2)    , 
//   .i_flash_page_write_3   (sync_flash_page_write_3)    , 
//   .i_flash_page_write_4   (sync_flash_page_write_4)    , 
//   .i_flash_page_write_5   (sync_flash_page_write_5)    , 
//   .i_flash_page_write_6   (sync_flash_page_write_6)    , 
//   .i_flash_page_write_7   (sync_flash_page_write_7)    , 
      .i_flash_page_write_all (sync_flash_page_write_all),
     .i_flash_page_write_0   (sync_flash_page_write_0  ) ,   //flash页写信号 通道0
     .i_flash_page_write_1   (sync_flash_page_write_1  ) ,   //flash页写信号 通道1
     .i_flash_page_write_2   (sync_flash_page_write_2  ) ,   //flash页写信号 通道2
     .i_flash_page_write_3   (sync_flash_page_write_3  ) ,   //flash页写信号 通道3
     .i_flash_page_write_4   (sync_flash_page_write_4  ) ,   //flash页写信号 通道4
     .i_flash_page_write_5   (sync_flash_page_write_5  ) ,   //flash页写信号 通道5
     .i_flash_page_write_6   (sync_flash_page_write_6  ) ,   //flash页写信号 通道6
     .i_flash_page_write_7   (sync_flash_page_write_7  ) ,   //flash页写信号 通道7
     .i_flash_page_write_8   (sync_flash_page_write_8  ) ,   //flash页写信号 通道8
     .i_flash_page_write_9   (sync_flash_page_write_9  ) ,   //flash页写信号 通道9
     .i_flash_page_write_10  (sync_flash_page_write_10 )  ,   //flash页写信号 通道10
     .i_flash_page_write_11  (sync_flash_page_write_11 )  ,   //flash页写信号 通道11
     .i_flash_page_write_12  (sync_flash_page_write_12 )  ,   //flash页写信号 通道12
     .i_flash_page_write_13  (sync_flash_page_write_13 )  ,   //flash页写信号 通道13
     .i_flash_page_write_14  (sync_flash_page_write_14 )  ,   //flash页写信号 通道14
     .i_flash_page_write_15  (sync_flash_page_write_15 )  ,   //flash页写信号 通道15
     .i_flash_page_write_16  (sync_flash_page_write_16 )  ,   //flash页写信号 通道16
     .i_flash_page_write_17  (sync_flash_page_write_17 )  ,   //flash页写信号 通道17
     .i_flash_page_write_18  (sync_flash_page_write_18 )  ,   //flash页写信号 通道18
     .i_flash_page_write_19  (sync_flash_page_write_19 )  ,   //flash页写信号 通道19
     .i_flash_page_write_20  (sync_flash_page_write_20 )  ,   //flash页写信号 通道20
     .i_flash_page_write_21  (sync_flash_page_write_21 )  ,   //flash页写信号 通道21
     .i_flash_page_write_22  (sync_flash_page_write_22 )  ,   //flash页写信号 通道22
     .i_flash_page_write_23  (sync_flash_page_write_23 )  ,   //flash页写信号 通道23
     .i_flash_page_write_24  (sync_flash_page_write_24 )  ,   //flash页写信号 通道24
     .i_flash_page_write_25  (sync_flash_page_write_25 )  ,   //flash页写信号 通道25
     .i_flash_page_write_26  (sync_flash_page_write_26 )  ,   //flash页写信号 通道26
     .i_flash_page_write_27  (sync_flash_page_write_27 )  ,   //flash页写信号 通道27
     .i_flash_page_write_28  (sync_flash_page_write_28 )  ,   //flash页写信号 通道28
     .i_flash_page_write_29  (sync_flash_page_write_29 )  ,   //flash页写信号 通道29
     .i_flash_page_write_30  (sync_flash_page_write_30 )  ,   //flash页写信号 通道30
     .i_flash_page_write_31  (sync_flash_page_write_31 )  ,   //flash页写信号 通道31
         //需要擦除和写入的地址
     .i_sector_addr         (   i_sector_addr),

       //写入数据 跟随写入使能信号变化
       .i_flash_write_data     (i_flash_write_data     )    ,
       //    //写入完成后，给上位机应答
       .o_flash_write_done     (flash_write_done       )    ,
     
     
       //读取flash的使能信号
       .o_flash_fifo_read      (flash_fifo_read        ),  //读取flash的数据，写入缓存的ram中,每次读取256_Byte ，全部读出到ram
       .i_write_flash_ack      (write_flash_ack),   //读取模块读取信号完成 
         //读取的数据    此时的读ram信号从flash_pp_ctrl中产生
        .o_flash_ram_read_en_all (flash_ram_read_en_all) ,
        .i_flash_ram_data_all    (flash_ram_data_all) ,
         //此处需要更改为写入ram中     //更新ram的写入信号
        .o_flash_ram_write_en (update_ram_write_en)  ,
        .update_write_ram_addr(update_write_ram_addr)  , //需要更新的地址
        .o_flash_ram_data     (update_ram_data)  ,
       //spi_flash接口
       .i_flash_miso           (i_flash_miso     ) ,   //读出
       .o_flash_sck            (write_flash_sck  ) ,   //串行
       .o_flash_cs_n           (write_flash_cs_n ) ,   //片选
       .o_flash_mosi           (write_flash_mosi )     //主输出

);


flash_read_ctrl  flash_read_ctrl_inst
(
    .sys_clk               (i_sys_clk    )  ,  //系统时钟，频率50MHz
    .sys_rst_n             (i_sys_rst_n  )  ,  //复位信号,低电平有效
    .gmii_rx_clk           (i_gmii_rx_clk)  ,  //读fifo时钟
    //     
    .key                   (sync_flash_read   )  ,  //开始读取flash信号，并在读取之前清零fifo数据
    .flash_fifo_read       (flash_fifo_read   )   , //写模块的开始读取flash信号
    //需要读取的地址
     .i_sector_addr         (   i_sector_addr),   
    //读完完成后，通知网口发射
    .flash_read_done       (flash_data_emit_en )  ,
    //写模块读完成后，通知其写入
    .write_flash_ack       (write_flash_ack    ),
    //写模块的读取信号
    .i_flash_ram_read_en_all (flash_ram_read_en_all),
    .o_flash_ram_data_all    (flash_ram_data_all),
      //此处需要更改为写入ram中     //更新ram的写入信号
    .o_flash_ram_write_en (update_ram_write_en)    ,
    .update_write_ram_addr(update_write_ram_addr)  , //需要更新的地址
    .i_update_ram_data    (update_ram_data)        ,   
    //网口读取信号 
    .i_flash_fifo_read_en  (i_flash_fifo_read_en ),
    .o_flash_fifo_data     (o_flash_fifo_data    ),
    //  //flash接口
    .miso       (i_flash_miso ),  //读出flash数据
    .sck        (read_sck     ),  //片选信号
    .cs_n       (read_cs_n    ),  //串行时钟
    .mosi       (read_mosi    ),  //主输出从输入数据
    .tx_flag    (    ),  //输出数据标志信号
    .tx_data    (    )   //输出数据

);
//
assign  o_flash_cs_n  = write_flash_cs_n &  read_cs_n ;  //低电平有效，所以用& 逻辑，只要有一个为低，就为低，如果用 || ，一个为高就全为高，无法选中cs
assign  o_flash_sck   = write_flash_sck  || read_sck  ;
assign  o_flash_mosi  = write_flash_mosi || read_mosi ; 
endmodule