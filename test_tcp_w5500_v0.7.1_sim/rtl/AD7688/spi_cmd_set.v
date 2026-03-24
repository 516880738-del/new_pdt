module spi_cmd_set
(
    input    wire         sys_clk     , //系统时钟 50Mhz
    input    wire         sys_rst_n   , //全局复位
    input    wire         set_en      , //开始设置 一个时钟信号
    input    wire         standby_en  ,
    input    wire [15:0]  set_freq    , //需要设置的时钟频率
    //连接到spi发射模块
    input    wire         spi_tx_done , //SPI的发射结束信号
    output   reg          po_flag     , //SPI的发射开始信号
    output   reg  [15:0]  po_data     , //SPI的发射数据
    output   wire         trig_flag    //等数据稳定后开始，给触发模块型号
);

//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//
parameter  idle               = 26'b00_0000_0000_0000_0000_0000_0001 ;
parameter  rst_cmd1_en        = 26'b00_0000_0000_0000_0000_0000_0010 ; //复位1 
parameter  rst_cmd1           = 26'b00_0000_0000_0000_0000_0000_0100 ;  
parameter  rst_cmd1_delay     = 26'b00_0000_0000_0000_0000_0000_1000 ;//发送完成需要延时一会
parameter  rst_cmd2_en        = 26'b00_0000_0000_0000_0000_0001_0000 ; //复位2
parameter  rst_cmd2           = 26'b00_0000_0000_0000_0000_0010_0000 ;
parameter  rst_cmd2_delay     = 26'b00_0000_0000_0000_0000_0100_0000 ;  //发送完成需要延时一会   复位完成之后，至少需要1.56ms的ADC启动时间
parameter  mode_cmd_en        = 26'b00_0000_0000_0000_0000_1000_0000 ;  //设置通道模式
parameter  mode_cmd           = 26'b00_0000_0000_0000_0001_0000_0000 ;  //设置通道模式
parameter  mode_cmd_delay     = 26'b00_0000_0000_0000_0010_0000_0000 ;  //发送完成需要延时一会
parameter  dec_cmd_en         = 26'b00_0000_0000_0000_0100_0000_0000 ;  //设置通道抽取率
parameter  dec_cmd            = 26'b00_0000_0000_0000_1000_0000_0000 ;  //设置通道抽取率
parameter  dec_cmd_delay      = 26'b00_0000_0000_0001_0000_0000_0000 ;  //发送完成需要延时一会
parameter  dclk_div_cmd_en    = 26'b00_0000_0000_0010_0000_0000_0000 ;  //设置数据的输出速率
parameter  dclk_div_cmd       = 26'b00_0000_0000_0100_0000_0000_0000 ;  //设置数据的输出速率 256k的最小数据输出速率为8.192Mhz 为MCLK /4
parameter  dclk_div_cmd_delay = 26'b00_0000_0000_1000_0000_0000_0000 ;  //发送完成需要延时一会
parameter  standby_cmd_en     = 26'b00_0000_0001_0000_0000_0000_0000 ;  //采集完成后设置为待机模式
parameter  standby_cmd        = 26'b00_0000_0010_0000_0000_0000_0000 ;  //采集完成后设置为待机模式
parameter  standby_cmd_delay  = 26'b00_0000_0100_0000_0000_0000_0000 ;  //发送完成需要延时一会
parameter  sync_cmd1_en       = 26'b00_0000_1000_0000_0000_0000_0000 ;  //同步信号1
parameter  sync_cmd1          = 26'b00_0001_0000_0000_0000_0000_0000 ;  //同步信号1
parameter  sync_cmd1_delay    = 26'b00_0010_0000_0000_0000_0000_0000 ;  //采集完成后设置为待机模式
parameter  sync_cmd2_en       = 26'b00_0100_0000_0000_0000_0000_0000 ;  //同步信号1
parameter  sync_cmd2          = 26'b00_1000_0000_0000_0000_0000_0000 ;  //同步信号1
parameter  sync_cmd2_delay    = 26'b01_0000_0000_0000_0000_0000_0000 ;  //
parameter  trig_cmd           = 26'b10_0000_0000_0000_0000_0000_0000 ;  // 延时1秒发射触发信号
//SPI发射数据定义
parameter rst_cmd1_data    = 16'h0603;  //复位指令1
parameter rst_cmd2_data    = 16'h0602;  //复位指令2
parameter standby_cmd_data = 16'h00ff;  //采集完成后设置为待机模式
parameter sync_cmd1_data   = 16'h0600;  //同步信号后才生效
parameter sync_cmd2_data   = 16'h0680;  //同步信号后才生效
parameter dclk_div_data    = 16'h0701;  //设置数据的输出速率 32.768/4分频 = 8.192M 


