---
name: hmos-neural-network-runtime-kit-neural-network-runtime-guidelines
description: 对接AI推理框架到Neural Network Runtime，完成模型构造、编译和执行推理三个阶段，支持多种AI加速芯片和离线模型，适用于Native AI推理开发场景
---

# Neural Network Runtime对接AI推理框架开发技能

## 功能描述

Neural Network Runtime作为AI推理引擎和加速芯片的桥梁，为AI推理引擎提供精简的Native接口，满足推理引擎通过加速芯片执行端到端推理的需求。本技能提供完整的模型构造、模型编译和推理执行三个阶段的开发指导，支持多种AI加速芯片（CPU/GPU/NPU等）和离线模型缓存机制。

## 使用场景

### 触发词
- "Neural Network Runtime开发"
- "AI推理框架对接"
- "Native AI推理"
- "模型编译执行"
- "NPU推理"
- "AI加速芯片调用"
- "神经网络推理"

### 能做
- 构造Neural Network Runtime模型实例
- 添加张量、算子和设置张量数据
- 查询和选择AI加速芯片设备
- 编译模型并设置缓存、性能模式、优先级等选项
- 创建执行器并执行同步/异步推理
- 处理离线模型和模型缓存
- 获取输入输出张量信息并处理结果

### 绝不做
- 不支持ArkTS/Java语言调用（仅支持C/C++ Native接口）
- 不支持多线程并发调用同一个模型实例
- 不处理超出Neural Network Runtime范围的AI框架特性
- 不替代具体的AI推理框架实现（如TensorFlow Lite、PyTorch等）

### 补充
- 适用于HarmonyOS API version 9及以上版本
- 需要系统内置AI硬件驱动并已接入Neural Network Runtime
- 支持Ubuntu 18.04及以上开发环境
- 需要通过Native开发套件编译应用

## 调用规范和规则

### 输入约束
- 模型输入张量数量：根据模型拓扑结构决定，通常为1-10个
- 张量数据类型：支持OH_NN_FLOAT32、OH_NN_INT32、OH_NN_INT8等
- 张量维度：支持1-4维，动态形状维度设置为-1
- 离线模型文件路径：必须是有效的文件路径，最大长度256字符
- 缓存路径：必须是有效的目录路径，建议使用/data/local/tmp

### 执行约束
- 模型构造阶段：必须按顺序调用OH_NNModel_Construct、AddTensor、AddOperation、SpecifyInputsAndOutputs、Finish
- 模型编译阶段：必须在模型Finish后才能调用OH_NNCompilation_Construct
- 推理执行阶段：必须在编译Build后才能创建执行器
- 最大推理次数：无限制，但建议单次推理耗时不超过10秒
- API调用频次：不支持多线程并发，建议单线程顺序调用

### 内容约束
- 禁止使用已废弃的API：OH_NNModel_AddTensor（使用OH_NNModel_AddTensorToModel替代）
- 禁止使用已废弃的API：OH_NNExecutor_SetInput/OH_NNExecutor_SetOutput（使用OH_NNExecutor_RunSync替代）
- 禁止在Finish后继续添加张量或算子
- 禁止在Build后继续设置编译选项
- 禁止销毁正在使用的模型、编译或执行器实例

### 降级约束
- 网络失败或设备不可用：提示用户检查设备驱动是否正常
- 找不到可用设备：列出所有对接设备并提示选择合适设备
- 编译失败：检查模型拓扑结构是否符合硬件要求
- 推理失败：检查输入张量形状和数据类型是否匹配
- 算子不支持：查询硬件支持的算子列表，建议使用支持的算子

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 验证开发环境为Ubuntu 18.04及以上
2. 验证设备已内置AI硬件驱动并接入Neural Network Runtime
3. 验证已下载对应的SDK并通过Native开发套件

**参数准备**：
```cpp
#include <iostream>
#include <cstdarg>
#include "neural_network_runtime/neural_network_runtime.h"

#define CHECKNEQ(realRet, expectRet, retValue, ...) \
    do { \
        if ((realRet) != (expectRet)) { \
            printf(__VA_ARGS__); \
            return (retValue); \
        } \
    } while (0)

#define CHECKEQ(realRet, expectRet, retValue, ...) \
    do { \
        if ((realRet) == (expectRet)) { \
            printf(__VA_ARGS__); \
            return (retValue); \
        } \
    } while (0)
```

### 步骤2：构造模型

