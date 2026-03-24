# trig_sample_ctrl 模块接口信号说明

## 模块概述
**模块名**: `trig_sample_ctrl`  
**功能**: 触发采样控制模块
- 控制触发前后的数据采样
- 将触发前数据写入RAM（循环缓冲）
- 将触发后数据写入FIFO

**参数**:
- `wr_width = 11`: RAM写地址位宽，2K深度为11位（2^11=2048）

---

## 接口信号总览

| 信号类型 | 数量 | 说明 |
|---------|------|------|
| 输入信号 | 18个 | 系统信号、控制信号、AD数据 |
| 输出信号 | 12个 | RAM接口、数据输出、状态信号 |
| **总计** | **30个** | |

---

## 一、输入信号（Input）

### 1.1 系统信号（2个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `sys_clk` | 1 | wire | 系统时钟 |
| `sys_rst_n` | 1 | wire | 系统复位信号（低有效） |

### 1.2 控制信号（6个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `trig_start_sample` | 1 | wire | 触发后采样使能 |
| `clear_sample_signal` | 1 | wire | 清零采样标志信号 |
| `clear_count` | 1 | wire | 清零计数器 |
| `sample_nb` | 16 | wire | 设置采样点数 |
| `set_freq` | 32 | wire | 设置采样频率 |
| `data_vald` | 1 | wire | AD数据有效信号 |
| `ad7768_init_flag` | 1 | wire | 等数据稳定后开始，给触发模块信号 |

### 1.3 AD模块输入的原始数据（8通道，8个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `pi_data0` | 32 | wire | AD通道0原始数据 |
| `pi_data1` | 32 | wire | AD通道1原始数据 |
| `pi_data2` | 32 | wire | AD通道2原始数据 |
| `pi_data3` | 32 | wire | AD通道3原始数据 |
| `pi_data4` | 32 | wire | AD通道4原始数据 |
| `pi_data5` | 32 | wire | AD通道5原始数据 |
| `pi_data6` | 32 | wire | AD通道6原始数据 |
| `pi_data7` | 32 | wire | AD通道7原始数据 |

**输入信号总计**: 2 + 7 + 8 = **17个**

---

## 二、输出信号（Output）

### 2.1 RAM写接口（2个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `po_flag_ram` | 1 | reg | 写RAM的有效信号（使能信号） |
| `po_addr` | wr_width-1:0 | reg | 地址循环计数器，写RAM的有效地址（0-2047），11位地址<br>注意：RAM的长度要比采样的长度大，否则无法完全存储到触发前的数据 |

### 2.2 共用的数据信号（8通道输出，8个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `po_data0` | 32 | wire | 通道0数据输出 |
| `po_data1` | 32 | wire | 通道1数据输出 |
| `po_data2` | 32 | wire | 通道2数据输出 |
| `po_data3` | 32 | wire | 通道3数据输出 |
| `po_data4` | 32 | wire | 通道4数据输出 |
| `po_data5` | 32 | wire | 通道5数据输出 |
| `po_data6` | 32 | wire | 通道6数据输出 |
| `po_data7` | 32 | wire | 通道7数据输出 |

### 2.3 其他输出信号（3个）

| 信号名 | 位宽 | 类型 | 说明 |
|--------|------|------|------|
| `trig_addr` | wr_width-1:0 | reg | 触发地址（保存触发时刻的RAM地址） |
| `sample_done` | 1 | wire | 采样完成信号（高有效） |
| `sample_done_signal` | 8 | reg | 采样完成应答数据（0x00:未完成，0x01:已完成） |
| `wr_sdram_fifo_req` | 1 | reg | 写SDRAM请求信号 |

**输出信号总计**: 2 + 8 + 4 = **14个**

---

## 三、接口信号分类汇总

### 按功能分类

```
输入信号（17个）:
├── 系统信号（2个）
│   ├── sys_clk
│   └── sys_rst_n
├── 控制信号（7个）
│   ├── trig_start_sample
│   ├── clear_sample_signal
│   ├── clear_count
│   ├── sample_nb
│   ├── set_freq
│   ├── data_vald
│   └── ad7768_init_flag
└── AD原始数据（8个）
    ├── pi_data0 ~ pi_data7

输出信号（14个）:
├── RAM写接口（2个）
│   ├── po_flag_ram
│   └── po_addr
├── 数据输出（8个）
│   ├── po_data0 ~ po_data7
└── 状态信号（4个）
    ├── trig_addr
    ├── sample_done
    ├── sample_done_signal
    └── wr_sdram_fifo_req
```

