---
name: hmos-fast-kit-dsp-vector-calculation
description: DSP向量计算功能，支持单精度和双精度数据类型，进行最大值查找、统计计算、向量运算和复数格式转换，针对ARM NEON优化，适用于传感器数据处理、音频信号分析场景
---

# DSP向量计算技能

## 功能描述

数字信号处理（DSP）中的向量计算功能，用于对实数向量和复数数据进行高效的统计运算、数学运算和格式转换。支持单精度（float）和双精度（double）两种数据类型，并针对ARM NEON指令集进行了优化，在步长为1的连续存储场景下可获得显著性能提升。

### 核心能力

- **最大值与索引计算**：查找向量中的最大幅值、最大值及其索引
- **统计计算**：向量求和、绝对值之和（L1范数）、绝对值均值
- **向量运算**：点积计算、向量减法与乘法组合运算
- **复数格式转换**：交错格式与分离格式之间的转换

### 性能特点

- ARM NEON指令集优化
- 连续存储（stride=1）场景性能最佳
- 单精度和双精度双版本支持（双精度API带D后缀）
- 步长访问支持非连续存储场景

## 使用场景

### 触发词
- "DSP向量计算"
- "向量最大值查找"
- "向量统计计算"
- "向量点积"
- "复数格式转换"
- "传感器数据处理"
- "音频信号分析"
- "数值序列计算"

### 能做
- 计算步长实数向量中的最大幅值（单精度/双精度）
- 查找步长实数向量中的最大值及其索引
- 计算步长实数向量的和、绝对值之和、绝对值均值
- 计算两个步长实数向量的点积
- 执行向量减法与标量乘法的组合运算
- 交错复数数组与分离复数数组之间的格式转换
- 处理连续存储和非连续存储（stride访问）的数据

### 绝不做
- 不处理三维及以上维度的向量运算
- 不执行矩阵运算（仅支持向量级别）
- 不支持整数类型的向量计算（仅支持float/double）
- 不进行复数的数学运算（仅支持格式转换）
- 不替代完整的数学库（如需复杂运算请使用其他数学库）

### 补充
- 为了提升性能，部分接口对浮点数的计算顺序进行了调整，可能影响结果精度
- 步长参数stride为1时性能最佳（连续存储）
- 非连续存储场景需要正确设置stride参数
- 复数格式转换需要准备正确的输出数据结构

## 调用规范和规则

### 输入约束
- **数据类型**：仅支持float（单精度）和double（双精度）
- **向量长度**：length参数必须大于0
- **步长参数**：stride必须大于0，stride=1表示连续存储
- **指针有效性**：所有输入/输出指针必须有效且非NULL
- **数组大小**：输出数组大小必须足够容纳结果
- **复数格式**：
  - 交错格式：real和imag交替存储（如[real0, imag0, real1, imag1, ...]）
  - 分离格式：real和imag分别存储在两个独立数组

### 执行约束
- **最大向量长度**：建议不超过10^7元素（避免内存溢出）
- **步长访问性能**：stride>1时性能会有所降低
- **内存对齐**：建议数据内存对齐以获得最佳性能
- **API调用频次**：无限制，但注意避免频繁调用小向量操作

### 内容约束
- **禁止使用**：不使用未初始化的指针、不使用无效stride值
- **禁止操作**：不修改输入数据（除非明确为输出参数）
- **精度注意**：浮点运算可能存在精度损失，不适用于高精度计算场景
- **错误处理**：必须检查返回的错误码

### 降级约束
- **内存不足**：减小向量长度或分批处理
- **性能不佳**：检查stride设置、考虑数据重排为连续存储
- **精度问题**：使用双精度版本API（带D后缀）
- **API未找到**：确认fast_dsp库已正确链接

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认已链接fast_dsp动态库
2. 确认已引入头文件 `FASTKit/fast_dsp_common.h`
3. 检查输入数据指针是否有效
4. 验证向量长度和步长参数是否合法
5. 准备输出数据存储空间

**参数准备**：
```cpp
// C++示例 - 最大值查找
#include "FASTKit/fast_dsp_common.h"

// 定义输入向量
float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
size_t length = sizeof(input) / sizeof(float);
size_t stride = 1;  // 连续存储

// 准备输出变量
float max_value = 0.0f;
size_t max_index = 0;
```

### 步骤2：调用API