**示例代码**：
```cpp
OH_NN_ReturnCode BuildModel(OH_NNModel** pmodel)
{
    // 创建模型实例
    OH_NNModel* model = OH_NNModel_Construct();
    CHECKEQ(model, nullptr, OH_NN_FAILED, "Create model failed.");
    
    // 添加第一个输入张量
    NN_TensorDesc* tensorDesc = OH_NNTensorDesc_Create();
    CHECKEQ(tensorDesc, nullptr, OH_NN_FAILED, "Create TensorDesc failed.");
    
    int32_t inputDims[4] = {1, 2, 2, 3};
    auto returnCode = OH_NNTensorDesc_SetShape(tensorDesc, inputDims, 4);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc shape failed.");
    
    returnCode = OH_NNTensorDesc_SetDataType(tensorDesc, OH_NN_FLOAT32);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc data type failed.");
    
    returnCode = OH_NNTensorDesc_SetFormat(tensorDesc, OH_NN_FORMAT_NONE);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc format failed.");
    
    returnCode = OH_NNModel_AddTensorToModel(model, tensorDesc);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Add first TensorDesc to model failed.");
    
    returnCode = OH_NNModel_SetTensorType(model, 0, OH_NN_TENSOR);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set model tensor type failed.");
    
    // 添加第二个输入张量（类似第一个）
    tensorDesc = OH_NNTensorDesc_Create();
    CHECKEQ(tensorDesc, nullptr, OH_NN_FAILED, "Create TensorDesc failed.");
    
    returnCode = OH_NNTensorDesc_SetShape(tensorDesc, inputDims, 4);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc shape failed.");
    
    returnCode = OH_NNTensorDesc_SetDataType(tensorDesc, OH_NN_FLOAT32);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc data type failed.");
    
    returnCode = OH_NNTensorDesc_SetFormat(tensorDesc, OH_NN_FORMAT_NONE);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc format failed.");
    
    returnCode = OH_NNModel_AddTensorToModel(model, tensorDesc);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Add second TensorDesc to model failed.");
    
    returnCode = OH_NNModel_SetTensorType(model, 1, OH_NN_TENSOR);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set model tensor type failed.");
    
    // 添加参数张量
    tensorDesc = OH_NNTensorDesc_Create();
    CHECKEQ(tensorDesc, nullptr, OH_NN_FAILED, "Create TensorDesc failed.");
    
    int32_t activationDims = 1;
    returnCode = OH_NNTensorDesc_SetShape(tensorDesc, &activationDims, 1);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc shape failed.");
    
    returnCode = OH_NNTensorDesc_SetDataType(tensorDesc, OH_NN_INT8);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc data type failed.");
    
    returnCode = OH_NNTensorDesc_SetFormat(tensorDesc, OH_NN_FORMAT_NONE);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc format failed.");
    
    returnCode = OH_NNModel_AddTensorToModel(model, tensorDesc);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Add param TensorDesc to model failed.");
    
    returnCode = OH_NNModel_SetTensorType(model, 2, OH_NN_ADD_ACTIVATIONTYPE);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set model tensor type failed.");
    
    // 设置激活函数类型为OH_NN_FUSED_NONE
    int8_t activationValue = OH_NN_FUSED_NONE;
    returnCode = OH_NNModel_SetTensorData(model, 2, &activationValue, sizeof(int8_t));
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set model tensor data failed.");
    
    // 添加输出张量
    tensorDesc = OH_NNTensorDesc_Create();
    CHECKEQ(tensorDesc, nullptr, OH_NN_FAILED, "Create TensorDesc failed.");
    
    returnCode = OH_NNTensorDesc_SetShape(tensorDesc, inputDims, 4);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc shape failed.");
    
    returnCode = OH_NNTensorDesc_SetDataType(tensorDesc, OH_NN_FLOAT32);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc data type failed.");
    
    returnCode = OH_NNTensorDesc_SetFormat(tensorDesc, OH_NN_FORMAT_NONE);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set TensorDesc format failed.");
    
    returnCode = OH_NNModel_AddTensorToModel(model, tensorDesc);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Add output TensorDesc to model failed.");
    
    returnCode = OH_NNModel_SetTensorType(model, 3, OH_NN_TENSOR);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Set model tensor type failed.");
    
    // 指定算子的输入、参数和输出索引
    uint32_t inputIndicesValues[2] = {0, 1};
    uint32_t paramIndicesValues = 2;
    uint32_t outputIndicesValues = 3;
    
    OH_NN_UInt32Array paramIndices = {&paramIndicesValues, 1};
    OH_NN_UInt32Array inputIndices = {inputIndicesValues, 2};
    OH_NN_UInt32Array outputIndices = {&outputIndicesValues, 1};
    
    // 向模型添加Add算子
    returnCode = OH_NNModel_AddOperation(model, OH_NN_OPS_ADD, &paramIndices, &inputIndices, &outputIndices);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Add operation to model failed.");
    
    // 指定模型的输入和输出张量索引
    returnCode = OH_NNModel_SpecifyInputsAndOutputs(model, &inputIndices, &outputIndices);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Specify model inputs and outputs failed.");
    
    // 完成模型构建
    returnCode = OH_NNModel_Finish(model);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "Build model failed.");
    
    // 返回模型实例
    *pmodel = model;
    return OH_NN_SUCCESS;
}
```