//延时长度
parameter delay_value  = 20'd100_0000 ;  //20ms  50MHhz 20ns x 10的6次方 = 2 x10的7次方 = 20ms
// parameter delay_value1 = 40'd9900_0000 ;  //2s  50MHhz 20ns x 100的5次方 = 20 x10的7次方 = 20ms x100=2s
//parameter delay_value1 = 40'd4900_0000 ;  //1s  50MHhz 20ns x 50的5次方 = 10 x10的7次方 = 10ms x100=1s
parameter delay_value1 = 40'd2500_0000 ;  //0.5s  50MHhz 20ns x 25的5次方 = 25 x10的7次方 = 50ms x10=0.5s
//parameter delay_value1 = 40'd1000_0000 ;  //20ms  50MHhz 20ns x 10的7次方 = 25 x10的7次方 = 20ms x10=200ms
//reg define
reg [25:0]   state     ;
reg [19:0]   delay_cnt ;
reg [15:0]   mode_cmd_data ;  //模式寄存器 设置为中速模式
reg [15:0]   dec_cmd_data  ;  //设置抽样频率 为64K
reg [39:0]   delay_cnt1 ;     //延时一秒输出
 //reg define  复位
 reg [30:0] counter;


 //usb_rst_n:
wire    ad7688_rst_n = (counter == 24_000_000)? 1'b1 : 1'b0;   
//assign    usb_rst_n = (counter < 4) ? 1'b0 : 1'b1 ;  //测试用  


 //counter :ad7688复位使用
 always @(posedge sys_clk or negedge sys_rst_n)
     if(!sys_rst_n)
         counter <= 25'd0;
      else if (counter == 25_000_000)
         counter <= 26_000_000;
       else if(counter <= 25_000_000)
        counter <= counter + 1'b1 ; 

 //状态机
 always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          state <= idle ;
        else 
              case(state)
                   //Idle
                   idle        :  
                                   //if(ad7688_rst_n)
                                   if(set_en)
                                   state <= rst_cmd1_en ;
                                 else 
                                   state <= idle        ; 
                   //rst_cmd1_en
                   rst_cmd1_en :  state <= rst_cmd1     ;
                   //rst_cmd1
                   rst_cmd1    : if(spi_tx_done)
                                   state <= rst_cmd1_delay ;
                                 else
                                   state <= rst_cmd1    ; 
                  //需要加延时
                   rst_cmd1_delay :if(delay_cnt == delay_value)
                                      state <= rst_cmd2_en ;
                                  else 
                                       state <= rst_cmd1_delay ;
                   //rst_cmd2_en
                   rst_cmd2_en :   state <= rst_cmd2    ;
                   //rst_cmd2
                   rst_cmd2    : if(spi_tx_done)
                                   state <= rst_cmd2_delay ;
                                 else
                                   state <= rst_cmd2    ; 
                  //需要加延时  复位完成之后，至少需要1.56ms的ADC启动时间
                   rst_cmd2_delay :if(delay_cnt == delay_value)
                                      state <= mode_cmd_en ;
                                  else 
                                       state <= rst_cmd2_delay ;                 
                   //mode_cmd_en
                   mode_cmd_en :   state <= mode_cmd    ;
                    //mode_cmd
                   mode_cmd    :  if(spi_tx_done)
                                   state <= mode_cmd_delay  ;
                                 else
                                   state <= mode_cmd    ; 
                  //需要加延时
                   mode_cmd_delay :if(delay_cnt == delay_value)
                                      state <= dec_cmd_en ;
                                  else 
                                       state <= mode_cmd_delay ;    
                    //dec_cmd_en
                   dec_cmd_en  :   state <= dec_cmd     ;
                    //dec_cmd
                   dec_cmd     : if(spi_tx_done)
                                   state <= dec_cmd_delay;
                                 else
                                   state <= dec_cmd     ;  
                  //需要加延时
                   dec_cmd_delay :if(delay_cnt == delay_value)
                                      state <= dclk_div_cmd_en ;
                                  else 
                                       state <= dec_cmd_delay ;
                    //dclk_div_cmd_en                  
                    dclk_div_cmd_en :state <= dclk_div_cmd     ;
                    //设置数据的输出速率
                    dclk_div_cmd : 
                                  if(spi_tx_done)
                                     state <= dclk_div_cmd_delay;
                                  else
                                     state <= dclk_div_cmd     ; 
                    //需要加延时
                    dclk_div_cmd_delay :if(delay_cnt == delay_value)
                                            state <= sync_cmd1_en ;
                                        else 
                                             state <= dclk_div_cmd_delay ;

                    // standby_cmd   待机模式指令
                    standby_cmd_en :  state <= standby_cmd   ;              
                    standby_cmd    :  if(spi_tx_done)
                                        state <= standby_cmd_delay;
                                      else
                                        state <= standby_cmd     ;  
                      //需要加延时                    
                    standby_cmd_delay : if(delay_cnt == delay_value)
                                         // state <= sync_cmd1_en ; 
                                           state <= idle ;    //发送完成后需要同步
                                        else 
                                          state <= standby_cmd_delay ;
                   //sync_cmd1
                   sync_cmd1_en:   state <= sync_cmd1   ;
                    //sync_cmd1
                   sync_cmd1   :  if(spi_tx_done)
                                   state <= sync_cmd1_delay;
                                 else
                                   state <= sync_cmd1   ;  
                     //需要加延时
                   sync_cmd1_delay :if(delay_cnt == delay_value)
                                      state <= sync_cmd2_en ;
                                  else 
                                       state <= sync_cmd1_delay ;                  
                   //sync_cmd2_en
                   sync_cmd2_en:   state <= sync_cmd2   ;
                     //sync_cmd2
                   sync_cmd2   :  if(spi_tx_done)
                                   state <= sync_cmd2_delay        ;
                                 else
                                   state <= sync_cmd2   ; 
                          //需要加延时
                   sync_cmd2_delay :if(delay_cnt1 == delay_value1)
                                      state <= trig_cmd ;
                                  else 
                                       state <= sync_cmd2_delay ; 
                    trig_cmd   :     state <= idle ;               
                       
                   default : state <= idle              ;
              endcase 
