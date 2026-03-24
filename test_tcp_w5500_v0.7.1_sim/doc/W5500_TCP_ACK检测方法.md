# W5500 TCP ACK检测方法

## 一、核心原理

W5500内部会自动处理TCP ACK。当对方收到数据并回复ACK后，W5500会：
1. 更新内部的ACK指针
2. 释放发送缓冲区中被ACK的数据空间
3. **关键**：`Sn_TX_FSR`（发送缓冲区空闲大小）会增加

**重要公式**：
```
Sn_TX_FSR = Sn_TX_WR - ACK_pointer
```
其中`ACK_pointer`是W5500内部维护的指针，表示对方已ACK的数据位置。

## 二、关键寄存器

### 2.1 Sn_TX_FSR (Free Size Register) - 最重要
- **地址**：Socket n的偏移地址 + 0x0020
- **位宽**：16位
- **含义**：发送缓冲区当前可用的空闲空间（字节数）
- **作用**：**当此值增加时，说明缓冲区被释放，即数据已被对方ACK**

### 2.2 Sn_TX_WR (Write Pointer)
- **地址**：Socket n的偏移地址 + 0x0024
- **位宽**：16位
- **含义**：发送缓冲区写指针，指向下一个写入位置
- **更新**：写入数据后需要更新此指针

### 2.3 Sn_TX_RD (Read Pointer) - 内部使用
- **地址**：Socket n的偏移地址 + 0x0022
- **位宽**：16位
- **含义**：W5500内部读取指针，表示已发送但可能未ACK的数据位置
- **注意**：此寄存器主要用于W5500内部，不建议直接用于判断ACK

### 2.4 Sn_IR (Interrupt Register)
- **地址**：Socket n的偏移地址 + 0x0002
- **Bit 4 (SEND_OK)**：SEND命令完成（数据已发送，但不表示已ACK）
- **Bit 3 (TIMEOUT)**：超时中断（传输失败）

## 三、检测方法

### 方法1：监控Sn_TX_FSR的变化（推荐）

**原理**：当数据被ACK后，`Sn_TX_FSR`会增加，表示缓冲区被释放。

**实现步骤**：
1. 发送数据前，读取并保存`Sn_TX_FSR`的初始值（例如：1000字节）
2. 写入数据到发送缓冲区（例如：写入500字节）
3. 更新`Sn_TX_WR`（此时`Sn_TX_FSR`会减少，例如：变成500字节）
4. 发送SEND命令
5. 等待`SEND_OK`中断（可选，表示数据已发送，但`Sn_TX_FSR`仍为500字节，因为数据还在缓冲区等待ACK）
6. **关键**：定期读取`Sn_TX_FSR`，当它**恢复到发送前的值或更大**时，说明数据已被ACK

**详细过程说明**：
- **发送前**：`Sn_TX_FSR = 1000`字节（空闲空间）
- **写入数据后**：`Sn_TX_FSR = 500`字节（减少了500字节，因为缓冲区被占用）
- **发送后（未ACK）**：`Sn_TX_FSR = 500`字节（保持不变，数据还在缓冲区等待ACK）
- **收到ACK后**：`Sn_TX_FSR = 1000`字节（恢复到发送前，缓冲区被释放）

**代码示例**：
```verilog
// 状态机实现
reg [15:0] tx_fsr_before_send;  // 发送前的空闲大小
reg [15:0] tx_fsr_current;      // 当前的空闲大小
reg        ack_received;         // ACK接收标志

// 发送数据前
if (send_data_start) begin
    // 读取Sn_TX_FSR
    W5500_head <= {16'h0020, 8'h08};  // Socket 0的Sn_TX_FSR地址
    W_R_flag <= 0;  // 读操作
    config_data_len <= 16;  // 16位
    T_flag <= 1;
    state <= READ_TX_FSR_BEFORE;
end

// 保存发送前的空闲大小
if (state == READ_TX_FSR_BEFORE && Rx_edone) begin
    tx_fsr_before_send <= W5500_RX_data[15:0];
    // 继续发送数据流程...
end

// 发送数据后，定期检查
if (state == CHECK_ACK) begin
    // 读取当前Sn_TX_FSR
    W5500_head <= {16'h0020, 8'h08};
    W_R_flag <= 0;
    config_data_len <= 16;
    T_flag <= 1;
end

// 判断ACK是否收到
if (state == CHECK_ACK && Rx_edone) begin
    tx_fsr_current <= W5500_RX_data[15:0];
    
    // 判断：如果当前空闲大小 >= 发送前的空闲大小，说明数据已被ACK
    // 说明：发送后Sn_TX_FSR会减少，ACK后会恢复到发送前的值
    if (tx_fsr_current >= tx_fsr_before_send) begin
        ack_received <= 1'b1;  // ACK已收到，缓冲区已释放
        // 可以继续发送下一批数据
    end else begin
        // 继续等待，或设置超时
        // 如果超时未收到ACK，可能需要重传
    end
end
```

