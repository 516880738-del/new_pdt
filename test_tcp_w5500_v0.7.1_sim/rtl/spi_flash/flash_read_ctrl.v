`timescale  1ns/1ns
////////////////////////////////////////////////////////////////////////
// Author        : EmbedFire
// Create Date   : 2019/03/27
// Module Name   : flash_read_ctrl
// Project Name  : spi_flash_read
// Target Devices: Altera EP4CE10F17C8N
// Tool Versions : Quartus 13.0
// Description   : flash读控制模块
//
// Revision      : V1.0
// Additional Comments:
// 
// 实验平台: 野火_征途Pro_FPGA开发板
// 公司    : http://www.embedfire.com
// 论坛    : http://www.firebbs.cn
// 淘宝    : https://fire-stm32.taobao.com
////////////////////////////////////////////////////////////////////////

module  flash_read_ctrl(

    input   wire            sys_clk        ,   //系统时钟，频率50MHz
    input   wire            sys_rst_n      ,   //复位信号,低电平有效
    input   wire            gmii_rx_clk    ,   //读fifo时钟，频率125MHz 
    //
    input   wire            key             ,   //上位机的开始读取flash信号
    //
    input   wire           flash_fifo_read  ,  ////写模块的开始读取flash信号   全部写入到ram中
        //需要读取的地址
    input  wire  [23:0]   i_sector_addr ,
    ////读完完成后，通知网口发射
    output  reg            flash_read_done  ,
     //写模块读完成后，通知其写入
    output  reg            write_flash_ack  ,   
    //写模块的读取信号     全部读出到flash
    input   wire           i_flash_ram_read_en_all , 
    output  wire  [7:0]    o_flash_ram_data_all    , //  o_write_flash_ram_data
   //此处需要更改为写入ram中     //更新ram的写入信号 只写入更新的数据
    input   wire           o_flash_ram_write_en   ,
    input   wire [7:0]     update_write_ram_addr  , //需要更新的地址
    input    wire [7:0]       i_update_ram_data       ,
    //网口读取信号
    input   wire            i_flash_fifo_read_en ,
    output  wire  [7:0]     o_flash_fifo_data    ,
    //flash接口
    input   wire            miso        ,   //读出flash数据
    output  reg             sck         ,   //串行时钟
    output  reg             cs_n        ,   //片选信号
    output  reg             mosi        ,   //主输出从输入数据
    output  reg             tx_flag     ,   //输出数据标志信号
    output  wire    [7:0]   tx_data         //输出数据

);

//********************************************************************//
//****************** Parameter and Internal Signal *******************//
//********************************************************************//

//parameter define
parameter   IDLE    =   4'b0001  ,   //初始状态
            READ    =   4'b0010  ,   //数据读状态
            SEND    =   4'b0100  ,   //数据发送状态
            OVER    =   4'b1000  ;   //产生发射信号

parameter   READ_INST   =   8'b0000_0011;   //读指令  03h
// parameter   NUM_DATA    =   16'd8   ;   //读出数据个数
//parameter   NUM_DATA    =   16'd32   ;   //读出数据个数
parameter   NUM_DATA    =   16'd256   ;   //读出数据个数
parameter   SECTOR_ADDR =   8'b0000_0000,   //扇区地址
            PAGE_ADDR   =   8'b0000_0100,   //页地址
            BYTE_ADDR   =   8'b0010_0101;   //字节地址
 parameter   CNT_WAIT_MAX=   16'd8_00_00_0 ;
//parameter   CNT_WAIT_MAX=   16'd500 ; //仿真用
 parameter   ADDR        =   24'h3F_FC_00;   //数据写入地址
//parameter   ADDR         =   24'h00_04_25;   //数据写入地址 仿真用
//wire  define
wire    [7:0]   fifo_data_num   ;   //fifo内数据个数
//reg   define
reg     [4:0]   cnt_clk         ;   //系统时钟计数器
reg     [3:0]   state           ;   //状态机状态
reg     [15:0]  cnt_byte        ;   //字节计数器
reg     [1:0]   cnt_sck         ;   //串行时钟计数器
reg     [2:0]   cnt_bit         ;   //比特计数器
reg             miso_flag       ;   //miso提取标志信号
reg     [7:0]   data            ;   //拼接数据
reg             po_flag_reg     ;   //输出数据标志信号
reg             po_flag         ;   //输出数据
reg     [7:0]   po_data         ;   //输出数据
reg             fifo_read_valid ;   //fifo读有效信号
reg     [15:0]  cnt_wait        ;   //等待计数器
reg             fifo_read_en    ;   //fifo读使能
reg     [7:0]   read_data_num   ;   //读出fifo数据个数
//读模块的写入ram的地址
reg [7:0] write_addr ;
//  reg   rd_clk ; //读时钟切换
reg [1:0] clk_select ;
reg  [1:0] ram_addr_select ; //ram读地址切换
//
reg [7:0] ram_write_addr ;
reg [7:0] ram_write_data ;
//********************************************************************//
//***************************** Main Code ****************************//
//********************************************************************//



//reg   rd_clk ; //读时钟切换 此处用做不同模块的应答选择

always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        clk_select  <=  2'b00;
    else    if(key )
        clk_select  <=  2'b00;
    else    if(flash_fifo_read)
        clk_select  <=  2'b01;

//读地址切换
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        ram_addr_select  <=  2'b00;
    else    if(state == READ  )  //读模块的地址切换
        ram_addr_select  <=  2'b00;
    else      //写模块的地址切换
        ram_addr_select  <=  2'b01;


               
////读地址切换 和数据
always@(*) 
          case (ram_addr_select) 
                            2'b00 : ram_write_addr  <=  write_addr ;
                            2'b01 : ram_write_addr  <=  update_write_ram_addr ;
                            default :ram_write_addr <=  write_addr ;
               
          endcase

always@(*) 
          case (ram_addr_select) 
                            2'b00 : ram_write_data  <=  po_data ;
                            2'b01 : ram_write_data  <=  i_update_ram_data ;
                            default :ram_write_data <=  po_data ;
               
          endcase


 wire rd_clk = (clk_select == 2'b01) ?  sys_clk :  gmii_rx_clk ; //暂时没用
//wire rd_clk = (clk_select == 2'b01) ?  gmii_rx_clk : sys_clk  ;

//cnt_clk：系统时钟计数器，用以记录单个字节
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_clk  <=  5'd0;
    else    if(state == READ)
        cnt_clk  <=  cnt_clk + 1'b1;

//cnt_byte：记录输出字节个数和等待时间
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_byte    <=  16'd0;
    else    if((cnt_clk == 5'd31) && (cnt_byte == NUM_DATA + 16'd3))
        cnt_byte    <=  16'd0;
    else    if(cnt_clk == 5'd31)
        cnt_byte    <=  cnt_byte + 1'b1;

//cnt_sck：串行时钟计数器，用以生成串行时钟
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_sck <=  2'd0;
    else    if(state == READ)
        cnt_sck <=  cnt_sck + 1'b1;

//cs_n：片选信号
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cs_n    <=  1'b1;
    else    if(key == 1'b1 || flash_fifo_read  == 1'b1 )
        cs_n    <=  1'b0;
    else    if((cnt_byte == NUM_DATA + 16'd3) && (cnt_clk == 5'd31) && (state == READ))
        cs_n    <=  1'b1;

//sck：输出串行时钟
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        sck <=  1'b0;
    else    if(cnt_sck == 2'd0)
        sck <=  1'b0;
    else    if(cnt_sck == 2'd2)
        sck <=  1'b1;

//cnt_bit：高低位对调，控制mosi输出
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_bit <=  3'd0;
    else    if(cnt_sck == 2'd2)
        cnt_bit <=  cnt_bit + 1'b1;

//state：两段式状态机第一段，状态跳转
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        state   <=  IDLE;
    else
    case(state)
        IDLE:   if(key == 1'b1 || flash_fifo_read  == 1'b1)
                    state   <=  READ;
        READ:   if((cnt_byte == NUM_DATA + 16'd3) && (cnt_clk == 5'd31))
                    state   <=  SEND;
        // SEND:   if((read_data_num == NUM_DATA)&& ((cnt_wait == (CNT_WAIT_MAX - 1'b1))))
        //             // state   <=  IDLE;
        //             state   <=  OVER;
        SEND:   if(cnt_wait == (CNT_WAIT_MAX - 1'b1))
                    // state   <=  IDLE;
                    state   <=  OVER;            
        OVER:       state   <=  IDLE;     
        default:    state   <=  IDLE;
    endcase



always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        mosi    <=  1'b0;
    else    if((state == READ) && (cnt_byte>= 16'd4))
        mosi    <=  1'b0;
    else    if((state == READ) && (cnt_byte == 16'd0) && (cnt_sck == 2'd0))
        mosi    <=  READ_INST[7 - cnt_bit];  //读指令
    else    if((state == READ) && (cnt_byte == 16'd1) && (cnt_sck == 2'd0))
        // mosi    <=  ADDR[7 - cnt_bit];  //扇区地址 i_sector_addr
         mosi    <=   i_sector_addr[23 - cnt_bit];         //扇区地址
    else    if((state == READ) && (cnt_byte == 16'd2) && (cnt_sck == 2'd0))
        // mosi    <=  ADDR[7 - cnt_bit];    //页地址
         mosi    <=   i_sector_addr[15 - cnt_bit];         //页地址
    else    if((state == READ) && (cnt_byte == 16'd3) && (cnt_sck == 2'd0))
        // mosi    <=  ADDR[7 - cnt_bit];    //字节地址
         mosi    <=   i_sector_addr[7 - cnt_bit];          //字节地址



//miso_flag：miso提取标志信号
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        miso_flag   <=  1'b0;
    else    if((cnt_byte >= 16'd4) && (cnt_sck == 2'd1))
        miso_flag   <=  1'b1;
    else
        miso_flag   <=  1'b0;

//data：拼接数据
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        data    <=  8'd0;
    else    if(miso_flag == 1'b1)
        data    <=  {data[6:0],miso};

//po_flag_reg:输出数据标志信号
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        po_flag_reg <=  1'b0;
    else    if((cnt_bit == 3'd7) && (miso_flag == 1'b1))
        po_flag_reg <=  1'b1;
    else
        po_flag_reg <=  1'b0;

//po_flag:输出数据标志信号
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        po_flag <=  1'b0;
    else
        po_flag <=  po_flag_reg;

//po_data:输出数据
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        po_data <=  8'd0;
    else    if(po_flag_reg == 1'b1)
        po_data <=  data;
    else
        po_data <=  po_data;

//写入ram的地址
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        write_addr <=  8'd0;
    else    if(po_flag == 1'b1)
        write_addr <=  write_addr + 1'b1;
    else if(flash_fifo_read)
        write_addr <=  8'd0;

//cnt_wait:两数据读取时间间隔
// always@(posedge sys_clk or  negedge sys_rst_n)
//     if(sys_rst_n == 1'b0)
//         cnt_wait    <=  16'd0;
//     else    if(fifo_read_valid == 1'b0)
//         cnt_wait    <=  16'd0;
//     else    if(cnt_wait == (CNT_WAIT_MAX - 1'b1))
//         cnt_wait    <=  16'd0;
//     else    if(fifo_read_valid == 1'b1)
//         cnt_wait    <=  cnt_wait + 1'b1;

always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        cnt_wait    <=  16'd0;
    else    if(cnt_wait == (CNT_WAIT_MAX - 1'b1))
        cnt_wait    <=  16'd0;
    else    if(state == SEND)
        cnt_wait    <=  cnt_wait + 1'b1;

//flash_read_done
always@(posedge sys_clk or negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        flash_read_done <=  1'b0;
   else if(state == OVER && clk_select  ==  2'b00 )
        flash_read_done <=  1'b1;
    else 
        flash_read_done <=  1'b0;

//write_flash_ack
always@(posedge sys_clk or negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        write_flash_ack <=  1'b0;
   else if(state == OVER && clk_select  ==  2'b01)
        write_flash_ack <=  1'b1;
    else 
        write_flash_ack <=  1'b0;



//********************************************************************//
//*************************** Instantiation **************************//
//********************************************************************//
//-------------fifo_data_inst--------------
// fifo_data fifo_data_inst(
//     .clock  (sys_clk      ),    //时钟信号
//     .data   (po_data      ),    //写数据,8bit
//     .wrreq  (po_flag      ),    //写请求
//     .rdreq  (fifo_read_en ),    //读请求

//     .q      (tx_data      ),    //数据读出,8bit
//     .usedw  (fifo_data_num)     //fifo内数据个数
// );

//写模块的读缓存,最后写入flash
// fifo_data	fifo_data_inst 
// (
// 	.aclr  ( flash_fifo_read               ),
// 	.data  ( po_data            ),
// 	.rdclk ( sys_clk        ),
// 	.rdreq ( i_write_flash_fifo_read_en ),
// 	.wrclk ( sys_clk            ),
// 	.wrreq ( po_flag            ),
// 	.q     ( o_write_flash_fifo_data    )
// );

//rd_addr
reg[7:0] rd_addr ;
always@(posedge sys_clk or  negedge sys_rst_n)
    if(sys_rst_n == 1'b0)
        rd_addr    <=  8'd0;
    else    if(i_flash_ram_read_en_all)// i_flash_ram_read_en_all
        rd_addr    <=  rd_addr + 1'b1;
    else if(flash_fifo_read)
        rd_addr    <=  8'd0;

//写模块的读缓存,最后写入flash
flash_read_ram	flash_read_ram_inst 
(
	.clock     ( sys_clk     ),
	.data      ( ram_write_data     ),
	.rdaddress (  rd_addr           ),
	.rden      ( i_flash_ram_read_en_all ), //i_flash_ram_read_en_all
	.wraddress ( ram_write_addr  ),
	.wren      ( po_flag || o_flash_ram_write_en),
	.q         ( o_flash_ram_data_all  )
);



//网卡读数据的读缓存
flash_read_fifo	u_flash_read_fifo
(
	.aclr  ( key                  ),
	.data  ( po_data              ),
	 // .rdclk ( rd_clk               ),
   .rdclk ( gmii_rx_clk           ),

	.rdreq ( i_flash_fifo_read_en ),
	.wrclk ( sys_clk              ),
	.wrreq ( po_flag              ),
	.q     ( o_flash_fifo_data    )
);

endmodule