### 步骤3：查询可用设备

**示例代码**：
```cpp
void GetAvailableDevices(std::vector<size_t>& availableDevice)
{
    availableDevice.clear();
    
    // 获取可用的硬件ID
    const size_t* devices = nullptr;
    uint32_t deviceCount = 0;
    
    OH_NN_ReturnCode ret = OH_NNDevice_GetAllDevicesID(&devices, &deviceCount);
    if (ret != OH_NN_SUCCESS) {
        std::cout << "GetAllDevicesID failed, get no available device." << std::endl;
        return;
    }
    
    for (uint32_t i = 0; i < deviceCount; i++) {
        availableDevice.emplace_back(devices[i]);
    }
}
```

### 步骤4：编译模型

**示例代码**：
```cpp
OH_NN_ReturnCode CreateCompilation(OH_NNModel* model, const std::vector<size_t>& availableDevice,
                                   OH_NNCompilation** pCompilation)
{
    // 创建编译实例
    OH_NNCompilation* compilation = OH_NNCompilation_Construct(model);
    CHECKEQ(compilation, nullptr, OH_NN_FAILED, "OH_NNCompilation_Construct failed.");
    
    // 设置编译的硬件设备
    auto returnCode = OH_NNCompilation_SetDevice(compilation, availableDevice[0]);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_SetDevice failed.");
    
    // 设置模型缓存目录和版本
    returnCode = OH_NNCompilation_SetCache(compilation, "/data/local/tmp", 1);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_SetCache failed.");
    
    // 设置性能模式
    returnCode = OH_NNCompilation_SetPerformanceMode(compilation, OH_NN_PERFORMANCE_EXTREME);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_SetPerformanceMode failed.");
    
    // 设置推理优先级
    returnCode = OH_NNCompilation_SetPriority(compilation, OH_NN_PRIORITY_HIGH);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_SetPriority failed.");
    
    // 设置是否开启FP16计算
    returnCode = OH_NNCompilation_EnableFloat16(compilation, false);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_EnableFloat16 failed.");
    
    // 执行模型编译
    returnCode = OH_NNCompilation_Build(compilation);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNCompilation_Build failed.");
    
    *pCompilation = compilation;
    return OH_NN_SUCCESS;
}
```

### 步骤5：创建执行器

**示例代码**：
```cpp
OH_NNExecutor* CreateExecutor(OH_NNCompilation* compilation)
{
    // 通过编译实例创建执行器
    OH_NNExecutor *executor = OH_NNExecutor_Construct(compilation);
    CHECKEQ(executor, nullptr, nullptr, "OH_NNExecutor_Construct failed.");
    
    return executor;
}
```

### 步骤6：执行推理计算

