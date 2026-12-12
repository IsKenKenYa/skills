---
name: hmos-graphics-accelerate-kit-graphics-accelerate-fg-extrapolation-gles
description: 在OpenGL ES平台实现超帧外插模式，生成预测帧提升游戏帧率，适用于对响应时延要求高的游戏场景，需要标记模板缓冲区分静态/动态物体
---

# OpenGL ES平台超帧外插模式技能

## 功能描述

基于OpenGL ES图形API平台的超帧外插模式，通过历史真实渲染帧的颜色信息、深度信息和相机矩阵信息生成预测帧，实现游戏帧率提升。外插模式通过第N-1帧和第N帧真实渲染帧生成第N+0.5帧预测帧，适用于对响应时延和操作跟手性要求高的游戏，如动作类游戏、射击类游戏等。

**核心能力**：
- 创建和管理超帧上下文实例
- 配置超帧算法模式（外插模式）和运动估计模式（基础/增强）
- 设置输入输出图像分辨率和格式
- 生成预测帧并更新预测帧缓冲区
- 支持相机扩展信息设置以提升预测精度

**技术特点**：
- 仅适配OpenGL ES图形API平台
- 支持基础运动估计和增强运动估计两种模式
- 需要标记模板缓冲区分静态物体和动态物体
- 真实帧和预测帧交替渲染送显

## 使用场景

### 触发词
- "超帧外插模式"
- "OpenGL ES超帧"
- "游戏帧率提升"
- "预测帧生成"
- "外插模式超帧"
- "Graphics Accelerate Kit超帧"

### 能做
- 创建OpenGL ES平台的超帧上下文实例
- 配置超帧算法模式为外插模式
- 设置超帧输入输出图像分辨率（真实帧颜色缓冲区、深度模板缓冲区、预测帧缓冲区）
- 配置齐次裁剪空间Z/W范围及深度测试函数
- 设置真实渲染帧颜色缓冲区图像格式
- 生成预测帧并更新预测帧缓冲区
- 设置相机扩展信息以提升预测帧精度
- 销毁超帧上下文实例并释放资源

### 绝不做
- 不适用于Vulkan图形API平台（应使用Vulkan超帧技能）
- 不适用于超帧内插模式（应使用内插模式技能）
- 不处理UI层的渲染（UI需在真实帧和预测帧上单独绘制）
- 不替代游戏引擎的渲染流程
- 不处理超出Graphics Accelerate Kit范围的图形渲染任务

### 补充
- **模板缓冲标记要求**：外插模式需要标记模板缓冲的第8位，用于区分静态物体和动态物体。静态物体所占区域的模板值需标记为0xxx xxxx，动态物体所占区域的模板值需标记为1xxx xxxx。如果标记错误或漏标记，可能会造成超帧预测效果不准确，如运动物体边缘区域拖影等现象。
- **相机矩阵精度要求**：当相机视图投影矩阵的平移分量非常大时（如超过10W），预测帧效果下降，画面易出现闪烁现象，此时需调用HMS_FG_SetExtendedCameraInfo_GLES设置相机扩展信息。
- **硬件支持检查**：如果HMS_FG_CreateContext_GLES返回nullptr，说明当前硬件设备不支持开启超帧，需降级为普通渲染流程。
- **历史帧数量要求**：基础外插模式需要传入至少3帧真实渲染帧才能生成预测帧，增强外插模式需要至少2帧。

## 调用规范和规则

### 输入约束
- **图像分辨率**：真实帧颜色缓冲区、深度模板缓冲区、预测帧缓冲区的分辨率必须一致且为有效值（宽度>0，高度>0）
- **图像格式**：支持FG_FORMAT_R8G8B8A8_UNORM、FG_FORMAT_R11G11B10_SFLOAT、FG_FORMAT_R16G16B16A16_SFLOAT三种格式
- **算法模式**：predictionMode必须设置为FG_PREDICTION_MODE_EXTRAPOLATION（外插模式）
- **运动估计模式**：meMode可设置为FG_ME_MODE_BASIC（基础模式）或FG_ME_MODE_ENHANCED（增强模式）
- **缓冲区索引**：传入的真实帧颜色缓冲区、深度模板缓冲区索引必须有效，预测帧缓冲区索引必须有效

