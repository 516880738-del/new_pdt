module sync_signal
(
    
    input   wire  gmii_rx_clk ,
    input   wire  rst_n       ,
    input   wire  clk_50m     ,
    input   wire  sys_rst_n   ,
    //擦除信号
    input   wire  i_flash_sector_earse  ,
    //读信号和读数据
    input   wire     i_flash_read     ,   //flash读信号    
    //输出的flash读取信号同步 o_flash_data_emit_en
    input   wire     i_flash_data_emit_en ,
    //// //写入完成后，给上位机应答 o_flash_write_done
    input   wire     i_flash_write_done ,
    //输入的信号
    // input   wire  i_flash_page_write_0 ,
    // input   wire  i_flash_page_write_1 ,
    // input   wire  i_flash_page_write_2 ,
    // input   wire  i_flash_page_write_3 ,
   input  wire  i_flash_page_write_all ,
    input  wire  i_flash_page_write_0   ,
    input  wire  i_flash_page_write_1   ,
    input  wire  i_flash_page_write_2   ,
    input  wire  i_flash_page_write_3   ,
    input  wire  i_flash_page_write_4   ,
    input  wire  i_flash_page_write_5   ,
    input  wire  i_flash_page_write_6   ,
    input  wire  i_flash_page_write_7   ,
    input  wire  i_flash_page_write_8   ,
    input  wire  i_flash_page_write_9   ,
    input  wire  i_flash_page_write_10  ,
    input  wire  i_flash_page_write_11  ,
    input  wire  i_flash_page_write_12  ,
    input  wire  i_flash_page_write_13  ,
    input  wire  i_flash_page_write_14  ,
    input  wire  i_flash_page_write_15  ,
    input  wire  i_flash_page_write_16  ,
    input  wire  i_flash_page_write_17  ,
    input  wire  i_flash_page_write_18  ,
    input  wire  i_flash_page_write_19  ,
    input  wire  i_flash_page_write_20  ,
    input  wire  i_flash_page_write_21  ,
    input  wire  i_flash_page_write_22  ,
    input  wire  i_flash_page_write_23  ,
    input  wire  i_flash_page_write_24  ,
    input  wire  i_flash_page_write_25  ,
    input  wire  i_flash_page_write_26  ,
    input  wire  i_flash_page_write_27  ,
    input  wire  i_flash_page_write_28  ,
    input  wire  i_flash_page_write_29  ,
    input  wire  i_flash_page_write_30  ,
    input  wire  i_flash_page_write_31  ,
    //同步后的信号
    // output  wire  o_sync_flash_page_write_0 , 
    // output  wire  o_sync_flash_page_write_1 , 
    // output  wire  o_sync_flash_page_write_2 ,    
    // output  wire  o_sync_flash_page_write_3 ,
    output   wire   o_sync_flash_page_write_all ,
     output   wire  o_sync_flash_page_write_0   ,
     output   wire  o_sync_flash_page_write_1   ,
     output   wire  o_sync_flash_page_write_2   ,
     output   wire  o_sync_flash_page_write_3   ,
     output   wire  o_sync_flash_page_write_4   ,
     output   wire  o_sync_flash_page_write_5   ,
     output   wire  o_sync_flash_page_write_6   ,
     output   wire  o_sync_flash_page_write_7   ,
     output   wire  o_sync_flash_page_write_8   ,
     output   wire  o_sync_flash_page_write_9   ,
     output   wire  o_sync_flash_page_write_10  ,
     output   wire  o_sync_flash_page_write_11  ,
     output   wire  o_sync_flash_page_write_12  ,
     output   wire  o_sync_flash_page_write_13  ,
     output   wire  o_sync_flash_page_write_14  ,
     output   wire  o_sync_flash_page_write_15  ,
     output   wire  o_sync_flash_page_write_16  ,
     output   wire  o_sync_flash_page_write_17  ,
     output   wire  o_sync_flash_page_write_18  ,
     output   wire  o_sync_flash_page_write_19  ,
     output   wire  o_sync_flash_page_write_20  ,
     output   wire  o_sync_flash_page_write_21  ,
     output   wire  o_sync_flash_page_write_22  ,
     output   wire  o_sync_flash_page_write_23  ,
     output   wire  o_sync_flash_page_write_24  ,
     output   wire  o_sync_flash_page_write_25  ,
     output   wire  o_sync_flash_page_write_26  ,
     output   wire  o_sync_flash_page_write_27  ,
     output   wire  o_sync_flash_page_write_28  ,
     output   wire  o_sync_flash_page_write_29  ,
     output   wire  o_sync_flash_page_write_30  ,
     output   wire  o_sync_flash_page_write_31  ,
    //
    output  wire  o_sync_flash_sector_earse ,
    output  wire   o_sync_flash_read  ,
    //
    output  wire  o_sync_flash_data_emit_en ,
    output  wire  o_sync_flash_write_done

);


