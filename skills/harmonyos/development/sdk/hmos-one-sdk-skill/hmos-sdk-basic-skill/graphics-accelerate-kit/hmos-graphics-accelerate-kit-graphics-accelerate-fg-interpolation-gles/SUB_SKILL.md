---
name: hmos-graphics-accelerate-kit-graphics-accelerate-fg-interpolation-gles
description: 基于OpenGL ES平台实现超帧内插模式，通过第N-1帧和第N帧真实渲染帧生成N-0.5帧预测帧，支持基础/增强运动估计模式，适用于高画质游戏和追求流畅度的RPG、竞速类场景
---

# OpenGL ES平台超帧内插模式技能

## 功能描述

本技能实现基于OpenGL ES图形API平台的超帧内插模式功能。通过历史真实渲染帧的颜色信息、深度信息和相机矩阵信息，生成中间预测帧，从而在不增加GPU渲染负载的情况下提升游戏帧率。内插模式通过第N-1帧和第N帧真实帧生成第N-0.5帧预测帧，适用于高渲染画质游戏和对运行平滑度要求高的游戏场景。

**核心能力**：
- 创建和管理超帧上下文实例
- 配置超帧算法模式（内插模式+运动估计模式）
- 设置输入输出图像分辨率和格式
- 生成预测帧并更新预测帧缓冲区
- 实现真实帧和预测帧交替渲染送显流程

**适用版本**：HarmonyOS 5.0.0(12)及以上

## 使用场景

### 触发词
- "OpenGL ES超帧内插"
- "游戏帧生成内插模式"
- "GLES预测帧生成"
- "超帧FG_PREDICTION_MODE_INTERPOLATION"
- "游戏渲染加速内插"

### 能做
- 实现基于OpenGL ES的超帧内插模式完整流程
- 配置超帧上下文实例的算法模式、分辨率、格式等属性
- 生成高质量的预测帧以提升游戏流畅度
- 处理真实帧和预测帧的交替渲染送显逻辑
- 实现错误处理和降级方案
- 支持基础运动估计模式和增强运动估计模式

### 绝不做
- 不支持Vulkan平台的超帧实现（需使用Vulkan专用接口）
- 不实现外插模式（需使用FG_PREDICTION_MODE_EXTRAPOLATION）
- 不处理相机视图投影矩阵平移分量超过10W的场景（需调用HMS_FG_SetExtendedCameraInfo_GLES）
- 不在超帧上下文未激活状态下调用HMS_FG_Dispatch_GLES
- 不在激活后修改超帧上下文实例属性

### 补充
- 内插模式真实帧需要等待前一帧预测帧送显后再送显，需缓存一帧真实帧信息
- 基础内插模式需要至少2帧真实帧才能生成预测帧，首次调用HMS_FG_Dispatch_GLES会返回FG_COLLECTING_PREVIOUS_FRAMES
- 预测帧生成失败时不应送显，需继续渲染真实帧
- 当相机视图投影矩阵平移分量非常大（超过10W）时，需调用HMS_FG_SetExtendedCameraInfo_GLES获取精度更高的预测帧效果

## 调用规范和规则

### 输入约束
- 分辨率：真实帧颜色缓冲区和深度模板缓冲区分辨率需一致，预测帧分辨率可配置
- 图像格式：支持FG_FORMAT_R8G8B8A8_UNORM、FG_FORMAT_R11G11B10_SFLOAT、FG_FORMAT_R16G16B16A16_SFLOAT
- 相机矩阵：需提供视图投影矩阵(viewProj)及其逆矩阵(invViewProj)
- 纹理索引：真实帧颜色缓冲区、深度模板缓冲区、预测帧缓冲区需为有效的OpenGL ES纹理索引

### 执行约束
- 创建超帧上下文实例后必须配置必选属性（算法模式、分辨率）才能激活
- 激活后不能修改超帧上下文实例属性
- 基础内插模式需至少传入2帧真实帧信息才能生成预测帧
- 预测帧生成后需立即绘制并送显，真实帧需等待预测帧送显后再送显
- 退出游戏场景前必须销毁超帧上下文实例并释放内存资源

### 内容约束
- 禁止在激活后调用HMS_FG_SetAlgorithmMode_GLES等配置接口
- 禁止传入nullptr作为超帧上下文实例指针
- 禁止在FG_COLLECTING_PREVIOUS_FRAMES状态下送显预测帧
- 禁止使用超出规定范围的分辨率或格式参数