//delay_cnt
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
            delay_cnt <= 20'd0;
          else if(delay_cnt == delay_value)  //0.02us 50Mhz 20ns
            delay_cnt <= 20'd0;
          else if((state ==rst_cmd1_delay)||(state ==rst_cmd2_delay)||(state ==mode_cmd_delay)||(state ==dec_cmd_delay)||(state ==sync_cmd1_delay)||(state ==standby_cmd_delay)||(state ==dclk_div_cmd_delay) )
            delay_cnt <= delay_cnt + 1'b1;

//  mode_cmd_data ;  //模式寄存器 设置为快速模式
//  dec_cmd_data  ;  //设置抽样频率 为256K
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
        begin
          //  mode_cmd_data  <=16'h0422;  //中速模式
          //  dec_cmd_data   <=16'h0109;  //64k
             mode_cmd_data  <=16'h0433;  //设置为快速模式
             dec_cmd_data    <=16'h0108;  //带宽滤波器
            // mode_cmd_data  <=16'h0433; 
            // dec_cmd_data    <=16'h0100;  
        end
        else 
          case(set_freq[3:0])
                        4'b0000  :   //64K 采样频率
                                   begin
                                      // mode_cmd_data  <=16'h0422; 
                                      // dec_cmd_data   <=16'h0109;
                                       mode_cmd_data  <=16'h0433; 
                                       dec_cmd_data    <=16'h0108;  
                                   end
                        4'b0001  :
                                   begin
                                      // mode_cmd_data  <=16'h0422; 
                                      // dec_cmd_data   <=16'h0109; 
                                       mode_cmd_data  <=16'h0433; 
                                       dec_cmd_data    <=16'h0108; 
                                   end
                        4'b0010  :
                                   begin
                                      // mode_cmd_data  <=16'h0422; 
                                      // dec_cmd_data   <=16'h0109; 
                                       mode_cmd_data  <=16'h0433; 
                                       dec_cmd_data    <=16'h0108; 
                                   end
                        4'b0100  :
                                  begin
                                    //  mode_cmd_data  <=16'h0422; 
                                    //  dec_cmd_data   <=16'h0109;
                                     mode_cmd_data  <=16'h0433; 
                                     dec_cmd_data    <=16'h0100;  
                                  end
            endcase           
  
         


//pi_flag
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
        begin
            po_flag  <= 1'b0 ;
            po_data  <= 16'h00;
        end
        else if(state == rst_cmd1_en)     // 发送 复位1信号 
        begin
             po_flag  <= 1'b1 ;
             po_data  <= rst_cmd1_data;
        end  
        else if(state == rst_cmd2_en)    // 发送 复位2信号 复位完成之后，至少需要1.56ms的ADC启动时间
        begin
             po_flag  <= 1'b1 ;
             po_data  <= rst_cmd2_data;  
        end 
       else if(state == mode_cmd_en)     //发送 模式寄存器信号
        begin
             po_flag  <= 1'b1 ;
             po_data  <= mode_cmd_data;
        end  
        else if(state == dec_cmd_en)     //发送 设置抽样频率信号
        begin
             po_flag  <= 1'b1 ;
             po_data  <= dec_cmd_data;
        end 
        else if(state == dclk_div_cmd_en)     //发送 设置数据的输出速率
        begin
             po_flag  <= 1'b1 ;
             po_data  <= dclk_div_data;
        end 
        else if(state == standby_cmd_en)     //发送 待机模式指令
        begin
             po_flag  <= 1'b1 ;
             po_data  <= standby_cmd_data;
        end   
        else if(state == sync_cmd1_en)   //发送 同步信号信号
        begin
             po_flag  <= 1'b1 ;
             po_data  <= sync_cmd1_data;
        end   
        else if(state == sync_cmd2_en)   //发送 同步信号信号
        begin
             po_flag  <= 1'b1 ;
             po_data  <= sync_cmd2_data;
        end       
        else
             po_flag  <= 1'b0 ;


//delay_cnt1 ;  //延时一秒输出
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n)
            delay_cnt1 <= 40'd0;
          else if(delay_cnt1 == delay_value1)  //0.02us 50Mhz 20ns 
            delay_cnt1 <= 40'd0;
          else if(state ==sync_cmd2_delay )
            delay_cnt1 <= delay_cnt1 + 1'b1;

 assign   trig_flag =  (state == trig_cmd ) ;







 
endmodule