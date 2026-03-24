`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: w5500_tx_encoder	
* @Module Name:	w5500_tx_encoder	
* @Description:	W5500以太网芯片发送数据编码模块
*                功能：1. 编码W5500以太网芯片发送数据
//1， 添加上位机读取数据时，有数据时返回数据（判断已经采样的锤数和发送的锤数之间的差值，如果大于0，则返回数据），无数据时返回空响应
//2, cec_en需要添加应答数据和其他的校验使能信号
//3，添加根据i_sample_num 采样点数来设置总包数和总数据点数 ; 和添加采样状态位
*********************************************************************/
module w5500_tx_encoder (
    input wire             sys_clk    ,
    input wire             sys_rst_n  ,
    //
    input wire             i_start_sample  ,
    input wire [31:0]      i_sample_num ,
    input wire             i_one_hammer_send_done ,
    input wire [6:0]       stored_hammer_count ,
    //AD数据发送使能
     input   wire          i_send_data_en ,
     //解码模块的输入信号，用于发送数据
     input   wire          i_sample_done           , //采样完成后，通知上位机来读取
     input   wire          ack_sample_set          , //采样参数应答信号 cmd_ack_send
     input   wire          ack_heartbeat           , //ack_heartbeat 心跳包  
     input   wire          ack_device_info         , //ack_device_info level 获取设备信息，包括电池电量，版本号等信息
     input   wire          ack_stored_hammer_count ,
     //发送FPGA时间戳信号
     input   wire          i_send_fpga_time_stamp_en ,
     input   wire          i_time_stamp_ack          , //i_channel_ack
     //发送MCU数据信号
     input   wire          i_send_mcu_data_en ,
     //发送应答信号
     input   wire          i_send_ack_en      ,
    //发送的参数
     input   wire [15:0]   ad_data_length  ,
     input   wire [15:0]   rec_serial_number ,////decode_rx模块接口的信号
    //远程升级接口
     input     wire        i_eth_emit_en   ,
     output    wire        o_uart_read_en  ,
     input     wire [7:0]  o_uart_rec_data ,
    //与W5500的SPI接口
    //使能w5500开始发送数据
     output     reg         o_w5500_send_en        ,
     output    reg [7:0]   o_w5500_tx_data        ,
     input     wire        i_w5500_tx_data_valid  ,
    //发送的总长度  
     output    reg [15:0]    send_length   ,  
    //W5500发送完成信号
     input     wire        w5500_send_end       ,
    //读取sdram的使能信号
    //  output    reg         sdram_fifo_rd_en    ,
     output    wire         sdram_fifo_rd_en    ,
     input     wire[7:0]   sdram_fifo_rdata
);

//********************************************************************//
//************************* 参数定义 *********************************//
//********************************************************************//
//解码状态值定义,共11种

parameter idle                    = 13'b0_0000_0000_0001 ;  //等待发射信号
parameter w5500_tx_en             = 13'b0_0000_0000_0010 ;  //产生发射信号 
parameter emit_mcu_data           = 13'b0_0000_0000_0100 ;  //转发CU数据
parameter send_preamble           = 13'b0_0000_0000_1000 ;  //发送帧头 
parameter send_mcu_data           = 13'b0_0000_0001_0000 ;  //转发CU数据的应答信号  
parameter send_ack                = 13'b0_0000_0010_0000 ;  //发送回应信息    
parameter send_data               = 13'b0_0000_0100_0000 ;  //发送ad数据 
parameter send_device_info        = 13'b0_0000_1000_0000 ;  //获取设备信息，包括电池电量，版本号等信息
parameter send_hammer_count       = 13'b0_0001_0000_0000 ;  //返回缓存锤数
parameter send_fpga_time          = 13'b0_0010_0000_0000 ;  //发送FPGA时间戳  用于上位机时间同步
parameter send_crc                = 13'b0_0100_0000_0000 ;  //发送ad数据的crc
parameter over                    = 13'b0_1000_0000_0000 ;  //
parameter w5500_send_over         = 13'b1_0000_0000_0000 ;  //
//固定的信号

// parameter  card_status      = 32'h12345678 ;//测试用
parameter  card_status      = 32'd0; //表示应答成功

parameter  card_id          = 32'd2 ; //第二块板卡的卡槽编号
parameter  card_num_total   = 8'h04 ;
parameter  card_type        = 8'h00 ; //0代表应变（32组校准系数）  1代表IEPE（16组校准系数）
// parameter  protocol_version = 16'h5566 ;
parameter  protocol_version = 32'h03000000 ; //协议版本号
parameter  software_version = 32'h02000000  ; //软件版本号
parameter  fpgaware_version = 32'h01000000  ; //FPGA版本号
parameter  time_stamp = 64'haabbccdd11223344 ;
// parameter  uart_send_num = 11'd16 + 5 ; //测试用
parameter  uart_send_num = 11'd19 ; //实际工程使用  17 +2 = 19
//parameter  card_type        = 8'h23 ;
//帧间隙
// parameter  wait_time = 10'd500; // 500 x 8ns = 4000ns = 4us  //仿真用
//parameter  wait_time = 10'd2000 ; // 2000 x 8ns = 4000ns = 16us 
//parameter  wait_time = 16'd7000 ; // 7000 x 8ns = 56000ns = 56us  
// parameter  wait_ack_time = 20'd7000 ; // 7000 x 8ns = 4000ns = 5600us  0.56ms
parameter  wait_time = 16'd14000 ; // 14000 x 8ns = 132000ns = 132us  
parameter  continuous_sampling = 1'b1 ;
//parameter  wait_ack_time = 20'd7000*8; //  56000  *8ns= 448us
parameter  wait_ack_time = 20'd125000; //  125000  *8ns= 1ms
// parameter  ad_num = 'd1024 * 4 +1 ; // 提前一个时钟读取数据，后续补上一个时钟，
parameter  ad_num = 'd1024 * 4 ; // 根据时序调整，不需要加1
// localparam ad_data_length_test = 16'd1024 * 16'd4 ; // 这个是ad的数据加上前道码的数

parameter  rec_source_addr      = 16'h0001 ; //固定格式 //源设备地址 
parameter  rec_destination_addr = 16'h0002 ; //固定格式//目的设备地址
parameter  card_ack             = 8'h00 ; //固定格式
parameter  i_time_stamp_d2      = 64'd1234; 
parameter  i_time_stamp_d1      = 64'd1234;
//********************************************************************//
//************************* 内部信号定义 *****************************//
//********************************************************************//
reg [12:0]  state/* synthesis preserve */;

//需要发送的数据

reg [15:0]  tx_serial_number       ; //发送帧序号
//
reg [15:0]  tx_length              ; //发送帧长  rec_length
reg [7:0 ]  tx_type                ; //发送帧类型 rec_type
//发送的总长度
// reg [15:0]    send_length   ;

//打一拍，优化时序
reg [15:0]  tx_length_d       ; //帧长  rec_length_d   
reg [7:0 ]  tx_type_d         ; //帧类型; rec_type_d
//打拍开始发射信号
reg send_start ;
//数据请求信号
reg ack_req                 ;  ////所有应答信号
reg ad_data_req             ; ////ad数据
reg fpga_time_req ; //发送FPGA时间戳  用于上位机时间同步
reg device_info_req  ;
reg hammer_count_req ;
reg [2:0] channel_channge ;
reg [1:0] card_channel ;
//发送计数器
reg [7:0] tx_cnt_send_preamble;
reg [15:0]tx_cnt_send_data;
reg [7:0] tx_cnt_send_device_info ;
reg [7:0] tx_cnt_send_hammer_count;
reg [7:0] tx_cnt_send_ack;
reg [7:0] tx_cnt_send_crc;
reg [7:0] tx_cnt_send_mcu_data;
reg [7:0] tx_cnt_send_fpga_time;
//crc_en
reg crc_en ;
//
reg emit_update ;
reg [10:0] tx_mcu_data_cnt ;
//reg stop_sample_reg 停止采样寄存器
// reg stop_sample_reg ;
// //外部输入的信号都打两拍，消除亚稳态
reg [7:0] card_num_d1 ;
reg [7:0] card_num_d2 ;
reg [7:0] card_num_d3 ;
//ad数据包头字段
// reg [15:0]  packet_num ;//分包数
reg [3:0]  packet_num ;//分包数
reg [15:0]  total_packet_num ;//总包数
reg[31:0] total_hammer_num ;//总锤数
reg[31:0] current_hammer_num ;//当前锤数
reg[7:0] channel_num ;//通道数
reg[7:0] start_channel ;//起始通道
reg[15:0] sample_num ;//采样点数
reg[15:0] total_sample_num ;//总数据点数
wire [15:0] crc16_dout ;
//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

//状态机
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
           state <= idle ;
         else 
             case (state)
                         idle                  : 
                                                  if(send_start )
                                                    state <= w5500_tx_en ;
                                                  else
                                                     state <= idle ;                                                     
                         w5500_tx_en           :  state <= emit_mcu_data ; 
                         emit_mcu_data         :
                                                  if(emit_update)         
                                                      state <= send_mcu_data  ; 
                                                  else
                                                      state <= send_preamble  ; //正常发送                        
                        send_preamble         :  
                                                  if(tx_cnt_send_preamble == 13-1 && i_w5500_tx_data_valid )  
                                                  begin
                                                       if  (ack_req )            //所有应答信号
                                                            state <= send_ack        ;
                                                       else if(ad_data_req )            //ad数据
                                                           state <= send_data      ;   
                                                      else if(fpga_time_req) //  //发送FPGA时间戳  用于上位机时间同步
                                                            state <= send_fpga_time   ;  
                                                      else if(device_info_req)  
                                                            state <= send_device_info   ; 
                                                      else if(hammer_count_req)  
                                                            state <= send_hammer_count   ;                                                                   
                                                  end                                                    
                                                  else 
                                                     state <= send_preamble    ;
                         //  转发MCU的数据  
                         send_mcu_data         :  //发送ad数据的crc
                                                    if(tx_mcu_data_cnt == uart_send_num && i_w5500_tx_data_valid)
                                                        state <= over ; 
                                                    else
                                                        state <= send_mcu_data ;                  
                        //  //发送应答
                         send_ack              :                                                 
                                                   if(tx_cnt_send_ack == tx_length- 16'd13 && i_w5500_tx_data_valid) //    //发送回应信号  优化时序
                                                       state <= send_crc ;
                                                  else
                                                       state <=send_ack ;                        
                         //发送ad数据     //发送通道                     
                         send_data             :   
                                                  //  if(tx_cnt_send_data == ad_data_length + 16'd17 && i_w5500_tx_data_valid)  //wangli       tx_cnt == rec_length-2-ad_data_length_test+1 
                                                   if(tx_cnt_send_data == tx_length - 16'd13 && i_w5500_tx_data_valid)  //wangli       tx_cnt == rec_length-2-ad_data_length_test+1                                                                        
                                                     state <= send_crc ;
                                                  else
                                                    state  <= send_data ;  
                        //获取设备信息，包括电池电量，版本号等信
                        send_device_info :
                                                  if(tx_cnt_send_device_info == tx_length - 16'd13 && i_w5500_tx_data_valid)  //wangli       tx_cnt == rec_length-2-ad_data_length_test+1                                                                        
                                                         state <= send_crc ;
                                                      else
                                                        state  <= send_device_info ;  
                        //返回缓存锤数
                        send_hammer_count :
                                                  if(tx_cnt_send_hammer_count == tx_length - 16'd13 && i_w5500_tx_data_valid)  //wangli       tx_cnt == rec_length-2-ad_data_length_test+1                                                                        
                                                         state <= send_crc ;
                                                      else
                                                        state  <= send_hammer_count ;  
                        ////发送FPGA时间戳  用于上位机时间同步      FPGA时间戳的数据                     
                        send_fpga_time   :
                                                   if(tx_cnt_send_data == tx_length - 16'd13 && i_w5500_tx_data_valid ) //                              
                                                      state <= send_crc ;
                                                   else
                                                     state <=send_fpga_time ;

                        send_crc         :  //发送ad数据的crc + 帧尾
                                                    if(tx_cnt_send_crc == 8'd3 && i_w5500_tx_data_valid)
                                                    begin
                                                          state <= over ;                                                            
                                                    end                                                       
                                                  else
                                                        state <= send_crc ;                                                                                                                     
                       //发射完成
                        over              :       state <= idle ;  //的数据发射完成 
                        // //等待FPGA收到上位机的应答后，在发送下一个包  这个逻辑放在sdram_data_to_fifo的逻辑控制
                        // w5500_send_over     :    if(w5500_send_end)
                        //                            state <= idle ; 
                        //                        else
                        //                            state <= w5500_send_over ;
                                               
            //  default : state <= idle ;
             endcase

//packet_num
always @(posedge sys_clk or negedge sys_rst_n) 
    if(!sys_rst_n)
    begin 
        total_packet_num <= 16'd16 ; //总包数 1024个数据点为 4*4 =16包
       //  total_packet_num <= 16'd32 ; //总包数 2048个数据点为 8*4 =32包
      //  total_packet_num  <= 16'd64 ; //总包数 4096个数据点为 16*4 =64包
      //  total_packet_num  <= 16'd128 ; //总包数 8192个数据点为 32*4 =128包
        total_hammer_num <= 32'd1 ; //总锤数
        current_hammer_num <= 32'd0 ; //当前锤数
        channel_num      <= 8'd4 ; //通道数
        start_channel    <= 8'd0 ; //起始通道
        sample_num       <= 16'd1024 ; //采样点数
        total_sample_num <= 16'd4096 ; //总数据点数
    end
    else if (i_send_data_en)
    begin
        //  packet_num       <= packet_num + 16'd1 ; //分包数 包索引 
        // total_packet_num <= total_packet_num + 16'd1 ;
        // total_hammer_num <= total_hammer_num + 16'd1 ;
        // current_hammer_num <= current_hammer_num + 16'd1 ;
        // channel_num      <= channel_num + 8'd1 ;
        // start_channel    <= start_channel + 8'd1 ;
        // sample_num       <= sample_num + 16'd1 ;
        // total_sample_num <= total_sample_num + 16'd1 ;
       case(sample_num) 
                       1024 :  total_packet_num <= 16'd16 ;
                       2048 :  total_packet_num <= 16'd32 ;
                       4096 :  total_packet_num <= 16'd64 ;
                       8192 :  total_packet_num <= 16'd128 ;
       endcase

    end
    else if(i_one_hammer_send_done)//一锤的数据全部发送完成 清零包索引
    begin
        // total_packet_num <= total_packet_num + 16'd1 ;
        // total_hammer_num <= total_hammer_num + 16'd1 ;
        // current_hammer_num <= current_hammer_num + 16'd1 ;
        // channel_num      <= channel_num + 8'd1 ;
        // start_channel    <= start_channel + 8'd1 ;
        // sample_num       <= sample_num + 16'd1 ;
        // total_sample_num <= total_sample_num + 16'd1 ;
    end    
   else
   begin
      sample_num       <=  i_sample_num[15:0] ;
      total_sample_num <=  i_sample_num[15:0] * 16'd4 ;
   end

always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
        tx_cnt_send_preamble     <= 8'd0 ;
        tx_cnt_send_data         <= 16'd0 ;
        tx_cnt_send_ack          <= 8'd0 ;
        tx_cnt_send_mcu_data     <= 8'd0 ;
        tx_cnt_send_crc          <= 8'd0 ;
        tx_cnt_send_hammer_count <= 8'd0 ;
        tx_cnt_send_device_info  <= 8'd0 ;
       //
      //  sdram_fifo_rd_en       <= 1'b0 ;
       o_w5500_send_en        <= 1'b0 ;
       tx_serial_number      <= 16'd0 ;
       packet_num            <= 4'd0 ; //分包数 包索引
    end
    else 
      case (state)
        idle :
        begin
             tx_cnt_send_preamble     <= 8'd0 ;
             tx_cnt_send_data         <= 16'd0 ;
             tx_cnt_send_ack          <= 8'd0 ;
             tx_cnt_send_crc          <= 8'd0 ;
             tx_cnt_send_mcu_data     <= 8'd0 ;
             tx_cnt_send_fpga_time    <= 8'd0 ;
             tx_cnt_send_hammer_count <= 8'd0 ;
             tx_cnt_send_device_info  <= 8'd0 ;
             tx_serial_number         <= rec_serial_number ;
        end
        w5500_tx_en :
        begin
              o_w5500_send_en <= 1'b1 ; 
        end
        send_preamble :
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_preamble <= tx_cnt_send_preamble + 8'd1 ;
            //
            o_w5500_send_en <= 1'b0 ;    
        end 
        send_data : 
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_data <= tx_cnt_send_data + 16'd1 ;
        //  //读取sdram的fifo数据
        //     if(tx_cnt_send_data > 16'd17)
        //        sdram_fifo_rd_en <=   i_w5500_tx_data_valid ; //读取sdram中的fifo数据，用于发送ad数据
            tx_cnt_send_preamble   <= 8'd0 ;
            if(tx_cnt_send_data == tx_length - 16'd13 && i_w5500_tx_data_valid)  
                packet_num       <= packet_num + 4'd1 ; //分包数 包索引  从0开始自加
        end
        send_ack : 
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_ack <= tx_cnt_send_ack + 8'd1 ;
        end
        send_device_info  :
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_device_info <= tx_cnt_send_device_info + 8'd1 ;
        end       
        send_hammer_count :
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_hammer_count <= tx_cnt_send_hammer_count + 8'd1 ;
        end        
        send_mcu_data : 
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_mcu_data <= tx_cnt_send_mcu_data + 8'd1 ;
        end
        send_fpga_time : 
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_data <= tx_cnt_send_data + 8'd1 ;
        end
        send_crc : 
        begin
            if(i_w5500_tx_data_valid)
               tx_cnt_send_crc <= tx_cnt_send_crc + 8'd1 ;
        end
        over:
        begin
          // tx_serial_number  <= tx_serial_number + 1'b1 ;
          // if(i_start_sample)
          //   packet_num       <= packet_num + 16'd1 ; //分包数 包索引  从0开始自加
        end
        default :
        begin
            tx_cnt_send_preamble <= 8'd0 ;
            tx_cnt_send_data <= 16'd0 ;
            tx_cnt_send_ack <= 8'd0 ;
            tx_cnt_send_crc <= 8'd0 ;
            tx_cnt_send_mcu_data <= 8'd0 ;
        end
      endcase

  //  //读取sdram的fifo数据

 assign  sdram_fifo_rd_en =  (tx_cnt_send_data > 16'd17)? i_w5500_tx_data_valid : 1'b0; //读取sdram中的fifo数据，用于发送ad数据




//发送ad数据
always @(posedge sys_clk or negedge sys_rst_n )
         if(!sys_rst_n)
            o_w5500_tx_data <= 8'h00 ;
         else if(state == send_preamble) //发送前导码
          begin
              case (tx_cnt_send_preamble) //先发低字节
                            16'd0 :  o_w5500_tx_data <= 8'h5a ;
                            16'd1 :  o_w5500_tx_data <= 8'ha5 ;
                            16'd2 :  o_w5500_tx_data <=  send_length[7:0] ;
                            16'd3 :  o_w5500_tx_data <=  send_length[15:8] ;                           
                            16'd4 :  o_w5500_tx_data <=  rec_destination_addr[7:0]  ;
                            16'd5 :  o_w5500_tx_data <=  rec_destination_addr[15:8]  ;
                            16'd6 :  o_w5500_tx_data <=  rec_source_addr[7:0] ;
                            16'd7 :  o_w5500_tx_data <=  rec_source_addr[15:8] ; 
                            16'd8 :  o_w5500_tx_data <=  protocol_version[7:0]  ; //协议版本号
                            16'd9 :  o_w5500_tx_data <=  protocol_version[15:8] ; //协议版本号                                                  
                            16'd10 : o_w5500_tx_data <=  tx_serial_number[7:0] ;
                            16'd11 : o_w5500_tx_data <=  tx_serial_number[15:8] ; 
                            16'd12 : o_w5500_tx_data <=  tx_type ;            
              endcase
          end   
          else if(state == send_data ) //发送ad数据  
          begin
              case (tx_cnt_send_data)
                            //分包头 5个字节
                            16'd0 : o_w5500_tx_data <=  8'h01         ; // 信息  0x01=分包
                            //16'd0 : o_w5500_tx_data <=  8'hab         ; // 信息  0x01=分包 测试
                            16'd1 : o_w5500_tx_data <=  {3'd0,packet_num}; //包索引 从0开始
                            16'd2 : o_w5500_tx_data <= 8'd0; //包索引
                            16'd3 : o_w5500_tx_data <=  total_packet_num[7:0]; //总包数
                            16'd4 : o_w5500_tx_data <=  total_packet_num [15:8] ; //总包数
                            //数据头 14个字节
                            16'd5 : o_w5500_tx_data <=  total_hammer_num [7:0] ; //总锤次数
                            16'd6 : o_w5500_tx_data <=  total_hammer_num [15:8] ; //总锤次数
                            16'd7 : o_w5500_tx_data <=  total_hammer_num [23:16] ; //总锤次数
                            16'd8 : o_w5500_tx_data <=  total_hammer_num [31:24] ; //总锤次数
                            16'd9 : o_w5500_tx_data <=  current_hammer_num [7:0] ; //当前锤数   从0开始
                            16'd10 : o_w5500_tx_data <=  current_hammer_num [15:8] ; //当前锤数
                            16'd11 : o_w5500_tx_data <=  current_hammer_num [23:16] ; //当前锤数
                            16'd12 : o_w5500_tx_data <=  current_hammer_num [31:24] ; //当前锤数                            
                            16'd13 : o_w5500_tx_data <=  channel_num[7:0] ; //通道数
                            16'd14 : o_w5500_tx_data <=  start_channel[7:0] ; //起始通道
                            16'd15 : o_w5500_tx_data <=  sample_num[7:0] ; //采样点数
                            16'd16 : o_w5500_tx_data <=  sample_num[15:8] ; //采样点数
                            16'd17 : o_w5500_tx_data <=  total_sample_num[7:0] ; //总数据点数
                            16'd18 : o_w5500_tx_data <=  total_sample_num[15:8] ; //总数据点数
                            // 16'd17 : o_w5500_tx_data <=  8'hab; //总数据点数  仿真用
                            // 16'd18 : o_w5500_tx_data <=  8'hcd ; //总数据点数 仿真用                            
                     default :       o_w5500_tx_data <=  sdram_fifo_rdata          ;  
              endcase
          end  
        //发送获取设备信息，包括电池电量，版本号等信息
         else if(state == send_device_info) //
          begin
              case (tx_cnt_send_device_info) //先发低字节
                            16'd0 :  o_w5500_tx_data <= software_version[7:0]   ; //软件版本
                            16'd1 :  o_w5500_tx_data <= software_version[15:8]  ;
                            16'd2 :  o_w5500_tx_data <= software_version[23:16] ;
                            16'd3 :  o_w5500_tx_data <= software_version[31:24] ;                           
                            16'd4 :  o_w5500_tx_data <= fpgaware_version[7:0]   ; //FPGA版本
                            16'd5 :  o_w5500_tx_data <= fpgaware_version[15:8]  ;
                            16'd6 :  o_w5500_tx_data <= fpgaware_version[23:16] ;
                            16'd7 :  o_w5500_tx_data <= fpgaware_version[31:24] ; 
                            // 16'd8 :  o_w5500_tx_data <=  time_stamp[7:0]  ; //电量百分比
                            // 16'd9 :  o_w5500_tx_data <=  time_stamp[15:8] ;                                               
                            // 16'd10 : o_w5500_tx_data <=  time_stamp[23:16];
                            // 16'd11 : o_w5500_tx_data <=  time_stamp[31:24]; 
                            16'd8 :  o_w5500_tx_data <=  {7'd0,i_start_sample}  ; //采样状态位
                            16'd9 :  o_w5500_tx_data <=  8'h00 ;                                               
                            16'd10 : o_w5500_tx_data <=  8'h00;
                            16'd11 : o_w5500_tx_data <=  8'h00;                             
                            16'd12 : o_w5500_tx_data <=  card_status[7:0] ;  //状态码
                            16'd13 : o_w5500_tx_data <=  card_status[15:8] ;
                            16'd14 : o_w5500_tx_data <=  card_status[23:16]; 
                            16'd15 : o_w5500_tx_data <=  card_status[31:24] ;   
              endcase
          end           
        //返回缓存锤数
         else if(state == send_hammer_count) //
          begin
              case (tx_cnt_send_hammer_count) //先发低字节
                            16'd0 :  o_w5500_tx_data <= {1'b0,stored_hammer_count} ;
                            16'd1 :  o_w5500_tx_data <= 8'h00 ;
                            16'd2 :  o_w5500_tx_data <= 8'h00 ; 
                            16'd3 :  o_w5500_tx_data <= 8'h00 ;   
              endcase
          end            

          ///返回FPGA时间
          else if(state == send_fpga_time ) 
          begin
              case (tx_cnt_send_data)
                            16'd0 : o_w5500_tx_data <=  8'd1              ;  //采集卡状态
                            16'd1 : o_w5500_tx_data <=  card_num_d3       ;  //卡槽号
                            16'd2 : o_w5500_tx_data <=  8'd0              ;  //应答  0：成功    其他：失败
                            16'd3 : o_w5500_tx_data <=  i_time_stamp_d1[7:0] ;   
                            16'd4 : o_w5500_tx_data <=  i_time_stamp_d1 [15:8] ;  
                            16'd5 : o_w5500_tx_data <=  i_time_stamp_d1 [23:16] ; 
                            16'd6 : o_w5500_tx_data <=  i_time_stamp_d1 [31:24] ;  
                            16'd7 : o_w5500_tx_data <=  i_time_stamp_d1 [39:32] ;
                            16'd8 : o_w5500_tx_data <=  i_time_stamp_d1 [47:40] ;  
                            16'd9 : o_w5500_tx_data <=  i_time_stamp_d1 [55:48] ;  
                            16'd10 : o_w5500_tx_data <= i_time_stamp_d1 [63:56] ; 
                            16'd11 : o_w5500_tx_data <=  8'h12 ;
                            16'd12 : o_w5500_tx_data <=  8'h34 ; 
                            16'd13 : o_w5500_tx_data <=  8'h56 ; 
                            16'd14 : o_w5500_tx_data <=  8'h78 ;
                            16'd15 : o_w5500_tx_data <=  8'h9a ;
                            16'd16 : o_w5500_tx_data <=  8'hbc ; 
                            16'd17 : o_w5500_tx_data <=  8'hde ; 
                            16'd18 : o_w5500_tx_data <=  8'hff ;
              endcase
          end

          else if(state == send_ack) //发送应答数据
          begin
              case (tx_cnt_send_ack)
                            16'd0:  o_w5500_tx_data <=card_status[7:0] ;
                            16'd1:  o_w5500_tx_data <=card_status[15:8] ;
                            16'd2:  o_w5500_tx_data <=card_status[23:16] ;
                            16'd3:  o_w5500_tx_data <=card_status[31:24] ;
       
              endcase
          end
          else if(state == send_crc) //发送应答数据的crc + 帧尾
           begin
              case (tx_cnt_send_crc)
                            16'd0:  o_w5500_tx_data <= crc16_dout[7:0];
                            16'd1:  o_w5500_tx_data <= crc16_dout[15:8] ;   
                            16'd2:  o_w5500_tx_data <=8'ha5;
                            16'd3:  o_w5500_tx_data <=8'h5a ;                                  
              endcase
          end
          else if(state == send_mcu_data || state == emit_mcu_data  ) //发送转发数据
           begin
                o_w5500_tx_data <= o_uart_rec_data ;
          end

//发送信号
always @(posedge sys_clk or negedge sys_rst_n)
       if(!sys_rst_n)
       begin
         ack_req                 <= 1'b0 ;
         ad_data_req             <= 1'b0 ;
         emit_update             <= 1'b0 ;
         device_info_req         <= 1'b0 ;
         hammer_count_req        <= 1'b0 ;   
       end
      else if(ack_sample_set || i_time_stamp_ack||ack_heartbeat )
          ack_req    <= 1'b1 ;
      else if (i_send_data_en)
          ad_data_req <= 1'b1 ;
      else if(i_eth_emit_en)
          emit_update <= 1'b1 ;
      else if(ack_device_info)
          device_info_req <= 1'b1 ;         
      else if(i_send_fpga_time_stamp_en)
          fpga_time_req <= 1'b1 ; 
      else if (ack_stored_hammer_count)   
          hammer_count_req <=  1'b1 ;           
      else if(state == over)  
      begin
         ack_req          <= 1'b0 ;
         ad_data_req      <= 1'b0 ;
         emit_update      <= 1'b0 ;
         device_info_req  <= 1'b0 ;
         hammer_count_req <= 1'b0 ;
       end  

//send_start  
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
            send_start <= 1'b0 ;
        else if(ack_sample_set  ||i_time_stamp_ack  ||i_eth_emit_en||ack_heartbeat||ack_stored_hammer_count )                 
            send_start <= 1'b1 ;         
        else if( i_send_fpga_time_stamp_en ) //用于返回fpga的时间戳
            send_start <= 1'b1 ; 
        else if( ack_device_info ) 
            send_start <= 1'b1 ;                  
        else if(i_send_data_en )                                             
            send_start <= 1'b1 ;
        else
           send_start <= 1'b0 ;


//根据输入信号，判断输出的帧类型和帧长度
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
         begin
           tx_length           <= 16'd3  + 16'd19; // 总长度为 13 + 6 + 数据个数  =  
           tx_type             <= 8'h01;
           send_length          <= 16'd13 + 16'd1 + 16'd4 ; // +crc 默认18个数据长度  17 + 数据个数
         end
          else if(ack_heartbeat) //心跳包成功的FPGA应答 0x01 → 0x81
         begin
           tx_length           <=   16'd13 + 16'd4 - 16'd1 ; // 总长度为 +帧头（13）+数据个数（3）  这个没有计算帧尾和crc的数据长度 加上一个版本号 加上4B采集卡id
           tx_type             <=   8'h81;//0x01 → 0x81
           //发送的长度
           send_length          <=   16'd17+ 16'd4 ; // +crc  17 + 数据个数
         end
         //ack_device_info 获取设备信息 (0x02 → 0x82)
         else if(ack_device_info) //获取设备信息 (0x02 → 0x82)
         begin
           tx_length           <=   16'd13 + 16'd16 - 16'd1 ; // 总长度为 +帧头（13）+数据个数（3）  这个没有计算帧尾和crc的数据长度 加上一个版本号 加上4B采集卡id
           tx_type             <=   8'h82;//(0x02 → 0x82)
           //发送的长度
           send_length          <=   16'd17+ 16'd16 ; // +crc  17 + 数据个数
         end
         else if(i_time_stamp_ack) //时间戳的应答
         begin
           tx_length           <=   16'd13+ 16'd3+ 16'd1 + 16'd4; // 总长度为 +帧头（13）+数据个数（3）  这个没有计算帧尾和crc的数据长度 加上一个版本号 加上4B采集卡id
           tx_type             <=   8'h15;
           //发送的长度
           send_length      <=  16'd13+ 16'd3+ 16'd1 + 16'd4 + 16'd4 ; // +crc  17 + 数据个数
         end
          ////转发远程升级应答协议
        else if(i_eth_emit_en) //
         begin
           tx_length           <= uart_send_num -16'd4; // 因为在发送ad数据时，udp的发送长度已经加上了4 ，所以此处减去 4
           tx_type             <= 8'h13; //
         end
        else if(i_send_fpga_time_stamp_en) //
         begin
           tx_length           <=   16'd13+ 16'd3 +16'd4+ 16'd4 +16'd4+ 16'd4 ; // 总长度为 +帧头（13） + ad数据首部（4）+数据个数（4+4）   =25 +4+4     这个没有计算帧尾和crc的数据长度  多添加发送2个通道的ad值
           send_length          <=   16'd13+ 16'd3 +16'd4 + 16'd4+ 16'd4+ 16'd4 + 16'd4  ;  // 17 + 数据个数 29 +4+4 
          //  rec_type             <=   8'h1a; 
           tx_type             <=   8'h24; 
         end 
        else if(ack_sample_set) //参数设置成功的FPGA应答 0x05 → 0x85
         begin
           tx_length           <=   16'd13 + 16'd4 - 16'd1 ; // 总长度为 +帧头（13）+数据个数（3）  这个没有计算帧尾和crc的数据长度 加上一个版本号 加上4B采集卡id
           tx_type             <=   8'h85;// 0x05 → 0x85
           //发送的长度
           send_length          <=   16'd17+ 16'd4 ; // +crc  17 + 数据个数
         end
         //*******************************************************
         //ad的数据 0x06 → 0x86
         else if(i_send_data_en) 
         begin
           // 总长度为 帧头（13） + ad数据首部（5+14）+数据个数（1024）(从0开始计数，所以要减去1)   =    1027 这个没有计算帧尾和crc的数据长度
           tx_length           <=   16'd13+ 16'd19 +(ad_data_length- 16'd1) ; 
           tx_type             <=   8'h86;   //0x06 → 0x86
           //加上帧尾和crc的数据长度
           send_length          <=   16'd13+ 16'd19 +(ad_data_length) + 16'd4 ; 
         end  
         //获取数据计数  0x07 → 0x87
         else if(ack_stored_hammer_count) 
         begin
           tx_length           <=   16'd13 + 16'd4 - 16'd1 ; // 总长度为 +帧头（13）+数据个数（3）  这个没有计算帧尾和crc的数据长度 加上一个版本号 加上4B采集卡id
           tx_type             <=   8'h87;// 0x05 → 0x85
           //发送的长度
           send_length          <=   16'd17+ 16'd4 ; // +crc  17 + 数据个数

         end  
        else
        begin
          tx_length  <= tx_length ;
          send_length <=  send_length ;
          tx_type    <=  tx_type;
        end

//crc_en ：
 always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
            crc_en <= 1'b0 ;     
          else if((tx_cnt_send_data ==  tx_length - 16'd13) && i_w5500_tx_data_valid)//需要减去帧头  ad数据的校验
            crc_en <= 1'b0 ;  
          else if (tx_cnt_send_ack == tx_length- 16'd13 && i_w5500_tx_data_valid) //应答数据的校验
           crc_en <= 1'b0 ;  
          else if (tx_cnt_send_device_info == tx_length- 16'd13 && i_w5500_tx_data_valid) //设备数据的校验
           crc_en <= 1'b0 ; 
          else if (tx_cnt_send_hammer_count == tx_length- 16'd13 && i_w5500_tx_data_valid) //设备数据的校验
           crc_en <= 1'b0 ;                       
          else if(tx_cnt_send_preamble == 16'd2 ) 
            crc_en <= 1'b1 ;

 //------------------------crc16_modbus_inst------------------------

crc16_calculate u_crc16_calculate
(
    .clk       (sys_clk)              ,
    .rst_n     (sys_rst_n)            ,
    .sclr      (o_w5500_send_en)      ,
    .din       (o_w5500_tx_data)      ,
    .din_vld   (crc_en)               ,
    .crc16_dout(crc16_dout)  
);

endmodule