### 降级约束
- 超帧上下文创建失败：提示用户当前设备不支持超帧，继续正常渲染流程
- 预测帧生成失败(FG_COLLECTING_PREVIOUS_FRAMES)：不送显预测帧，继续渲染真实帧
- 预测帧生成失败(其他错误码)：记录错误日志，停止超帧功能，转为正常渲染流程
- 配置接口调用失败：检查错误码，修正参数或提示用户配置不合法

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查当前设备是否支持HarmonyOS 5.0.0(12)及以上版本
2. 检查游戏是否处于适合超帧的场景（高画质、需要流畅度）
3. 确认使用OpenGL ES图形API平台

**参数准备**：
```cpp
// 引用超帧头文件
#include <graphics_game_sdk/frame_generation_gles.h>

// 声明超帧上下文实例指针
FG_Context_GLES* context_ = nullptr;

// 声明错误码变量
FG_ErrorCode errorCode = FG_SUCCESS;

// 准备算法模式配置
FG_AlgorithmModeInfo aInfo{};
aInfo.predictionMode = FG_PREDICTION_MODE_INTERPOLATION; // 内插模式
aInfo.meMode = FG_ME_MODE_BASIC; // 基础运动估计模式

// 准备分辨率配置
FG_Dimension2D inputColorResolution{};
inputColorResolution.width = 1280; // 真实帧颜色缓冲区宽度
inputColorResolution.height = 720; // 真实帧颜色缓冲区高度

FG_Dimension2D inputDepthStencilResolution{};
inputDepthStencilResolution.width = 1280; // 真实帧深度模板缓冲区宽度
inputDepthStencilResolution.height = 720; // 真实帧深度模板缓冲区高度

FG_Dimension2D outputColorResolution{};
outputColorResolution.width = 1280; // 预测帧宽度
outputColorResolution.height = 720; // 预测帧高度

FG_ResolutionInfo rInfo{};
rInfo.inputColorResolution = inputColorResolution;
rInfo.inputDepthStencilResolution = inputDepthStencilResolution;
rInfo.outputColorResolution = outputColorResolution;

// 准备帧生成属性配置结构体
FG_DispatchDescription_GLES dispatchDescriptionData_{
    .inputColor = 0U,
    .inputDepthStencil = 0U,
    .viewProj{},
    .invViewProj{},
    .outputColor = 0U
};
```

### 步骤2：创建超帧上下文实例

**示例代码**：
```cpp
// 创建超帧上下文实例
context_ = HMS_FG_CreateContext_GLES();
if (context_ == nullptr) {
    // 创建失败，当前设备不支持超帧或创建过程出错
    OHOS_LOG_ERROR("FrameGeneration", "Failed to create FG context, device may not support FG");
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "FG context created successfully");
```

### 步骤3：配置超帧实例属性

**示例代码**：
```cpp
// [必选] 设置超帧算法模式 - 内插模式 + 基础运动估计
errorCode = HMS_FG_SetAlgorithmMode_GLES(context_, &aInfo);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "SetAlgorithmMode failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "Algorithm mode set: INTERPOLATION + BASIC_ME");

// [必选] 设置超帧输入输出图像分辨率
errorCode = HMS_FG_SetResolution_GLES(context_, &rInfo);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "SetResolution failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "Resolution set: input=1280x720, output=1280x720");

// [可选] 设置齐次裁剪空间Z/W范围及深度测试模式
errorCode = HMS_FG_SetCvvZSemantic_GLES(context_, FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "SetCvvZSemantic failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "CVV Z semantic set: MINUS_ONE_TO_ONE_FORWARD_Z");

// [可选] 设置真实渲染帧颜色缓冲区图像格式
errorCode = HMS_FG_SetImageFormat_GLES(context_, FG_FORMAT_R8G8B8A8_UNORM);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "SetImageFormat failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "Image format set: R8G8B8A8_UNORM");

// [可选] 设置颜色缓冲区相对深度模板缓冲区基于y轴翻转的标志位
errorCode = HMS_FG_SetDepthStencilYDirectionInverted_GLES(context_, false);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "SetDepthStencilYDirectionInverted failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "DepthStencil Y direction inverted: false");
```

### 步骤4：激活超帧上下文实例

**示例代码**：
```cpp
// 激活超帧上下文实例
errorCode = HMS_FG_Activate_GLES(context_);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "Activate failed with error: %{public}d", errorCode);
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "FG context activated successfully");
```

### 步骤5：真实帧和预测帧交替渲染送显循环

