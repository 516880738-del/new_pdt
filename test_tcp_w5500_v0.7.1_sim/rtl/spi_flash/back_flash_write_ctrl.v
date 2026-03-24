`timescale  1ns/1ns
////////////////////////////////////////////////////////////////////////
// Author        : EmbedFire
// Create Date   : 
// Module Name   : flash_write_ctrl
// Project Name  : 
// Target Devices: 
// Tool Versions : 
// Description   : flash页写模块
//// 
//flash 写入流程
//写信号有效后，4个写有效信号
// 1 ，先整体读取需要写入的数据，然后保存起来
// 2 ，更新保存起来的数据
// 3 ，擦除块
// 2 ，写入更新后的数据
// Revision      : V1.0
// Additional Comments:
//1,修改flash_data的移动顺序
////////////////////////
module back_flash_write_ctrl
(
    input   wire            i_sys_clk     ,   //系统时钟，频率50MHz
    input   wire            i_sys_rst_n   ,   //复位信号,低电平有效
    //写信号和写数据
   //  input   wire            i_flash_page_write_0    ,   //flash页写信号 通道0
   //  input   wire            i_flash_page_write_1    ,   //flash页写信号 通道1
   //  input   wire            i_flash_page_write_2    ,   //flash页写信号 通道2
   //  input   wire            i_flash_page_write_3    ,   //flash页写信号 通道3
      input  wire   i_flash_page_write_0   ,   //flash页写信号 通道0
      input  wire   i_flash_page_write_1   ,   //flash页写信号 通道1
      input  wire   i_flash_page_write_2   ,   //flash页写信号 通道2
      input  wire   i_flash_page_write_3   ,   //flash页写信号 通道3
      input  wire   i_flash_page_write_4   ,   //flash页写信号 通道4
      input  wire   i_flash_page_write_5   ,   //flash页写信号 通道5
      input  wire   i_flash_page_write_6   ,   //flash页写信号 通道6
      input  wire   i_flash_page_write_7   ,   //flash页写信号 通道7
      input  wire   i_flash_page_write_8   ,   //flash页写信号 通道8
      input  wire   i_flash_page_write_9   ,   //flash页写信号 通道9
      input  wire   i_flash_page_write_10   ,   //flash页写信号 通道10
      input  wire   i_flash_page_write_11   ,   //flash页写信号 通道11
      input  wire   i_flash_page_write_12   ,   //flash页写信号 通道12
      input  wire   i_flash_page_write_13   ,   //flash页写信号 通道13
      input  wire   i_flash_page_write_14   ,   //flash页写信号 通道14
      input  wire   i_flash_page_write_15   ,   //flash页写信号 通道15
      input  wire   i_flash_page_write_16   ,   //flash页写信号 通道16
      input  wire   i_flash_page_write_17   ,   //flash页写信号 通道17
      input  wire   i_flash_page_write_18   ,   //flash页写信号 通道18
      input  wire   i_flash_page_write_19   ,   //flash页写信号 通道19
      input  wire   i_flash_page_write_20   ,   //flash页写信号 通道20
      input  wire   i_flash_page_write_21   ,   //flash页写信号 通道21
      input  wire   i_flash_page_write_22   ,   //flash页写信号 通道22
      input  wire   i_flash_page_write_23   ,   //flash页写信号 通道23
      input  wire   i_flash_page_write_24   ,   //flash页写信号 通道24
      input  wire   i_flash_page_write_25   ,   //flash页写信号 通道25
      input  wire   i_flash_page_write_26   ,   //flash页写信号 通道26
      input  wire   i_flash_page_write_27   ,   //flash页写信号 通道27
      input  wire   i_flash_page_write_28   ,   //flash页写信号 通道28
      input  wire   i_flash_page_write_29   ,   //flash页写信号 通道29
      input  wire   i_flash_page_write_30   ,   //flash页写信号 通道30
      input  wire   i_flash_page_write_31   ,   //flash页写信号 通道31
    //写入的数据
    input   wire [63:0]     i_flash_write_data      ,   //flash页写数据 
    //写入完成后，给上位机应答
    output  wire            o_flash_write_done      , 
    //读取flash的使能信号 
    output  reg             o_flash_fifo_read ,  //读使能
   //读取模块读取信号完成  
    input   wire            i_write_flash_ack ,

    //读取的数据    此处需要更改为写入ram中
    output  reg             o_flash_fifo_read_en ,
    input   wire [7:0]      i_flash_fifo_data  ,
    //此处需要更改为写入ram中
     output  reg             o_flash_ram_write_en ,
     output  reg  [7:0]      o_flash_ram_data ,
    //spi_flash接口
    input   wire            i_flash_miso            ,   //读出flash数据
    output  wire            o_flash_sck             ,   //串行时钟
    output  wire            o_flash_cs_n            ,   //片选信号
    output  wire            o_flash_mosi            ,         //主输出从输入数据
    //
      output reg [10:0]   state 
);

//read_count 
 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//
localparam  idle              = 10'b00_0000_0001 ;  //等待写有效信号
localparam  read_en           = 10'b00_0000_0010 ;  //读使能有效信号
localparam  read_done         = 10'b00_0000_0100 ;  ////读取模块读取信号完成
localparam  write_count       = 10'b00_0000_1000 ;  //重新写入需要更新的ram数据，每次写入8_Byte
localparam  wait_read_time    = 10'b00_0001_0000 ;  //读取等待时间
localparam  update_ram        = 10'b00_0010_0000 ;  
localparam  earse_sector      = 10'b00_0100_0000 ;  //擦除扇区
localparam  wait_earse_time   = 10'b00_1000_0000 ;  //擦除等待时间
localparam  write_update      = 10'b01_0000_0000 ;  //写入更新的数据
localparam  over              = 10'b10_0000_0000 ;           

//延时长度
//localparam wait_time  = 20'd100_00000 ;  //20ms  50MHhz 20ns x 10的6次方 = 2 x10的8次方 = 200ms
   localparam wait_earse_cnt  = 30'd150_000000 ;  //20ms  50MHhz 20ns x 15的6次方 = 2 x10的8次方 = 3000ms
      localparam wait_read_cnt  = 30'd150_00000 ;  //20ms  50MHhz 20ns x 15的5次方 = 2 x10的7次方 = 300ms
 // localparam wait_time  = 20'd100_0 ;  //20ms  仿真用
  localparam  write_num = 8'd8 ; //更新的数据量 更新一个通道
  parameter test1 = 255'h11_22_33_44_55_66_77_88_99_aa_bb_cc_dd_ee_ff_12_13_14_15_16_17_18_19_20_21_22_23_33_25_44_27_28 ;
  parameter test2 = 255'h21_22_23_24_25_26_77_88_99_aa_bb_cc_77_ee_ff_12_34_14_15_16_17_18_19_20_21_22_23_66_25_26_27_28 ;
  parameter test3 = 255'h56_22_33_45_55_67_77_88_99_aa_bb_cc_dd_88_ff_12_13_14_15_16_17_18_19_20_21_22_23_75_25_77_27_28 ;
  parameter test4 = 255'h12_34_56_78_55_66_77_88_99_aa_bb_cc_dd_ee_ff_12_13_14_15_16_17_18_19_20_21_22_23_24_88_26_99_28 ;
//reg define 
// reg [10:0]   state ;
//写入数据切换
reg write_swtich_en_0 ;
reg write_swtich_en_1 ;
reg write_swtich_en_2 ;
reg write_swtich_en_3 ;
reg write_swtich_en_4 ;
reg write_swtich_en_5 ;
reg write_swtich_en_6 ;
reg write_swtich_en_7 ;
reg write_swtich_en_8 ;
reg write_swtich_en_9 ;
reg write_swtich_en_10 ;
reg write_swtich_en_11 ;
reg write_swtich_en_12 ;
reg write_swtich_en_13 ;
reg write_swtich_en_14 ;
reg write_swtich_en_15 ;
reg write_swtich_en_16 ;
reg write_swtich_en_17 ;
reg write_swtich_en_18 ;
reg write_swtich_en_19 ;
reg write_swtich_en_20 ;
reg write_swtich_en_21 ;
reg write_swtich_en_22 ;
reg write_swtich_en_23 ;
reg write_swtich_en_24 ;
reg write_swtich_en_25 ;
reg write_swtich_en_26 ;
reg write_swtich_en_27 ;
reg write_swtich_en_28 ;
reg write_swtich_en_29 ;
reg write_swtich_en_30 ;
reg write_swtich_en_31 ;
//保存读取的数据以及更新数据
reg flash_fifo_read_en_dly ;
// reg [7:0] flash_data [31:0] ;
reg [255:0] flash_data;
reg [255:0] write_flash_data ;
//写入使能
reg write_flash_en ;
//擦除使能
reg earse_flash_en ;
//读信号使能
reg [7:0] write_flash_count ;
//wait_count  等待计数
reg [29:0] wait_count ;

 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//






//状态机：2段状态机
always @(posedge i_sys_clk or negedge i_sys_rst_n)
        if(!i_sys_rst_n)
          state <= idle ;
        else 
          case (state)
               //Idle        //待优化，只需要一个使能
               idle         : if      (i_flash_page_write_0)
                                state <= read_en;
                              else if (i_flash_page_write_1)
                                state <= read_en;
                              else if (i_flash_page_write_2)
                                state <= read_en;
                              else if (i_flash_page_write_3)
                                state <= read_en;
                              else if (i_flash_page_write_4)
                                state <= read_en;
                              else if (i_flash_page_write_5)
                                state <= read_en;
                              else if (i_flash_page_write_6)
                                state <= read_en;
                              else 
                                state <= idle ; 
               //read_flash_en
               read_en      :   state <= read_done ;  
              //read_flash_done
               read_done      :   if(  i_write_flash_ack)   //读取模块读取信号完成   读取flash的数据，写入缓存的ram中,每次读取256_Byte 
                                     state <= write_count ;
                                  else
                                   state <= read_done ;                                               
               //read_back_up
               write_count   :  if(read_flash_count ==read_num)  ////重新写入需要更新的ram数据，每次写入8_Byte
                                 state <= wait_read_time ;
                               else
                                 state <= write_count ;
               //wait_read_time
               wait_read_time : if(wait_count ==wait_earse_cnt) 
                                   state <= update_ram ;
                                else
                                   state <= wait_read_time ;
               //update
               update_ram   :        state <= earse_sector ;  
               //earse_sector
               earse_sector   :   state <= wait_earse_time ;
              //wait_earse_time
               wait_earse_time   : if(wait_count ==wait_earse_cnt) 
                                   state <= write_update ;
                                else
                                   state <= wait_earse_time ;                                     
              //write_update
               write_update   :  state <= over ;
              // over  
               over   :        state <= idle ;

          default : state <= idle ;
          endcase

// //write_swtich_en : 选择输更新的数据使能信号,并保存输入的写有效信号
// always @(posedge i_sys_clk or negedge i_sys_rst_n)
//      if(! i_sys_rst_n)
//      begin
//          write_swtich_en_0 <= 1'b0 ;
//          write_swtich_en_1 <= 1'b0 ;
//          write_swtich_en_2 <= 1'b0 ;
//          write_swtich_en_3 <= 1'b0 ;
//          write_swtich_en_4 <= 1'b0 ;
//          write_swtich_en_5 <= 1'b0 ;
//          write_swtich_en_6 <= 1'b0 ;
//          write_swtich_en_7 <= 1'b0 ;
//          write_swtich_en_8 <= 1'b0 ;
//          write_swtich_en_9 <= 1'b0 ;
//          write_swtich_en_10 <= 1'b0 ;
//          write_swtich_en_11 <= 1'b0 ;
//          write_swtich_en_12 <= 1'b0 ;
//          write_swtich_en_13 <= 1'b0 ;
//          write_swtich_en_14 <= 1'b0 ;
//          write_swtich_en_15 <= 1'b0 ;
//          write_swtich_en_16 <= 1'b0 ;
//          write_swtich_en_17 <= 1'b0 ;
//          write_swtich_en_18 <= 1'b0 ;
//          write_swtich_en_19 <= 1'b0 ;
//          write_swtich_en_20 <= 1'b0 ;
//          write_swtich_en_21 <= 1'b0 ;
//          write_swtich_en_22 <= 1'b0 ;
//          write_swtich_en_23 <= 1'b0 ;
//          write_swtich_en_24 <= 1'b0 ;
//          write_swtich_en_25 <= 1'b0 ;
//          write_swtich_en_26 <= 1'b0 ;
//          write_swtich_en_27 <= 1'b0 ;
//          write_swtich_en_28 <= 1'b0 ;
//          write_swtich_en_29 <= 1'b0 ;
//          write_swtich_en_30 <= 1'b0 ;
//          write_swtich_en_31 <= 1'b0 ;
//      end      
//      else if(i_flash_page_write_0)
//         write_swtich_en_0 <= 1'b1 ;
//      else if(i_flash_page_write_1)
//         write_swtich_en_1<= 1'b1 ;
//      else if(i_flash_page_write_2)
//         write_swtich_en_2 <= 1'b1 ;
//      else if(i_flash_page_write_3)
//         write_swtich_en_3 <= 1'b1 ;
//      else if(i_flash_page_write_4)
//         write_swtich_en_4 <= 1'b1 ;
//      else if(i_flash_page_write_5)
//         write_swtich_en_5<= 1'b1 ;
//      else if(i_flash_page_write_6)
//         write_swtich_en_6 <= 1'b1 ;
//      else if(i_flash_page_write_7)
//         write_swtich_en_7 <= 1'b1 ;  
//              else if(i_flash_page_write_8)
//         write_swtich_en_8 <= 1'b1 ;
//      else if(i_flash_page_write_9)
//         write_swtich_en_9<= 1'b1 ;
//      else if(i_flash_page_write_10)
//         write_swtich_en_10 <= 1'b1 ;
//      else if(i_flash_page_write_11)
//         write_swtich_en_11 <= 1'b1 ;
//      else if(i_flash_page_write_12)
//         write_swtich_en_12 <= 1'b1 ;
//      else if(i_flash_page_write_13)
//         write_swtich_en_13<= 1'b1 ;
//      else if(i_flash_page_write_14)
//         write_swtich_en_14 <= 1'b1 ;
//      else if(i_flash_page_write_15)
//         write_swtich_en_15 <= 1'b1 ; 
//     else if(i_flash_page_write_16)
//         write_swtich_en_16 <= 1'b1 ;
//       else if(i_flash_page_write_17)
//         write_swtich_en_16 <= 1'b1 ;   
//      else if(i_flash_page_write_17)
//         write_swtich_en_18<= 1'b1 ;
//      else if(i_flash_page_write_19)
//         write_swtich_en_19 <= 1'b1 ;
//      else if(i_flash_page_write_20)
//         write_swtich_en_20 <= 1'b1 ;
//      else if(i_flash_page_write_21)
//         write_swtich_en_21 <= 1'b1 ;
//      else if(i_flash_page_write_22)
//         write_swtich_en_22<= 1'b1 ;
//      else if(i_flash_page_write_23)
//         write_swtich_en_23 <= 1'b1 ;
//      else if(i_flash_page_write_24)
//         write_swtich_en_24 <= 1'b1 ; 
//              else if(i_flash_page_write_25)
//         write_swtich_en_25 <= 1'b1 ;
//      else if(i_flash_page_write_26)
//         write_swtich_en_26<= 1'b1 ;
//      else if(i_flash_page_write_27)
//         write_swtich_en_27 <= 1'b1 ;
//      else if(i_flash_page_write_28)
//         write_swtich_en_28 <= 1'b1 ;
//      else if(i_flash_page_write_29)
//         write_swtich_en_29 <= 1'b1 ;
//      else if(i_flash_page_write_30)
//         write_swtich_en_30<= 1'b1 ;
//      else if(i_flash_page_write_31)
//         write_swtich_en_31 <= 1'b1 ;
//      else if(state == over)
//      begin
//         write_swtich_en_0 <= 1'b0 ;
//          write_swtich_en_1 <= 1'b0 ;
//          write_swtich_en_2 <= 1'b0 ;
//          write_swtich_en_3 <= 1'b0 ;
//          write_swtich_en_4 <= 1'b0 ;
//          write_swtich_en_5 <= 1'b0 ;
//          write_swtich_en_6 <= 1'b0 ;
//          write_swtich_en_7 <= 1'b0 ;
//          write_swtich_en_8 <= 1'b0 ;
//          write_swtich_en_9 <= 1'b0 ;
//          write_swtich_en_10 <= 1'b0 ;
//          write_swtich_en_11 <= 1'b0 ;
//          write_swtich_en_12 <= 1'b0 ;
//          write_swtich_en_13 <= 1'b0 ;
//          write_swtich_en_14 <= 1'b0 ;
//          write_swtich_en_15 <= 1'b0 ;
//          write_swtich_en_16 <= 1'b0 ;
//          write_swtich_en_17 <= 1'b0 ;
//          write_swtich_en_18 <= 1'b0 ;
//          write_swtich_en_19 <= 1'b0 ;
//          write_swtich_en_20 <= 1'b0 ;
//          write_swtich_en_21 <= 1'b0 ;
//          write_swtich_en_22 <= 1'b0 ;
//          write_swtich_en_23 <= 1'b0 ;
//          write_swtich_en_24 <= 1'b0 ;
//          write_swtich_en_25 <= 1'b0 ;
//          write_swtich_en_26 <= 1'b0 ;
//          write_swtich_en_27 <= 1'b0 ;
//          write_swtich_en_28 <= 1'b0 ;
//          write_swtich_en_29 <= 1'b0 ;
//          write_swtich_en_30 <= 1'b0 ;
//          write_swtich_en_31 <= 1'b0 ;
//      end

//保存读出的数据 flash_data
//flash_fifo_read_en_dly
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         flash_fifo_read_en_dly <= 1'b0 ;
     end   
     else 
        flash_fifo_read_en_dly <= o_flash_fifo_read_en ;

always @(posedge i_sys_clk or negedge i_sys_rst_n) //位移寄存器
     if(! i_sys_rst_n)
       update_write_ram_addr <= 8'd0 ;
    else if(i_flash_page_write_0)  //更新通道1的地址
       update_write_ram_addr <= 8'd0 ;
    else if(i_flash_page_write_1)  //更新通道1的地址  加8
       update_write_ram_addr <= 8'd8 ;
    else if(i_flash_page_write_2)  //更新通道2的地址  加8
       update_write_ram_addr <= 8'd16 ;
    else if(i_flash_page_write_3)  //更新通道3的地址  加8
       update_write_ram_addr <= 8'd24 ;
     else if(i_flash_page_write_4)  //更新通道4的地址 加8
       update_write_ram_addr <= 8'd32 ;
    else if(i_flash_page_write_5)  //更新通道5的地址  加8
       update_write_ram_addr <= 8'd40 ;
    else if(i_flash_page_write_6)  //更新通道6的地址  加8
       update_write_ram_addr <= 8'd48 ;
    else if(i_flash_page_write_7)  //更新通道7的地址  加8
       update_write_ram_addr <= 8'd56 ;
    else if(i_flash_page_write_8)  //更新通道8的地址  加8
       update_write_ram_addr <= 8'd64 ;
    else if(i_flash_page_write_9)  //更新通道9的地址  加8
       update_write_ram_addr <= 8'd72 ;
    else if(i_flash_page_write_10)  //更新通道10的地址  加8
       update_write_ram_addr <= 8'd80 ;
    else if(i_flash_page_write_11)  //更新通道11的地址  加8
       update_write_ram_addr <= 8'd88 ;
    else if(i_flash_page_write_12)  //更新通道12的地址  加8
       update_write_ram_addr <= 8'd96 ;
    else if(i_flash_page_write_13)  //更新通道13的地址  加8
       update_write_ram_addr <= 8'd104 ;
    else if(i_flash_page_write_14)  //更新通道14的地址  加8
       update_write_ram_addr <= 8'd112 ;
    else if(i_flash_page_write_15)  //更新通道15的地址  加8
       update_write_ram_addr <= 8'd120 ;
    else if(i_flash_page_write_16)  //更新通道16的地址  加8
       update_write_ram_addr <= 8'd128 ;
    else if(i_flash_page_write_17)  //更新通道17的地址  加8
       update_write_ram_addr <= 8'd136 ;
    else if(i_flash_page_write_18)  //更新通道18的地址  加8
       update_write_ram_addr <= 8'd144 ;
    else if(i_flash_page_write_19)  //更新通道19的地址  加8
       update_write_ram_addr <= 8'd152 ;
    else if(i_flash_page_write_20)  //更新通道20的地址  加8
       update_write_ram_addr <= 8'd160 ;
    else if(i_flash_page_write_21)  //更新通道21的地址  加8
       update_write_ram_addr <= 8'd168 ;
    else if(i_flash_page_write_22)  //更新通道22的地址  加8
       update_write_ram_addr <= 8'd176 ;
    else if(i_flash_page_write_23)  //更新通道23的地址  加8
       update_write_ram_addr <= 8'd184 ;
   else if(i_flash_page_write_16)  //更新通道24的地址  加8
       update_write_ram_addr <= 8'd192 ;
    else if(i_flash_page_write_17)  //更新通道25的地址  加8
       update_write_ram_addr <= 8'd200 ;
    else if(i_flash_page_write_18)  //更新通26的地址  加8
       update_write_ram_addr <= 8'd208 ;
    else if(i_flash_page_write_19)  //更新通道27的地址  加8
       update_write_ram_addr <= 8'd216 ;
    else if(i_flash_page_write_20)  //更新通道28的地址  加8
       update_write_ram_addr <= 8'd224 ;
    else if(i_flash_page_write_21)  //更新通道29的地址  加8
       update_write_ram_addr <= 8'd232 ;
    else if(i_flash_page_write_22)  //更新通道30的地址  加8
       update_write_ram_addr <= 8'd240 ;
    else if(i_flash_page_write_23)  //更新通道31的地址  加8
       update_write_ram_addr <= 8'd248 ;
    //开始写入地址自加
     else if( state == write_count)
      update_write_ram_addr <= update_write_ram_addr + 1'b1 ;
//
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         o_flash_ram_write_en <= 1'b0 ;
     end   
     else if(state == write_count)
     begin
           o_flash_ram_write_en <= 1'b1 ;
     end
//

always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         o_flash_ram_data <= 8'd0 ;
     end   
     else 
     case (update_write_ram_addr)
                                     8'd0:   o_flash_ram_data <=  i_flash_write_data [7:0] ;
                                     8'd1:   o_flash_ram_data <=  i_flash_write_data [15:8] ;
                                     8'd2:   o_flash_ram_data <=  i_flash_write_data [23:16] ;
                                     8'd3:   o_flash_ram_data <=  i_flash_write_data [31:24] ;
                                     8'd4:   o_flash_ram_data <=  i_flash_write_data [39:32] ; 
                                     8'd5:   o_flash_ram_data <=  i_flash_write_data [47:40] ;
                                     8'd6:   o_flash_ram_data <=  i_flash_write_data [55:48] ;
                                     8'd7:   o_flash_ram_data <=  i_flash_write_data [63:56] ;
      default: 
     endcase


//更新写入的数据的使能信号 write_flash_en
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         write_flash_en <= 1'b0 ;
     end   
     else if( state == write_update)
        write_flash_en <= 1'b1 ;
     else
         write_flash_en <= 1'b0 ;

//擦除的使能信号 earse_flash_en
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         earse_flash_en <= 1'b0 ;
     end   
     else if( state == earse_sector)
        earse_flash_en <= 1'b1 ;
     else
         earse_flash_en <= 1'b0 ;
//读使能
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         o_flash_fifo_read <= 1'b0 ;
     end   
     else if( state == read_en)
        o_flash_fifo_read <= 1'b1 ;
     else
         o_flash_fifo_read <= 1'b0 ;

// always @(posedge i_sys_clk or negedge i_sys_rst_n)
//      if(! i_sys_rst_n)
//      begin
//          o_flash_fifo_read_en <= 1'b0 ;
//      end   
//      else if( state == write_count)
//         o_flash_fifo_read_en <= 1'b1 ;
//      else
//          o_flash_fifo_read_en <= 1'b0 ;

//写数据计数  write_flash_count       
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         write_flash_count <= 8'd0 ;
     end 
     else if(write_flash_count ==write_num)
          write_flash_count <= 8'd0 ;  
     else if( state == write_count)
        write_flash_count <= write_flash_count + 1'b1 ;


//wait_count 等待计数
always @(posedge i_sys_clk or negedge i_sys_rst_n)
     if(! i_sys_rst_n)
     begin
         wait_count <= 230'd0 ;
     end 
    else if(wait_count ==wait_earse_cnt) 
          wait_count <= 30'd0 ; 
    // else if (wait_count ==wait_read_cnt) 
    //       wait_count <= 30'd0 ; 
     else if( state == wait_read_time || state == wait_earse_time)
        wait_count <= wait_count + 1'b1 ;


//------------- flash_pp_ctrl_inst -------------
flash_pp_ctrl  flash_pp_ctrl_inst
(
    .sys_clk    (i_sys_clk    ),  //系统时钟，频率50MHz
    .sys_rst_n  (i_sys_rst_n  ),  //复位信号,低电平有效
  //写入使能
   .write_flash_en (write_flash_en) ,
   //通道地址切换
  .i_flash_page_write_0   ()    , 
  .i_flash_page_write_1   ()    , 
  .i_flash_page_write_2   ()    , 
  .i_flash_page_write_3   ()    , 
  //写入数据 跟随写入使能信号变化
  .i_flash_write_data     (write_flash_data)   ,
  //    //写入完成后，给上位机应答
  .o_flash_write_done   (flash_write_done )    ,
    // spi接口                           
    .sck        (pp_sck        ),  //片选信号
    .cs_n       (pp_cs_n       ),  //串行时钟
    .mosi       (pp_mosi       )   //主输出从输入数据
);

assign    o_flash_write_done =  flash_write_done ;

//------------- flash_se_ctrl_inst -------------
flash_se_ctrl  flash_se_ctrl_inst
(
    .sys_clk    (i_sys_clk    ),  //系统时钟，频率50MHz
    .sys_rst_n  (i_sys_rst_n  ),  //复位信号,低电平有效
    .key        (earse_flash_en ),  //按键输入信号
    //
    .sck        (se_sck        ),  //片选信号
    .cs_n       (se_cs_n       ),  //串行时钟
    .mosi       (se_mosi       )   //主输出从输入数据
);


//
assign  o_flash_cs_n  = se_cs_n & pp_cs_n ;
assign  o_flash_sck   = se_sck || pp_sck  ;
assign  o_flash_mosi  = se_mosi || pp_mosi ; 

endmodule