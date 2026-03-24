module ram_module
#(
   parameter wr_width = 11,  //ram的写地址位宽  2K的ram深度为11位 2的11次方等于2048
   parameter rd_width = 12   //ram的读地址位宽 因为输出是数据位宽是16位，所以读取的地址为 ram_wr_width x 2
 )
(
    input  wire                 sync_sample    ,  //异步清零信号
   //ram 的写信号接口
    input  wire                  rd_ram_wr_clk        ,  //写时钟 
   //通道1 的写信号接口
    input  wire                  ram_wr_en1     ,  //通道1 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr1   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in1   ,  //通道1 的输入数据
   //通道2 的写信号接口        
    input  wire                  ram_wr_en2    ,  //通道2 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr2   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in2  ,  //通道2 的输入数据
   //通道3 的写信号接口        
    input  wire                  ram_wr_en3    ,  //通道3 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr3   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in3  ,  //通道3 的输入数据
   //通道4 的写信号接口        
    input  wire                  ram_wr_en4    ,  //通道4 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr4   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in4  ,  //通道4 的输入数据
   //通道5 的写信号接口
    input  wire                  ram_wr_en5     ,  //通道1 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr5   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in5   ,  //通道1 的输入数据
   //通道6 的写信号接口        
    input  wire                  ram_wr_en6    ,  //通道2 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr6   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in6  ,  //通道2 的输入数据
   //通道7 的写信号接口        
    input  wire                  ram_wr_en7    ,  //通道3 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr7   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in7  ,  //通道3 的输入数据
   //通道8 的写信号接口        
    input  wire                  ram_wr_en8    ,  //通道4 的写有效信号
    input  wire [wr_width-1:0]   ram_wr_addr8   ,  //通道1 的写入地址
    input  wire [31:0]           ram_data_in8  ,  //通道4 的输入数据

    //***********************************************************************************************
   //ram  的读信号接口        
    // input  wire                  usb_clk_60m   ,  //读时钟
    input  wire                  rd_ram_rd_clk   ,  //读时钟
   //通道1  的读信号接口        
    input  wire                  ram_rd_en1    ,  //通道1 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr1  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out1 ,  //通道1 的输出数据
   //通道2  的读信号接口
    input  wire                  ram_rd_en2    ,  //通道2 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr2  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out2 ,  //通道2 的输出数据
   //通道3  的读信号接口        
    input  wire                  ram_rd_en3    ,  //通道3 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr3  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out3 ,  //通道3 的输出数据
   //通道4  的读信号接口        
    input  wire                  ram_rd_en4    ,  //通道4 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr4  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out4  ,  //通道4 的输出数据
   //通道5  的读信号接口        
    input  wire                  ram_rd_en5    ,  //通道1 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr5  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out5 ,  //通道1 的输出数据
   //通道6  的读信号接口
    input  wire                  ram_rd_en6    ,  //通道2 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr6  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out6 ,  //通道2 的输出数据
   //通道7  的读信号接口        
    input  wire                  ram_rd_en7    ,  //通道3 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr7  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out7 ,  //通道3 的输出数据
   //通道8  的读信号接口        
    input  wire                  ram_rd_en8    ,  //通道4 的读有效信号
    input  wire [rd_width-1:0]   ram_rd_addr8  ,  //通道1 的读出地址
    output wire [15:0]            ram_data_out8    //通道4 的输出数据
);


//------------------------sample_ram1_1024x32bit_inst(通道1_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst1 
(
	.data         (ram_data_in1  ) ,
	.rdaddress    (ram_rd_addr1  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en1    ) ,
	.wraddress    (ram_wr_addr1  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en1    ) ,
	.q            (ram_data_out1 )
);

// //------------------------sample_ram2_1024x32bit_inst(通道2_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst2 
(
	.data         (ram_data_in2  ) ,
	.rdaddress    (ram_rd_addr2  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en2    ) ,
	.wraddress    (ram_wr_addr2  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en2    ) ,
	.q            (ram_data_out2 )
);

// //------------------------sample_ram3_1024x32bit_inst(通道3_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst3 
(
	.data         (ram_data_in3  ) ,
	.rdaddress    (ram_rd_addr3  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en3    ) ,
	.wraddress    (ram_wr_addr3  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en3    ) ,
	.q            (ram_data_out3 )
);

// //------------------------sample_ram4_1024x32bit_inst(通道4_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst4 
(
	.data         (ram_data_in4  ) ,
	.rdaddress    (ram_rd_addr4  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en4    ) ,
	.wraddress    (ram_wr_addr4  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en4    ) ,
	.q            (ram_data_out4 )
);


//------------------------sample_ram1_1024x32bit_inst(通道5_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst5 
(
	.data         (ram_data_in5  ) ,
	.rdaddress    (ram_rd_addr5  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en5    ) ,
	.wraddress    (ram_wr_addr5  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en5    ) ,
	.q            (ram_data_out5 )
);

// //------------------------sample_ram2_1024x32bit_inst(通道6_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst6 
(
	.data         (ram_data_in6  ) ,
	.rdaddress    (ram_rd_addr6  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en6    ) ,
	.wraddress    (ram_wr_addr6  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en6    ) ,
	.q            (ram_data_out6 )
);

// //------------------------sample_ram3_1024x32bit_inst(通道7_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst7 
(
	.data         (ram_data_in7  ) ,
	.rdaddress    (ram_rd_addr7  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en7    ) ,
	.wraddress    (ram_wr_addr7  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en7    ) ,
	.q            (ram_data_out7 )
);

// //------------------------sample_ram4_1024x32bit_inst(通道8_ram)------------------------
sample_ram	sample_ram_1024x32bit_inst8 
(
	.data         (ram_data_in8  ) ,
	.rdaddress    (ram_rd_addr8  ) ,
	.rdclock      (rd_ram_rd_clk   ) ,
	.rden         (ram_rd_en8    ) ,
	.wraddress    (ram_wr_addr8  ) ,
	.wrclock      (rd_ram_wr_clk       ) ,
	.wren         (ram_wr_en8    ) ,
	.q            (ram_data_out8 )
);



endmodule