**最大值与索引计算示例**：
```cpp
#include <cstdio>
#include "FASTKit/fast_dsp_common.h"

FAST_ErrorCode max_value_demo() {
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 计算最大幅值（绝对值最大值）
    float max_magnitude = HMS_FAST_DSP_Maxmgv(input, stride, length);
    printf("Max magnitude: %f\n", max_magnitude);  // 输出5.0
    
    // 查找最大值及其索引
    float max_value = 0.0f;
    size_t max_index = 0;
    HMS_FAST_DSP_Maxvi(input, stride, length, &max_value, &max_index);
    printf("Max value: %f at index %zu\n", max_value, max_index);
    
    return FAST_ERROR_CODE_SUCCESS;
}
```

**统计计算示例**：
```cpp
#include <cstdio>
#include "FASTKit/fast_dsp_common.h"

FAST_ErrorCode statistics_demo() {
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 计算向量总和
    float sum = HMS_FAST_DSP_Sve(input, stride, length);
    printf("Sum: %f\n", sum);  // 输出3.0
    
    // 计算绝对值之和（L1范数）
    float sum_abs = HMS_FAST_DSP_Svemg(input, stride, length);
    printf("Sum of absolute values: %f\n", sum_abs);  // 输出15.0
    
    // 计算绝对值均值
    float mean_abs = HMS_FAST_DSP_Meamgv(input, stride, length);
    printf("Mean of absolute values: %f\n", mean_abs);  // 输出3.0
    
    return FAST_ERROR_CODE_SUCCESS;
}
```

**向量运算示例**：
```cpp
#include <cstdio>
#include "FASTKit/fast_dsp_common.h"

FAST_ErrorCode vector_operations_demo() {
    // 定义两个输入向量
    float inputA[] = {1.0f, 2.0f, 3.0f, 4.0f, 5.0f};
    float inputB[] = {0.5f, 1.0f, 1.5f, 2.0f, 2.5f};
    size_t length = 5;
    size_t stride = 1;
    
    // 计算点积
    float dot_product = HMS_FAST_DSP_Dotpr(inputA, stride, inputB, stride, length);
    printf("Dot product: %f\n", dot_product);  // 输出27.5
    
    // 执行向量减法：outputC[i] = (inputA[i] - inputB[i]) * 2.0
    float outputC[5];
    float scalar = 2.0f;
    HMS_FAST_DSP_Vsbsm(inputA, stride, inputB, stride, scalar, outputC, stride, length);
    
    printf("Vector subtraction result:\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  outputC[%zu] = %f\n", i, outputC[i]);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}
```

**复数格式转换示例**：
```cpp
#include <cstdio>
#include "FASTKit/fast_dsp_common.h"

FAST_ErrorCode complex_conversion_demo() {
    // 定义交错格式复数输入 (real, imag, real, imag...)
    float interleaved[] = {1.0f, 2.0f, 3.0f, 4.0f, 5.0f, 6.0f};
    size_t length = 3;  // 3个复数
    size_t stride_input = 1;
    
    // 准备分离格式输出
    float real_array[3];
    float imag_array[3];
    FAST_SplitComplex split_output = {
        .real = real_array,
        .imag = imag_array
    };
    size_t stride_output = 1;
    
    // 转换为分离格式
    HMS_FAST_DSP_Ctoz(interleaved, stride_input, &split_output, stride_output, length);
    
    printf("Split format:\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  Complex[%zu] = %f + %fi\n", i, real_array[i], imag_array[i]);
    }
    
    // 转换回交错格式
    float interleaved_output[6];
    HMS_FAST_DSP_Ztoc(&split_output, stride_output, interleaved_output, stride_input, length);
    
    printf("Interleaved format:\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  Complex[%zu] = %f + %fi\n", i, 
               interleaved_output[i * 2], interleaved_output[i * 2 + 1]);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}
```

### 步骤3：错误处理

