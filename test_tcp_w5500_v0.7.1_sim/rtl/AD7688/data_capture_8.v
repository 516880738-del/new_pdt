module data_capture_8
(
    input   wire          sys_clk        ,
    input   wire          sys_rst_n      ,
    //AD7768的数据接口
    input   wire          ad7768_drdy    ,
    input   wire          ad7768_dclk    ,
    input   wire          ad7768_dout0   ,
    input   wire          ad7768_dout1   ,
    input   wire          ad7768_dout2   ,
    input   wire          ad7768_dout3   ,
    input   wire          ad7768_dout4   ,
    input   wire          ad7768_dout5   ,
    input   wire          ad7768_dout6   ,
    input   wire          ad7768_dout7   ,
    //转换后的32位数据输出
    output  wire          data_vald      ,
    output  wire [31:0]   data0_received ,
    output  wire [31:0]   data1_received ,
    output  wire [31:0]   data2_received ,
    output  wire [31:0]   data3_received ,
    output  wire [31:0]   data4_received ,
    output  wire [31:0]   data5_received ,
    output  wire [31:0]   data6_received ,
    output  wire [31:0]   data7_received ,
	//测试用
	output  wire [23:0]   data0_received_test ,
	output  wire [23:0]   data1_received_test ,
	output  wire [23:0]   data2_received_test ,
	output  wire [23:0]   data3_received_test ,
	output  wire [23:0]   data4_received_test ,
	output  wire [23:0]   data5_received_test ,
    output  wire [23:0]   data6_received_test ,
	output  wire [23:0]   data7_received_test 
);
//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//

//reg define
reg	[7:0]	shift_counter ;
reg			data_valid;
reg         data_valid_delay;
//数据移位寄存器
reg	[31:0]	data0_shift_reg, data1_shift_reg,data2_shift_reg, data3_shift_reg, data4_shift_reg, data5_shift_reg, data6_shift_reg, data7_shift_reg;
reg	[31:0]	data0_shift_reg_s,data1_shift_reg_s, data2_shift_reg_s,data3_shift_reg_s, data4_shift_reg_s,data5_shift_reg_s, data6_shift_reg_s,data7_shift_reg_s;
reg	[31:0]	data_out0_reg, data_out1_reg, data_out2_reg, data_out3_reg, data_out4_reg, data_out5_reg, data_out6_reg, data_out7_reg;

reg	[1:0]   adc_drdy_reg  ;
reg	[1:0]   adc_clk_reg   ;
reg	[1:0]   adc_data0_reg ;
reg	[1:0]   adc_data1_reg ;	
reg	[1:0]   adc_data2_reg ;
reg	[1:0]   adc_data3_reg ;	
reg	[1:0]   adc_data4_reg ;
reg	[1:0]   adc_data5_reg ;	
reg	[1:0]   adc_data6_reg ;
reg	[1:0]   adc_data7_reg ;



reg	adc_data0_in  ;
reg	adc_data1_in  ;
reg	adc_data2_in  ;
reg	adc_data3_in  ;	
reg	adc_data4_in  ;
reg	adc_data5_in  ;
reg	adc_data6_in  ;
reg	adc_data7_in  ;

