module trig_channel_set
(
  input   wire  [3:0 ]    set_trig_channel ,
  input   wire  [31:0]    data0_received   ,
  input   wire  [31:0]    data1_received   ,
  input   wire  [31:0]    data2_received   ,
  input   wire  [31:0]    data3_received   ,
  output  reg   [31:0]    trig_channel   
);

always @(*)
   case (set_trig_channel)
                         4'b0000 : trig_channel <= data0_received ;  //通道1触发
                            
                         4'b0001:  trig_channel <= data1_received ;  //通道2触发
                            
                         4'b0011 : trig_channel <= data2_received ;  //通道3触发
                           
                         4'b0100 : trig_channel <= data3_received ;  //通道4触发


   default :               trig_channel <= data0_received ;
   endcase

endmodule