**示例代码**：
```cpp
// 帧计数器
uint32_t frameNum = 0;

// 缓存上一帧真实帧信息
uint32_t inputColor = 0;
uint32_t inputDepthStencil = 0;
uint32_t outputColor = 0;
FG_Mat4x4 preViewProj;
FG_Mat4x4 preInvViewProj;

// 帧循环
while (isGameRunning) {
    frameNum += 1;
    
    if ((frameNum & 1) != 0) {
        // ===== 预测帧渲染阶段 =====
        
        // 传入上一帧真实渲染帧的颜色缓冲区纹理索引
        dispatchDescriptionData_.inputColor = inputColor;
        
        // 传入上一帧真实渲染帧的深度模板缓冲区纹理索引
        dispatchDescriptionData_.inputDepthStencil = inputDepthStencil;
        
        // 传入预测帧缓冲区纹理索引
        dispatchDescriptionData_.outputColor = outputColor;
        
        // 传入上一帧真实渲染帧的视图投影矩阵
        dispatchDescriptionData_.viewProj = preViewProj;
        
        // 传入上一帧真实渲染帧的视图投影逆矩阵
        dispatchDescriptionData_.invViewProj = preInvViewProj;
        
        // 生成预测帧，更新预测帧缓冲区的内存
        errorCode = HMS_FG_Dispatch_GLES(context_, &dispatchDescriptionData_);
        
        switch (errorCode) {
            case FG_SUCCESS:
                // 预测帧生成成功，开始绘制预测帧
                OHOS_LOG_DEBUG("FrameGeneration", "Predicted frame generated successfully");
                
                // 绘制预测帧到屏幕
                DrawPredictedFrame(outputColor);
                
                // 绘制UI层
                DrawUILayer();
                
                // 预测帧送显
                PresentFrame();
                break;
                
            case FG_COLLECTING_PREVIOUS_FRAMES:
                // 传入真实帧数量未达到阈值（基础内插模式需至少2帧）
                // 此时无预测帧生成，不要将预测帧送显
                OHOS_LOG_DEBUG("FrameGeneration", "Collecting previous frames, skip predicted frame presentation");
                break;
                
            default:
                // 预测帧生成失败，记录错误并转为正常渲染流程
                OHOS_LOG_ERROR("FrameGeneration", "Dispatch failed with error: %{public}d", errorCode);
                break;
        }
    } else {
        // ===== 真实帧渲染阶段 =====
        
        // 绘制缓存中的上一帧真实帧
        DrawCachedRealFrame(inputColor);
        
        // 绘制UI层
        DrawUILayer();
        
        // 渲染当前帧游戏场景，获取真实渲染帧
        RenderGameScene();
        
        // 缓存当前真实帧的颜色信息、深度信息、相机矩阵等信息
        // 用于下一帧预测帧生成
        CacheRealFrameInfo(&inputColor, &inputDepthStencil, &preViewProj, &preInvViewProj);
        
        // 送显缓存中的上一帧真实帧（内插模式真实帧需等待预测帧送显后再送显）
        PresentFrame();
    }
}
```

### 步骤6：销毁超帧上下文实例

**示例代码**：
```cpp
// 销毁超帧上下文实例并释放内存资源
errorCode = HMS_FG_DestroyContext_GLES(&context_);
if (errorCode != FG_SUCCESS) {
    OHOS_LOG_ERROR("FrameGeneration", "DestroyContext failed with error: %{public}d", errorCode);
    return false;
}
OHOS_LOG_INFO("FrameGeneration", "FG context destroyed successfully");
context_ = nullptr;
```

### 步骤7：错误处理

```cpp
// 错误处理代码示例
void HandleFGError(FG_ErrorCode errorCode) {
    switch (errorCode) {
        case FG_SUCCESS:
            OHOS_LOG_INFO("FrameGeneration", "Operation succeeded");
            break;
            
        case FG_INVALID_PARAMETER:
            OHOS_LOG_ERROR("FrameGeneration", "Invalid parameter: check parameter types and values");
            break;
            
        case FG_CONTEXT_NOT_CONFIG:
            OHOS_LOG_ERROR("FrameGeneration", "Context not configured: call SetAlgorithmMode and SetResolution first");
            break;
            
        case FG_CONTEXT_NOT_ACTIVE:
            OHOS_LOG_ERROR("FrameGeneration", "Context not active: call Activate first");
            break;
            
        case FG_COLLECTING_PREVIOUS_FRAMES:
            OHOS_LOG_WARN("FrameGeneration", "Collecting previous frames: need at least 2 frames for basic interpolation");
            break;
            
        default:
            OHOS_LOG_ERROR("FrameGeneration", "Unknown error: %{public}d", errorCode);
            break;
    }
}
```

