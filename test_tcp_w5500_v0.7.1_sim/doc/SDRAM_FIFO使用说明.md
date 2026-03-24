# SDRAM FIFO式存储使用说明

## 一、功能概述

本设计将SDRAM实现为FIFO式的循环缓冲区，支持：
- ✅ 自动地址管理（写指针和读指针自动递增和回绕）
- ✅ 空/满状态检测（防止读空和写满）
- ✅ 实时数据量统计
- ✅ 兼容原有固定地址模式

## 二、接口说明

### 2.1 新增输出信号

在`sdram_top`模块中新增了以下输出信号：

```verilog
output wire [23:0] fifo_used_words,  // FIFO中已用数据量（以16bit words为单位）
output wire        fifo_empty,        // FIFO空标志（高有效）
output wire        fifo_full          // FIFO满标志（高有效）
```

### 2.2 配置参数

在`fifo_ctrl.v`中可以通过参数控制FIFO模式：

```verilog
parameter FIFO_MODE = 1'b1;  // 1-启用FIFO模式，0-使用固定地址模式
```

## 三、使用方法

### 3.1 基本配置

#### 步骤1：设置FIFO区域
```verilog
// 在顶层模块中配置SDRAM FIFO区域
wire [23:0] sdram_wr_b_addr = 24'h000000;  // FIFO起始地址
wire [23:0] sdram_wr_e_addr = 24'h0FFFFF;  // FIFO结束地址（深度1M words）

// 读地址通常与写地址相同（循环缓冲区）
wire [23:0] sdram_rd_b_addr = 24'h000000;
wire [23:0] sdram_rd_e_addr = 24'h0FFFFF;
```

#### 步骤2：连接状态信号
```verilog
sdram_top sdram_top_inst (
    // ... 其他信号 ...
    .fifo_used_words(fifo_used_words),  // 连接状态监控
    .fifo_empty     (fifo_empty),
    .fifo_full      (fifo_full)
);
```

### 3.2 写操作

#### 正常写入
```verilog
// 检查FIFO状态
if (!fifo_full) begin
    // 可以安全写入
    wr_fifo_wr_req = 1'b1;
    wr_fifo_wr_data = data;
end
```

#### 写满处理
```verilog
// 方式1：等待读取（推荐）
if (fifo_full) begin
    // 停止写入，等待fifo_full变低
    wr_fifo_wr_req = 1'b0;
end

// 方式2：覆盖旧数据（需要修改代码，允许覆盖）
// 注意：当前实现不允许覆盖，写满时会自动停止写入
```

### 3.3 读操作

#### 正常读取
```verilog
// 检查FIFO状态
if (!fifo_empty) begin
    // 可以安全读取
    rd_fifo_rd_req = 1'b1;
    data = rd_fifo_rd_data;
end
```

#### 读空处理
```verilog
// 读空时自动停止读取
if (fifo_empty) begin
    rd_fifo_rd_req = 1'b0;
    // 等待数据写入
end
```

### 3.4 数据量监控

```verilog
// 监控FIFO中的数据量
reg [23:0] current_data_count;
always @(posedge sys_clk) begin
    current_data_count <= fifo_used_words;
    
    // 可以根据数据量做相应处理
    if (fifo_used_words > 24'h80000) begin
        // 数据量超过一半，可以开始读取
    end
end
```

## 四、工作原理

### 4.1 指针管理

```
写指针 (wr_ptr): 指向下一个写入位置
读指针 (rd_ptr): 指向下一个读取位置

写入时：wr_ptr 自动递增
读取时：rd_ptr 自动递增
回绕：当指针超过结束地址时，自动回到起始地址
```

### 4.2 数据量计算

```
已用数据量 = wr_ptr - rd_ptr（考虑回绕）

当 wr_ptr >= rd_ptr 时：
    used_words = wr_ptr - rd_ptr

当 wr_ptr < rd_ptr 时（发生回绕）：
    used_words = (结束地址 - rd_ptr + 1) + (wr_ptr - 起始地址)
```

### 4.3 空/满判断

```
空状态：used_words == 0
满状态：(FIFO深度 - used_words) < 突发长度
```

## 五、示例代码

### 5.1 完整使用示例

