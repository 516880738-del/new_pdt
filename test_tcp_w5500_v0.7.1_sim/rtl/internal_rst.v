
module internal_rst
(
    input  wire sys_clk   ,
    input  wire sys_rst_n ,
    output wire n_rst   
);

 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//

 //reg define 
 reg [30:0] counter;



 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

// //counter :仿真用
//  always @(posedge usb_clk_60m)
//        if(!sys_rst_n)
//          counter <= 31'd0;
//        else if(counter == 8) //仿真用
//          counter <= counter;
//        else if(counter <= 8)
//          counter <= counter + 1'b1 ; 


 //counter :实际用
 always @(posedge sys_clk or negedge sys_rst_n )
      if(!sys_rst_n)
         counter <= 31'd0 ;
   //   else  if(counter == 50_000_000) //1s时间
      else  if(counter == 250_000_000) //5s时间
         counter <= counter;
    //   else if(counter <= 25_000_000) //0.5s时间到了复位
       else if(counter <= 125_000_000) //2.5s时间到了复位
         counter <= counter + 1'b1 ; 



//usb_rst_n:
// assign    n_rst = (counter < 25_000_000) ? 1'b0 : 1'b1 ;   
assign    n_rst = (counter < 125_000_000) ? 1'b0 : 1'b1 ;  
//assign    usb_rst_n = (counter < 4) ? 1'b0 : 1'b1 ;  //测试用    





endmodule