### 方法2：计算已发送但未ACK的数据量

**原理**：通过比较`Sn_TX_WR`和`Sn_TX_FSR`，可以计算出已发送但未ACK的数据量。

**公式**：
```
未ACK的数据量 = Sn_TX_WR - Sn_TX_FSR
```

当这个值减少时，说明有数据被ACK了。

**代码示例**：
```verilog
reg [15:0] unacked_data_before;
reg [15:0] unacked_data_current;

// 发送前计算未ACK数据量
unacked_data_before = Sn_Tx_wr - Sn_TX_FSR;

// 发送数据后，更新Sn_Tx_wr
Sn_Tx_wr <= Sn_Tx_wr + data_len;

// 定期检查
unacked_data_current = Sn_Tx_wr - Sn_TX_FSR;

// 如果未ACK数据量减少，说明有数据被ACK
if (unacked_data_current < unacked_data_before) begin
    // 数据已被ACK
    ack_received <= 1'b1;
end
```

### 方法3：结合SEND_OK和Sn_TX_FSR

**流程**：
1. 发送数据，等待`SEND_OK`中断（数据已发送）
2. 记录发送后的`Sn_TX_FSR`
3. 定期检查`Sn_TX_FSR`是否增加
4. 如果增加，说明数据已被ACK

**优点**：结合发送完成和ACK确认，更可靠。

## 四、在现有代码中的实现

### 4.1 当前代码分析

在`W5500_control.v`中，已经有读取`Sn_TX_FSR`的代码（状态2）：

```verilog
2: begin  //读取空闲缓冲区大小
    W5500_head <= {16'h0020, 8'h08};  // Sn_TX_FSR地址
    // ...
    if(W5500_RX_data[15:0] >= 16'h0400)  // 大于1024字节
        config_state <= 3;  // 可以发送
    else
        config_state <= 10;  // 缓冲区未释放，检查中断
end
```

### 4.2 改进建议

可以在发送数据后，添加ACK检测逻辑：

```verilog
// 新增状态：检测ACK
11: begin  // 检测数据是否被ACK
    wait_count_r <= wait_count_r + 1;
    if(wait_count_r == 100) begin
        W_R_flag <= 0;  // 读操作
        W5500_head <= {16'h0020, 8'h08};  // 读取Sn_TX_FSR
        config_data_len <= 16;
        T_flag <= 1;
    end
    if(wait_count_r == 150)
        T_flag <= 0;
    if(Rx_edone_ed == 1 && Rx_edone_w == 0) begin
        // 比较当前空闲大小和发送前的空闲大小
        // 注意：ACK后Sn_TX_FSR会恢复到发送前的值（或更大）
        if(W5500_RX_data[15:0] >= tx_fsr_before_send) begin
            // ACK已收到，缓冲区已释放
            ack_received_flag <= 1'b1;
            config_state <= 3;  // 可以继续发送
        end else begin
            // 继续等待，或检查超时
            if(wait_count_r > ACK_TIMEOUT) begin
                // 超时，可能需要重传
                config_state <= 10;  // 检查中断寄存器
            end else begin
                config_state <= 11;  // 继续等待
            end
        end
        wait_count_r <= 0;
    end
end
```

## 五、注意事项

### 5.1 寄存器读取的可靠性