```cpp
#include <cstdio>
#include "FASTKit/fast_dsp_common.h"

FAST_ErrorCode safe_vector_calculation() {
    float input[] = {1.0f, 2.0f, 3.0f};
    size_t length = 3;
    size_t stride = 1;
    
    // 参数校验
    if (input == nullptr || length == 0 || stride == 0) {
        printf("Error: Invalid input parameters\n");
        return FAST_ERROR_CODE_ILLEGAL_INPUT;
    }
    
    // 计算最大值
    float max_value = HMS_FAST_DSP_Maxmgv(input, stride, length);
    
    // 检查结果是否合理
    if (max_value < 0) {
        printf("Warning: Unexpected negative max magnitude\n");
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}

// 错误码处理示例
void handle_error(FAST_ErrorCode error_code) {
    switch (error_code) {
        case FAST_ERROR_CODE_SUCCESS:
            printf("Operation successful\n");
            break;
        case FAST_ERROR_CODE_ILLEGAL_INPUT:
            printf("Error: Illegal input parameters\n");
            break;
        case FAST_ERROR_CODE_INVALID_PTR:
            printf("Error: Invalid pointer (NULL pointer)\n");
            break;
        case FAST_ERROR_CODE_OOM:
            printf("Error: Out of memory\n");
            break;
        case FAST_ERROR_CODE_FAIL:
            printf("Error: Operation failed\n");
            break;
        default:
            printf("Error: Unknown error code %d\n", error_code);
    }
}
```

### 步骤4：降级处理

```cpp
#include <cstdio>
#include <vector>
#include "FASTKit/fast_dsp_common.h"

// 分批处理大向量
FAST_ErrorCode batch_processing_demo() {
    // 大向量示例
    std::vector<float> large_vector(10000000);  // 10M元素
    size_t batch_size = 1000000;  // 每批1M元素
    size_t stride = 1;
    
    float total_sum = 0.0f;
    
    // 分批计算
    for (size_t i = 0; i < large_vector.size(); i += batch_size) {
        size_t current_batch = std::min(batch_size, large_vector.size() - i);
        float batch_sum = HMS_FAST_DSP_Sve(&large_vector[i], stride, current_batch);
        total_sum += batch_sum;
    }
    
    printf("Total sum: %f\n", total_sum);
    return FAST_ERROR_CODE_SUCCESS;
}

// 使用双精度版本提高精度
FAST_ErrorCode high_precision_demo() {
    double input[] = {1.0, 2.0, 3.0, 4.0, 5.0};
    size_t length = 5;
    size_t stride = 1;
    
    // 使用双精度版本（带D后缀）
    double sum = HMS_FAST_DSP_SveD(input, stride, length);
    printf("High precision sum: %lf\n", sum);
    
    return FAST_ERROR_CODE_SUCCESS;
}

// 非连续存储场景处理
FAST_ErrorCode strided_access_demo() {
    // 交错存储的复数数据 (real, imag, real, imag...)
    float interleaved[] = {1.0f, 10.0f, 2.0f, 20.0f, 3.0f, 30.0f, 4.0f, 40.0f, 5.0f, 50.0f};
    size_t length = 5;  // 5个实数值
    size_t stride = 2;  // 步长为2，跳过虚部
    
    // 计算实部向量的最大幅值
    float max_magnitude = HMS_FAST_DSP_Maxmgv(interleaved, stride, length);
    printf("Max magnitude of real parts: %f\n", max_magnitude);
    
    return FAST_ERROR_CODE_SUCCESS;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| FAST_ERROR_CODE_SUCCESS (1023100000) | 操作成功 | 正常返回，无需处理 |
| FAST_ERROR_CODE_FAIL (1023100001) | 操作失败 | 检查输入参数和计算逻辑 |
| FAST_ERROR_CODE_ILLEGAL_INPUT (1023100002) | 非法输入参数 | 检查length、stride参数是否合法，length>0且stride>0 |
| FAST_ERROR_CODE_INVALID_PTR (1023100003) | 无效指针（NULL指针） | 确保所有输入/输出指针非NULL且有效 |
| FAST_ERROR_CODE_OOM (1023199001) | 内存溢出 | 减小向量长度或分批处理 |

## 编译和修复问题

### 依赖声明

**CMake配置**：
```cmake
find_library(
    lib_fast_dsp
    NAMES fast_dsp
)
target_link_libraries(entry PRIVATE ${lib_fast_dsp})
```

**头文件引入**：
```cpp
#include "FASTKit/fast_dsp_common.h"
```

### 环境要求
- **HarmonyOS版本**：6.0.2(22)及以上
- **编译器**：支持C++11及以上标准的编译器
- **架构**：ARM架构（NEON指令集优化）
- **库文件**：fast_dsp动态库

### 常见编译问题

**问题1：找不到fast_dsp库**
```
CMake Error: Could not find lib_fast_dsp
```
**解决方法**：
1. 确认HarmonyOS SDK已正确安装
2. 检查CMake查找路径配置
3. 确认设备支持FAST Kit

**问题2：头文件找不到**
```
fatal error: FASTKit/fast_dsp_common.h: No such file or directory
```
**解决方法**：
1. 确认FAST Kit头文件路径已添加到include路径
2. 检查SDK安装完整性

**问题3：API未定义**
```
undefined reference to `HMS_FAST_DSP_Maxmgv'
```
**解决方法**：
1. 确认已正确链接fast_dsp库
2. 检查库文件是否包含DSP向量计算接口
3. 确认API名称正确（单精度无后缀，双精度带D后缀）