### 执行约束
- **调用顺序**：必须按照"创建上下文 -> 配置属性 -> 激活上下文 -> 渲染循环 -> 销毁上下文"的顺序执行
- **属性配置时机**：所有属性配置接口（SetAlgorithmMode、SetResolution等）必须在激活上下文前调用
- **帧循环逻辑**：真实帧和预测帧必须交替渲染，真实帧渲染后缓存信息，预测帧生成后送显
- **历史帧数量**：基础外插模式至少需要3帧真实帧，增强外插模式至少需要2帧真实帧，否则返回FG_COLLECTING_PREVIOUS_FRAMES

### 内容约束
- **禁止生成**：不生成Vulkan平台的超帧代码、不生成内插模式的超帧代码
- **禁止高危函数**：不使用eval、exec等高危函数
- **禁止操作**：不直接操作GPU资源、不绕过超帧API直接访问缓冲区
- **参数校验**：所有传入参数必须进行类型和范围校验

### 降级约束
- **硬件不支持**：如果HMS_FG_CreateContext_GLES返回nullptr，降级为普通渲染流程，逐帧渲染送显
- **上下文创建失败**：提示用户当前设备不支持超帧功能，继续使用普通渲染
- **预测帧生成失败**：如果HMS_FG_Dispatch_GLES返回错误，跳过预测帧送显，等待下一帧真实帧
- **历史帧不足**：如果返回FG_COLLECTING_PREVIOUS_FRAMES，不送显预测帧，继续渲染真实帧

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查当前设备是否支持OpenGL ES图形API
2. 检查是否具备Graphics Accelerate Kit的系统能力（SystemCapability.GraphicsGame.RenderAccelerate）
3. 检查游戏场景是否适合超帧外插模式（动作类、射击类等对响应时延要求高的场景）
4. 检查模板缓冲配置是否正确（第8位标记静态/动态物体）

**依赖准备**：
```cpp
// 引用超帧frame_generation_gles.h头文件
#include <graphics_game_sdk/frame_generation_gles.h>
```

**CMakeLists配置**：
```cpp
find_library(
    # Sets the name of the path variable.
    framegeneration-lib
    # Specifies the name of the NDK library that you want CMake to locate.
    libframegeneration.so
)
target_link_libraries(entry PUBLIC
    ${framegeneration-lib}
)
```

### 步骤2：创建超帧上下文实例

**示例代码**：
```cpp
// 创建超帧上下文实例
FG_Context_GLES* context_ = HMS_FG_CreateContext_GLES();
if (context_ == nullptr) {
    // 当前硬件设备不支持开启超帧，降级为普通渲染流程
    return false;
}
```

**判定条件**：
- 如果返回nullptr，说明创建失败或硬件不支持，需降级处理
- 如果返回有效指针，继续配置属性

### 步骤3：配置超帧实例属性

**必选属性配置**：
```cpp
// 初始化超帧接口调用错误码
FG_ErrorCode errorCode = FG_SUCCESS;

// 1. 设置超帧算法模式（必选）
FG_AlgorithmModeInfo aInfo{};
aInfo.predictionMode = FG_PREDICTION_MODE_EXTRAPOLATION; // 外插模式
aInfo.meMode = FG_ME_MODE_BASIC; // 运动估计基础模式（可选FG_ME_MODE_ENHANCED增强模式）
errorCode = HMS_FG_SetAlgorithmMode_GLES(context_, &aInfo);
if (errorCode != FG_SUCCESS) {
    // 配置失败，销毁上下文
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}

// 2. 设置超帧输入输出图像分辨率（必选）
FG_Dimension2D inputColorResolution{};
inputColorResolution.width = 1280; // 真实帧颜色缓冲区图像宽度
inputColorResolution.height = 720; // 真实帧颜色缓冲区图像高度

FG_Dimension2D inputDepthStencilResolution{};
inputDepthStencilResolution.width = 1280; // 真实帧深度模板缓冲区图像宽度
inputDepthStencilResolution.height = 720; // 真实帧深度模板缓冲区图像高度

FG_Dimension2D outputColorResolution{};
outputColorResolution.width = 1280; // 预测帧图像宽度
outputColorResolution.height = 720; // 预测帧图像高度

FG_ResolutionInfo rInfo{};
rInfo.inputColorResolution = inputColorResolution;
rInfo.inputDepthStencilResolution = inputDepthStencilResolution;
rInfo.outputColorResolution = outputColorResolution;
errorCode = HMS_FG_SetResolution_GLES(context_, &rInfo);
if (errorCode != FG_SUCCESS) {
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
```