### 步骤8：降级处理

```cpp
// 降级处理代码示例
bool InitializeFrameGeneration() {
    // 尝试创建超帧上下文
    context_ = HMS_FG_CreateContext_GLES();
    
    if (context_ == nullptr) {
        // 降级方案1：设备不支持超帧，使用正常渲染流程
        OHOS_LOG_WARN("FrameGeneration", "Device does not support FG, fallback to normal rendering");
        useFrameGeneration_ = false;
        return true; // 继续游戏运行
    }
    
    // 配置超帧实例
    FG_ErrorCode errorCode = ConfigureFGContext();
    if (errorCode != FG_SUCCESS) {
        // 降级方案2：配置失败，销毁上下文并使用正常渲染流程
        OHOS_LOG_WARN("FrameGeneration", "FG configuration failed, fallback to normal rendering");
        HMS_FG_DestroyContext_GLES(&context_);
        useFrameGeneration_ = false;
        return true;
    }
    
    // 激活超帧实例
    errorCode = HMS_FG_Activate_GLES(context_);
    if (errorCode != FG_SUCCESS) {
        // 降级方案3：激活失败，销毁上下文并使用正常渲染流程
        OHOS_LOG_WARN("FrameGeneration", "FG activation failed, fallback to normal rendering");
        HMS_FG_DestroyContext_GLES(&context_);
        useFrameGeneration_ = false;
        return true;
    }
    
    useFrameGeneration_ = true;
    OHOS_LOG_INFO("FrameGeneration", "FG initialized successfully");
    return true;
}

void RenderFrameWithFallback() {
    if (!useFrameGeneration_) {
        // 降级渲染：直接渲染真实帧
        RenderGameScene();
        DrawUILayer();
        PresentFrame();
        return;
    }
    
    // 使用超帧渲染流程
    RenderWithFrameGeneration();
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| FG_SUCCESS (0) | 接口执行成功 | 无需处理 |
| FG_INVALID_PARAMETER (401) | 参数检查失败，包括必选参数未传入、参数类型错误、参数值不合法 | 检查参数类型和取值范围，确保必选参数已传入 |
| FG_CONTEXT_NOT_CONFIG (1009500001) | 超帧上下文实例属性未配置，调用HMS_FG_Activate_GLES时未配置必选属性 | 调用HMS_FG_SetAlgorithmMode_GLES和HMS_FG_SetResolution_GLES进行配置 |
| FG_CONTEXT_NOT_ACTIVE (1009500002) | 超帧上下文实例未激活，调用HMS_FG_Dispatch_GLES时上下文处于未激活状态 | 调用HMS_FG_Activate_GLES激活上下文实例 |
| FG_COLLECTING_PREVIOUS_FRAMES (1009500003) | 传入真实帧数量未达到阈值，基础内插模式需至少2帧真实帧，此时无预测帧生成 | 继续渲染真实帧并缓存信息，不要送显预测帧，等待足够帧数后自动生成预测帧 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置**：
```cmake
find_library(
    framegeneration-lib
    libframegeneration.so
)