**问题4：数据类型不匹配**
```
error: cannot convert 'int*' to 'float*' for argument '1'
```
**解决方法**：
1. 确认使用正确的数据类型（float或double）
2. 单精度使用float，双精度使用double
3. 检查数组类型定义

## 常见问题与解决方法

### Q1：性能不如预期怎么办？
**原因**：
- stride参数设置不当（非连续存储）
- 数据未内存对齐
- 向量长度过小（频繁调用开销大）

**解决方法**：
- 尽量使用stride=1（连续存储）
- 确保数据内存对齐（16字节或32字节对齐）
- 合并小向量操作，减少API调用次数
- 检查是否正确使用NEON优化版本

### Q2：浮点精度损失如何处理？
**原因**：
- 为提升性能，部分接口调整了计算顺序
- 单精度浮点数固有的精度限制

**解决方法**：
- 使用双精度版本API（带D后缀）
- 对于高精度计算，考虑使用其他数学库
- 评估精度需求，选择合适的精度级别

### Q3：非连续存储数据如何处理？
**原因**：
- 数据交错存储（如复数的real/imag交替）
- 数据在内存中不连续

**解决方法**：
- 正确设置stride参数（stride=2表示每隔一个元素访问）
- 示例：复数实部访问stride=2，imag从offset=1开始stride=2
- 考虑重排数据为连续存储以提升性能

### Q4：复数格式转换如何正确使用？
**原因**：
- FAST_SplitComplex结构体需要正确初始化
- stride参数在转换中的含义不同

**解决方法**：
- 交错格式：数据为[real0, imag0, real1, imag1, ...]，stride表示复数步长
- 分离格式：准备两个独立数组（real和imag），初始化FAST_SplitComplex结构体
- 示例代码：
```cpp
FAST_SplitComplex split_output = {
    .real = real_array,  // 实部数组
    .imag = imag_array   // 虚部数组
};
```

### Q5：如何处理超大向量？
**原因**：
- 单次处理大量数据可能导致内存不足
- 性能可能下降

**解决方法**：
- 分批处理：将大向量拆分为多个小批次
- 使用循环累加结果
- 示例代码：
```cpp
for (size_t i = 0; i < total_length; i += batch_size) {
    float batch_result = HMS_FAST_DSP_Sve(&data[i], 1, batch_size);
    total_result += batch_result;
}
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation_type": "dsp_vector_calculation",
  "api_version": "6.0.2(22)",
  "result": {
    "value": "<计算结果>",
    "index": "<索引（如果查询）>",
    "output_array": "<输出数组（如果运算）>"
  },
  "performance": {
    "vector_length": "<向量长度>",
    "stride": "<步长>",
    "precision": "<single/double>"
  },
  "apiUsed": [
    "HMS_FAST_DSP_Maxmgv",
    "HMS_FAST_DSP_Sve",
    "HMS_FAST_DSP_Dotpr",
    "HMS_FAST_DSP_Ctoz"
  ],
  "error_code": "FAST_ERROR_CODE_SUCCESS"
}
```

## 参考文档

- [使用DSP进行向量计算开发指南](references/fast-dsp-vector-calculation.md)
- [FAST Kit API参考说明](references/fast-kit-fast.md)

## 完整示例代码

- [最大值查找示例](assets/example_max_value.cpp)
- [统计计算示例](assets/example_statistics.cpp)
- [向量运算示例](assets/example_vector_operations.cpp)
- [复数格式转换示例](assets/example_complex_conversion.cpp)
- [完整综合示例](assets/example_complete.cpp)