**可选属性配置**：
```cpp
// 3. 设置齐次裁剪空间Z/W范围及深度测试模式（可选）
// 接口不调用时默认为FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z
errorCode = HMS_FG_SetCvvZSemantic_GLES(context_, FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z);
if (errorCode != FG_SUCCESS) {
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}

// 4. 设置真实渲染帧颜色缓冲区图像格式（可选）
// 接口不调用时默认为FG_FORMAT_R8G8B8A8_UNORM
errorCode = HMS_FG_SetImageFormat_GLES(context_, FG_FORMAT_R8G8B8A8_UNORM);
if (errorCode != FG_SUCCESS) {
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}

// 5. 设置颜色缓冲区相对深度模板缓冲区基于y轴翻转的标志位（可选）
// 当颜色缓冲区相对深度模板缓冲区基于y轴翻转180度时，设置第二个参数为true
// 接口不调用时默认为无翻转
errorCode = HMS_FG_SetDepthStencilYDirectionInverted_GLES(context_, true);
if (errorCode != FG_SUCCESS) {
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
```

**判定条件**：
- 所有配置接口必须在激活前调用
- 每个配置接口调用后需检查错误码
- 如果任何配置失败，需销毁上下文并降级

### 步骤4：激活超帧上下文实例

**示例代码**：
```cpp
// 激活超帧上下文实例
errorCode = HMS_FG_Activate_GLES(context_);
if (errorCode != FG_SUCCESS) {
    // 激活失败，销毁上下文
    HMS_FG_DestroyContext_GLES(&context_);
    return false;
}
```

**判定条件**：
- 必须在所有属性配置完成后调用
- 如果激活失败，需销毁上下文并降级

### 步骤5：真实帧和预测帧交替渲染循环