target_link_libraries(entry PUBLIC
    ${framegeneration-lib}
)
```

**头文件引用**：
```cpp
#include <graphics_game_sdk/frame_generation_gles.h>
```

### 环境要求
- HarmonyOS版本：5.0.0(12)及以上
- 图形API平台：OpenGL ES
- 系统能力：SystemCapability.GraphicsGame.RenderAccelerate

### 常见编译问题

**问题1：找不到libframegeneration.so库**
```
CMake Error: Could not find library libframegeneration.so
```
**解决方法**：确保使用HarmonyOS 5.0.0(12)及以上版本的SDK，检查NDK库路径配置是否正确

**问题2：头文件找不到**
```
fatal error: graphics_game_sdk/frame_generation_gles.h: No such file or directory
```
**解决方法**：检查SDK版本是否包含Graphics Accelerate Kit，确保include路径配置正确

**问题3：链接错误**
```
undefined reference to HMS_FG_CreateContext_GLES
```
**解决方法**：检查CMakeLists.txt中的find_library和target_link_libraries配置是否正确

## 常见问题与解决方法

### Q1：调用HMS_FG_CreateContext_GLES返回nullptr

**原因**：
- 当前设备不支持超帧功能
- HarmonyOS版本低于5.0.0(12)
- 系统内存不足或资源限制

**解决方法**：
- 检查设备是否支持HarmonyOS 5.0.0(12)及以上版本
- 使用降级方案，转为正常渲染流程
- 查询设备系统能力SystemCapability.GraphicsGame.RenderAccelerate是否支持

### Q2：调用HMS_FG_Dispatch_GLES返回FG_COLLECTING_PREVIOUS_FRAMES

**原因**：
- 基础内插模式需要至少2帧真实帧才能生成预测帧
- 增强内插模式需要至少2帧真实帧
- 首次调用时历史帧信息不足

**解决方法**：
- 继续渲染真实帧并缓存颜色、深度、相机矩阵信息
- 不要在FG_COLLECTING_PREVIOUS_FRAMES状态下送显预测帧
- 等待足够帧数后，HMS_FG_Dispatch_GLES将返回FG_SUCCESS

### Q3：预测帧画面出现闪烁

**原因**：
- 相机视图投影矩阵的平移分量非常大（超过10W）
- 运动估计精度不足
- 分辨率或格式配置不匹配

**解决方法**：
- 当平移分量超过10W时，调用HMS_FG_SetExtendedCameraInfo_GLES设置相机扩展信息
- 检查分辨率配置是否与真实渲染帧一致
- 尝试使用增强运动估计模式FG_ME_MODE_ENHANCED

### Q4：激活后无法修改超帧配置

**原因**：
- 超帧上下文实例激活后，属性配置接口被禁止调用
- 设计限制，激活后配置会导致预测帧生成异常

**解决方法**：
- 在调用HMS_FG_Activate_GLES前完成所有配置
- 如需修改配置，先调用HMS_FG_Deactivate_GLES去激活，修改后重新激活
- 或销毁上下文实例并重新创建

### Q5：预测帧送显顺序错误

**原因**：
- 内插模式真实帧需要等待前一帧预测帧送显后再送显
- 送显顺序颠倒会导致画面撕裂或时序错误

**解决方法**：
- 严格按照流程：预测帧送显 → 绘制缓存真实帧 → 送显真实帧
- 使用帧计数器区分预测帧阶段和真实帧阶段
- 内插模式需缓存一帧真实帧信息用于下一预测帧生成

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "contextCreated": true,
  "contextActivated": true,
  "predictionMode": "FG_PREDICTION_MODE_INTERPOLATION",
  "meMode": "FG_ME_MODE_BASIC",
  "resolution": {
    "inputColor": "1280x720",
    "inputDepthStencil": "1280x720",
    "outputColor": "1280x720"
  },
  "imageFormat": "FG_FORMAT_R8G8B8A8_UNORM",
  "predictedFramesGenerated": 0,
  "realFramesRendered": 0,
  "apiUsed": [
    "HMS_FG_CreateContext_GLES",
    "HMS_FG_SetAlgorithmMode_GLES",
    "HMS_FG_SetResolution_GLES",
    "HMS_FG_SetCvvZSemantic_GLES",
    "HMS_FG_SetImageFormat_GLES",
    "HMS_FG_SetDepthStencilYDirectionInverted_GLES",
    "HMS_FG_Activate_GLES",
    "HMS_FG_Dispatch_GLES",
    "HMS_FG_DestroyContext_GLES"
  ]
}
```

## 参考文档

- [OpenGL ES平台超帧内插模式开发指南](references/graphics-accelerate-fg-interpolation-gles.md)
- [Graphics Accelerate Kit API参考](references/_graphics_accelerate.md)
- [超帧frame_generation_gles.h头文件](references/frame__generation__gles_8h.md)
- [超帧frame_generation_base.h头文件](references/frame__generation__base_8h.md)
- [FG_AlgorithmModeInfo结构体](references/_f_g___algorithm_mode_info.md)
- [FG_ResolutionInfo结构体](references/_f_g___resolution_info.md)
- [FG_DispatchDescription_GLES结构体](references/_f_g___dispatch_description___g_l_e_s.md)

## 完整示例代码

- [C++完整示例](assets/frame_generation_gles_example.cpp)：包含完整的超帧内插模式实现流程，包括上下文创建、配置、激活、帧生成循环和销毁
- [CMakeLists.txt示例](assets/cmakelists_template.txt)：依赖库配置示例
- [错误处理示例](assets/error_handling.cpp)：错误码处理和降级方案实现