---

## 四、信号时序关系

### 4.1 工作流程

1. **初始化阶段**
   - `sys_rst_n` 拉低复位
   - 等待 `ad7768_init_flag` 有效

2. **等待触发阶段**
   - 进入 `wait_to_trig` 状态
   - 循环写入RAM（`po_flag_ram` 有效，`po_addr` 循环递增）
   - 等待 `trig_start_sample` 触发信号

3. **触发采样阶段**
   - `trig_start_sample` 有效后，保存 `trig_addr`
   - 进入 `sampling` 状态
   - 继续写入RAM和FIFO

4. **采样完成阶段**
   - 采样点数达到 `sample_nb` 后
   - `sample_done` 拉高
   - `sample_done_signal` 输出 0x01

### 4.2 关键信号说明

- **`po_flag_ram`**: 与 `po_data0~7` 同步，用于写入RAM的使能信号
- **`po_addr`**: 循环地址（0-2047），触发时保存到 `trig_addr`
- **`trig_addr`**: 触发时刻的RAM地址，用于后续读取触发前的数据
- **`sample_done`**: 采样完成标志，状态机进入 `sample_over` 时有效

---

## 五、使用注意事项

1. **RAM深度要求**: RAM深度必须大于采样点数，否则无法完全存储触发前的数据
2. **采样频率**: `set_freq` 用于控制采样频率，需要根据实际需求设置
3. **采样点数**: `sample_nb` 设置触发后需要采样的点数
4. **数据同步**: `po_flag_ram` 与 `po_data0~7` 同步，确保数据正确写入RAM
5. **复位信号**: `sys_rst_n` 低有效，复位时所有寄存器清零

---

## 六、接口连接示例

```verilog
trig_sample_ctrl #(
    .wr_width(11)  // 2K深度
) u_trig_sample_ctrl (
    // 系统信号
    .sys_clk            (sys_clk),
    .sys_rst_n          (sys_rst_n),
    
    // 控制信号
    .trig_start_sample  (trig_start_sample),
    .clear_sample_signal(clear_sample_signal),
    .clear_count        (clear_count),
    .sample_nb          (sample_nb),
    .set_freq           (set_freq),
    .data_vald          (data_vald),
    .ad7768_init_flag   (ad7768_init_flag),
    
    // AD原始数据输入
    .pi_data0           (ad_data0),
    .pi_data1           (ad_data1),
    .pi_data2           (ad_data2),
    .pi_data3           (ad_data3),
    .pi_data4           (ad_data4),
    .pi_data5           (ad_data5),
    .pi_data6           (ad_data6),
    .pi_data7           (ad_data7),
    
    // RAM写接口
    .po_flag_ram        (ram_wr_en),
    .po_addr            (ram_wr_addr),
    
    // 数据输出
    .po_data0           (data_out0),
    .po_data1           (data_out1),
    .po_data2           (data_out2),
    .po_data3           (data_out3),
    .po_data4           (data_out4),
    .po_data5           (data_out5),
    .po_data6           (data_out6),
    .po_data7           (data_out7),
    
    // 状态信号
    .trig_addr          (trigger_addr),
    .sample_done        (sampling_done),
    .sample_done_signal (done_signal),
    .wr_sdram_fifo_req  (sdram_wr_req)
);
```

---

## 七、信号位宽汇总表

| 信号类型 | 位宽范围 | 说明 |
|---------|---------|------|
| 系统信号 | 1位 | 时钟和复位 |
| 控制信号 | 1位 / 16位 / 32位 | 各种控制信号 |
| AD数据输入 | 32位 | 8通道，每通道32位 |
| RAM地址 | 11位 | wr_width参数控制 |
| 数据输出 | 32位 | 8通道，每通道32位 |
| 状态信号 | 1位 / 8位 / 11位 | 各种状态标志 |

---

**文档版本**: v1.0  
**最后更新**: 2024-01-01
