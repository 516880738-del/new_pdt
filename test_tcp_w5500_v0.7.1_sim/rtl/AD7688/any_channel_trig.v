module any_channel_trig
(
    input    wire            sys_clk          ,  //系统时钟 50Mhz
    input    wire            sys_rst_n        ,  //全局复位
    input    wire            trig_flag        ,  //开始采样信号
    input    wire            sample_done      ,  //采样完成信号
    input    wire  [31:0]    trig_level       ,  //上位机输入的触发电平
    input    wire            end_trig         ,  //结束触发信号 一个时钟
    input    wire  [3:0 ]    set_trig_channel ,
    input    wire  [31:0]    data0_received   ,
    input    wire  [31:0]    data1_received   ,
    input    wire  [31:0]    data2_received   ,
    input    wire  [31:0]    data3_received   ,
    output   wire            trig_random        //任意通道的触发信号，一个脉冲
);
//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//

parameter  idle          = 4'b0001 ;
parameter  wait_trig     = 4'b0010 ;
parameter  compare_level = 4'b0100 ;
parameter  trig          = 4'b1000 ;


//wire define
//通道的符号位
wire trig_signed0 = data0_received[23] ;  //通道1的符号位
wire trig_signed1 = data1_received[23] ;  //通道2的符号位
wire trig_signed2 = data2_received[23] ;  //通道3的符号位
wire trig_signed3 = data3_received[23] ;  //通道4的符号位

//通道的触发电平值（正值）
wire [22:0] trig_value0 =  data0_received[22:0] ; //通道1的电平值
wire [22:0] trig_value1 =  data1_received[22:0] ; //通道2的电平值
wire [22:0] trig_value2 =  data2_received[22:0] ; //通道3的电平值
wire [22:0] trig_value3 =  data3_received[22:0] ; //通道4的电平值


//
reg [3:0]    state  ;

//状态机
always @(posedge sys_clk or negedge sys_rst_n)
   if(!sys_rst_n)
      state <= idle ;
   else  
       case (state)
                    idle          :   //if(set_trig_channel == 4'b0011) 
                                      if(set_trig_channel == 4'b0100) 
                                         state <= wait_trig ;
                                      else 
                                         state <= idle ;
                    wait_trig :  
                                     if(trig_flag ) 
                                         state <= compare_level ;
                                      else 
                                         state <= wait_trig ;

                    compare_level :                
                                   begin
                                      //通道1
                                      if(trig_signed0 == 1'b0)
                                      begin
                                          if(trig_value0 >= trig_level)
                                                state <= trig ;
                                               else 
                                              state <= compare_level ; 
                                      end
                                      //通道2
                                      if(trig_signed1 == 1'b0)
                                      begin
                                          if(trig_value1 >= trig_level)
                                              state <= trig ;
                                               else 
                                              state <= compare_level ;
                                      end
                                      //通道3
                                      if(trig_signed2 == 1'b0)
                                      begin
                                           if(trig_value2 >= trig_level)
                                              state <= trig ;
                                               else 
                                              state <= compare_level ;
                                      end 
                                      //通道4
                                      if(trig_signed3 == 1'b0)
                                      begin
                                          if(trig_value3 >= trig_level)
                                              state <= trig ;
                                               else 
                                              state <= compare_level ;
                                      end               
                                      //结束触发
                                      if(end_trig) 
                                          state <= idle ;
                                          
                                     end                                                                              
                    trig          :       
                    begin
                        if(sample_done)
                          state <= idle ;
                        else
                          state <= trig ;
                    end

            default               :  state <= idle ;      
       endcase


//trig_random ：任意通道的触发信号，一个脉冲
assign trig_random = (state == trig) ;




endmodule