**帧循环示例代码**：
```cpp
// 帧计数
uint32_t frameNum = 0;

// 帧生成属性配置结构体
FG_DispatchDescription_GLES dispatchDescriptionData_ {
    .inputColor = 0U,
    .inputDepthStencil = 0U,
    .viewProj{},
    .invViewProj{},
    .outputColor = 0U
};

// 变量声明
uint32_t inputColor = 0;
uint32_t inputDepthStencil = 0;
uint32_t outputColor = 0;
FG_Mat4x4 preViewProj;
FG_Mat4x4 preInvViewProj;

// 帧循环
while (true) {
    frameNum += 1;
    
    if ((frameNum & 1) != 0) { // 真实帧渲染阶段
        // 渲染当前帧渲染画面，缓存颜色、深度、相机矩阵等信息，用于下一帧预测帧生成
        // ...
        
        // 缓存真实帧信息
        inputColor = GetCurrentColorBuffer();
        inputDepthStencil = GetCurrentDepthStencilBuffer();
        preViewProj = GetCurrentViewProjMatrix();
        preInvViewProj = GetCurrentInvViewProjMatrix();
        
        // 绘制真实帧
        // ...
        
        // 绘制UI
        // ...
        
        // 送显真实帧
        // ...
        
    } else { // 预测帧渲染阶段
        // 传入上一帧真实渲染帧颜色缓冲区索引
        dispatchDescriptionData_.inputColor = inputColor;
        
        // 传入上一帧真实渲染帧深度模板缓冲区索引
        dispatchDescriptionData_.inputDepthStencil = inputDepthStencil;
        
        // 传入预测帧缓冲区索引
        dispatchDescriptionData_.outputColor = outputColor;
        
        // 传入上一帧真实渲染帧视图投影矩阵
        dispatchDescriptionData_.viewProj = preViewProj;
        
        // 传入上一帧真实渲染帧视图投影逆矩阵
        dispatchDescriptionData_.invViewProj = preInvViewProj;
        
        // 【可选】设置相机扩展信息（当视图投影矩阵平移分量非常大时）
        // FG_PerFrameExtendedCameraInfo cameraInfo{};
        // cameraInfo.position = cameraPosition;
        // cameraInfo.rotation = cameraRotation;
        // errorCode = HMS_FG_SetExtendedCameraInfo_GLES(context_, &cameraInfo);
        
        // 生成预测帧，更新预测帧缓冲区的内存
        errorCode = HMS_FG_Dispatch_GLES(context_, &dispatchDescriptionData_);
        
        switch (errorCode) {
            case FG_SUCCESS: {
                // 预测帧生成成功
                // 绘制预测帧
                // ...
                
                // 绘制UI
                // ...
                
                // 送显预测帧
                // ...
                break;
            }
            case FG_COLLECTING_PREVIOUS_FRAMES:
                // 传入真实帧数量未达到固定阈值，无预测帧生成
                // 基础外插模式传入真实帧数量<3时返回该状态码
                // 增强外插模式传入真实帧数量<2时返回该状态码
                // 此时不要将预测帧送显，继续渲染下一帧真实帧
                break;
            default:
                // 预测帧生成失败
                // 跳过预测帧送显，等待下一帧真实帧
                break;
        }
    }
}
```

**判定条件**：
- 真实帧渲染阶段：缓存颜色、深度、相机矩阵信息
- 预测帧渲染阶段：调用HMS_FG_Dispatch_GLES生成预测帧
- 如果返回FG_COLLECTING_PREVIOUS_FRAMES，不送显预测帧
- 如果返回FG_SUCCESS，送显预测帧
- 如果返回其他错误码，跳过预测帧送显

### 步骤6：销毁超帧上下文实例

**示例代码**：
```cpp
// 销毁超帧上下文实例并释放内存资源
errorCode = HMS_FG_DestroyContext_GLES(&context_);
if (errorCode != FG_SUCCESS) {
    // 销毁失败，记录日志
    return false;
}
```

**判定条件**：
- 在退出游戏场景时调用
- 销毁后context_指针变为nullptr

### 步骤7：错误处理和降级

**错误处理示例**：
```cpp
// 错误处理代码
try {
    // 创建超帧上下文
    FG_Context_GLES* context = HMS_FG_CreateContext_GLES();
    if (context == nullptr) {
        // 降级方案：使用普通渲染流程
        UseNormalRendering();
        return;
    }
    
    // 配置和激活超帧上下文
    FG_ErrorCode errorCode = ConfigureAndActivateContext(context);
    if (errorCode != FG_SUCCESS) {
        // 配置或激活失败，销毁上下文并降级
        HMS_FG_DestroyContext_GLES(&context);
        UseNormalRendering();
        return;
    }
    
    // 超帧渲染循环
    while (isGameRunning) {
        // 真实帧和预测帧交替渲染
        RenderFrameLoop(context);
    }
    
    // 销毁超帧上下文
    HMS_FG_DestroyContext_GLES(&context);
    
} catch (exception& e) {
    // 异常捕获，降级为普通渲染
    UseNormalRendering();
}
```