//wire define
wire        edge_sel=1'b0 ; //选择下降沿
wire[1:0]   edge_s;
assign	    edge_s = (edge_sel == 1'b1)? 2'b01 : 2'b10;
 //********************************************************************//
 //***************************** Main Code ****************************//
 //********************************************************************//

 //adc_clk_reg /adc_drdy_reg :将所有输入数据打两拍，消除亚稳态
always @(posedge sys_clk or negedge sys_rst_n)
         if(!sys_rst_n) begin
             adc_drdy_reg  <=2'b0;
             adc_clk_reg   <=2'b0;
             adc_data0_reg <=2'b0;
	         adc_data1_reg <=2'b0;	
	         adc_data2_reg <=2'b0;
	         adc_data3_reg <=2'b0;	
	         adc_data4_reg <=2'b0;
	         adc_data5_reg <=2'b0;	
	         adc_data6_reg <=2'b0;
	         adc_data7_reg <=2'b0;
         end

         else begin 
			adc_data0_reg  <= {adc_data0_reg[0],ad7768_dout0};
			adc_data1_reg  <= {adc_data1_reg[0],ad7768_dout1};
			adc_data2_reg  <= {adc_data2_reg[0],ad7768_dout2};
			adc_data3_reg  <= {adc_data3_reg[0],ad7768_dout3};
			adc_data4_reg  <= {adc_data4_reg[0],ad7768_dout4};
			adc_data5_reg  <= {adc_data5_reg[0],ad7768_dout5};
			adc_data6_reg  <= {adc_data6_reg[0],ad7768_dout6};
			adc_data7_reg  <= {adc_data7_reg[0],ad7768_dout7};	
			adc_clk_reg    <= {adc_clk_reg  [0],ad7768_dclk };
			adc_drdy_reg   <= {adc_drdy_reg [0],ad7768_drdy };
			
	      end


//adc_data0_in: 取稳定后的数据输出
	always@(posedge sys_clk or negedge sys_rst_n)
		if(!sys_rst_n)begin
			adc_data0_in <= 1'b0;
			adc_data1_in <= 1'b0;
			adc_data2_in <= 1'b0;
			adc_data3_in <= 1'b0;			
			adc_data4_in <= 1'b0;
			adc_data5_in <= 1'b0;
			adc_data6_in <= 1'b0;
			adc_data7_in <= 1'b0;			
		end
		else begin
			adc_data0_in <= adc_data0_reg[1];
			adc_data1_in <= adc_data1_reg[1];
			adc_data2_in <= adc_data2_reg[1];
			adc_data3_in <= adc_data3_reg[1];
			adc_data4_in <= adc_data4_reg[1];
			adc_data5_in <= adc_data5_reg[1];
			adc_data6_in <= adc_data6_reg[1];
			adc_data7_in <= adc_data7_reg[1];			
		end

//data0_shift_reg :开始根据adc_drdy_reg的下降沿清除移位寄存器，为下次新的数据输出准备，并在adc_clk_reg的下降沿存储数据
always @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
			shift_counter   <= 8'd0;
			data0_shift_reg <= 32'b0;
			data1_shift_reg <= 32'b0;
			data2_shift_reg <= 32'b0;
			data3_shift_reg <= 32'b0;
			data4_shift_reg <= 32'b0;
			data5_shift_reg <= 32'b0;
			data6_shift_reg <= 32'b0;
			data7_shift_reg <= 32'b0;
			
			data0_shift_reg_s <= 32'b0;
			data1_shift_reg_s <= 32'b0;
			data2_shift_reg_s <= 32'b0;
			data3_shift_reg_s <= 32'b0;
			data4_shift_reg_s <= 32'b0;
			data5_shift_reg_s <= 32'b0;
			data6_shift_reg_s <= 32'b0;
			data7_shift_reg_s <= 32'b0;
			
			data_valid <= 1'b0;
	end
	//adc_drdy_reg的下降沿清除移位寄存器，为下次新的数据输出准备
	else if(adc_drdy_reg == edge_s)begin
			shift_counter   <= 8'd0;
			data0_shift_reg <= 32'b0;
			data1_shift_reg <= 32'b0;
			data2_shift_reg <= 32'b0;
			data3_shift_reg <= 32'b0;
			data4_shift_reg <= 32'b0;
			data5_shift_reg <= 32'b0;
			data6_shift_reg <= 32'b0;
			data7_shift_reg <= 32'b0;		
			data_valid      <= 1'b0;
	end
	//在adc_clk_reg的下降沿存储数据
	else if((adc_clk_reg[1:0] == 2'b10)&&(shift_counter < 8'd32))begin
			shift_counter <= shift_counter + 8'd1;
			data0_shift_reg <= {data0_shift_reg[30:0],adc_data0_in}; //左移
			data1_shift_reg <= {data1_shift_reg[30:0],adc_data1_in};		
			data2_shift_reg <= {data2_shift_reg[30:0],adc_data2_in};
			data3_shift_reg <= {data3_shift_reg[30:0],adc_data3_in};			
			data4_shift_reg <= {data4_shift_reg[30:0],adc_data4_in};
			data5_shift_reg <= {data5_shift_reg[30:0],adc_data5_in};		
			data6_shift_reg <= {data6_shift_reg[30:0],adc_data6_in};
			data7_shift_reg <= {data7_shift_reg[30:0],adc_data7_in};				
	end
	//32位数据接收完成
	else if(shift_counter >= 8'd32)begin
			shift_counter <= 8'd32;
			data0_shift_reg_s <= data0_shift_reg;
			data1_shift_reg_s <= data1_shift_reg;	
			data2_shift_reg_s <= data2_shift_reg;
			data3_shift_reg_s <= data3_shift_reg;		
			data4_shift_reg_s <= data4_shift_reg;
			data5_shift_reg_s <= data5_shift_reg;	
			data6_shift_reg_s <= data6_shift_reg;
			data7_shift_reg_s <= data7_shift_reg;				
			data_valid <= 1'b1;
		// else if(shift_counter >= 8'd32)begin  //测试
		// 	shift_counter <= 8'd32;
		// 	data0_shift_reg_s <= 32'h55aa55aa;
		// 	data1_shift_reg_s <= 32'h55aa55aa;	
		// 	data2_shift_reg_s <= 32'h55aa55aa;
		// 	data3_shift_reg_s <= data3_shift_reg;		
		// 	data4_shift_reg_s <= data4_shift_reg;
		// 	data5_shift_reg_s <= data5_shift_reg;	
		// 	data6_shift_reg_s <= data6_shift_reg;
		// 	data7_shift_reg_s <= data7_shift_reg;				
		// 	data_valid <= 1'b1;
	end
end

//data_valid_delay
always @(posedge sys_clk or negedge sys_rst_n)
     if(!sys_rst_n)
	  data_valid_delay <= 1'b0;
	   else 
	   data_valid_delay <= data_valid ;
	   

//data_valid:
assign data_vald = data_valid || data_valid_delay; //延长一拍



//data_out:
assign data0_received = data0_shift_reg_s ; 
assign data1_received = data1_shift_reg_s ;
assign data2_received = data2_shift_reg_s ;
assign data3_received = data3_shift_reg_s ;
assign data4_received = data4_shift_reg_s ;
assign data5_received = data5_shift_reg_s ;
assign data6_received = data6_shift_reg_s ;
assign data7_received = data7_shift_reg_s ;

//测试   值截取前24位ad数据
assign  data0_received_test  = data0_shift_reg_s[23:0] ;
assign 	data1_received_test  = data1_shift_reg_s[23:0] ;
assign 	data2_received_test  = data2_shift_reg_s[23:0] ;
assign 	data3_received_test  = data3_shift_reg_s[23:0] ;
assign 	data4_received_test  = data4_shift_reg_s[23:0] ;
assign 	data5_received_test  = data5_shift_reg_s[23:0] ;
assign 	data6_received_test  = data6_shift_reg_s[23:0] ;
assign 	data7_received_test  = data7_shift_reg_s[23:0] ;

endmodule