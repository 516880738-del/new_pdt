module crc16_calculate
(
    clk ,
    rst_n ,
    sclr,
    din ,
    din_vld,
    crc16_dout  
);
input  clk ;
input  rst_n ;
input  sclr ;
input  [7:0] din ;
input  din_vld ;
output [15:0] crc16_dout ;

reg [15:0]  crc16 ;
wire [7:0] data ;
wire [15:0] crc16_dout ;

assign data = {din[0],din[1],din[2],din[3],din[4],din[5],din[6],din[7]};

always @(posedge clk or negedge rst_n)
    if(rst_n == 1'b0)
       crc16 <= 16'hffff;
    else if(sclr)
       crc16  <= 16'hffff;
    else if(din_vld)
     begin
        crc16[0]  <= data[7] ^ data[6] ^ data[5] ^ data[4] ^ data[3] ^ data[2] ^ data[1] ^ data[0] ^ crc16[8] ^ crc16[9] ^ crc16[10] ^ crc16[11] ^ crc16[12] ^ crc16[13] ^ crc16[14] ^ crc16[15] ;
        crc16[1]  <= data[7] ^ data[6] ^ data[5] ^ data[4] ^ data[3] ^ data[2] ^ data[1] ^ crc16[9] ^ crc16[10] ^ crc16[11] ^ crc16[12] ^ crc16[13] ^ crc16[14] ^ crc16[15] ;
        crc16[2]  <= data[1] ^ data[0] ^ crc16[8] ^ crc16[9] ;
        crc16[3]  <= data[2] ^ data[1] ^ crc16[9] ^ crc16[10] ;
        crc16[4]  <= data[3] ^ data[2] ^ crc16[10] ^ crc16[11] ;
        crc16[5]  <= data[4] ^ data[3] ^ crc16[11] ^ crc16[12] ;
        crc16[6]  <= data[5] ^ data[4] ^ crc16[12] ^ crc16[13] ;
        crc16[7]  <= data[6] ^ data[5] ^ crc16[13] ^ crc16[14] ;
        crc16[8]  <= data[7] ^ data[6] ^ crc16[0] ^ crc16[14]^ crc16[15] ;
        crc16[9]  <= data[7] ^ crc16[1] ^ crc16[15] ;
        crc16[10] <= crc16[2] ;
        crc16[11] <= crc16[3] ;
        crc16[12] <= crc16[4] ; 
        crc16[13] <= crc16[5] ; 
        crc16[14] <= crc16[6] ; 
        crc16[15] <= data[7] ^ data[6] ^ data[5] ^ data[4] ^ data[3] ^ data[2] ^ data[1] ^ data[0] ^ crc16[7] ^crc16[8] ^ crc16[9] ^ crc16[10] ^ crc16[11] ^ crc16[12] ^ crc16[13] ^ crc16[14] ^ crc16[15] ;
     end





assign crc16_dout = {crc16[8],crc16[9],crc16[10],crc16[11],crc16[12],crc16[13],crc16[14],crc16[15],crc16[0],crc16[1],crc16[2],crc16[3],crc16[4],crc16[5],crc16[6],crc16[7]};

endmodule
