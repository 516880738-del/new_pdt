`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: w5500_rx_decoder	
* @Module Name:	w5500_rx_decoder	
* @Description:	W5500以太网芯片接收数据解码模块
*                功能：1. 解码W5500以太网芯片接收数据
// 1，添加根据存储的数据量来确认发送，如果在1和127之间，则说明有数据未发送，则可以继续发送
//2, 根据最新协议修改解包的字节数，主要是高通和低通的字节数有1修改为2；
//3，添加采样状态下，如果5秒没有收到上位机的读取请求，就初始化socket的逻辑
*********************************************************************/
module w5500_rx_decoder (
    input wire        sys_clk,
    input wire        sys_rst_n,
    //输入信号
    input wire [7:0]  w5500_rx_data        ,
    input wire        w5500_rx_data_valid  ,
    input wire        w5500_rx_done        ,
    input wire [6:0]  stored_hammer_count  ,
    input wire        i_init_socket_done   , //复位完成
    input wire        i_scoekt_established , //tcp处于连接状态
     //输出信号
     output   reg [15:0]  rec_source_addr        , //目的设备地址
     output   reg [15:0]  rec_destination_addr   , //源设备地址
     output   reg [15:0]  rec_serial_number      , //帧序号
     output   reg         o_init_socket            , //初始化socket

     //应答型号   
     output   reg     ack_sample_set ,//设置采样参数的应答
        //   output  reg          trig_continuous_sample  ,   
     output   reg     ack_heartbeat ,//ack_heartbeat 心跳包
     output   reg     read_data_req ,////读取数据 获取采样数据 (0x06 → 0x86) 
     output   reg     ack_device_info ,//ack_battery level 获取设备信息，包括电池电量，版本号等信息
     output   reg     ack_stored_hammer_count ,////获取数据计数 (0x07 → 0x87)    
     //实际选择的采样信号
     output  reg          o_start_sample         ,
    //采样参数配置寄存
     output  reg [31:0]  sample_div              , //采样频率
     output  reg [31:0]  sample_num              , //采样点数
     output  reg [31:0]  trig_level              , //触发下限值
     output  reg [7:0 ]  sample_mode             , //采样模式
     output  reg [7:0]   trig_mode                //触发模式
);

//********************************************************************//
//************************* 参数定义 *********************************//
//********************************************************************//
//解码状态值定义,共10种
parameter idle             = 8'b0000_0001 ;  //
parameter data_preamble    = 8'b0000_0010 ;  //数据帧头    0xa55a 2B
parameter head             = 8'b0000_0100 ;   //剩余的帧尾  
parameter data             = 8'b0000_1000 ;  //数据        N
parameter crc              = 8'b0010_0000 ;  //crc         2B + 帧尾
parameter rx_done          = 8'b0100_0000 ;  //
parameter over             = 8'b1000_0000 ;  //

parameter cnt_1s_max = 32'd50_000_000; //计数到1s的最大值   //20ns x 26'd50_000_000= 1s
//********************************************************************//
//************************* 内部信号定义 *****************************//
//********************************************************************//
reg [7:0]  state /* synthesis preserve */;
//
reg [15:0] rec_length ;
reg [7:0]  rec_type ;
reg [7:0] card_status ;
// reg [15:0] rec_serial_number ;
reg [15:0] data_head ;
reg [15:0] protocol_version ;
reg [15:0] crc_reg ;
reg [15:0] data_tail ;
//开始采样信号寄存
reg [7:0] sample_card_status ;
reg [7:0] sample_card_num ;
// //采样参数配置寄存
reg [7:0] start_sample_cmd ;
reg [31:0] config_index ; //配置序号 
reg [8:0] sampple_state ; //动作 0=停止，1=采样
// reg [31:0]  sample_points ; //采样点数
reg [31:0] delay_num  ; //延迟点数
reg [15:0] lowpass_cutoff_hz  ; //低通滤波
reg [15:0] highpass_cutoff_hz ; //高通滤波
//参设设置保存
reg [31:0]  card_id  ;  //采集卡id
reg [7:0]   card_num ; //卡槽号
reg [7:0]   card_type      ; // 通道1类型压
reg [15:0]  unsed          ; // 预留
//
//同步信号的时间戳
reg [63:0] time_stamp ;
//开始指令的时间戳
reg [63:0] sample_time_stamp ;
//计数器
reg [7:0] rx_cnt_rec_preamble ;
reg [7:0] rx_cnt_rec_head ;
reg [15:0] rx_cnt_rec_data ;
reg [7:0] rx_cnt_rec_crc ;
reg [7:0] rx_cnt_rec_over ;
//timeout
reg [15:0]  timeout ;
//采样模式系的计数器
//cnt_sample_time; 采样时间计数器
reg [1:0] reg_o_start_sample ;
reg pos_o_start_sample ;
reg        data_req_flag      ;
reg        en_cnt_sample_time ;  //ns计数器
reg [31:0] cnt_sample_time    ; //秒计数器
reg [3:0 ] cnt_s ;
//非采样模式下的计数器
reg        en_cnt_heartbeat_time ;
reg [31:0] cnt_heartbeat_time    ; //ns计数器
reg [3:0 ] cnt_heartbeat_s ;    //秒计数器
//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

//状态机
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
         begin
            state <= idle ;
         end
         else
         case(state)
             idle :
             begin
                if((rx_cnt_rec_preamble==8'd1)&&w5500_rx_data_valid)
                    state <= data_preamble ;
                else
                    state <= idle ;
             end
             data_preamble :     begin
                if(data_head == 16'ha55a  ) //数据帧头   2B 0xa55a
                    state <= head ;
                else 
                begin
                    state <= idle ;
                end
             end
             head : begin
                if((rx_cnt_rec_head == 8'd10) &&w5500_rx_data_valid) // 剩余的帧尾长度 13 - 2 =11
                    state <= data ;
                else
                    state <= head ;
             end
             data : begin
                if((rx_cnt_rec_data == rec_length - 16'd17-16'd1)&&w5500_rx_data_valid ) //rec_length 是数据长度 减去数据头和数据尾的长度
                    state <= crc ;
                else
                    state <= data ;
             end
             crc : begin
                if((rx_cnt_rec_crc == 8'd3)&&w5500_rx_data_valid) //数据尾 2B
                    state <= rx_done ;
                else
                    state <= crc ;
             end
             rx_done : 
             begin
                   if(w5500_rx_done)
                      state <= over ;
                   else
                      state <= rx_done ;
             end
             over :  state <= idle ; 
                    
             default : state <= idle ;
         endcase

//
//计数器
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
         begin
            rx_cnt_rec_preamble <= 8'd0 ;
            rx_cnt_rec_head <= 8'd0 ;
            rx_cnt_rec_data <= 16'd0 ;
            rx_cnt_rec_crc <= 8'd0 ;
         end
         else
         case(state)
            idle :
            begin
                  if(w5500_rx_data_valid )
                      rx_cnt_rec_preamble <= rx_cnt_rec_preamble + 1'b1 ;  
                  else if(timeout == 16'hffff)  //为了防止接收的数据是不连续或者错误，计数时间到后重置rx_cnt_rec_preamble为0开始重新接收数据
                   rx_cnt_rec_preamble <= 8'd0 ;
            end
            data_preamble :
               begin
                //   if(w5500_rx_data_valid )
                //       rx_cnt_rec_preamble <= rx_cnt_rec_preamble + 1'b1 ;   
                rx_cnt_rec_preamble <= 8'd0 ;          
               end
             head :
             begin
                if(w5500_rx_data_valid )
                    rx_cnt_rec_head <= rx_cnt_rec_head + 1'b1 ;
                else
                    rx_cnt_rec_head <= rx_cnt_rec_head  ;
                    
             end
             data :
             begin
                if(w5500_rx_data_valid )
                     rx_cnt_rec_data <= rx_cnt_rec_data + 1'b1 ;
                else
                    rx_cnt_rec_data <= rx_cnt_rec_data  ;
             end
             crc :
             begin
                if(w5500_rx_data_valid )
                    rx_cnt_rec_crc <= rx_cnt_rec_crc + 1'b1 ;
                else
                    rx_cnt_rec_crc <= rx_cnt_rec_crc  ;
             end            
             over :
             begin
              rx_cnt_rec_preamble <= 8'd0 ;
              rx_cnt_rec_head <= 8'd0 ;
              rx_cnt_rec_data <= 16'd0 ;
              rx_cnt_rec_crc <= 8'd0 ;
             end
             default : begin
                rx_cnt_rec_preamble <= 8'd0 ;
                rx_cnt_rec_head <= 8'd0 ;
                rx_cnt_rec_data <= 16'd0 ;
                rx_cnt_rec_crc <= 8'd0 ;
            end
         endcase


//接收数据
//需要保存的数据 用于判断
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
         begin
            rec_length           <= 15'd0 ;
            rec_source_addr      <= 15'd0 ;
            rec_destination_addr <= 15'd0 ;
            rec_type             <= 8'd0  ;
            rec_serial_number    <= 15'd0 ;
            data_head            <= 15'd0 ;
            protocol_version     <= 15'd0 ;
            crc_reg              <= 15'd0 ;
            data_tail            <= 15'd0 ;
         end
         else if(state == idle)  
         begin    
         case(rx_cnt_rec_preamble) 
                8'd0 :  if(w5500_rx_data_valid)   data_head [7:0 ]   <= w5500_rx_data ;                                        
                8'd1 :  if(w5500_rx_data_valid)   data_head [15:8]   <= w5500_rx_data ;                                           
         endcase
         end
        else if(state == head)  
        begin
         case(rx_cnt_rec_head)
             8'd0 : if(w5500_rx_data_valid)  begin rec_length           [7:0 ] <= w5500_rx_data ; end              
             8'd1 : if(w5500_rx_data_valid)  begin rec_length           [15:8] <= w5500_rx_data ; end                                 
             8'd2 : if(w5500_rx_data_valid)  begin rec_source_addr      [7:0 ] <= w5500_rx_data ; end
             8'd3 : if(w5500_rx_data_valid)  begin rec_source_addr      [15:8] <= w5500_rx_data ; end           
             8'd4 : if(w5500_rx_data_valid)  begin rec_destination_addr [7:0 ] <= w5500_rx_data ; end                               
             8'd5 : if(w5500_rx_data_valid)  begin rec_destination_addr [15:8] <= w5500_rx_data ; end                                       
             8'd6 : if(w5500_rx_data_valid)  begin protocol_version     [7:0 ] <= w5500_rx_data ; end                                       
             8'd7 : if(w5500_rx_data_valid)  begin protocol_version     [15:8] <= w5500_rx_data ; end                                     
             8'd8 : if(w5500_rx_data_valid)  begin rec_serial_number    [7:0 ] <= w5500_rx_data ; end                                     
             8'd9 : if(w5500_rx_data_valid)  begin rec_serial_number    [15:8] <= w5500_rx_data ; end                
             8'd10: if(w5500_rx_data_valid)  begin rec_type                    <= w5500_rx_data ; end 
         endcase 
        end                   
        else if(state == crc)  
        begin
         case(rx_cnt_rec_crc)
             8'd0 : if(w5500_rx_data_valid)  begin crc_reg           [7:0 ] <= w5500_rx_data ; end  //crc             
             8'd1 : if(w5500_rx_data_valid)  begin crc_reg           [15:8] <= w5500_rx_data ; end  // crc                               
             8'd2 : if(w5500_rx_data_valid)  begin data_tail      [7:0 ] <= w5500_rx_data ; end // 帧尾 5a
             8'd3 : if(w5500_rx_data_valid)  begin data_tail      [15:8] <= w5500_rx_data ; end // 帧尾 a5          
         endcase 
        end 
         
        
                //               
//rec_type：根据帧类型判断帧的长度 ,保存参数
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
        begin
           //通道一的参数寄存
           card_type  <= 8'h05    ; // 通道1类型
           unsed      <= 16'd50   ; // 预留
          //同步信号的时间戳
           time_stamp          <= 64'h5a5a5a5a ;
           //开始指令的时间戳
           sample_time_stamp   <= 64'd0;
           card_status  <= 8'd0 ; 
           sample_div   <= 32'd0;
           sample_num    <= 32'd1024;
           //
           trig_level         <=  32'd50 ; //触发下限值
           delay_num          <= 32'd0;
           sampple_state      <= 8'd0 ; 
           lowpass_cutoff_hz  <= 16'd0 ;
           highpass_cutoff_hz <= 16'd0 ;
        end
         else if(rec_type==8'h05)////设置采样参数
         begin 
               case(rx_cnt_rec_data) ////如果帧尾和crc正确，则更新数据，但是前提是得先保存数据
                              //采样参数  23Byte
                              //配置序号
                               16'd0 :  config_index [7:0]    <=  w5500_rx_data ;  //配置序号 
                               16'd1 :  config_index [15:8]   <=  w5500_rx_data ;  //配置序号 
                               16'd2 :  config_index [23:16]  <=  w5500_rx_data ;  //配置序号 
                               16'd3 :  config_index [31:24]  <=  w5500_rx_data ;  //配置序号
                              //  0=停止，1=采样
                               16'd4 :  sampple_state         <=  w5500_rx_data ;  // 
                              //  采样点数                                                                                            
                               16'd5 :  sample_num [7:0 ]     <=  w5500_rx_data ;  //采样点数                                                                    
                               16'd6 :  sample_num [15:8]     <=  w5500_rx_data ;  //采样点数
                               16'd7 :  sample_num [23:16]    <=  w5500_rx_data ;  //采样点数                                                                    
                               16'd8 :  sample_num [31:24]    <=  w5500_rx_data ;  //采样点数   
                               // 采样间隔                                                                          
                               16'd9 :   sample_div [7:0 ]    <=  w5500_rx_data ;  
                               16'd10 :  sample_div [15:8]    <=  w5500_rx_data ;  
                               16'd11 :  sample_div [23:16]   <=  w5500_rx_data ;  
                               16'd12 :  sample_div [31:24]   <=  w5500_rx_data ;  
                               //延时点数 
                               16'd13 :  delay_num  [7:0 ]    <=  w5500_rx_data ;                
                               16'd14 :  delay_num  [15:8 ]   <=  w5500_rx_data ;  
                               16'd15 :  delay_num  [23:16]   <=  w5500_rx_data ;  
                               16'd16 :  delay_num  [31:24]   <=  w5500_rx_data ;  
                               //低通滤波
                               16'd17 :  lowpass_cutoff_hz [7:0 ]     <=  w5500_rx_data ;  
                               16'd18 :  lowpass_cutoff_hz [15:8 ]    <=  w5500_rx_data ;  
                               //高通滤波
                               16'd19 :  highpass_cutoff_hz [7:0 ]    <=  w5500_rx_data ; 
                               16'd20 :  highpass_cutoff_hz [15:8 ]   <=  w5500_rx_data ;   
                               // 触发等级 
                               16'd21 :  trig_level [7:0 ]    <=  w5500_rx_data ;                
                               16'd22 :  trig_level [15:8 ]   <=  w5500_rx_data ;  
                               16'd23 :  trig_level [23:16]   <=  w5500_rx_data ;  
                               16'd24 :  trig_level [31:24]   <=  w5500_rx_data ;                                                         
                endcase
         end
         //如果帧尾和crc正确，则更新数据，但是前提是得先保存数据
         else if(rec_type==8'h09)//获取采样数据
         begin
               case(rx_cnt_rec_data)
                               16'd0 : start_sample_cmd     <=  w5500_rx_data ; //采样开始和停止 1:开始 0:停止 
                endcase
         end

 //timeout
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    timeout <= 16'd0 ;
  else if (state == idle)
    timeout <= timeout + 1'b1 ;
  else
    timeout <= 16'd0 ;
end 

//心跳包 ，应答时和采样参数包一样的应答 ack_heartbeat   心跳包 (0x01 → 0x81)
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    ack_heartbeat <= 1'b0 ;
  else if (rec_type==8'h01 && (state == over))
    ack_heartbeat <= 1'b1 ;
  else
    ack_heartbeat <= 1'b0 ;
end 

//获取设备信息 (0x02 → 0x82) ck_device_info ,//ack_battery level 获取设备信息，包括电池电量，版本号等信息
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    ack_device_info <= 1'b0 ;
  else if (rec_type==8'h02 && (state == over))
    ack_device_info <= 1'b1 ;
  else
    ack_device_info <= 1'b0 ;
end 

//获取设备编号 (0x03 → 0x83)

//设置设备编号 (0x04 → 0x84)


//应答采样参数   设置采样参数 (0x05 → 0x85)
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    ack_sample_set <= 1'b0 ;
  else if (rec_type==8'h05 && (state == over))
    ack_sample_set <= 1'b1 ;
  else
    ack_sample_set <= 1'b0 ;
end

//读取数据 获取采样数据 (0x06 → 0x86)
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    read_data_req <= 1'b0 ;
 // else if (rec_type==8'h06 && (state == over)) //
  //else if(i_send_data_en &&(stored_hammer_count <=7'd126)&&(stored_hammer_count >=7'd1)) //开始采样   当前已经有数据时，可以发送，
  else if (rec_type==8'h06 && (state == over)&&(stored_hammer_count <=7'd127)&&(stored_hammer_count >=7'd1)) 
    read_data_req <= 1'b1 ;
  else
    read_data_req <= 1'b0 ;
end 

//这个数据请求用于验证上位机是否异常中断
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    data_req_flag <= 1'b0 ;
  else if (rec_type==8'h06 && (state == over)) 
    data_req_flag <= 1'b1 ;
  else
    data_req_flag <= 1'b0 ;
end 

//获取数据计数 (0x07 → 0x87)
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    ack_stored_hammer_count <= 1'b0 ;
  else if (rec_type==8'h07 && (state == over))
    ack_stored_hammer_count <= 1'b1 ;
  else
    ack_stored_hammer_count <= 1'b0 ;
end



//开始采样 0: 停止采样，清空缓存  1: 开始采样，按参数配置等待触发
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    o_start_sample <= 1'b0 ;
  else if (rec_type==8'h05 && (sampple_state == 8'h01))//一个脉冲
    o_start_sample <= 1'b1 ;
  else if (rec_type==8'h05 && (sampple_state == 8'h00))
    o_start_sample <= 1'b0 ;
end 


//o_start_sample //采样状态下，如果5秒没有收到上位机的读取请求，就初始化socket
//秒计数器
// always @(posedge sys_clk or negedge sys_rst_n)
// begin
//   if (!sys_rst_n)
//   begin
//     cnt_sample_time <= 32'd0 ;
//     cnt_s           <= 4'd0 ;
//   end
//   else if(read_data_req) //收到上位机的读取数据命令后，清零计数器
//   begin
//     cnt_sample_time <= 32'd0 ;
//     cnt_s           <= 4'd0 ;
//   end
//   else  if(o_init_socket)//复位开始时，清零计数器，但是o_init_socket状态保持为1，复位完成后，清除状态位为0
//   begin
//     cnt_sample_time <= 32'd0 ;
//     cnt_s           <= 4'd0 ;
//   end    
//   else if(cnt_sample_time ==  cnt_1s_max) 
//      cnt_s <=  cnt_s + 1'd1 ;
//   // else if (o_start_sample)  
//   else if (o_start_sample && (o_init_socket==1'b0)) //复位完成后，还是处于采样状态，又开始计数， 又会复位，不能仅仅使用o_start_sample当作采样状态位
//     cnt_sample_time <= cnt_sample_time + 1'b1 ;
//   else 
//   begin
//     cnt_sample_time <= 32'd0 ;
//     cnt_s           <= 4'd0 ;
//   end
// end  


//采样状态下，如果10秒没有收到上位机的读取请求，就初始化socket，不能根据o_start_sample判断，因为异常中断后o_start_sample还是为高，还是处于在采样状态
//非采样状态下，如果20秒没有收到上位机的心跳包，就初始化socket，不能根据o_start_sample判断，因为异常中断后o_start_sample还是为高，还是处于在采样状态
//根据en_cnt_sample_time判断在采样还是非采样状态,en_cnt_sample_time为0时只能说明复位完成，不能说明已经连接了上位机，需要等到已经连接了上位机后才可以计数
//开始采样 0: 停止采样，清空缓存  1: 开始采样，按参数配置等待触发 添加复位后需要连接上位机时的状态，用于判断处于在采样还是非采样状态
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    sample_state <= 1'b0 ;
  else if (rec_type==8'h05 && (sampple_state == 8'h01))//开始采样后开始计数
  begin
        sample_state <= 1'b1 ; //采样模式下开始计数,
        heartbeat_state <= 1'b0 ; //非采样模式停止计数
  end
  else if (rec_type==8'h05 && (sampple_state == 8'h00))//停止采样后停止计数
  begin
        sample_state <= 1'b0 ;//采样模式下停止计数并清零
        heartbeat_state <= 1'b1 ;//非采样模式开始计数
  end
  else if (i_init_socket_done)//复位后复位完成时的状态，停止计数（异常中断状态或者重连后停止计数）
       sample_state <= 1'b0 ;//采样模式下停止计数并清零
  else if(i_scoekt_established) 
       heartbeat_state <= 1'b1 ;//非采样模式开始计数
end 


//计数器使能信号 en_cnt_sample_time  或者以开始采样的上升沿开始使能计数
//// // //  1，接收到data_req_flag 开始使能

always @(posedge sys_clk or negedge  sys_rst_n)
       if(!sys_rst_n)
          reg_o_start_sample <= 2'b00 ;
        else 
          reg_o_start_sample <= {reg_o_start_sample[0],o_start_sample} ; //左移
          // reg_o_start_sample <= {o_start_sample,reg_o_start_sample[1]} ; //右移
always @(posedge sys_clk or negedge  sys_rst_n)
       if(!sys_rst_n)
          pos_o_start_sample <= 1'b0 ;
        else if(pos_o_start_sample == 2'b10)//上升沿
        // else if(pos_o_start_sample == 2'b01)//下降沿
          pos_o_start_sample <= 1'b1 ;
        else 
          pos_o_start_sample <= 1'b0 ;

//1，接收到o_start_sample开始采样的上升沿  开始使能
//2，复位完成后关闭，然后等待下一轮
always @(posedge sys_clk or negedge sys_rst_n)
       if(!sys_rst_n)
          en_cnt_sample_time <= 1'b0 ;
    //    else if(data_req_flag && o_start_sample)//在采样状态下使能计数
        else if(pos_o_start_sample)// 开始采样的上升沿  开始计数 
          en_cnt_sample_time <= 1'b1 ;
        else if(i_init_socket_done)//复位完成 停止计数
          en_cnt_sample_time <= 1'b0 ;

//秒计数器
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
  begin
    cnt_sample_time <= 32'd0 ;
    cnt_s           <= 4'd0 ;
  end
  else if(data_req_flag) //收到上位机的读取数据命令后，清零计数器
  begin
    cnt_sample_time <= 32'd0 ;
    cnt_s           <= 4'd0 ;
  end  
  else  if(o_init_socket)//复位开始时，清零计数器，防止一直循环计数；o_init_socket状态保持为1，复位完成后，清除状态位为0
  begin
    cnt_sample_time <= 32'd0 ;
    cnt_s           <= 4'd0 ;
  end   
  else if(cnt_sample_time ==  cnt_1s_max) //清零us计数器，秒计数器自增
  begin
         cnt_s <=  cnt_s + 1'd1 ;
         cnt_sample_time <= 32'd0 ;
  end
  else if (en_cnt_sample_time) //使能计数
    cnt_sample_time <= cnt_sample_time + 1'b1 ;
  else 
  begin
    cnt_sample_time <= 32'd0 ;
    cnt_s           <= 4'd0 ;
  end
end  

//o_init_socket 初始化socket  重连后，该状态如何处理 ，复位后需要清除该状态位，不然一直会复位  
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    o_init_socket <= 1'b0 ;
  else if (cnt_s > 4'd10)  
    o_init_socket <=1'b1 ;
  else if(i_init_socket_done) //复位完成后，清除状态位 //避免一直重连和复位，
    o_init_socket <= 1'b0 ;
end 


//非采样状态下，如果20秒没有收到上位机的心跳包，就初始化socket，不能根据o_start_sample判断，因为异常中断后o_start_sample还是为高，在采样状态
//根据en_cnt_sample_time判断在采样还是非采样状态,en_cnt_sample_time为0时只能说明复位完成，不能说明已经连接了上位机，需要等到已经连接了上位机后才可以计数
//开始采样 0: 停止采样，清空缓存  1: 开始采样，按参数配置等待触发 添加复位后需要连接上位机时的状态，用于判断处于在采样还是非采样状态
always @(posedge sys_clk or negedge sys_rst_n)
begin
  if (!sys_rst_n)
    sample_state <= 1'b0 ;
  else if (rec_type==8'h05 && (sampple_state == 8'h01))//开始采样后停止计数
    sample_state <= 1'b0 ; //停止计数
  else if (rec_type==8'h05 && (sampple_state == 8'h00))//停止采样后开始计数
    sample_state <= 1'b1 ;//开始计数
  else if(i_scoekt_established)//复位后需要连接上位机时的状态   开始计数 异常中断状态或者重连后开始计数
    sample_state <= 1'b1 ;//开始计数
end 
//秒计数器  需要使能，停止，清零三个信号




endmodule