**示例代码**：
```cpp
OH_NN_ReturnCode Run(OH_NNExecutor* executor, const std::vector<size_t>& availableDevice)
{
    // 获取输入张量个数
    size_t inputCount = 0;
    auto returnCode = OH_NNExecutor_GetInputCount(executor, &inputCount);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNExecutor_GetInputCount failed.");
    
    std::vector<NN_TensorDesc*> inputTensorDescs;
    NN_TensorDesc* tensorDescTmp = nullptr;
    
    for (size_t i = 0; i < inputCount; ++i) {
        // 创建输入张量描述
        tensorDescTmp = OH_NNExecutor_CreateInputTensorDesc(executor, i);
        CHECKEQ(tensorDescTmp, nullptr, OH_NN_FAILED, "OH_NNExecutor_CreateInputTensorDesc failed.");
        inputTensorDescs.emplace_back(tensorDescTmp);
    }
    
    // 获取输出张量个数
    size_t outputCount = 0;
    returnCode = OH_NNExecutor_GetOutputCount(executor, &outputCount);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNExecutor_GetOutputCount failed.");
    
    std::vector<NN_TensorDesc*> outputTensorDescs;
    
    for (size_t i = 0; i < outputCount; ++i) {
        // 创建输出张量描述
        tensorDescTmp = OH_NNExecutor_CreateOutputTensorDesc(executor, i);
        CHECKEQ(tensorDescTmp, nullptr, OH_NN_FAILED, "OH_NNExecutor_CreateOutputTensorDesc failed.");
        outputTensorDescs.emplace_back(tensorDescTmp);
    }
    
    // 创建输入和输出张量
    NN_Tensor* inputTensors[inputCount];
    NN_Tensor* tensor = nullptr;
    
    for (size_t i = 0; i < inputCount; ++i) {
        tensor = OH_NNTensor_Create(availableDevice[0], inputTensorDescs[i]);
        CHECKEQ(tensor, nullptr, OH_NN_FAILED, "OH_NNTensor_Create failed.");
        inputTensors[i] = tensor;
    }
    
    NN_Tensor* outputTensors[outputCount];
    
    for (size_t i = 0; i < outputCount; ++i) {
        tensor = OH_NNTensor_Create(availableDevice[0], outputTensorDescs[i]);
        CHECKEQ(tensor, nullptr, OH_NN_FAILED, "OH_NNTensor_Create failed.");
        outputTensors[i] = tensor;
    }
    
    // 设置输入张量数据
    returnCode = SetInputData(inputTensors, inputCount);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "SetInputData failed.");
    
    // 执行同步推理
    returnCode = OH_NNExecutor_RunSync(executor, inputTensors, inputCount, outputTensors, outputCount);
    CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNExecutor_RunSync failed.");
    
    // 打印输出结果
    Print(outputTensors, outputCount);
    
    // 清理张量和张量描述
    for (size_t i = 0; i < inputCount; ++i) {
        returnCode = OH_NNTensor_Destroy(&inputTensors[i]);
        CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNTensor_Destroy failed.");
        
        returnCode = OH_NNTensorDesc_Destroy(&inputTensorDescs[i]);
        CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNTensorDesc_Destroy failed.");
    }
    
    for (size_t i = 0; i < outputCount; ++i) {
        returnCode = OH_NNTensor_Destroy(&outputTensors[i]);
        CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNTensor_Destroy failed.");
        
        returnCode = OH_NNTensorDesc_Destroy(&outputTensorDescs[i]);
        CHECKNEQ(returnCode, OH_NN_SUCCESS, OH_NN_FAILED, "OH_NNTensorDesc_Destroy failed.");
    }
    
    return OH_NN_SUCCESS;
}
```

### 步骤7：错误处理

```cpp
// 错误处理示例
try {
    OH_NN_ReturnCode ret = BuildModel(&model);
    if (ret != OH_NN_SUCCESS) {
        switch (ret) {
            case OH_NN_INVALID_PARAMETER:
                std::cerr << "Invalid parameter: check tensor shape, data type, or format." << std::endl;
                break;
            case OH_NN_OPERATION_FORBIDDEN:
                std::cerr << "Operation forbidden: model already finished or compiled." << std::endl;
                break;
            case OH_NN_MEMORY_ERROR:
                std::cerr << "Memory allocation failed: check available memory." << std::endl;
                break;
            case OH_NN_NULL_PTR:
                std::cerr << "Null pointer: check input parameters." << std::endl;
                break;
            default:
                std::cerr << "Unknown error code: " << ret << std::endl;
        }
        OH_NNModel_Destroy(&model);
        return -1;
    }
} catch (const std::exception& e) {
    std::cerr << "Exception caught: " << e.what() << std::endl;
}
```

### 步骤8：降级处理

