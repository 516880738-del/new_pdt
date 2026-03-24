/*********************************************************************
* @Company:	WuHan Y-LINK Technology CO.,Ltd
			Copyright(c) 2008, 岩联技术, All right reserved
* @Author:	wangli
* @File Name: continuous_sample_ctrl	
* @Module Name:	continuous_sample_ctrl
* @Description:	continuous_sample_ctrl
* @Development Tools:	Quartus II 18.1.0 Build 625
* @Revision History:	
//修改记录
1，修改sample_num_cnt的清零条件，否则sample_end获取不到使能条件；
2，start_sample打拍同步，解决跨时域的信号同步（亚稳态），
触发器的建立时间和保持时间在时钟上升沿左右定义了一个时间窗口，如果触发器的数据输入端口上数据在这个时间窗口内发生变化（或者数据更新），那么就会产生时序违规。
3,添加clear_count ，清零计数器
4，将trig_sample_ctrl的data_generate初始化为32’d1，否则时序违例
5，调换原始ad和激励ad的通道顺序
6，使用外部的时钟采样
7,根据start_sample信号清零抽样计数器，保持所有采集板卡的一致性
8,添加采集状态指示灯
*********************************************************************/
module continuous_sample_ctrl 
#(
   parameter wr_width = 11
)
( 
    input   wire                 sys_clk             ,
    input   wire                 sys_rst_n           ,
    //时钟选择
    input   wire  [1:0]         clk_select           ,
    //外部1M晶振
    input   wire                 external_1M         ,
    input   wire                 start_sample        ,
    input   wire                 clear_sample_signal ,
    input  wire                  clear_count ,
    input   wire [15:0]          sample_nb           ,   //设置采样点数
    input   wire [31:0]          set_freq            ,   //设置采样频率
    //ad模块输入的原始数据
    input   wire [31:0]          pi_data0            ,
    input   wire [31:0]          pi_data1            ,
    input   wire [31:0]          pi_data2            ,
    input   wire [31:0]          pi_data3            ,
    input   wire [31:0]          pi_data4            ,
    input   wire [31:0]          pi_data5            ,
    input   wire [31:0]          pi_data6            ,
    input   wire [31:0]          pi_data7            ,
    //写入ram的数据
    output  wire [31:0]          po_data0            ,
    output  wire [31:0]          po_data1            ,
    output  wire [31:0]          po_data2            ,
    output  wire [31:0]          po_data3            ,
    output  wire [31:0]          po_data4            ,
    output  wire [31:0]          po_data5            ,
    output  wire [31:0]          po_data6            ,
    output  wire [31:0]          po_data7            ,
    output  reg                  po_flag             ,  //写ram的有效信号
    output  reg  [wr_width-1:0]  po_addr             ,  // 地址循环计数器 写ram的有效地址 为2048（0-2047） 11位地址  ram的长度要比采样的长度大，否则无法完全存储到触发前的数据
    output  reg  [wr_width-1:0]  trig_addr           ,  //触发地址
    input   wire                 data_vald           ,
    output  wire                 sample_done         ,
    input   wire                 trig_flag           ,  //等数据稳定后开始，给触发模块型号
    output reg  [7:0 ]           sample_done_signal  ,  //应答的数据
    //采集状态指示灯
    output  reg                  o_sample_status_led    

);
 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//
localparam  Idle         = 6'b00_0001 ;
localparam  start        = 6'b00_0010 ;
localparam  sample_delay = 6'b00_0100 ;
localparam  sample_count = 6'b00_1000 ;
localparam  delay_sample = 6'b01_0000 ;
localparam  sample_over  = 6'b10_0000 ;
//延时长度
//  localparam delay_value1  = 20'd100_0000 ;  //20ms  50MHhz 20ns x 10的5次方 = 2 x10的7次方 = 20ms
    localparam delay_value1 =40'd2500_0000 ;         //20ms  50MHhz 20ns x 25的5次方 = 25 x10的7次方 = 50ms x10=0.5s