//输出的flash读取信号同步 o_flash_data_emit_en
sync_bit sync_flash_data_emit_en
(
    .gmii_rx_clk (   clk_50m   ) ,
    .rst_n       (rst_n        ) ,
    .clk_50m     (  gmii_rx_clk ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_data_emit_en      ) ,
    .sync_out    (o_sync_flash_data_emit_en ) 
);

// //写入完成后，给上位机应答 o_flash_write_done
sync_bit sync_flash_write_done 
(
    .gmii_rx_clk (   clk_50m   ) ,
    .rst_n       (rst_n        ) ,
    .clk_50m     (  gmii_rx_clk ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_write_done      ) ,
    .sync_out    (o_sync_flash_write_done ) 
);

//擦除信号
sync_bit sync_flash_sector_earse 
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_sector_earse      ) ,
    .sync_out    (o_sync_flash_sector_earse ) 
);
//读取信号
sync_bit sync_flash_read  
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_read              ) ,
    .sync_out    (o_sync_flash_read         ) 
);

//*******************************************************************

//i_flash_page_write_all
sync_bit sync_flash_page_write_all
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_all      ) ,
    .sync_out    (o_sync_flash_page_write_all ) 
);


//flash_page_write_0
sync_bit sync_flash_page_write_0
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_0      ) ,
    .sync_out    (o_sync_flash_page_write_0 ) 
);
//flash_page_write_1
sync_bit sync_flash_page_write_1
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_1      ) ,
    .sync_out    (o_sync_flash_page_write_1 ) 
);
//flash_page_write_2
sync_bit sync_flash_page_write_2
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_2      ) ,
    .sync_out    (o_sync_flash_page_write_2 ) 
);
//flash_page_write_3
sync_bit sync_flash_page_write_3
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_3      ) ,
    .sync_out    (o_sync_flash_page_write_3 ) 
);
//flash_page_write_4
sync_bit sync_flash_page_write_4
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_4      ) ,
    .sync_out    (o_sync_flash_page_write_4 ) 
);
//flash_page_write_5
sync_bit sync_flash_page_write_5
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_5      ) ,
    .sync_out    (o_sync_flash_page_write_5 ) 
);
//flash_page_write_6
sync_bit sync_flash_page_write_6
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_6      ) ,
    .sync_out    (o_sync_flash_page_write_6 ) 
);
//flash_page_write_7
sync_bit sync_flash_page_write_7
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_7      ) ,
    .sync_out    (o_sync_flash_page_write_7 ) 
);
//flash_page_write_8
sync_bit sync_flash_page_write_8
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_8      ) ,
    .sync_out    (o_sync_flash_page_write_8 ) 
);
//flash_page_write_9
sync_bit sync_flash_page_write_9
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_9      ) ,
    .sync_out    (o_sync_flash_page_write_9 ) 
);
//flash_page_write_10
sync_bit sync_flash_page_write_10
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_10      ) ,
    .sync_out    (o_sync_flash_page_write_10 ) 
);
//flash_page_write_11
sync_bit sync_flash_page_write_11
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_11      ) ,
    .sync_out    (o_sync_flash_page_write_11 ) 
);
//flash_page_write_12
sync_bit sync_flash_page_write_12
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_12      ) ,
    .sync_out    (o_sync_flash_page_write_12 ) 
);
//flash_page_write_13
sync_bit sync_flash_page_write_13
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   )  ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_13      ) ,
    .sync_out    (o_sync_flash_page_write_13 ) 
);
//flash_page_write_14
sync_bit sync_flash_page_write_14
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_14      ) ,
    .sync_out    (o_sync_flash_page_write_14 ) 
);
//flash_page_write_15
sync_bit sync_flash_page_write_15
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_15      ) ,
    .sync_out    (o_sync_flash_page_write_15 ) 
);
//flash_page_write_16
sync_bit sync_flash_page_write_16
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_16      ) ,
    .sync_out    (o_sync_flash_page_write_16 ) 
);
//flash_page_write_17
sync_bit sync_flash_page_write_17
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_17      ) ,
    .sync_out    (o_sync_flash_page_write_17 ) 
);
//flash_page_write_18
sync_bit sync_flash_page_write_18
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_18      ) ,
    .sync_out    (o_sync_flash_page_write_18 ) 
);
//flash_page_write_19
sync_bit sync_flash_page_write_19
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_19      ) ,
    .sync_out    (o_sync_flash_page_write_19 ) 
);
//flash_page_write_20
sync_bit sync_flash_page_write_20
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_20      ) ,
    .sync_out    (o_sync_flash_page_write_20 ) 
);
//flash_page_write_21
sync_bit sync_flash_page_write_21
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_21      ) ,
    .sync_out    (o_sync_flash_page_write_21 ) 
);
//flash_page_write_22
sync_bit sync_flash_page_write_22
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_22      ) ,
    .sync_out    (o_sync_flash_page_write_22 ) 
);
//flash_page_write_23
sync_bit sync_flash_page_write_23
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_23      ) ,
    .sync_out    (o_sync_flash_page_write_23 ) 
);
//flash_page_write_24
sync_bit sync_flash_page_write_24
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_24      ) ,
    .sync_out    (o_sync_flash_page_write_24 ) 
);
//flash_page_write_25
sync_bit sync_flash_page_write_25
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_25      ) ,
    .sync_out    (o_sync_flash_page_write_25 ) 
);
//flash_page_write_26
sync_bit sync_flash_page_write_26
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                  ) ,
    .sync_in     (i_flash_page_write_26      ) ,
    .sync_out    (o_sync_flash_page_write_26 ) 
);
//flash_page_write_27
sync_bit sync_flash_page_write_27
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                  ) ,
    .sync_in     (i_flash_page_write_27      ) ,
    .sync_out    (o_sync_flash_page_write_27 ) 
);
//flash_page_write_28
sync_bit sync_flash_page_write_28
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_28      ) ,
    .sync_out    (o_sync_flash_page_write_28 ) 
);
//flash_page_write_29
sync_bit sync_flash_page_write_29
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_29      ) ,
    .sync_out    (o_sync_flash_page_write_29 ) 
);
//flash_page_write_30
sync_bit sync_flash_page_write_30
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m               ) ,
    .sys_rst_n   (sys_rst_n                     ) ,
    .sync_in     (i_flash_page_write_30     ) ,
    .sync_out    (o_sync_flash_page_write_30 ) 
);
//flash_page_write_31
sync_bit sync_flash_page_write_31
(
    .gmii_rx_clk (gmii_rx_clk               ) ,
    .rst_n       (rst_n                     ) ,
    .clk_50m     (clk_50m                   ) ,
    .sys_rst_n   (sys_rst_n                 ) ,
    .sync_in     (i_flash_page_write_31      ) ,
    .sync_out    (o_sync_flash_page_write_31 ) 
);
endmodule