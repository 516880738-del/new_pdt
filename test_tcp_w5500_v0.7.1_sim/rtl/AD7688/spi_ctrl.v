module spi_ctrl
(
    input    wire         sys_clk     ,
    input    wire         sys_rst_n   ,
    input    wire         pi_flag     ,
    input    wire [15:0]  pi_data     ,
    input    wire         miso        ,
    output   reg          cs_n        ,
    output   reg          sck         ,
    output   reg          mosi        ,
    output   wire         spi_tx_done ,
    output   wire         po_flag     ,
    output   wire [15:0]  po_data   
);
//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//
parameter spi_bit_cnt = 10'd79 ;          //8位  SPI频率为5Mhz  分频系数为10
parameter spi_bit_cnt1 = spi_bit_cnt *2 ; //16位 SPI频率为5Mhz
//状态机
parameter Idle      = 4'b0001 ;
parameter Cs_Neg    = 4'b0010 ;
parameter data_send = 4'b0100 ;
parameter Cs_Pos    = 4'b1000 ;
//AD7688测试寄存器
parameter ad7688_rst = 16'h7788 ; //非法指令，返回0x0E00

 //reg define
 reg [3:0 ] state       ;  //字节计数器
 reg [7:0 ] cnt_clk     ;  //状态机状态
 reg [4:0 ] cnt_byte    ;  //系统时钟计数器
 reg [7:0 ] cnt_sck     ;  //串行时钟计数器
 reg [3:0 ] cnt_bit     ;  //比特计数器
 reg [15:0] recive_data ; 
 reg        data_vald   ;

//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//

//cnt_clk: 需要sck的时钟频率为5M , 发送完8bit信号需要的时间为 1600ns  计数最大为
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
           cnt_clk <= 8'd0 ;
         else if(cnt_clk == spi_bit_cnt1)
           cnt_clk <= 8'd0 ;
         else if(state !=Idle)
           cnt_clk <= cnt_clk + 1'b1 ;

//cnt_byte
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           cnt_byte <= 5'd0; 
        // else if(cnt_clk == spi_bit_cnt1&& cnt_byte == 5'd3)
        else if(cnt_clk == spi_bit_cnt1&& cnt_byte ==5'd2)
           cnt_byte <= 5'd0;  
        else if(cnt_clk == spi_bit_cnt1) 
           cnt_byte <= cnt_byte + 1'b1 ;


 //状态机
 always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          state <= Idle ;
        else 
              case(state)
                   //Idle
                   Idle      : if(pi_flag)
                                  state <= Cs_Neg ;
                               else 
                                  state <= Idle ; 
                   //Cs_Neg
                   Cs_Neg    : if(cnt_byte == 5'd0 && cnt_clk == spi_bit_cnt1)
                                  state <= data_send ;
                                else 
                                  state <= Cs_Neg   ;
                   //data_send
                   data_send : if(cnt_byte ==5'd1&& cnt_clk == spi_bit_cnt1)
                                  state <= Cs_Pos ;
                               else  
                                  state <= data_send ;
                   //Cs_Pos
                   Cs_Pos    : if(cnt_byte == 5'd2&& cnt_clk == spi_bit_cnt1)
                                  state <= Idle ;
                               else 
                                  state <= Cs_Pos ;
                   default : state <= Idle ;
              endcase 

//cnt_sck :
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
           cnt_sck <= 8'd0;
         else if(cnt_sck == 8'd9)
           cnt_sck <= 8'd0 ;
         else if(state == data_send && cnt_clk <= spi_bit_cnt1)
           cnt_sck <= cnt_sck + 1'b1 ;
//sck :
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
         sck <= 1'b0 ;
        else if(cnt_sck <=4)
         sck <= 1'b0 ;
        else if(cnt_sck >4)
         sck <= 1'b1 ;

//cnt_bit:
always @(posedge sys_clk or negedge  sys_rst_n)
        if(!sys_rst_n)
          cnt_bit <= 4'd0 ;
        else if(cnt_sck == 4'd5)
          cnt_bit <= cnt_bit + 1'b1 ;

//mosi
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           mosi <= 1'b0 ;
        else if (state == data_send && cnt_sck ==8'd0)  //cnt_sck==8'd0，表示在下降沿改变数据
          //  mosi <= ad7688_rst[15-cnt_bit];
           mosi <= pi_data[15-cnt_bit];   //先发送高位       
        else if(state != data_send)
             mosi <= 1'b0 ;

//cs_n :
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          cs_n <= 1'b1 ;
        else if(state ==Cs_Neg)
          cs_n <= 1'b0 ;
        else if(state == Cs_Pos && cnt_clk == spi_bit_cnt1)
          cs_n <= 1'b1 ;

//recive_data:
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n) 
           recive_data <= 16'h00 ;
         else if(state ==data_send && cnt_sck ==8'd5)
           recive_data <= {recive_data[14:0],miso}; //左移

//data_vald
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
           data_vald <= 1'b0;
          else if(state ==data_send && cnt_clk==spi_bit_cnt1)
           data_vald <= 1'b1;
          else 
           data_vald <= 1'b0;

//po_flag
assign po_flag = data_vald ;

//po_data
assign po_data= recive_data;


//spi_tx_done
assign spi_tx_done=(cnt_byte == 5'd2)&& (cnt_clk == spi_bit_cnt1) ;
endmodule