**降级方案**：
```cpp
// 降级处理代码：使用普通渲染流程
void UseNormalRendering() {
    while (isGameRunning) {
        // 逐帧渲染场景
        RenderScene();
        
        // 绘制UI
        RenderUI();
        
        // 送显当前帧
        PresentFrame();
    }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| FG_SUCCESS | 接口执行成功 | 继续执行后续流程 |
| FG_INVALID_PARAMETER | 参数检查失败，包括必选参数没有传入，参数类型错误，参数值不合法等 | 检查传入参数的类型、范围和有效性，确保所有必选参数已正确设置 |
| FG_CONTEXT_NOT_CONFIG | 超帧上下文实例属性未配置 | 在调用HMS_FG_Activate_GLES前，确保已调用HMS_FG_SetAlgorithmMode_GLES和HMS_FG_SetResolution_GLES进行属性配置 |
| FG_CONTEXT_NOT_ACTIVE | 超帧上下文实例未激活 | 在调用HMS_FG_Dispatch_GLES前，确保已调用HMS_FG_Activate_GLES激活上下文 |
| FG_COLLECTING_PREVIOUS_FRAMES | 传入真实帧数量未达到固定阈值，无预测帧生成 | 基础外插模式需要至少3帧真实帧，增强外插模式需要至少2帧真实帧。继续渲染真实帧，不送显预测帧 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置**：
```cpp
find_library(
    # Sets the name of the path variable.
    framegeneration-lib
    # Specifies the name of the NDK library that you want CMake to locate.
    libframegeneration.so
)
target_link_libraries(entry PUBLIC
    ${framegeneration-lib}
)
```

### 环境要求
- **HarmonyOS版本**：5.0.0(12)及以上
- **系统能力**：SystemCapability.GraphicsGame.RenderAccelerate
- **图形API**：OpenGL ES
- **开发工具**：DevEco Studio 5.0.0及以上

### 常见编译问题

**问题1：找不到libframegeneration.so库**
```
CMake Error: Could not find framegeneration-lib
```
**解决方法**：确保项目已正确配置HarmonyOS NDK路径，检查build-profile.json5中的compileSdkVersion是否为5.0.0(12)及以上。

**问题2：头文件frame_generation_gles.h找不到**
```
fatal error: graphics_game_sdk/frame_generation_gles.h: No such file or directory
```
**解决方法**：检查头文件引用路径是否正确，确保使用`#include <graphics_game_sdk/frame_generation_gles.h>`而非其他路径。

**问题3：API调用返回FG_INVALID_PARAMETER**
```
FG_ErrorCode: 401 (FG_INVALID_PARAMETER)
```
**解决方法**：
- 检查传入参数是否为空指针
- 检查分辨率参数是否为有效值（width>0, height>0）
- 检查算法模式是否设置为FG_PREDICTION_MODE_EXTRAPOLATION
- 检查运动估计模式是否设置为FG_ME_MODE_BASIC或FG_ME_MODE_ENHANCED

**问题4：API调用返回FG_CONTEXT_NOT_CONFIG**
```
FG_ErrorCode: 1009500001 (FG_CONTEXT_NOT_CONFIG)
```
**解决方法**：确保在调用HMS_FG_Activate_GLES前已调用必选配置接口：
- HMS_FG_SetAlgorithmMode_GLES
- HMS_FG_SetResolution_GLES

**问题5：API调用返回FG_CONTEXT_NOT_ACTIVE**
```
FG_ErrorCode: 1009500002 (FG_CONTEXT_NOT_ACTIVE)
```
**解决方法**：确保在调用HMS_FG_Dispatch_GLES前已调用HMS_FG_Activate_GLES激活上下文。

**问题6：HMS_FG_CreateContext_GLES返回nullptr**
```
context_ == nullptr
```
**解决方法**：当前硬件设备不支持开启超帧，需降级为普通渲染流程，逐帧渲染送显。

## 常见问题与解决方法

### Q1：模板缓冲标记错误导致预测帧效果不准确
**原因**：外插模式需要标记模板缓冲的第8位区分静态物体和动态物体，如果标记错误或漏标记，会造成运动物体边缘区域拖影等现象。
**解决方法**：
- 确保静态物体所占区域的模板值标记为0xxx xxxx
- 确保动态物体所占区域的模板值标记为1xxx xxxx
- 模板缓冲的低7位模板值开发者可自行设置
- 在渲染静态物体时设置模板值为0xxx xxxx，渲染动态物体时设置模板值为1xxx xxxx