```cpp
// 降级处理：找不到可用设备时
if (availableDevices.empty()) {
    std::cout << "No available AI acceleration device found." << std::endl;
    std::cout << "Available options:" << std::endl;
    std::cout << "1. Check if device has AI hardware (CPU/GPU/NPU)" << std::endl;
    std::cout << "2. Verify AI hardware driver is installed and running" << std::endl;
    std::cout << "3. Ensure Neural Network Runtime service is enabled" << std::endl;
    
    // 降级方案：使用CPU设备（如果可用）
    std::cout << "Fallback: trying to use CPU device for inference" << std::endl;
    
    // 或者提示用户重新启动设备驱动服务
    std::cout << "Please restart the AI hardware driver service and try again." << std::endl;
    
    return OH_NN_UNAVAILABLE_DEVICE;
}

// 降级处理：编译失败时
if (compilationResult != OH_NN_SUCCESS) {
    std::cout << "Model compilation failed." << std::endl;
    
    // 查询硬件支持的算子
    const bool* isSupported = nullptr;
    uint32_t opCount = 0;
    OH_NN_ReturnCode queryRet = OH_NNModel_GetAvailableOperations(model, availableDevice[0], &isSupported, &opCount);
    
    if (queryRet == OH_NN_SUCCESS) {
        std::cout << "Supported operations on this device:" << std::endl;
        for (uint32_t i = 0; i < opCount; ++i) {
            if (!isSupported[i]) {
                std::cout << "Operation " << i << " is NOT supported on this device." << std::endl;
            }
        }
    }
    
    // 降级方案：尝试其他可用设备
    if (availableDevices.size() > 1) {
        std::cout << "Fallback: trying to compile on another available device." << std::endl;
        return CreateCompilation(model, std::vector<size_t>{availableDevices[1]}, pCompilation);
    }
    
    return compilationResult;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| OH_NN_SUCCESS | 操作成功 | 无需处理 |
| OH_NN_FAILED | 操作失败 | 检查参数是否正确，设备是否可用 |
| OH_NN_INVALID_PARAMETER | 参数无效 | 检查张量形状、数据类型、索引值是否符合要求 |
| OH_NN_OPERATION_FORBIDDEN | 操作禁止 | 检查是否在模型Finish或Build后继续调用构造或编译接口 |
| OH_NN_MEMORY_ERROR | 内存错误 | 检查内存是否充足，避免内存泄漏 |
| OH_NN_NULL_PTR | 空指针 | 检查传入的指针参数是否为空 |
| OH_NN_UNAVAILABLE_DEVICE | 设备不可用 | 检查设备驱动是否正常，设备是否支持该操作 |
| OH_NN_UNSUPPORTED_OPERATION | 不支持的算子 | 查询设备支持的算子列表，替换为支持的算子 |
| OH_NN_MODEL_ALREADY_FINISHED | 模型已完成 | 不要在模型Finish后继续添加张量或算子 |
| OH_NN_VALUE_OUT_OF_RANGE | 数值超出范围 | 检查参数值是否在有效范围内 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置**：
```cmake
cmake_minimum_required(VERSION 3.16)
project(nnrt_example C CXX)

add_executable(nnrt_example
    ./nnrt_example.cpp
)

target_link_libraries(nnrt_example
    neural_network_runtime
    neural_network_core
)
```

### 环境要求

- **开发环境**：Ubuntu 18.04及以上
- **HarmonyOS版本**：API version 9及以上
- **编译工具**：DevEco Studio或Native开发套件
- **交叉编译工具链**：OHOS toolchain (arm64-v8a)
- **依赖库**：
  - libneural_network_runtime.so
  - libneural_network_core.so

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: neural_network_runtime/neural_network_runtime.h: No such file or directory
```
**解决方法**：
- 在DevEco Studio中下载对应的SDK
- 设置正确的包含路径：`-I{SDK路径}/native/sysroot/usr/include`

**问题2：链接库失败**
```
undefined reference to 'OH_NNModel_Construct'
```
**解决方法**：
- 确保链接了neural_network_runtime和neural_network_core库
- 检查库文件路径是否正确：`-L{SDK路径}/native/sysroot/usr/lib`

**问题3：交叉编译错误**
```
error: unrecognized command line option '-march=armv8-a'
```
**解决方法**：
- 使用正确的交叉编译工具链：
```bash
cmake -DCMAKE_TOOLCHAIN_FILE={SDK路径}/native/build/cmake/ohos.toolchain.cmake \
      -DOHOS_ARCH=arm64-v8a \
      -DOHOS_PLATFORM=OHOS \
      -DOHOS_STL=c++_static ..
```

## 常见问题与解决方法

