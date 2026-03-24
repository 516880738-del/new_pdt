`timescale 1 ns/1 ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: adc_short_val_back  
* @Module Name:	adc_short_val_back
* @Description:	存储短接的ad值，用于温漂的校准
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
*********************************************************************/
module adc_short_val_back
(
  input   wire         i_sys_clk      ,
  input   wire         i_sys_rst_n    ,
//短接ad指令 上位机发送 
  input   wire         i_short_cmd    ,
//短接ad指令 上位机发送 直接发送短接的ad
  input   wire         i_short_sample_cmd    ,  
//短接4路通道的数据  输出给packed_decode控制短接与释放
  output  reg          o_brige_short  ,
  output  reg          o_brige_open   , 
 //********************需要存储的数据和写入flash使能信号 
 //需要存储的数据  
  input   wire [31:0]  i_ad_short_00  ,  //通道 0 的短接ad值
  input   wire [31:0]  i_ad_short_01  ,  //通道 0 的短接ad值
  input   wire [31:0]  i_ad_short_02  ,  //通道 0 的短接ad值
  input   wire [31:0]  i_ad_short_03  ,  //通道 0 的短接ad值
 //与flash_ctrl的接口信号 写flash接口信号
   //写入之前，需要先擦除，这个信号由packed_decode产生
   //写入信号由本模块产生 需要连续写入两次，4路ad信号，因为一次写入flash是64位（8Byte）,所以将24位AD扩展为32位，分两次写入
  output  reg          o_write_ad_short_en_all , //所有写入信号都产生，为的是开始写入时清零计数器
  output  reg          o_write_ad_short_00 ,
  output  reg          o_write_ad_short_01 ,

  output  reg [63:0]   o_write_ad_data     ,
  //存储完成信号
  //通道存储完成
  input   wire         i_write_done  ,
  //全部写入完成  //通知上位机来读取，连接packet_code模块的接口 相当于应答信号
  output  reg          o_write_done_all  ,
 // //通知上位机来读取，连接packet_code模块的接口 相当于应答信号  //在2.4ms时发射
  output  reg          o_send_shaort_ad

);

//**************************************************************//
//*************************常量参数和内部信号定义*****************//
//**************************************************************//
//解码状态值定义




//流程描述
//1,上位机发送短接校准指令；
//2,FPGA短接4路模拟开关；
//3,延迟200ms，
//4开始存储短接的ad值,开始存储前两路ad；需要连续写入两次，4路ad信号，因为一次写入flash是64位（8Byte）,所以将24位AD扩展为32位，分两次写入
//5存储短接的前两位ad值完成；
//6开始存储短接的ad值,开始存储后两路ad；需要连续写入两次，4路ad信号，因为一次写入flash是64位（8Byte）,所以将24位AD扩展为32位，分两次写入
//7存储短接的前两位ad值完成；
//8,存储完成后，通知上位机，并释放短接的模拟开关；释放时，需要回退到上一次的桥路类型


parameter  idle                 = 11'b000_0000_0001 ;
parameter  short_circuit        = 11'b000_0000_0010 ;
parameter  wait_cnt             = 11'b000_0000_0100 ;
parameter  write_flash_en_00    = 11'b000_0000_1000 ;
parameter  write_flash_over_00  = 11'b000_0001_0000 ;
parameter  wait_cnt_write       = 11'b000_0010_0000 ;
parameter  write_flash_en_01    = 11'b000_0100_0000 ;
parameter  write_flash_over_01  = 11'b000_1000_0000 ;
parameter  wait_cnt_short       = 11'b001_0000_0000 ; //短接4.8ms,直接发送短接的ad数据
parameter  write_over           = 11'b010_0000_0000 ;
parameter  short_over           = 11'b100_0000_0000 ;

//reg define 
reg [10:0 ] state    ;
reg [30:0] cnt_time ;
reg [30:0] cnt_short_time ;
reg [30:0] cnt_time_write ;
//wire define


//*********************************************************************//
//*****************************主程序 *********************************//
//*********************************************************************//

always @(posedge i_sys_clk or negedge i_sys_rst_n)
      if(!i_sys_rst_n)
         state <= idle ;
      else 
          case (state) 
                        idle          :
                                        if(i_short_cmd)
                                          state <= short_circuit ;
                                        else if(i_short_sample_cmd)
                                          state <= wait_cnt_short ;
                                        else 
                                          state <= idle ;
                        short_circuit :  state <= wait_cnt ; 
                        wait_cnt      :
                                         if(cnt_time == 31'd600_000)
                                            state <= write_flash_en_00 ;
                                         else 
                                            state <= wait_cnt ;
                       write_flash_en_00     : state <= write_flash_over_00 ;
                       write_flash_over_00   :  
                                              if(i_write_done) 
                                                state <= wait_cnt_write ;
                                              else
                                               state <= write_flash_over_00 ;
                        wait_cnt_write      : //至少需要5ms写入完成
                                         if(cnt_time_write == 31'd5_000_000) // 8ns 8ns *5_000_000 = 40_000_000ns   40ms
                                            state <= write_flash_en_01 ;
                                         else 
                                            state <= wait_cnt_write ;

                        write_flash_en_01    : state <= write_flash_over_01 ;
                        write_flash_over_01  :  
                                              if(i_write_done) 
                                                state <= write_over ;   
                                              else
                                                state <= write_flash_over_01 ;                                       
                        //短接4.8ms,在此期间发送短接的ad数据
                        wait_cnt_short : 
                                         if(cnt_short_time == 31'd600_000)
                                            state <= short_over ;
                                         else 
                                            state <= wait_cnt_short ;               
                        write_over    :   state <= idle ;
                        short_over    :   state <= idle ;
          endcase

//写入flash的数据的使能信号
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
        begin
            o_write_ad_short_00 <=  1'b0 ;
            o_write_ad_short_01 <=  1'b0 ;
        end
        else  if(state == write_flash_en_00)
                  o_write_ad_short_00 <=  1'b1 ;
        else  if(state == write_flash_en_01)
                  o_write_ad_short_01 <=  1'b1 ;
        else
        begin
            o_write_ad_short_00 <=  1'b0 ;
            o_write_ad_short_01 <=  1'b0 ;
        end

always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
        begin
            o_write_ad_short_en_all <=  1'b0 ;
        end
        else  if(state == write_flash_en_00)
                  o_write_ad_short_en_all <=  1'b1 ;
        else  if(state == write_flash_en_01)
                  o_write_ad_short_en_all <=  1'b1 ;
        else
        begin
            o_write_ad_short_en_all <=  1'b0 ;
        end



// //写入flash的数据，根据write_ad_short切换
// always @(posedge i_sys_clk or negedge i_sys_rst_n )
//         if(!i_sys_rst_n)
//              o_write_ad_data <= 64'd1 ;
//         else  if(o_write_ad_short_00)
//              o_write_ad_data <= {i_ad_short_00,i_ad_short_01} ;
//         else  if(o_write_ad_short_01)
//              o_write_ad_data <= {i_ad_short_02,i_ad_short_03} ; 

always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
             o_write_ad_data <= 64'd1 ;
        else  if(o_write_ad_short_00)
             o_write_ad_data <= {i_ad_short_01,i_ad_short_00} ;
        else  if(o_write_ad_short_01)
             o_write_ad_data <= {i_ad_short_03,i_ad_short_02} ; 

 
//延迟4.8msms,既短接4.8ms cnt_time  8ns *600_000 = 48_00_000   4.8ms
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
            cnt_time <=  31'd0 ;
        // else  if(wait_cnt ==  11'd6000)
        else  if(cnt_time ==  31'd600_000)
                cnt_time <=  31'd0 ;
        else if(state == wait_cnt)
                cnt_time <= cnt_time +  1'b1 ;

//延迟4.8msms,既短接4.8ms cnt_time  8ns *600_000 = 48_00_000   4.8ms  //短接4.8ms,在此期间发送短接的ad数据
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
            cnt_short_time <=  31'd0 ;
        // else  if(wait_cnt ==  11'd6000)
        else  if(cnt_short_time ==  31'd600_000)
                cnt_short_time <=  31'd0 ;
        else if(state == wait_cnt_short)
                cnt_short_time <= cnt_short_time +  1'b1 ;

//延迟等待写完
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
            cnt_time_write <=  31'd0 ;
        else  if(cnt_time_write == 31'd50_000_000)
                cnt_time_write <=  31'd0 ;
        else if(state == wait_cnt_write)
                cnt_time_write <=cnt_time_write +  1'b1 ;

////全部写入完成 o_write_done_all   //通知上位机来读取，连接packet_code模块的接口 相当于应答信号,
always @(posedge i_sys_clk or  negedge i_sys_rst_n )
        if(!i_sys_rst_n)
        begin
            o_write_done_all <=  1'b0 ;
        end
        else  if(state == write_over)
                  o_write_done_all <=  1'b1 ;
        else
        begin 
            o_write_done_all <=  1'b0 ;
        end


////全部写入完成 o_write_done_all   //连接packet_code模块的接口 ,这个信号是直接发送短接数据
always @(posedge i_sys_clk or  negedge i_sys_rst_n )
        if(!i_sys_rst_n)
        begin
            o_send_shaort_ad <=  1'b0 ;
        end
        else  if(cnt_short_time ==  31'd300_000) //在2.4ms时发射
            o_send_shaort_ad <=  1'b1 ;
        else
        begin 
            o_send_shaort_ad <=  1'b0 ;
        end


////短接4路通道的数据  输出给packed_decode控制短接与释放
//o_brige_short
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
            o_brige_short <=  1'b0 ;
        else  if(i_short_cmd || i_short_sample_cmd )
                  o_brige_short <=  1'b1 ;
        else  if(o_write_done_all ||(state ==short_over) )
            o_brige_short <=  1'b0 ;

//o_brige_open
always @(posedge i_sys_clk or negedge i_sys_rst_n )
        if(!i_sys_rst_n)
            o_brige_open <=  1'b0 ;
        else  if(state == write_over)
            o_brige_open <=  1'b1 ;
        else
            o_brige_open <=  1'b0 ;


endmodule