//localparam delay_value1 = 40'd200 ; //  仿真用
//localparam sample_period = 10'd250 ; //200K抽样时钟  20ns x 250 = 5000ns = 5us
//localparam sample_period = 10'd125 ; //400K抽样时钟
 localparam sample_period = 15'd2500 ; //20K抽样时钟 20K
//localparam sample_period = 10'd25 ; //仿真用

//reg define 
reg  [5:0]   state ;
reg  [31:0]  count_50M ;
reg  [15:0]  sample_nb_count ;
reg  [31:0] data_generate0;
reg  [31:0] data_generate1;
reg  [31:0] data_generate2;
reg  [31:0] data_generate3;
reg  [31:0] data_generate4;
reg  [31:0] data_generate5;
reg  [31:0] data_generate6;
reg  [31:0] data_generate7;
// reg  [10:0] data_generate1;//测试用
// reg  [10:0] data_generate2;//测试用
// reg  [10:0] data_generate3;//测试用
// reg  [10:0] data_generate4;//测试用
reg  [1:0]  sample_clk_reg ;
reg  [1:0] extract_sample_reg ;
reg  [1:0] external_1M_reg ;
reg         wr_en;
reg [39:0]  delay_cnt1 ;  //延时20ms输出  让AD7688的时钟信号多输出一会，这样sample_end可以采样到最后结束时刻时钟的下降沿
//start_sample打拍同步
reg start_sample_dly ;
reg trig_flag_dly ;
reg  [15:0] sample_nb_delay ;
reg  [31:0] set_freq_delay ; 
//wire define
 wire sample_end;
//reg sample_end;
wire sample_clk_pos;
wire sample_clk_neg;
wire sample_clk;
wire extract_sample ;


reg      sample_div_neg ;
reg [31:0] count ;
reg     sample_div_pos ;
 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

//***************************************************公共信号************************************************************************
 //extract_sample_clk