### Q1：如何处理动态形状的输入张量？
**原因**：某些模型的输入形状在构图阶段无法确定，需要在执行阶段指定具体形状。
**解决方法**：
- 在构图阶段，将动态维度设置为-1（如`[-1, 224, 224, 3]`）
- 在执行阶段，使用OH_NNExecutor_CreateInputTensorDesc获取输入张量描述
- 创建张量时指定具体的形状值（如`[3, 224, 224, 3]`）
- 只能调整值为-1的维度，其他维度不可更改

### Q2：如何使用离线模型？
**原因**：离线模型由硬件供应商的模型转换工具生成，编译时间更短。
**解决方法**：
- 使用OH_NNCompilation_ConstructWithOfflineModelFile基于离线模型文件创建编译实例
- 或使用OH_NNCompilation_ConstructWithOfflineModelBuffer基于离线模型内存创建编译实例
- 离线模型只能在指定设备上使用，不支持跨设备迁移
- 离线模型的编译时间远小于在线构图模型的编译时间

### Q3：如何启用模型缓存？
**原因**：模型编译耗时较长，缓存可以减少重复编译时间。
**解决方法**：
- 在编译阶段调用OH_NNCompilation_SetCache设置缓存目录和版本号
- 缓存目录建议使用/data/local/tmp
- 版本号用于区分不同版本的模型，版本号变更会重新编译
- 缓存文件格式为.nncache，由HDI服务自动管理

### Q4：如何选择合适的性能模式？
**原因**：不同场景对性能和功耗的需求不同。
**解决方法**：
- OH_NN_PERFORMANCE_NONE：默认性能模式，硬件自行决定
- OH_NN_PERFORMANCE_LOW：低功耗模式，适用于后台推理
- OH_NN_PERFORMANCE_MEDIUM：中等性能模式，平衡功耗和性能
- OH_NN_PERFORMANCE_HIGH：高性能模式，适用于实时推理
- OH_NN_PERFORMANCE_EXTREME：极致性能模式，适用于高性能场景

### Q5：如何处理异步推理？
**原因**：某些场景需要异步执行推理，避免阻塞主线程。
**解决方法**：
- 使用OH_NNExecutor_SetOnRunDone设置异步推理完成回调函数
- 使用OH_NNExecutor_SetOnServiceDied设置服务死亡回调函数
- 使用OH_NNExecutor_RunAsync执行异步推理，设置timeout和userData参数
- 异步推理完成后，回调函数会自动执行，处理结果

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "modelName": "Add单算子模型",
  "inputTensorCount": 2,
  "outputTensorCount": 1,
  "deviceUsed": "NPU设备ID",
  "performanceMode": "OH_NN_PERFORMANCE_EXTREME",
  "cacheEnabled": true,
  "cachePath": "/data/local/tmp",
  "inferenceTime": "平均推理耗时（毫秒）",
  "outputData": [
    "Output index: 0, value is: 0.000000",
    "Output index: 1, value is: 2.000000",
    "..."
  ],
  "apiUsed": [
    "OH_NNModel_Construct",
    "OH_NNModel_AddTensorToModel",
    "OH_NNModel_SetTensorType",
    "OH_NNModel_SetTensorData",
    "OH_NNModel_AddOperation",
    "OH_NNModel_SpecifyInputsAndOutputs",
    "OH_NNModel_Finish",
    "OH_NNDevice_GetAllDevicesID",
    "OH_NNCompilation_Construct",
    "OH_NNCompilation_SetDevice",
    "OH_NNCompilation_SetCache",
    "OH_NNCompilation_SetPerformanceMode",
    "OH_NNCompilation_SetPriority",
    "OH_NNCompilation_EnableFloat16",
    "OH_NNCompilation_Build",
    "OH_NNExecutor_Construct",
    "OH_NNExecutor_GetInputCount",
    "OH_NNExecutor_GetOutputCount",
    "OH_NNExecutor_CreateInputTensorDesc",
    "OH_NNExecutor_CreateOutputTensorDesc",
    "OH_NNTensor_Create",
    "OH_NNExecutor_RunSync"
  ]
}
```

## 参考文档

- [API开发指南](references/neural-network-runtime-guidelines.md)
- [API参考说明-neural_network_runtime.h](references/capi-neural-network-runtime-h.md)
- [API参考说明-neural_network_core.h](references/capi-neural-network-core-h.md)
- [NeuralNetworkRuntime模块](references/capi-neuralnetworkruntime.md)

## 完整示例代码

- [C++完整示例](assets/nnrt_example.cpp)
- [CMakeLists配置](assets/CMakeLists.txt)
