`timescale  1ns/1ns
////////////////////////////////////////////////////////////////////////
// Author        : EmbedFire
// Create Date   : 2019/03/25
// Module Name   : flash_pp_ctrl
// Project Name  : spi_flash_pp
// Target Devices: Altera EP4CE10F17C8N
// Tool Versions : Quartus 13.0
// Description   : flash页写模块
//
// Revision      : V1.0
// Additional Comments:
// 1,修改NUM_DATA和cnt_byte的计数位为9位
//
// 实验平台: 野火_征途Pro_FPGA开发板
// 公司    : http://www.embedfire.com
// 论坛    : http://www.firebbs.cn
// 淘宝    : https://fire-stm32.taobao.com
////////////////////////////////////////////////////////////////////////

module  flash_pp_ctrl(

    input   wire            sys_clk     ,   //系统时钟，频率50MHz
    input   wire            sys_rst_n   ,   //复位信号,低电平有效
    //写入使能
    input   wire            write_flash_en          ,
       //写入的flash地址
    input   wire  [23:0]   sector_write_addr  ,
    //写入的数据  此数据在flash_read_ctrl的缓存ram中
    output  reg             ram_rd_en ,
    input   wire [7 :0]     i_flash_write_data      ,   //flash页写数据 通道0
    //写入完成后，给上位机应答
    output  reg             o_flash_write_done      ,
    //spi接口
    output  reg             cs_n        ,   //片选信号
    output  reg             sck         ,   //串行时钟
    output  reg             mosi            //主输出从输入数据

);

//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//

//parameter define
parameter   IDLE    =   5'b0_0001 ,   //初始状态
            WR_EN   =   5'b0_0010 ,   //写状态
            DELAY   =   5'b0_0100 ,   //等待状态
            PP      =   5'b0_1000 ,   //页写状态
            OVER    =   5'b1_0000 ;
parameter   WR_EN_INST      =   8'b0000_0110,   //写使能指令  06h
            PP_INST         =   8'b0000_0010;   //页写指令    02h
parameter   SECTOR_ADDR     =   8'b0000_0000,   //扇区地址   //没用
            PAGE_ADDR       =   8'b0000_0100,   //页地址    //没用
            BYTE_ADDR       =   8'b0010_0101;   //字节地址   //没用

parameter   NUM_DATA        =   9'd257      ;   //页写数据个数(0-255)

// // parameter   ADDR              =   24'h3F_FC_00;   //数据写入地址

parameter   ADDR        =   24'h3F_FC_00;   //数据写入地址
//parameter   ADDR          =   24'h00_04_25;   //数据写入地址 仿真用
//reg   define
reg     [8:0]   cnt_byte        ;   //字节计数器
reg     [4:0]   state           ;   //状态机状态
reg     [4:0]   cnt_clk         ;   //系统时钟计数器
reg     [1:0]   cnt_sck         ;   //串行时钟计数器
reg     [2:0]   cnt_bit         ;   //比特计数器
reg     [7:0]   data            ;   //页写入数据
//

//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

//cnt_clk：系统时钟计数器，用以记录单个字节
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_clk  <=  5'd0;
    else    if(state != IDLE)
        cnt_clk  <=  cnt_clk + 1'b1;

//cnt_byte：记录输出字节个数和等待时间
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_byte    <=  9'd0;
    else    if((cnt_clk == 5'd31) && (cnt_byte == NUM_DATA + 9'd9))
        cnt_byte    <=  9'd0;
    else    if(cnt_clk == 5'd31)
        cnt_byte    <=  cnt_byte + 1'b1;

//cnt_sck：串行时钟计数器，用以生成串行时钟
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_sck <=  2'd0;
    else    if((state == WR_EN) && (cnt_byte == 8'd1))
        cnt_sck <=  cnt_sck + 1'b1;
    else    if((state == PP) && (cnt_byte >= 8'd5)
                && (cnt_byte <= NUM_DATA + 9'd9 - 1'b1))
        cnt_sck <=  cnt_sck + 1'b1;

//cs_n：片选信号
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cs_n    <=  1'b1;
    else    if(write_flash_en)
        cs_n    <=  1'b0;
    else    if((cnt_byte == 8'd2) && (cnt_clk == 5'd31) && (state == WR_EN))
        cs_n    <=  1'b1;
    else    if((cnt_byte == 8'd3) && (cnt_clk == 5'd31) && (state == DELAY))
        cs_n    <=  1'b0;
    else    if((cnt_byte == NUM_DATA + 8'd9) && (cnt_clk == 5'd31) && (state == PP))
        cs_n    <=  1'b1;

//sck：输出串行时钟
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        sck <=  1'b0;
    else    if(cnt_sck == 2'd0)
        sck <=  1'b0;
    else    if(cnt_sck == 2'd2)
        sck <=  1'b1;

//cnt_bit：高低位对调，控制mosi输出
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_bit <=  3'd0;
    else    if(cnt_sck == 2'd2)
        cnt_bit <=  cnt_bit + 1'b1;

//data：页写入数据
// always@(posedge sys_clk or  negedge sys_rst_n)
//     if(sys_rst_n == 1'b0)
//         data <=  8'd0;
//     else    if((cnt_clk == 5'd31) && ((cnt_byte >= 8'd9) 
//                 && (cnt_byte < NUM_DATA + 8'd9 - 1'b1)))
//         data <=  data + 1'b1;

reg [7:0]  ram_rd_addr ; //此信号放在flash_read_ctrl里面产生
// always@(posedge sys_clk or  negedge sys_rst_n)
//     if(sys_rst_n == 1'b0)
//     begin
//         data        <=  8'd0;
//         ram_rd_en   <= 1'b0 ;
//         ram_rd_addr <= 8'd0 ;
//     end    
    
//     else  if((cnt_clk == 5'd31) && ((cnt_byte >= 8'd9) && (cnt_byte < NUM_DATA + 8'd9 - 1'b1)))
//     begin
//         data      <= i_flash_write_data; 
//         ram_rd_en   <= 1'b1;
//         ram_rd_addr <= ram_rd_addr + 1'b1 ; ////此信号放在flash_read_ctrl里面产生
//     end
//    else 
//         ram_rd_en   <= 1'b0 ;
            

always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
    begin
        data        <=  8'd0;
        ram_rd_en   <= 1'b0 ;
        ram_rd_addr <= 8'd0 ;
    end    
    
    else  if((cnt_clk == 5'd29) && ((cnt_byte >= 8'd8) && (cnt_byte < NUM_DATA + 8'd9 - 1'b1)))
    begin
        data      <= i_flash_write_data; 
        ram_rd_en   <= 1'b1;
        ram_rd_addr <= ram_rd_addr + 1'b1 ; ////此信号放在flash_read_ctrl里面产生
    end
   else 
   begin
           ram_rd_en   <= 1'b0 ;
           data      <= i_flash_write_data; 
   end
        

//state：两段式状态机第一段，状态跳转
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        state   <=  IDLE;
    else
    case(state)
        IDLE:
        begin
         if     (write_flash_en == 1'b1)
                state   <=  WR_EN;
        else
                state   <=  IDLE;                                              
        end   
        WR_EN:  if((cnt_byte == 8'd2) && (cnt_clk == 5'd31))
                state   <=  DELAY;
        DELAY:  if((cnt_byte == 8'd3) && (cnt_clk == 5'd31))
                state   <=  PP;
        PP:     if((cnt_byte == NUM_DATA + 8'd9) && (cnt_clk == 5'd31))
                // state   <=  IDLE;
                state   <=  OVER;
        OVER :  state   <=  IDLE;        
        default:    state   <=  IDLE;
    endcase

//mosi：两段式状态机第二段，逻辑输出

always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        mosi    <=  1'b0;
    else    if((state == WR_EN) && (cnt_byte== 8'd2))
        mosi    <=  1'b0;
    else    if((state == PP) && (cnt_byte == NUM_DATA + 8'd9))
        mosi    <=  1'b0;
    else    if((state == WR_EN) && (cnt_byte == 8'd1) && (cnt_sck == 5'd0))
        mosi    <=  WR_EN_INST[7 - cnt_bit];  //写使能指令
    else    if((state == PP) && (cnt_byte == 8'd5) && (cnt_sck == 5'd0))
        mosi    <=  PP_INST[7 - cnt_bit];    //页写指令
    else    if((state == PP) && (cnt_byte == 4'd6) && (cnt_sck == 5'd0))
        // mosi    <=  ADDR[23 - cnt_bit];         //扇区地址 sector_write_addr
       mosi    <=  sector_write_addr[23 - cnt_bit];         //扇区地址 sector_write_addr  
    else    if((state == PP) && (cnt_byte == 4'd7) && (cnt_sck == 5'd0))
        // mosi    <=  ADDR[15 - cnt_bit];         //页地址
        mosi    <=  sector_write_addr[15 - cnt_bit];         //页地址
    else    if((state == PP) && (cnt_byte == 4'd8) && (cnt_sck == 5'd0))
        // mosi    <=  ADDR[7 - cnt_bit];          //字节地址
        mosi    <=  sector_write_addr[7 - cnt_bit];          //字节地址
    else    if((state == PP) && ((cnt_byte >= 8'd9)&& (cnt_byte <= NUM_DATA + 8'd9 - 1'b1)) && (cnt_sck == 5'd0))
        mosi    <=  data[7 - cnt_bit];  //页写入数据

//写入完成后，给上位机应答 o_flash_write_done
always@(posedge sys_clk or negedge sys_rst_n)
     if(sys_rst_n == 1'b0)
        o_flash_write_done <= 1'b0 ;
     else if( state == OVER)
        o_flash_write_done <= 1'b1 ;
     else
        o_flash_write_done <= 1'b0 ;
        

endmodule