W5500数据手册建议：由于`Sn_TX_FSR`是16位，在读取两个字节之间值可能改变。建议：
- **读取两次**，确保两次读取的值一致
- 如果两次读取不一致，重新读取

```verilog
// 读取两次确保一致性
reg [15:0] tx_fsr_read1;
reg [15:0] tx_fsr_read2;

// 第一次读取
if (read_first) begin
    tx_fsr_read1 <= W5500_RX_data[15:0];
    // 立即进行第二次读取
end

// 第二次读取
if (read_second) begin
    tx_fsr_read2 <= W5500_RX_data[15:0];
    // 比较两次读取的值
    if (tx_fsr_read1 == tx_fsr_read2) begin
        // 值一致，可以使用
        tx_fsr_valid <= tx_fsr_read2;
    end else begin
        // 值不一致，重新读取
        // 重新开始读取流程
    end
end
```

### 5.2 地址回绕处理

`Sn_TX_WR`和`Sn_TX_FSR`都是16位，需要考虑回绕：
- 当指针超过0xFFFF时，会回绕到0x0000
- 计算差值时需要考虑回绕情况

```verilog
// 安全的差值计算（考虑回绕）
function [15:0] safe_subtract;
    input [15:0] a, b;
    begin
        if (a >= b)
            safe_subtract = a - b;
        else
            safe_subtract = (16'hFFFF - b) + a + 1;  // 回绕情况
    end
endfunction
```

### 5.3 超时处理

如果长时间未收到ACK，应该：
1. 检查`Sn_IR`的`TIMEOUT`位
2. 检查`Sn_SR`的状态
3. 可能需要重传或重新连接

```verilog
// 超时检测
reg [31:0] ack_wait_timeout;

if (waiting_for_ack) begin
    ack_wait_timeout <= ack_wait_timeout + 1;
    if (ack_wait_timeout > ACK_TIMEOUT_VALUE) begin
        // 超时，检查中断寄存器
        config_state <= 10;  // 读取中断寄存器
        ack_wait_timeout <= 0;
    end
end
```

### 5.4 缓冲区大小限制

- 确保发送的数据量不超过`Sn_TX_FSR`
- 如果`Sn_TX_FSR`太小，需要等待缓冲区释放

## 六、完整实现示例

### 6.1 状态机设计

