`timescale  1ns/1ns
/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: fifo_data_to_sdram	
* @Module Name:	fifo_data_to_sdram
* @Description:
       1,	8个ram里面的转到sdram中去，每个fifo建议大小为512 Byte(因为sdram的一行为256个16位 512Byte)
                  这个模块只存储触发采样的设定采样点数的数据到sdram中，不存储触发前的数据,触发前的数据存储在内部的FPGA的ram中
       2, 1和2通道分别存储到bank0的0到4095行，和4096到8091行，1和2通道分别存储到bank1的0到4095行，和4096到8091行，依次内推
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
1,需要注意sdram的地址,触发后的ram地址的更新和下一锤的sdram地址的更新
2,触发后ram的地址更新条件:
  2.1 8个通道的ram触发地址是一样的,都在trig_sample_ctrl模块中更新后输入到这个模块中,然后在idle状态时赋值一次,其他时间自加
  2.2 然后在每个状态开始时赋值一次,其他时间自加
3,下一锤的sdram地址更新条件:
  3.1 在初始化时,分配好,然后每次写完自加一行,循环写入
  2.2 在上位机发送结束采样时,重新从第一锤开始
4，wr_fifo_wr_req需要延长两个周期，因为ram设置时是寄存器输出  
*********************************************************************/
module ram_data_to_sdram
(
     input     wire          sys_clk            ,
     input     wire          sys_rst_n          ,
     //输入信号
    //  input     wire          trig_sample_en         , //开始触发采样信号,这个信号要不要都可以,因为wr_sdram_fifo_req_wire也在trig_sample_en有效后才起作用,这个信号是更新触发地址的信号
     input     wire          trig_sample_en         , //这个信号是更新触发地址的信号
     input     wire          end_trig_sample        , //上位机发送的采样结束信号
     input     wire          wr_sdram_fifo_req_wire , //这个信号只有触发采样后才有效,写满1KB后，开始写入sdram,既256个点 trig_sample_ctrl模块的信号
     input     wire          wr_end             ,  //sdram模块的突发写结束信号
     input     wire [10:0]   trig_addr          ,  //触发地址 trig_sample_ctrl模块的信号
     input     wire [10:0]   delay_addr         ,  //延迟地址 trig_sample_ctrl模块的信号
     input     wire          sample_done        ,
     input     wire [15:0]   sample_nb          , 
     //输入信号
     output    reg           write_complete ,     
    //8个fifo的读取接口
    //通道1的fifo读接口
    output     reg           rd_ram_wr_req_1   ,
    output     reg  [10:0]   rd_ram_addr_1     , // 1K的ram深度为10位 2的10次方等于1024  读取的数据宽度为16位，地址应为11位范围为0到2048
    input      wire [15:0]   rd_ram_data_1     ,
    //通道2的fifo读接口
    output     reg           rd_ram_wr_req_2   ,
    output     reg  [10:0]   rd_ram_addr_2      ,
    input      wire [15:0]   rd_ram_data_2     ,
    //通道3的fifo读接口
    output     reg           rd_ram_wr_req_3   ,
    output     reg  [10:0]    rd_ram_addr_3     ,
    input      wire [15:0]   rd_ram_data_3     ,
    //通道4的fifo读接口
    output     reg           rd_ram_wr_req_4   ,
    output     reg  [10:0]    rd_ram_addr_4     ,
    input      wire [15:0]   rd_ram_data_4     ,
    //通道5的fifo读接口
    output     reg           rd_ram_wr_req_5   ,
    output     reg  [10:0]   rd_ram_addr_5     ,
    input      wire [15:0]   rd_ram_data_5     ,
    //通道6的fifo读接口
    output     reg           rd_ram_wr_req_6   ,
    output     reg  [10:0]   rd_ram_addr_6      ,
    input      wire [15:0]   rd_ram_data_6     ,
    //通道7的fifo读接口
    output     reg           rd_ram_wr_req_7   ,
    output     reg  [10:0]   rd_ram_addr_7      ,
    input      wire [15:0]   rd_ram_data_7     ,
    //通道8的fifo读接口
    output     reg           rd_ram_wr_req_8   ,
    output     reg  [10:0]   rd_ram_addr_8      ,
    input      wire [15:0]   rd_ram_data_8     ,

     //sdram的ram写入接口
    // input     wire          wr_fifo_wr_clk     ,  //写端口FIFO: 写时钟
    output     reg            wr_fifo_wr_req     ,  //写端口FIFO: 写使能
    output     reg  [15:0]    wr_fifo_wr_data    ,  //写端口FIFO: 写数据
    output     reg  [23:0]    sdram_wr_b_addr    ,  //写SDRAM的起始地址 表示的是线性地址 {bank_addr[1:0], row_addr[12:0], col_addr[8:0]}。例如：0x000000表示第0个bank，第0行，第0列。
    output     reg  [23:0]    sdram_wr_e_addr    ,  //写SDRAM的结束地址 表示的是线性地址 {bank_addr[1:0], row_addr[12:0], col_addr[8:0]}。例如：0x000000表示第0个bank，第0行，第0列。
    output     reg  [9:0]     wr_burst_len       ,  //写SDRAM时的数据突发长度
    output     reg            wr_rst               //写复位 暂时没用

);


 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//


parameter idle             =  13'b0_0000_0000_0001 ; //开始触发后
parameter update_trig_addr =  13'b0_0000_0000_0010 ; //在这个状态初始化一次ram的触发地址
parameter wait_to_burst    =  13'b0_0000_0000_0100 ; //等待缓存数达到1KB,既256个点
parameter ram_1_to_sdram   =  13'b0_0000_0000_1000 ; //开始读取通道1的ram数据到sdram中，ram的触发地址自加
parameter ram_2_to_sdram   =  13'b0_0000_0001_0000 ; //开始读取通道2的ram数据到sdram中，ram的触发地址自加
parameter ram_3_to_sdram   =  13'b0_0000_0010_0000 ; //开始读取通道3的ram数据到sdram中，ram的触发地址自加
parameter ram_4_to_sdram   =  13'b0_0000_0100_0000 ; //开始读取通道4的ram数据到sdram中，ram的触发地址自加
parameter ram_5_to_sdram   =  13'b0_0000_1000_0000 ; //开始读取通道5的ram数据到sdram中，ram的触发地址自加
parameter ram_6_to_sdram   =  13'b0_0001_0000_0000 ; //开始读取通道6的ram数据到sdram中，ram的触发地址自加
parameter ram_7_to_sdram   =  13'b0_0010_0000_0000 ; //开始读取通道7的ram数据到sdram中，ram的触发地址自加
parameter ram_8_to_sdram   =  13'b0_0100_0000_0000 ; //开始读取通道8的ram数据到sdram中，ram的触发地址自加
parameter write_done       =  13'b0_1000_0000_0000 ; //写完1KB后，回到wait_to_burst继续等待，然后全部写入完成后,进入到all_write_done
parameter all_write_done   =  13'b1_0000_0000_0000 ; //全部写完后等待下一次开始的地址写入

/*
1,一行有512列  共同0-12行 0-8列   8192 行 × 512 列 的矩阵 ;
2,每个通道缓存4K个数据，每个数据为4B，共16KB 
3，sdram的数据为16Bit既2Byte,存储16KB的地址为 8K
*/
//一共写入的数据总数(按照写入sdram的方式计数) 4K个 (4K X 4)/2 = 8192  
parameter  wr_num = 13'd8191 ;
//突发写入长度 个 （2B * 256） 采集128个点后突发写入 (128 x 4)/2 = 256
parameter  burst_num = 10'd512 ;  //这个地址增加后的下一次写地址为256 

//存入不同的bank  sdram芯片一共有4个bank，每个bank有8192行，每行有512列，每行可以存储1KB的数据
//bank0 存入通道1和2
//通道1的地址范围 假如最大采样点数为8K个点，既32KB，那么通道1的bank0的地址范围为0-32KB，共占32行
// parameter sdram_1_wr_bank_b = 24'd0    ;
// parameter sdram_1_wr_bank_e = 24'd8192   ;
// //通道2的地址范围
// parameter sdram_2_wr_bank_b = 24'd8192 * 2'd1 ;
// parameter sdram_2_wr_bank_e = 24'd8192 * 2'd2 ;
// //bank01 存入通道3和4
// parameter sdram_2_wr_bank_b = 24'd8192 * 2'd1 ;
// parameter sdram_2_wr_bank_e = 24'd8192 * 2'd2 ;
// //bank02 存入通道5和6
// parameter sdram_3_wr_bank_b = 24'd8192 * 2'd2 ;
// parameter sdram_3_wr_bank_e = 24'd8192 * 2'd3 ;
// //bank03 存入通道7和8
// parameter sdram_4_wr_bank_b = 24'd8192 * 2'd3 ;
// parameter sdram_4_wr_bank_e = 24'd8192 * 2'd4 ;

//reg define 
reg  [12:0]  state  ;
//sdram的地址寄存器
reg [1:0] bank_addr_reg ; //bank地址寄存器
reg [12:0] row_addr_reg ; //行地址寄存器
reg [8:0] col_addr_reg ; //列地址寄存器
//每个通道独立的计数器
reg  [10:0]  wr_count_burst_1 ;
reg  [10:0]  wr_count_burst_2 ;
reg  [10:0]  wr_count_burst_3 ;
reg  [10:0]  wr_count_burst_4 ;
reg  [10:0]  wr_count_burst_5 ;
reg  [10:0]  wr_count_burst_6 ;
reg  [10:0]  wr_count_burst_7 ;
reg  [10:0]  wr_count_burst_8 ;
// 11位写入数据数量计数器实现
reg [15:0] write_data_count_reg;  // 内部计数寄存器
//sdram的行地址寄存器
reg [11:0] row_addr_reg_1 ;
reg [11:0] row_addr_reg_2 ;
reg [11:0] row_addr_reg_3 ;
reg [11:0] row_addr_reg_4 ;
reg [11:0] row_addr_reg_5 ;
reg [11:0] row_addr_reg_6 ;
reg [11:0] row_addr_reg_7 ;
reg [11:0] row_addr_reg_8 ;
//
reg wr_fifo_wr_req_delay ;
reg wr_fifo_wr_req_delay_delay ;
reg trig_sample_en_delay ;//与tirg_addr同步
//wire define



 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

// always @(posedge sys_clk or negedge sys_rst_n)
//     if(!sys_rst_n)
//     begin
//        //初始化所有通道的行地址寄存器
//        //通道1和2的sdram的行地址
//        row_addr_reg_1  <= 12'd0;
//        row_addr_reg_2  <= 13'd4096; 
//        //通道1和2的sdram的行地址
//        row_addr_reg_3  <= 12'd0;
//        row_addr_reg_4  <= 13'd4096; 
//        //通道5和6的sdram的行地址
//        row_addr_reg_5  <= 13'd0;
//        row_addr_reg_6  <= 13'd4096; 
//        //通道7和8的sdram的行地址
//        row_addr_reg_7  <= 13'd0;
//        row_addr_reg_8  <= 13'd4096; 
//     end
//     else if(end_trig_sample) //触发采样结束后，从第一锤开始存储
//     begin
//          //初始化所有通道的行地址寄存器 
//          //通道1和2的sdram的行地址
//          row_addr_reg_1  <= 13'd0;
//          row_addr_reg_2  <= 12'd4096; 
//          //通道1和2的sdram的行地址
//          row_addr_reg_3  <= 12'd0;
//          row_addr_reg_4  <= 12'd4096; 
//          //通道5和6的sdram的行地址
//          row_addr_reg_5  <= 12'd0;
//          row_addr_reg_6  <= 12'd4096; 
//          //通道7和8的sdram的行地址
//          row_addr_reg_7  <= 12'd0;
//          row_addr_reg_8  <= 12'd4096; 
//     end

//
always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
       trig_sample_en_delay <= 1'b0 ;
    else
       trig_sample_en_delay <= trig_sample_en ;


always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
          write_data_count_reg <= 16'd0;  // 复位时清零
          state <= idle ;
    end
      
    else
      case(state)        
                   idle            :  //开始采样后，初始化各个fifo的写入初始地址，只需要初始化一次  
                   begin
                                      write_data_count_reg <= 16'd0; 
                                       if(trig_sample_en_delay)    
                                           state <=  update_trig_addr ;
                                        else
                                           state <= idle ;  
                                          //  state <=  wait_to_burst ;
                                           
                   end
                   //此处添加读取触发地址的逻辑 
                   update_trig_addr    : 
                   begin
                       state <=  wait_to_burst ;

                   end
                   
                   wait_to_burst       : 
                   begin
                                       if(wr_sdram_fifo_req_wire) //写满1KB后，开始写入sdram,既256个点
                                           state <=  ram_1_to_sdram ;
                                       else if(write_data_count_reg == sample_nb) //如果全部写完成，则结束
                                             state <=  all_write_done ;
                                         else
                                             state <= wait_to_burst ;       
                                                                                          
                   end
                   ram_1_to_sdram : //bank0 写入通道1的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_2_to_sdram ;
                                        else
                                           state <= ram_1_to_sdram ;
                   end
                   ram_2_to_sdram : //bank0 写入通道2的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_3_to_sdram ;
                                        else
                                           state <= ram_2_to_sdram ;                    
                   end
                   ram_3_to_sdram : //bank1 写入通道3的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_4_to_sdram ;
                                        else
                                           state <= ram_3_to_sdram ;                      
                   end                   
                   ram_4_to_sdram : //bank1 写入通道4的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_5_to_sdram ;
                                        else
                                           state <= ram_4_to_sdram ;                      
                   end                   
                   ram_5_to_sdram : //bank2 写入通道5的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_6_to_sdram ;
                                        else
                                           state <= ram_5_to_sdram ;                      
                   end                   
                    ram_6_to_sdram : //bank2 写入通道6的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_7_to_sdram ;
                                        else
                                           state <= ram_6_to_sdram ;                      
                   end                   
                   ram_7_to_sdram : //bank3 写入通道7的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  ram_8_to_sdram ;
                                        else
                                           state <= ram_7_to_sdram ;                      
                   end                   
                   ram_8_to_sdram : //bank3 写入通道8的数据到sdram 1KB
                   begin
                                        if(wr_end) //一次突发写结束
                                           state <=  write_done ;
                                        else
                                           state <= ram_8_to_sdram ;                      
                   end                   
                   write_done      :
                   begin
                                       // write_data_count_reg <= write_data_count_reg + 1'b1;  // 计数+1
                                       write_data_count_reg <= write_data_count_reg + 16'd256;  // 计数256
                                       //  if(write_data_count_reg == 2048) //如果全部写完成，则结束
                                       //     state <=  all_write_done ;
                                       //  else
                                       //     state <= wait_to_burst ;   
                                         state <= wait_to_burst ;      
                                       //  if(sample_done) //如果全部写完成，则结束 ,这个信号来自trig_sample_ctrl模块一次触发采样完成的信号
                                       //     state <=  all_write_done ;
                                       //  else
                                       //     state <= wait_to_burst ;   //一直写,                                                                                   
                   end                   
                   all_write_done  :
                   begin
                                           state <= idle ; 
                   end   
                   default :      state <= idle ;            
      endcase

//产生fifo的读出信号和写入信号
always @(posedge sys_clk or negedge sys_rst_n)
    if(!sys_rst_n)
    begin
       //产生读出ram的数据信号
       rd_ram_wr_req_1    <= 1'b0  ;
       rd_ram_wr_req_2    <= 1'b0  ;
       rd_ram_wr_req_3    <= 1'b0  ;
       rd_ram_wr_req_4    <= 1'b0  ;
       rd_ram_wr_req_5    <= 1'b0  ;
       rd_ram_wr_req_6    <= 1'b0  ;
       rd_ram_wr_req_7    <= 1'b0  ;
       rd_ram_wr_req_8    <= 1'b0  ; 
        //产生读出ram的地址信号 
        rd_ram_addr_1    <= 11'd0 ;
        rd_ram_addr_2    <= 11'd0 ;
        rd_ram_addr_3    <= 11'd0 ;
        rd_ram_addr_4    <= 11'd0 ;
        rd_ram_addr_5    <= 11'd0 ;
        rd_ram_addr_6    <= 11'd0 ;
        rd_ram_addr_7    <= 11'd0 ;
        rd_ram_addr_8    <= 11'd0 ;

       //每个通道独立的计数器复位
       wr_count_burst_1    <= 11'd0 ;  
       wr_count_burst_2    <= 11'd0 ;  
       wr_count_burst_3    <= 11'd0 ;  
       wr_count_burst_4    <= 11'd0 ;  
       wr_count_burst_5    <= 11'd0 ;  
       wr_count_burst_6    <= 11'd0 ;  
       wr_count_burst_7    <= 11'd0 ;  
       wr_count_burst_8    <= 11'd0 ;  
       //初始化所有通道的行地址寄存器
       //通道1和2的sdram的行地址
       row_addr_reg_1  <= 12'd0;
       row_addr_reg_2  <= 12'd0;
       //通道1和2的sdram的行地址
       row_addr_reg_3  <= 12'd0;
       row_addr_reg_4  <= 12'd0; 
       //通道5和6的sdram的行地址
       row_addr_reg_5  <= 12'd0;
       row_addr_reg_6  <= 12'd0;  
       //通道7和8的sdram的行地址
       row_addr_reg_7  <= 12'd0;
       row_addr_reg_8  <= 12'd0; 
       //写进sdram的fifo信号
       wr_fifo_wr_req             <= 1'b0  ; 
       wr_fifo_wr_req_delay       <= 1'b0  ;
       wr_fifo_wr_req_delay_delay <= 1'b0  ;
       wr_fifo_wr_data            <= 16'd0 ;
       sdram_wr_b_addr            <= 24'd0 ; //写SDRAM的起始地址
       sdram_wr_e_addr            <= 24'd0 ; //写SDRAM的结束地址
       wr_burst_len               <= 10'd0 ;  //写SDRAM时的数据突发长度
       wr_rst                     <= 1'b0  ; //写复位
       //
       write_complete     <= 1'b0 ; 
    end
    else
           case(state)
                       idle :
                       begin
                            write_complete <= 1'b0 ;
                       end
                       update_trig_addr     : //只需要初始化一次
                       begin
                              wr_burst_len     <= burst_num ;
                              //初始化所有通道的ram触发地址  //读ram的地址信号
                              // rd_ram_addr_1  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_2  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_3  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_4  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_5  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_6  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_7  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                              // rd_ram_addr_8  <=   trig_addr* 2'd2 -  delay_addr *2'd2  ;
                                 rd_ram_addr_1    <= 11'd0 ;
                                 rd_ram_addr_2    <= 11'd0 ;
                                 rd_ram_addr_3    <= 11'd0 ;
                                 rd_ram_addr_4    <= 11'd0 ;
                                 rd_ram_addr_5    <= 11'd0 ;
                                 rd_ram_addr_6    <= 11'd0 ;
                                 rd_ram_addr_7    <= 11'd0 ;
                                 rd_ram_addr_8    <= 11'd0 ;                            
                              
                       end
                       ram_1_to_sdram : //bank0
                       begin
                              //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd0; //bank0
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_1}, 9'd0}; //在0行和4095行之间循环

                             //产生读取存储数据的ram信号 ，然后直接赋值给wr_fifo_wr_req，写进sdram的fifo中
                              if( wr_count_burst_1 < burst_num ) //地址复位信号有效后，开始写入fifo,写入一行的数据,就512个数据
                              begin
                                wr_count_burst_1      <=  wr_count_burst_1 + 1'b1 ;
                              //   rd_ram_addr_1         <=   rd_ram_addr_1 + 1'b1 ;
                                rd_ram_wr_req_1       <=   1'b1  ;
                              end
                              else if(wr_count_burst_1 >= burst_num) 
                              begin                               
                                 wr_count_burst_1    <=  burst_num  ;
                                 rd_ram_wr_req_1  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_1)
                               begin
                                  rd_ram_addr_1         <=   rd_ram_addr_1 + 1'b1 ;

                               end
                                 

                             //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_1   <= 11'd0;
                                row_addr_reg_1  <=    row_addr_reg_1 + 1'b1; //写完一行后,行地址加1
                              end
                             
                              //写进sdram的fifo时，延长一个周期，并选择通道1的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_1 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_1   ;
                              // //测试
                              //  wr_fifo_wr_req         <=   rd_ram_wr_req_1 ;  //为了和数据对齐
                              //  wr_fifo_wr_data        <=   rd_ram_data_1   ;                               
                              
                       end
                       ram_2_to_sdram : //bank0
                       begin
                              //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd0; //bank0
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_2}, 9'd0}; //在4096行和8191行之间循环

                             //产生读取存储数据的ram信号 ，然后直接赋值给wr_fifo_wr_req，写进sdram的fifo中
                              if( wr_count_burst_2 < burst_num ) //地址复位信号有效后，开始写入fifo,写入一行的数据,就512个数据
                              begin
                                wr_count_burst_2      <=  wr_count_burst_2 + 1'b1 ;
                              //   rd_ram_addr_2         <=   rd_ram_addr_2 + 1'b1 ;
                                rd_ram_wr_req_2       <=   1'b1  ;
                              end
                              else if(wr_count_burst_2 >= burst_num) 
                              begin                               
                                 wr_count_burst_2    <=  burst_num  ;
                                 rd_ram_wr_req_2  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_2)
                               begin
                                  rd_ram_addr_2         <=   rd_ram_addr_2 + 1'b1 ;
                               end

                             //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_2   <= 11'd0;
                                row_addr_reg_2  <=    row_addr_reg_2 + 1'b1; //写完一行后,行地址加1
                              end
                             
                              //写进sdram的fifo时，延长一个周期，并选择通道1的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_2      ; 
                               wr_fifo_wr_req_delay_delay   <=   wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_2        ;

                       end 
                       ram_3_to_sdram : //bank1
                       begin
                            //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd1; //bank1
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_3}, 9'd0}; //在0行和4095行之间循环

                             //产生读取存储数据的ram信号 ，然后直接赋值给wr_fifo_wr_req，写进sdram的fifo中
                              if( wr_count_burst_3 < burst_num ) //地址复位信号有效后，开始写入fifo,写入一行的数据,就512个数据
                              begin
                                wr_count_burst_3      <=  wr_count_burst_3 + 1'b1 ;
                              //   rd_ram_addr_3         <=   rd_ram_addr_3 + 1'b1 ;
                                rd_ram_wr_req_3       <=   1'b1  ;
                              end
                              else if(wr_count_burst_3 >= burst_num) 
                              begin                               
                                 wr_count_burst_3    <=  burst_num  ;
                                 rd_ram_wr_req_3  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_3)
                               begin
                                  rd_ram_addr_3         <=   rd_ram_addr_3 + 1'b1 ;
                               end
                              //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_3   <= 11'd0;
                                row_addr_reg_3  <=    row_addr_reg_3 + 1'b1; //写完一行后,行地址加1
                              end
                             
                              //写进sdram的fifo时，延长一个周期，并选择通道1的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_3      ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_3        ;   
                       end  
                       ram_4_to_sdram : //bank1
                       begin
                              //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd1; //bank1
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_4}, 9'd0}; //在4096行和8191行之间循环

                             //产生读取fifo信号
                              if( wr_count_burst_4 < burst_num ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_4      <=  wr_count_burst_4 + 1'b1 ;
                              //   rd_ram_addr_4         <=   rd_ram_addr_4 + 1'b1 ;
                                rd_ram_wr_req_4    <= 1'b1  ;
                              end
                              else if(wr_count_burst_4 >= burst_num) 
                              begin                               
                                 wr_count_burst_4    <=  burst_num  ;
                                 rd_ram_wr_req_4  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_4)
                               begin
                                 rd_ram_addr_4         <=   rd_ram_addr_4 + 1'b1 ;
                               end
                              //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_4   <= 11'd0;
                                row_addr_reg_4  <=   row_addr_reg_4 + 1'b1; //写完一行后,行地址加1
                              end

                              //写进sdram的fifo时，延长一个周期，并选择通道4的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_4 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_4   ;
                       end
                       ram_5_to_sdram : //bank2
                       begin
                            //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd2; //bank2
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_5}, 9'd0}; //在0行和4095行之间循环

                             //产生读取fifo信号
                              if( wr_count_burst_5 < burst_num ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_5      <=  wr_count_burst_5 + 1'b1 ;
                              //   rd_ram_addr_5         <=   rd_ram_addr_5 + 1'b1 ;
                                rd_ram_wr_req_5    <= 1'b1  ;
                              end
                              else if(wr_count_burst_5 >= burst_num) 
                              begin                               
                                 wr_count_burst_5    <=  burst_num  ;
                                 rd_ram_wr_req_5  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_5)
                               begin
                                  rd_ram_addr_5         <=   rd_ram_addr_5 + 1'b1 ;
                               end                              
                               //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_5   <= 11'd0;
                                row_addr_reg_5  <=   row_addr_reg_5 + 1'b1; //写完一行后,行地址加1
                              end
                           
                              //写进sdram的fifo时，延长一个周期，并选择通道5的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_5 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_5   ;
                       end 
                       ram_6_to_sdram : //bank2
                       begin
                            //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd2; //bank2
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_6}, 9'd0}; //在4096行和8191行之间循环

                             //产生读取fifo信号
                              if( wr_count_burst_6 < burst_num ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_6      <=  wr_count_burst_6 + 1'b1 ;
                              //   rd_ram_addr_6         <=   rd_ram_addr_6 + 1'b1 ;
                                rd_ram_wr_req_6    <= 1'b1  ;
                              end
                              else if(wr_count_burst_6 >= burst_num) 
                              begin                               
                                 wr_count_burst_6    <=  burst_num  ;
                                 rd_ram_wr_req_6  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_6)
                               begin
                                   rd_ram_addr_6         <=   rd_ram_addr_6 + 1'b1 ;
                               end                                 
                              //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_6   <= 11'd0;
                                row_addr_reg_6  <=   row_addr_reg_6 + 1'b1; //写完一行后,行地址加1
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道6的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_6 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_6   ;
                       end  
                       ram_7_to_sdram : //bank3
                       begin
                              //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd3; //bank3
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b0, row_addr_reg_7}, 9'd0}; //在0行和4095行之间循环

                             //产生读取fifo信号
                              if( wr_count_burst_7 < burst_num ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_7      <=  wr_count_burst_7 + 1'b1 ;
                              //   rd_ram_addr_7         <=   rd_ram_addr_7 + 1'b1 ;
                                rd_ram_wr_req_7    <= 1'b1  ;
                              end
                              else if(wr_count_burst_7 >= burst_num) 
                              begin                               
                                 wr_count_burst_7    <=  burst_num  ;
                                 rd_ram_wr_req_7  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_7)
                               begin
                                   rd_ram_addr_7         <=   rd_ram_addr_7 + 1'b1 ;
                               end                               
                               //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_7   <= 11'd0;
                                row_addr_reg_7  <=   row_addr_reg_7 + 1'b1; //写完一行后,行地址加1
                              end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道7的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_7 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_7   ;
                       end
                       ram_8_to_sdram : //bank3
                       begin
                            //写入sdram的bank地址寄存器
                              bank_addr_reg <= 2'd3; //bank3
                              sdram_wr_b_addr  <=  {bank_addr_reg, {1'b1, row_addr_reg_8}, 9'd0}; //在4096行和8191行之间循环
                              
                             //产生读取fifo信号
                              if( wr_count_burst_8 < burst_num ) //地址复位信号有效后，开始写入fifo
                              begin
                                wr_count_burst_8      <=  wr_count_burst_8 + 1'b1 ;
                              //   rd_ram_addr_8         <=   rd_ram_addr_8 + 1'b1 ;
                                rd_ram_wr_req_8    <= 1'b1  ;
                              end
                              else if(wr_count_burst_8 >= burst_num) 
                              begin                               
                                 wr_count_burst_8    <=  burst_num  ;
                                 rd_ram_wr_req_8  <= 1'b0 ;   
                              end
                               //根据rd_ram_wr_req_1增加读取ram的地址
                               if(rd_ram_wr_req_8)
                               begin
                                  rd_ram_addr_8         <=   rd_ram_addr_8 + 1'b1 ;
                               end   

                             //写完后清零计数器，并增加sdram地址
                              if(wr_end)
                              begin
                                wr_count_burst_8   <= 11'd0;
                                row_addr_reg_8  <=   row_addr_reg_8 + 1'b1; //写完一行后,行地址加1
                            end
                         
                              //写进sdram的fifo时，延长一个周期，并选择通道8的数据
                               wr_fifo_wr_req_delay         <=   rd_ram_wr_req_8 ; 
                               wr_fifo_wr_req_delay_delay   <=  wr_fifo_wr_req_delay ;
                               wr_fifo_wr_req               <=   wr_fifo_wr_req_delay_delay ;  //为了和数据对齐   需要延长两个周期，因为ram设置时是寄存器输出
                               wr_fifo_wr_data              <=   rd_ram_data_8   ;
                       end 
                       wait_to_burst   :
                       begin
                            //等待状态，保持所有信号不变
                            wr_fifo_wr_req  <= 1'b0;    //写fifo信号清零
                       end
                       write_done      :
                       begin

                       end
                       all_write_done  :
                       begin
                            wr_fifo_wr_req  <= 1'b0;    //写fifo信号清零
                           write_complete   <= 1'b1 ;
                       end
                       default         :
                       begin
                            wr_fifo_wr_req  <= 1'b0;    //写fifo信号清零    
                            rd_ram_wr_req_1 <= 1'b0;
                            rd_ram_wr_req_2 <= 1'b0;
                            rd_ram_wr_req_3 <= 1'b0;
                            rd_ram_wr_req_4 <= 1'b0;
                            rd_ram_wr_req_5 <= 1'b0;
                            rd_ram_wr_req_6 <= 1'b0;
                            rd_ram_wr_req_7 <= 1'b0;
                            rd_ram_wr_req_8 <= 1'b0;
                       end

           endcase

//write_complete


endmodule