```verilog
module example_usage (
    input  wire        sys_clk,
    input  wire        sys_rst_n,
    // SDRAM FIFO接口
    output reg         wr_fifo_wr_req,
    output reg  [15:0] wr_fifo_wr_data,
    output reg         rd_fifo_rd_req,
    input  wire [15:0] rd_fifo_rd_data,
    // SDRAM FIFO状态
    input  wire [23:0] fifo_used_words,
    input  wire        fifo_empty,
    input  wire        fifo_full
);

// 写状态机
reg [1:0] wr_state;
parameter WR_IDLE = 2'b00;
parameter WR_WRITE = 2'b01;

always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
        wr_state <= WR_IDLE;
        wr_fifo_wr_req <= 1'b0;
    end else begin
        case (wr_state)
            WR_IDLE: begin
                if (!fifo_full) begin
                    wr_state <= WR_WRITE;
                    wr_fifo_wr_req <= 1'b1;
                end
            end
            WR_WRITE: begin
                if (fifo_full) begin
                    wr_fifo_wr_req <= 1'b0;
                    wr_state <= WR_IDLE;
                end
                // 写入数据
                wr_fifo_wr_data <= your_data;
            end
        endcase
    end
end

// 读状态机
reg [1:0] rd_state;
parameter RD_IDLE = 2'b00;
parameter RD_READ = 2'b01;

always @(posedge sys_clk or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
        rd_state <= RD_IDLE;
        rd_fifo_rd_req <= 1'b0;
    end else begin
        case (rd_state)
            RD_IDLE: begin
                if (!fifo_empty) begin
                    rd_state <= RD_READ;
                    rd_fifo_rd_req <= 1'b1;
                end
            end
            RD_READ: begin
                if (fifo_empty) begin
                    rd_fifo_rd_req <= 1'b0;
                    rd_state <= RD_IDLE;
                end
                // 读取数据
                your_output <= rd_fifo_rd_data;
            end
        endcase
    end
end

endmodule
```

## 六、注意事项

### 6.1 地址对齐

- **突发长度对齐**：确保突发长度与地址边界对齐
- **地址范围**：确保起始地址和结束地址合理，避免跨Bank访问

### 6.2 时序考虑

- **指针更新**：指针在突发操作完成后更新（下降沿检测）
- **状态更新**：空/满状态有1个时钟周期的延迟
- **跨时钟域**：如果读写时钟不同，状态信号需要同步

### 6.3 性能优化

- **预取机制**：可以提前读取数据到读FIFO
- **批量操作**：使用较大的突发长度提高效率
- **流水线**：读写可以同时进行（通过仲裁器）

### 6.4 边界情况

- **复位**：复位时指针回到起始地址，数据量清零
- **写满**：写满时自动停止写入，不会覆盖未读数据
- **读空**：读空时自动停止读取，不会读取无效数据

## 七、调试建议

### 7.1 状态监控

```verilog
// 添加状态监控寄存器
reg [23:0] wr_ptr_monitor;
reg [23:0] rd_ptr_monitor;
reg [23:0] used_words_monitor;

always @(posedge sys_clk) begin
    // 通过SignalTap或仿真观察这些信号
    wr_ptr_monitor <= wr_ptr;      // 需要在fifo_ctrl.v中输出
    rd_ptr_monitor <= rd_ptr;      // 需要在fifo_ctrl.v中输出
    used_words_monitor <= fifo_used_words;
end
```

### 7.2 常见问题

1. **指针不回绕**
   - 检查结束地址设置是否正确
   - 检查突发长度是否超过FIFO深度

2. **数据量计算错误**
   - 检查回绕逻辑是否正确
   - 验证指针更新时序

3. **空满状态不准确**
   - 检查数据量计算逻辑
   - 确认状态更新时序

## 八、兼容性说明

### 8.1 向后兼容

- 通过`FIFO_MODE`参数可以切换FIFO模式和固定地址模式
- 原有接口保持不变，新增状态信号为可选

### 8.2 模式切换

```verilog
// 使用FIFO模式
parameter FIFO_MODE = 1'b1;

// 使用固定地址模式（原有模式）
parameter FIFO_MODE = 1'b0;
```

## 九、性能指标

- **最大深度**：取决于SDRAM容量（当前支持24位地址，最大16M words）
- **吞吐量**：取决于SDRAM控制器性能
- **延迟**：读写延迟取决于SDRAM时序参数

## 十、更新日志

### V2.0 (当前版本)
- ✅ 添加FIFO式地址管理
- ✅ 实现写指针和读指针自动管理
- ✅ 添加数据量计数和空满检测
- ✅ 保持向后兼容

### V1.0 (原版本)
- 固定地址模式
- 基本读写控制