wire  extract_sample_clk = sample_div_pos && (wr_en == 1'b1);  //AD7688一开始工作后，就往ram里面循环存储数据 //抽样时钟   外部1M晶振的采样时钟

//sample_nb_count: 计数采样点数  
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          sample_nb_count <= 16'd0 ;
        else if(sample_nb_count == sample_nb_delay && sample_div_neg) 
           sample_nb_count <= 16'd0 ;  
        else if(count == set_freq_delay && state == sample_count)
          sample_nb_count <= sample_nb_count + 1'b1 ;


//sample_end: 采样结束信号  
 assign sample_end = (sample_nb_count == sample_nb_delay ) && sample_div_neg && (state == sample_count) ;

//***************************************************公共信号************************************************************************



// // extract_sample_pos: 时钟上升沿，用于产生测试用的计数数据     
//  wire extract_sample_pos = extract_sample_reg[0] && ~extract_sample_reg [1];
//  wire extract_sample_neg = ~extract_sample_reg[0] &&  extract_sample_reg [1];
// //extract_sample_clk
// wire  extract_sample_clk = extract_sample_pos && (wr_en == 1'b1);  //AD7688一开始工作后，就往ram里面循环存储数据 //抽样时钟  



//start_sample打拍同步
always @(posedge sys_clk or negedge sys_rst_n)
      if(!sys_rst_n)
        start_sample_dly <= 1'b0 ;
      else
        start_sample_dly <= start_sample ;

//trig_flag_dly打拍同步
always @(posedge sys_clk or negedge sys_rst_n)
      if(!sys_rst_n)
        trig_flag_dly <= 1'b0 ;
      else
        trig_flag_dly <= trig_flag ;

//sample_nb打拍同步
always @(posedge sys_clk or negedge sys_rst_n)
      if(!sys_rst_n)
        sample_nb_delay <= 1'b0 ;
      else
        sample_nb_delay <= sample_nb ;

//set_freq打拍同步
always @(posedge sys_clk or negedge sys_rst_n)
      if(!sys_rst_n)
        set_freq_delay <= 32'd0 ;
      else
        set_freq_delay <= set_freq - 32'd1;

//状态机：2段状态机
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          state <= Idle ;
        else 
          case (state)
               //Idle
               Idle         : if(start_sample_dly)
                                state <= start;
                              else 
                                state <= Idle ; 
               //start
               start        : state <= sample_count ;
               //sample_count
               sample_count : if(sample_end)
                                  state <= sample_over ; //跳过延迟
                              else 
                                state <= sample_count;
             //  sample_end
               sample_over   :   state <= Idle ;
          default : state <= Idle ;
          endcase

//sample_clk_reg：保存时钟信号，然后产生时钟信号的上升沿
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          sample_clk_reg <= 2'b00;
        else 
          sample_clk_reg <= {sample_clk_reg[0],data_vald};
// sample_clk_pos: 时钟上升沿，用于产生测试用的计数数据     
assign sample_clk_pos = sample_clk_reg[0] && ~sample_clk_reg [1];
// sample_clk_pos: 时钟下降沿，用于产生测试用的计数数据     
assign sample_clk_neg = ~sample_clk_reg[0] &&  sample_clk_reg [1];

//*************************************************************************************************************************ad数据

//******************************************************************通道1的两路ad 
//data_generate0 :产生自加数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate0 <= 32'd1;
        else if(sample_clk_pos)  //实际用
           data_generate0 <= pi_data7 ; //实际AD数据 原始ad
        //  else if(extract_sample_clk) //测试用
        //    data_generate0 <= data_generate0 + 1 'b1 ; //测试用

//data_generate1 :产生测试数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate1   <= 32'd1;
        else if(sample_clk_pos) //实际用        激励源ad
          data_generate1 <= pi_data6 ; //实际AD数据 
      //  else if(extract_sample_clk) //测试用
      //      data_generate1 <= data_generate1 + 1 'b1 ; //测试用    


      

//******************************************************************通道2的两路ad     
//data_generate2 :产生测试数据  
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate2 <= 32'd1;
        else if(sample_clk_pos) //实际用
         data_generate2 <=  pi_data5; //实际AD数据 原始ad
        // else if(extract_sample_clk) //测试用
        //       data_generate2 <= data_generate2 + 1 'b1 ; //测试用    
          
//data_generate3 :产生测试数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate3 <= 32'd1;
        else if(sample_clk_pos)//实际用
          data_generate3 <= pi_data4 ; //实际AD数据   激励源ad
      //  else if(extract_sample_clk) //测试用
      //       data_generate3 <= data_generate3 + 1 'b1 ; //测试用               




//******************************************************************通道3的两路ad 
//data_generate4 :产生自加数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate4 <= 32'd1;
        else if(sample_clk_pos)//实际用
          data_generate4 <=  pi_data0; //实际AD数据
        // else if(extract_sample_clk) //测试用
        //   data_generate4 <= data_generate4 + 1 'b1 ; //测试用  
         

//data_generate5 :产生测试数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate5 <= 32'd1;
        else if(sample_clk_pos)
          data_generate5 <=pi_data1  ; //实际AD数据  激励源ad
      //  else if(extract_sample_clk) //测试用
      //     data_generate5 <= data_generate5 + 1 'b1 ; //测试用             
         

//******************************************************************通道4的两路ad 
//data_generate6 :产生测试数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          data_generate6 <= 32'd1;
        else if(sample_clk_pos)
          data_generate6 <= pi_data2 ; //实际AD数据
      //  else if(extract_sample_clk) //测试用
      //      data_generate6  <= data_generate6 + 1 'b1 ; //测试用         
            
//data_generate7 :产生测试数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           data_generate7 <= 32'd1;
        else if(sample_clk_pos)//实际AD数据
            data_generate7 <= pi_data3 ; //实际AD数据   激励源ad
        // else if(extract_sample_clk) //测试用
        //     data_generate7 <= data_generate7 + 1 'b1 ; //测试用               
          

//*************************************************************************************************************************ad数据

//po_flag: 将sample_clk_pos打一拍，与po_data同步 写入ram的使能信号
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          po_flag <= 1'b0;
         else 
        //   po_flag <= sample_clk_pos;
          // po_flag <= sample_clk;  //
            po_flag <= extract_sample_clk;  //抽样时钟

//po_addr：写入ram的地址  开始采集时清零
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           po_addr <= 'd0;
     //    else if(trig_flag)   // AD7688稳定后，开始从地址0处往ram中存储数据  
        //  else if(trig_flag)   // 
        //    po_addr <= 'd0; 
        //  else if(sample_clk)   //地址从11位 ，从0到2047 ，往复循环存储数据
         else if(extract_sample_clk)   //地址从11位 ，从0到2047 ，往复循环存储数据 //抽样时钟
           po_addr <= po_addr + 1'b1;
        //  else if(extract_sample_clk && wr_en)   //地址从11位 ，从0到2047 ，往复循环存储数据 //抽样时钟
        //    po_addr <= po_addr + 1'b1;

//trig_addr：保存触发时刻地址
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           trig_addr <= 'd0;
         else if(start_sample_dly) 
           trig_addr <= po_addr; 

//sample_done_signal
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          sample_done_signal <= 8'h00;
        else if(clear_sample_signal)
          sample_done_signal <= 8'h00;
        // else if(sample_end)
          else if(sample_done)     
          sample_done_signal <= 8'h01; 



//wr_en：需要滞后ad7688的sample_clk_pos开始存储，提前在ad7688的sample_clk_pos结束存储，由wr_en控制，否则会存储到错误数据
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
           wr_en <= 1'b0;
        else if(trig_flag_dly)  //
           wr_en <= 1'b1;
        else if(sample_end)   //
           wr_en <= 1'b0;


//********************************************************************************************************************************
//***************************************************抽样时钟（内部50M）************************************************************************

//获取开始采样时钟的上升沿  
//start_sample_reg
reg[1:0] start_sample_reg ;
 wire start_sample_reg_pos = start_sample_reg[0] && ~start_sample_reg [1];
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          start_sample_reg <= 2'b00;
        else 
          start_sample_reg <= {start_sample_reg[0],start_sample};


// //extract_sample_clk
// wire  extract_sample_clk = extract_sample_pos && (wr_en == 1'b1);  //AD7688一开始工作后，就往ram里面循环存储数据 //抽样时钟    50M分频的采样时钟

// count ; //抽样时钟 用内部时钟计数
 always @(posedge sys_clk or negedge sys_rst_n)
       if(!sys_rst_n)
          count_50M <= 32'd0 ;
      else if(start_sample_reg_pos)
         count_50M <= 32'd0 ;
      else if(clear_count)
         count_50M <= 32'd0 ;
       else if(count_50M ==set_freq_delay ) //200K  20ns x 250 =5000ns =5us  //在开始触发前清零计数器
          count_50M <= 32'd0 ;
        else //开始计数 与AD7688的时钟在开始计数时对齐
          count_50M <= count_50M + 1'b1 ;   
   
//samole_clk:产生采样脉冲 //抽样时钟
wire  extract_sample_div_50M = (count_50M < (set_freq_delay/2)) ? 1'b0 : 1'b1 ;


reg [1:0] sample_div_50M_reg ;
//extract_sample_reg
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          sample_div_50M_reg <= 2'b00;
        else 
          sample_div_50M_reg <= {sample_div_50M_reg[0],extract_sample_div_50M};

// sample_clk_pos: 时钟上升沿，用于产生测试用的计数数据     
 wire sample_div_50M_pos = sample_div_50M_reg[0] && ~sample_div_50M_reg [1];
 wire sample_div_50M_neg = ~sample_div_50M_reg[0] &&  sample_div_50M_reg [1];


//***************************************************抽样时钟（外部1M时钟）************************************************************************
reg [31:0]  external_1M_count ;
//同步外部1M晶振 ,并用1M开始计数，产生采样分频  
//external_1M_reg
 wire external_1M_pos = external_1M_reg[0] && ~external_1M_reg [1];
 wire external_1M_neg = ~external_1M_reg[0] &&  external_1M_reg [1];
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          external_1M_reg <= 2'b00;
        else 
          external_1M_reg <= {external_1M_reg[0],external_1M};

// count ; //抽样时钟  用外部时钟计数
 always @(posedge sys_clk or negedge sys_rst_n)
       if(!sys_rst_n)
          external_1M_count <= 32'd0 ;
       else if(start_sample_reg_pos)
         external_1M_count <= 32'd0 ;         
      else if(clear_count)
         external_1M_count <= 32'd0 ;
      // else if(count == 32'd1000 ) //1K  1us x 1000 =1ms //在开始触发前清零计数器
       else if(external_1M_count == set_freq_delay) //100hz  1us x 10000 =10ms //在开始触发前清零计数器
          external_1M_count <= 32'd0 ;
        else if(external_1M_pos)//开始计数 与AD7688的时钟在开始计数时对齐
          external_1M_count <= external_1M_count + 1'b1 ;   

//samole_clk:产生采样脉冲 //抽样时钟  100hz固定抽样时钟
wire  extract_sample_div_1M = (external_1M_count < (set_freq_delay/2)) ? 1'b0 : 1'b1 ;


reg [1:0] sample_div_1M_reg ;
 //extract_sample_reg
always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          sample_div_1M_reg <= 2'b00;
        else 
          sample_div_1M_reg <= {sample_div_1M_reg[0],extract_sample_div_1M}; 

 wire sample_div_1M_pos = sample_div_1M_reg[0] && ~sample_div_1M_reg [1];
 wire sample_div_1M_neg = ~sample_div_1M_reg[0] &&  sample_div_1M_reg [1];


//***************************************************时钟切换来控制公共信号************************************************************************



always @(posedge sys_clk or negedge sys_rst_n )
    if(!sys_rst_n)
    begin
       sample_div_neg <= 1'b0  ;
       count          <= 32'd0 ;
       sample_div_pos  <= 1'b0  ;
    end
    else 
        case(clk_select) 
                       2'd0 :  //选择1M时钟源
                       begin
                               sample_div_neg <= sample_div_1M_neg  ;
                               count          <= external_1M_count ; 
                               sample_div_pos  <= sample_div_1M_pos  ;
                       end
                       2'd1 :  //选择50M时钟源
                       begin
                               sample_div_neg <= sample_div_50M_neg  ;
                               count          <= count_50M ;
                              sample_div_pos  <= sample_div_50M_pos  ; 
                       end
        endcase


//led 采集状态指示灯 sample_status_led
 reg [30:0] counter;

 always @(posedge sys_clk or negedge sys_rst_n )
      if(!sys_rst_n)
         counter <= 31'd0 ;
     else  if(counter == 50_000_000) //1s时间
         counter <= 31'd0 ;
     else  if(wr_en== 1'b1 )
         counter <= counter + 1'b1 ; 
     else if(start_sample_dly== 1'b0)
         counter <= 31'd0 ;


always @(posedge sys_clk or negedge sys_rst_n)
        if(!sys_rst_n)
          o_sample_status_led <= 1'b1;
        else if(start_sample_dly== 1'b0)
          o_sample_status_led <= 1'b1;          
        else if(counter < 25_000_000)
          o_sample_status_led <= 1'b0;
        else 
          o_sample_status_led <= 1'b1;





//********************************************************************************************************************************
//********************************************************************************************************************************

//po_data:
assign   po_data0 = data_generate0;
assign   po_data1 = data_generate1;
assign   po_data2 = data_generate2;
assign   po_data3 = data_generate3;
assign   po_data4 = data_generate4;
assign   po_data5 = data_generate5;
assign   po_data6 = data_generate6;
assign   po_data7 = data_generate7;
//sample_done
// assign   sample_done = sample_end;
assign   sample_done = (state ==sample_over);
endmodule
