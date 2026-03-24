module spi_cmd
(
    input    wire         sys_clk   ,
    input    wire         sys_rst_n ,
    input    wire [15:0]  set_freq  ,
    input    wire         set_en    ,
    input    wire         sample_done ,
    input    wire         miso      ,
    output   wire         cs_n      ,
    output   wire         sck       ,
    output   wire         mosi      ,
    output   wire         trig_flag    //等数据稳定后开始，给触发模块型号


);
 //********************************************************************//
 //****************** Parameter and Internal Signal *******************//
 //********************************************************************//

 //paramater define 


//wire define 
wire        spi_tx_done    ;
wire        po_flag    ;
wire[15:0]  po_data    ;



//发射模块连线




//********************************************************************//
 //*************************** Instantiation **************************//
 //********************************************************************//

  //------------------------spi_cmd_set_inst（自定义协议成）------------------------
spi_cmd_set  spi_cmd_set_inst
(
    .sys_clk     (sys_clk    ) ,
    .sys_rst_n   (sys_rst_n  ) ,
    .set_en      (set_en     ) ,
    .standby_en  (sample_done) ,
    .set_freq    (set_freq   ) ,
    .spi_tx_done (spi_tx_done) ,
    .po_flag     (po_flag    ) ,
    .po_data     (po_data    ) ,
    .trig_flag   (trig_flag)

);

//------------------------spi_ctrl_inst(数据链路层)------------------------ 
spi_ctrl spi_ctrl_inst
(
    .sys_clk     (sys_clk   )  ,
    .sys_rst_n   (sys_rst_n )  ,
    .pi_flag     (po_flag   )  ,
    .pi_data     (po_data   )  ,
    .miso        (miso      )  ,
    .cs_n        (cs_n      )  ,
    .sck         (sck       )  ,
    .mosi        (mosi      )  ,
    .spi_tx_done (spi_tx_done) ,
    .po_flag     (   ) ,
    .po_data     (   )
);



endmodule