```verilog
// 状态定义
localparam [3:0] 
    IDLE            = 4'h0,
    READ_TX_FSR_1   = 4'h1,  // 读取Sn_TX_FSR（第一次）
    READ_TX_FSR_2   = 4'h2,  // 读取Sn_TX_FSR（第二次，验证）
    SAVE_FSR_BEFORE = 4'h3,  // 保存发送前的空闲大小
    SEND_DATA       = 4'h4,  // 发送数据
    WAIT_SEND_OK    = 4'h5,  // 等待SEND_OK
    CHECK_ACK       = 4'h6,  // 检查ACK
    ACK_RECEIVED    = 4'h7,   // ACK已收到
    ACK_TIMEOUT     = 4'h8;  // ACK超时

reg [3:0] ack_check_state;
reg [15:0] tx_fsr_before;
reg [15:0] tx_fsr_read1;
reg [15:0] tx_fsr_read2;
reg [31:0] ack_timeout_counter;

always @(posedge clk_in or negedge rst_n) begin
    if (!rst_n) begin
        ack_check_state <= IDLE;
        tx_fsr_before <= 16'h0;
        ack_timeout_counter <= 32'h0;
    end else begin
        case (ack_check_state)
            IDLE: begin
                if (need_send_data) begin
                    ack_check_state <= READ_TX_FSR_1;
                    ack_timeout_counter <= 32'h0;
                end
            end
            
            READ_TX_FSR_1: begin
                // 读取Sn_TX_FSR第一次
                if (read_complete) begin
                    tx_fsr_read1 <= W5500_RX_data[15:0];
                    ack_check_state <= READ_TX_FSR_2;
                end
            end
            
            READ_TX_FSR_2: begin
                // 读取Sn_TX_FSR第二次
                if (read_complete) begin
                    tx_fsr_read2 <= W5500_RX_data[15:0];
                    // 验证两次读取是否一致
                    if (tx_fsr_read1 == tx_fsr_read2) begin
                        tx_fsr_before <= tx_fsr_read2;
                        ack_check_state <= SEND_DATA;
                    end else begin
                        // 不一致，重新读取
                        ack_check_state <= READ_TX_FSR_1;
                    end
                end
            end
            
            SEND_DATA: begin
                // 发送数据流程...
                if (send_complete) begin
                    ack_check_state <= WAIT_SEND_OK;
                end
            end
            
            WAIT_SEND_OK: begin
                if (send_ok_received) begin
                    ack_check_state <= CHECK_ACK;
                    ack_timeout_counter <= 32'h0;
                end
            end
            
            CHECK_ACK: begin
                ack_timeout_counter <= ack_timeout_counter + 1;
                
                // 定期读取Sn_TX_FSR检查
                if (ack_timeout_counter[15:0] == 16'h0000) begin
                    // 读取当前Sn_TX_FSR
                    // ... 读取逻辑 ...
                end
                
                if (read_complete) begin
                    // 比较当前空闲大小和发送前的空闲大小
                    // ACK后Sn_TX_FSR会恢复到发送前的值（或更大）
                    if (W5500_RX_data[15:0] >= tx_fsr_before) begin
                        // ACK已收到，缓冲区已释放
                        ack_check_state <= ACK_RECEIVED;
                    end
                end
                
                // 超时检查
                if (ack_timeout_counter > ACK_TIMEOUT_VALUE) begin
                    ack_check_state <= ACK_TIMEOUT;
                end
            end
            
            ACK_RECEIVED: begin
                // ACK已收到，可以继续发送
                ack_received_flag <= 1'b1;
                ack_check_state <= IDLE;
            end
            
            ACK_TIMEOUT: begin
                // 超时，检查中断寄存器
                // 可能需要重传或重新连接
                ack_check_state <= IDLE;
            end
        endcase
    end
end
```

## 七、总结

### 7.1 判断ACK的关键指标

1. **Sn_TX_FSR增加** - 最可靠的指标
2. **未ACK数据量减少** - 间接指标
3. **结合SEND_OK和Sn_TX_FSR** - 最完整的方法

### 7.2 推荐流程

```
1. 发送数据前：读取Sn_TX_FSR（读取两次确保一致性），例如：1000字节
2. 保存发送前的空闲大小（tx_fsr_before = 1000）
3. 写入数据到发送缓冲区（例如：写入500字节）
4. 更新Sn_TX_WR（此时Sn_TX_FSR会减少到500字节）
5. 发送SEND命令
6. 等待SEND_OK中断（可选，此时Sn_TX_FSR仍为500字节，数据在缓冲区等待ACK）
7. 定期读取Sn_TX_FSR
8. 比较：如果当前空闲大小 >= 发送前的空闲大小（1000字节） → ACK已收到
   说明：ACK后缓冲区被释放，Sn_TX_FSR恢复到发送前的值
9. 如果超时未收到ACK → 检查TIMEOUT中断
```

### 7.3 关键理解点

**为什么ACK后Sn_TX_FSR会恢复到发送前的值？**

1. **发送前**：`Sn_TX_FSR = 1000`字节（缓冲区完全空闲）
2. **写入数据后**：`Sn_TX_FSR = 500`字节（500字节被占用）
3. **发送后（未ACK）**：`Sn_TX_FSR = 500`字节（数据还在缓冲区，等待对方ACK）
4. **收到ACK后**：W5500释放缓冲区，`Sn_TX_FSR = 1000`字节（恢复到发送前）

**注意**：如果发送了多次数据，或者有其他数据正在传输，`Sn_TX_FSR`可能不会完全恢复到发送前的值，但会**增加**，表示有数据被ACK了。

### 7.4 注意事项

- ✅ 读取寄存器时考虑两次读取验证
- ✅ 处理地址回绕情况
- ✅ 设置合理的超时时间
- ✅ 监控TIMEOUT中断
- ✅ 确保缓冲区大小足够

通过以上方法，可以可靠地判断对方是否已收到数据并回复了ACK。
