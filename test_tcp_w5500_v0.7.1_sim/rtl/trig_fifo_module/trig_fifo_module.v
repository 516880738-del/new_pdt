`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: trig_fifo_data	
* @Module Name:	top_w5500	
* @Description:	缓存触发后的数据,然后再转存到sdram中;
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录...

*********************************************************************/
module trig_fifo_module
(
    //系统信号
    input   wire            sys_clk         ,   //系统时钟
    input   wire            sys_rst_n       ,   //复位信号
    
    //写FIFO 接口
    input   wire            wr_fifo_wr_clk  ,   //写FIFO写时钟（所有通道共用）
    //通道1 的写信号接口
    input   wire            wr_fifo1_wr_req  ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo1_wr_data ,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo1_num     ,   //写fifo中的数据量
    input   wire            wr_fifo1_rst     ,   //写复位信号
    //通道2 的写信号接口
    input   wire            wr_fifo2_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo2_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo2_num    ,   //写fifo中的数据量
    input   wire            wr_fifo2_rst    ,   //写复位信号
    //通道3 的写信号接口
    input   wire            wr_fifo3_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo3_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo3_num    ,   //写fifo中的数据量
    input   wire            wr_fifo3_rst    ,   //写复位信号
    //通道4 的写信号接口
    input   wire            wr_fifo4_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo4_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo4_num    ,   //写fifo中的数据量
    input   wire            wr_fifo4_rst    ,   //写复位信号
    //通道5 的写信号接口
    input   wire            wr_fifo5_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo5_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo5_num    ,   //写fifo中的数据量
    input   wire            wr_fifo5_rst    ,   //写复位信号
    //通道6 的写信号接口
    input   wire            wr_fifo6_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo6_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo6_num    ,   //写fifo中的数据量
    input   wire            wr_fifo6_rst    ,   //写复位信号
    //通道7 的写信号接口
    input   wire            wr_fifo7_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo7_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo7_num    ,   //写fifo中的数据量
    input   wire            wr_fifo7_rst    ,   //写复位信号
    //通道8 的写信号接口
    input   wire            wr_fifo8_wr_req ,   //写FIFO写请求
    input   wire    [15:0]  wr_fifo8_wr_data,   //写FIFO写数据
    output  wire    [9:0]   wr_fifo8_num    ,   //写fifo中的数据量
    input   wire            wr_fifo8_rst    ,   //写复位信号
    
    //读FIFO 接口
    input   wire            rd_fifo_rd_clk  ,   //读FIFO读时钟（所有通道共用）
    //通道1 的读信号接口
    input   wire            rd_fifo1_rd_req  ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo1_rd_data ,   //读FIFO读数据
    //通道2 的读信号接口
    input   wire            rd_fifo2_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo2_rd_data,   //读FIFO读数据
    //通道3 的读信号接口
    input   wire            rd_fifo3_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo3_rd_data,   //读FIFO读数据
    //通道4 的读信号接口
    input   wire            rd_fifo4_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo4_rd_data,   //读FIFO读数据
    //通道5 的读信号接口
    input   wire            rd_fifo5_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo5_rd_data,   //读FIFO读数据
    //通道6 的读信号接口
    input   wire            rd_fifo6_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo6_rd_data,   //读FIFO读数据
    //通道7 的读信号接口
    input   wire            rd_fifo7_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo7_rd_data,   //读FIFO读数据
    //通道8 的读信号接口
    input   wire            rd_fifo8_rd_req ,   //读FIFO读请求
    output  wire    [15:0]  rd_fifo8_rd_data    //读FIFO读数据

);

 
// //------------- wr_fifo1_data -------------
// trig_fifo_data   trig_fifo1_data(
//     //用户接口
//     .wrclk      (wr_fifo1_wr_clk ),  //写时钟
//     .wrreq      (wr_fifo1_wr_req ),  //写请求
//     .data       (wr_fifo1_wr_data),  //写数据
//     //SDRAM接口
//     .rdclk      (rd_fifo1_rd_clk ),  //读时钟
//     .rdreq      (rd_fifo1_rd_req ),  //读请求
//     .q          (rd_fifo1_rd_data),  //读数据

//     .rdusedw    (wr_fifo1_num    ),  //FIFO中的数据量
//     .wrusedw    (                ),
//     .aclr       (wr_fifo1_rst)  //清零信号
//     );

//------------- wr_fifo1_data -------------
trig_fifo_data   trig_fifo1_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo1_wr_req ),  //写请求
    .data       (wr_fifo1_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo1_rd_req ),  //读请求
    .q          (rd_fifo1_rd_data),  //读数据

    .rdusedw    (wr_fifo1_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo1_rst)  //清零信号
    );

//------------- wr_fifo2_data -------------
trig_fifo_data   trig_fifo2_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo2_wr_req ),  //写请求
    .data       (wr_fifo2_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo2_rd_req ),  //读请求
    .q          (rd_fifo2_rd_data),  //读数据

    .rdusedw    (wr_fifo2_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo2_rst)  //清零信号
    );  

//------------- wr_fifo3_data -------------
trig_fifo_data   trig_fifo3_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo3_wr_req ),  //写请求
    .data       (wr_fifo3_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo3_rd_req ),  //读请求
    .q          (rd_fifo3_rd_data),  //读数据

    .rdusedw    (wr_fifo3_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo3_rst)  //清零信号
    );  

//------------- wr_fifo4_data -------------
trig_fifo_data   trig_fifo4_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo4_wr_req ),  //写请求
    .data       (wr_fifo4_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo4_rd_req ),  //读请求
    .q          (rd_fifo4_rd_data),  //读数据

    .rdusedw    (wr_fifo4_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo4_rst)  //清零信号
    );  

//------------- wr_fifo5_data -------------
trig_fifo_data   trig_fifo5_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo5_wr_req ),  //写请求
    .data       (wr_fifo5_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo5_rd_req ),  //读请求
    .q          (rd_fifo5_rd_data),  //读数据

    .rdusedw    (wr_fifo5_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo5_rst)  //清零信号
    );  

//------------- wr_fifo6_data -------------
trig_fifo_data   trig_fifo6_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo6_wr_req ),  //写请求
    .data       (wr_fifo6_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo6_rd_req ),  //读请求
    .q          (rd_fifo6_rd_data),  //读数据

    .rdusedw    (wr_fifo6_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo6_rst)  //清零信号
    );  

//------------- wr_fifo7_data -------------
trig_fifo_data   trig_fifo7_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo7_wr_req ),  //写请求
    .data       (wr_fifo7_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo7_rd_req ),  //读请求
    .q          (rd_fifo7_rd_data),  //读数据

    .rdusedw    (wr_fifo7_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo7_rst)  //清零信号
    );  

//------------- wr_fifo8_data -------------
trig_fifo_data   trig_fifo8_data(
    //用户接口
    .wrclk      (wr_fifo_wr_clk ),  //写时钟（所有通道共用）
    .wrreq      (wr_fifo8_wr_req ),  //写请求
    .data       (wr_fifo8_wr_data),  //写数据
    //SDRAM接口
    .rdclk      (rd_fifo_rd_clk ),  //读时钟（所有通道共用）
    .rdreq      (rd_fifo8_rd_req ),  //读请求
    .q          (rd_fifo8_rd_data),  //读数据

    .rdusedw    (wr_fifo8_num    ),  //FIFO中的数据量
    .wrusedw    (                ),
    .aclr       (wr_fifo8_rst)  //清零信号
    );


endmodule