### Q2：相机视图投影矩阵平移分量过大导致画面闪烁
**原因**：当相机视图投影矩阵的平移分量非常大时（如超过10W），预测帧效果下降，画面易出现闪烁现象。
**解决方法**：
- 在调用HMS_FG_Dispatch_GLES前，调用HMS_FG_SetExtendedCameraInfo_GLES设置相机扩展信息
- 提供更加详细的相机信息（位置、旋转等）以获得更加准确的超帧预测效果
- 使用FG_PerFrameExtendedCameraInfo结构体传递相机扩展信息

### Q3：预测帧生成返回FG_COLLECTING_PREVIOUS_FRAMES
**原因**：传入真实帧数量未达到固定阈值，基础外插模式需要至少3帧真实帧，增强外插模式需要至少2帧真实帧。
**解决方法**：
- 继续渲染真实帧，不送显预测帧
- 当真实帧数量达到阈值后，HMS_FG_Dispatch_GLES将返回FG_SUCCESS
- 在帧计数逻辑中正确区分真实帧和预测帧

### Q4：如何选择基础运动估计模式和增强运动估计模式
**原因**：两种模式的运动估计算法不同，影响预测帧的质量和性能。
**解决方法**：
- **基础模式（FG_ME_MODE_BASIC）**：利用历史帧颜色信息、深度信息及相机矩阵信息进行运动估计，适合一般场景
- **增强模式（FG_ME_MODE_ENHANCED）**：利用历史帧中的几何顶点信息进行更精准的运动估计，生成的预测帧效果更优，但需要开发者对绘制顶点的draw call进行标记
- 根据游戏类型和性能要求选择合适的模式

### Q5：超帧上下文创建失败如何处理
**原因**：当前硬件设备不支持开启超帧，或系统能力不足。
**解决方法**：
- 如果HMS_FG_CreateContext_GLES返回nullptr，降级为普通渲染流程
- 逐帧渲染场景、绘制UI并送显
- 不使用超帧功能，保持原有渲染逻辑
- 在代码中添加降级处理逻辑，确保游戏正常运行

### Q6：颜色缓冲区和深度模板缓冲区基于y轴翻转如何处理
**原因**：某些渲染引擎或图形API配置可能导致颜色缓冲区相对深度模板缓冲区基于y轴翻转180度。
**解决方法**：
- 检查渲染引擎的缓冲区配置
- 如果存在翻转，调用HMS_FG_SetDepthStencilYDirectionInverted_GLES并设置第二个参数为true
- 如果不调用该接口，默认为无翻转
- 如果存在翻转但没有将inverted设置为true，可能导致预测帧效果异常

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "contextCreated": true,
  "contextActivated": true,
  "algorithmMode": "FG_PREDICTION_MODE_EXTRAPOLATION",
  "meMode": "FG_ME_MODE_BASIC",
  "resolution": {
    "inputColor": "1280x720",
    "inputDepthStencil": "1280x720",
    "outputColor": "1280x720"
  },
  "imageFormat": "FG_FORMAT_R8G8B8A8_UNORM",
  "cvvZSemantic": "FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z",
  "predictionFramesGenerated": 10,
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
  ],
  "errorCode": "FG_SUCCESS"
}
```

## 参考文档

- [API开发指南：OpenGL ES平台超帧外插模式](references/graphics-accelerate-fg-extrapolation-gles.md)
- [API参考说明：Graphics Accelerate Kit](references/_graphics_accelerate.md)

## 完整示例代码

- [C++示例代码：超帧外插模式完整实现](assets/frame_generation_gles_example.cpp)
- [CMakeLists配置示例](assets/cmakelists_template.txt)
- [帧循环逻辑示例](assets/frame_loop_example.cpp)
