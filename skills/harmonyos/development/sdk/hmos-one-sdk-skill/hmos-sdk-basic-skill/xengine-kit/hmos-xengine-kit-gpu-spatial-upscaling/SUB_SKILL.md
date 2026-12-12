---
name: hmos-xengine-kit-gpu-spatial-upscaling
description: 基于单帧图像实现GPU空域超分,支持OpenGL ES和Vulkan两种图形API,超分倍率建议[1.2,1.5],适用于游戏画面提升、视频渲染优化场景
---

# 空域GPU超分技能

## 功能描述

XEngine Kit提供的空域GPU超分能力,基于单帧输入图像使用空间邻域信息实现超采样。开销较小同时收益可观,支持OpenGL ES和Vulkan两种图形API,推荐使用超分倍率为[1.2, 1.5]。

**核心特性**:
- 单帧处理,无需历史帧信息
- GPU加速,性能开销小
- 支持OpenGL ES和Vulkan API
- 可配置锐化度和裁剪区域
- 自动资源管理(OpenGL ES模式)

## 使用场景

### 触发词
- "空域GPU超分"
- "GPU超分"
- "spatial upscale"
- "XEngine超分"
- "画面超分辨率"
- "图像超采样"

### 能做
- 提升游戏画面分辨率
- 优化视频渲染画质
- 实现单帧图像超分处理
- 配置超分锐化参数
- 设置超分裁剪区域
- 查询设备超分能力支持

### 绝不做
- 不处理视频文件解码(仅处理渲染纹理)
- 不执行时域超分(需使用时域AI超分技能)
- 不执行空域AI超分(需使用空域AI超分技能)
- 不支持大于1.5倍的超分倍率(超出建议范围)
- 不处理深度纹理或运动矢量(这些是时域超分需要的)

### 补充
- **设备支持**: Phone(5.0.2+), Tablet/PC/2in1(5.0.2+), TV(5.1.1+)
- **API版本**: SystemCapability.Graphic.XEngine (5.0.0+)
- **超分倍率**: 建议[1.2, 1.5],超出可能导致画质劣化
- **性能考虑**: 每帧调用超分接口会增加GPU负载
- **资源管理**: OpenGL ES模式资源自动释放,Vulkan模式需手动销毁

## 调用规范和规则

### 输入约束
- **纹理格式**: GL_TEXTURE_2D类型,mipLevels为1
- **纹理尺寸**: 无严格限制,但建议在合理范围内(参考设备分辨率)
- **超分倍率**: [1.2, 1.5]范围,超出可能导致画质问题
- **锐化度参数**: [0, 1]范围,建议从0.3开始调整
- **裁剪区域**: 必须在输入纹理范围内

### 执行约束
- **调用频次**: 每帧调用一次超分渲染接口
- **扩展查询**: 使用前必须查询设备是否支持XEG_SPATIAL_UPSCALE_EXTENSION_NAME扩展
- **参数设置**: 必须在渲染前完成参数配置
- **资源管理**: Vulkan模式需在退出时销毁超分实例
- **同步要求**: Vulkan命令缓冲必须提交到vkQueueSubmit

### 内容约束
- 禁止使用未经扩展查询验证的超分接口
- 禁止传入nullptr或无效纹理ID
- 禁止在超分参数中使用超出范围的值
- 禁止在单帧内多次调用渲染接口(浪费资源)
- 禁止使用GL_TEXTURE_2D以外的纹理类型

### 降级约束
- **扩展不支持**: 检测到设备不支持超分扩展时,跳过超分处理,使用原始分辨率渲染
- **参数错误**: 参数设置失败时,使用默认参数继续(锐化度0.3,裁剪区域全图)
- **纹理无效**: 输入纹理无效时,记录错误日志并跳过超分
- **Vulkan创建失败**: 超分实例创建失败时,返回错误码并降级到原始渲染

## 调用流程和步骤

### OpenGL ES流程

#### 步骤1: 查询扩展支持

**前置校验**:
1. 确认设备支持SystemCapability.Graphic.XEngine系统能力
2. 初始化EGL和OpenGL ES环境
3. 创建基础渲染管线和纹理资源

**查询代码**:
```cpp
#include <cstring>
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_spatial_upscale.h>

bool checkSpatialUpscaleSupport() {
    const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
    if (!extensions) {
        return false;
    }
    return strstr(extensions, XEG_SPATIAL_UPSCALE_EXTENSION_NAME) != nullptr;
}
```

> **上下文要求(关键)**: `HMS_XEG_GetString`、`HMS_XEG_SpatialUpscaleParameter`、`HMS_XEG_RenderSpatialUpscale` 均依赖**当前线程已绑定有效的 OpenGL ES 上下文**(即已 `eglMakeCurrent`)。在 Native 层脱离 XComponent 直接调用时,需自行创建离屏 EGL 上下文(PBuffer Surface)并 `eglMakeCurrent`;否则 `HMS_XEG_GetString` 会返回 `nullptr`,超分调用也会失效。完整示例见 [assets/example_gles.cpp](assets/example_gles.cpp),该示例假设上下文已由渲染管线/XComponent 提供,如需独立验证请补齐 EGL 初始化。

#### 步骤2: 配置超分参数

**参数说明**:
- `XEG_SPATIAL_UPSCALE_SHARPNESS`: 锐化度参数,[0,1]范围。`param` 必须指向 `float` 类型变量
- `XEG_SPATIAL_UPSCALE_SCISSOR`: 裁剪区域参数,值为 `[x, y, width, height]`。`param` 必须指向**无符号整型数组 `GLuint[4]`**(长度为4),不要使用 `int[4]`,否则可能产生未定义行为

> **类型约束**: 头文件 `xeg_gles_spatial_upscale.h` 明确要求 SCISSOR 传入无符号整型数组;SHARPNESS 传入 `float*`。两个参数均以 `GLvoid*` 形式传入,编译期不做类型检查,故务必自行保证类型正确。

**配置代码**:
```cpp
#include <GLES3/gl3.h>
// ...
void configureUpscaleParameters(uint32_t renderWidth, uint32_t renderHeight) {
    float sharpness = 0.3f;
    HMS_XEG_SpatialUpscaleParameter(XEG_SPATIAL_UPSCALE_SHARPNESS, &sharpness);

    // 注意: SCISSOR 必须使用 GLuint(无符号整型) 数组, 不能用 int[]
    GLuint scissor[4] = {0, 0, renderWidth, renderHeight};
    HMS_XEG_SpatialUpscaleParameter(XEG_SPATIAL_UPSCALE_SCISSOR, scissor);
}
```

#### 步骤3: 执行超分渲染

**渲染代码**:
```cpp
void performUpscale(GLuint inputTexture, GLuint framebuffer,
                    uint32_t upscaleWidth, uint32_t upscaleHeight) {
    glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
    glViewport(0, 0, upscaleWidth, upscaleHeight);
    glScissor(0, 0, upscaleWidth, upscaleHeight);
    
    HMS_XEG_RenderSpatialUpscale(inputTexture);
}
```

#### 步骤4: 错误处理和降级

```cpp
void renderWithUpscaleFallback(GLuint inputTexture, GLuint framebuffer,
                                uint32_t upscaleWidth, uint32_t upscaleHeight) {
    if (!checkSpatialUpscaleSupport()) {
        glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
        glViewport(0, 0, upscaleWidth, upscaleHeight);
        glBlitFramebuffer(0, 0, renderWidth, renderHeight,
                          0, 0, upscaleWidth, upscaleHeight,
                          GL_COLOR_BUFFER_BIT, GL_LINEAR);
        return;
    }
    
    try {
        configureUpscaleParameters(renderWidth, renderHeight);
        performUpscale(inputTexture, framebuffer, upscaleWidth, upscaleHeight);
    } catch (...) {
        glBindFramebuffer(GL_FRAMEBUFFER, framebuffer);
        glViewport(0, 0, upscaleWidth, upscaleHeight);
    }
}
```

### Vulkan流程

#### 步骤1: 查询扩展支持

```cpp
#include <string>
#include <vector>
#include <algorithm>
#include <xengine/xeg_vulkan_extension.h>
#include <xengine/xeg_vulkan_spatial_upscale.h>

bool checkSpatialUpscaleSupport(VkPhysicalDevice physicalDevice) {
    std::vector<std::string> supportedExtensions;
    uint32_t propertyCount = 0;
    
    HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &propertyCount, nullptr);
    
    if (propertyCount > 0) {
        std::vector<XEG_ExtensionProperties> properties(propertyCount);
        if (HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &propertyCount, 
                                                        &properties.front()) == VK_SUCCESS) {
            for (const auto& ext : properties) {
                supportedExtensions.push_back(ext.extensionName);
            }
        }
    }
    
    return std::find(supportedExtensions.begin(), supportedExtensions.end(),
                     XEG_SPATIAL_UPSCALE_EXTENSION_NAME) != supportedExtensions.end();
}
```

#### 步骤2: 创建超分实例

```cpp
XEG_SpatialUpscale createUpscaleInstance(VkDevice device,
                                          uint32_t renderWidth, uint32_t renderHeight,
                                          uint32_t upscaleWidth, uint32_t upscaleHeight) {
    XEG_SpatialUpscale xegSpatialUpscale = VK_NULL_HANDLE;
    
    VkRect2D srcRect2D = {};
    srcRect2D.offset.x = 0;
    srcRect2D.offset.y = 0;
    srcRect2D.extent.width = renderWidth;
    srcRect2D.extent.height = renderHeight;
    
    VkRect2D dstRect2D = {};
    dstRect2D.offset.x = 0;
    dstRect2D.offset.y = 0;
    dstRect2D.extent.width = upscaleWidth;
    dstRect2D.extent.height = upscaleHeight;
    
    XEG_SpatialUpscaleCreateInfo createInfo = {};
    createInfo.format = VK_FORMAT_R8G8B8A8_UNORM;
    createInfo.sharpness = 0.3f;
    createInfo.outputSize = dstRect2D.extent;
    createInfo.inputRegion = srcRect2D;
    createInfo.outputRegion = dstRect2D;
    createInfo.inputSize = srcRect2D.extent;
    
    VkResult result = HMS_XEG_CreateSpatialUpscale(device, &createInfo, &xegSpatialUpscale);
    
    if (result != VK_SUCCESS) {
        return VK_NULL_HANDLE;
    }
    
    return xegSpatialUpscale;
}
```

> **VkDevice 有效性(关键)**: `HMS_XEG_CreateSpatialUpscale` 的 `device` 必须是已通过 `vkCreateDevice` 创建的有效 `VkDevice`,传入 `VK_NULL_HANDLE` 会创建失败并返回错误码。`XEG_SpatialUpscaleCreateInfo` 各字段建议按名称赋值(如示例),其结构体定义顺序为 `{inputSize, inputRegion, outputSize, outputRegion, format, sharpness}`,使用聚合初始化时需注意顺序。`inputSize`/`outputSize` 必须与输入/输出 `VkImageView` 的图像尺寸一致。

#### 步骤3: 执行超分渲染

```cpp
void performUpscale(VkCommandBuffer cmdBuff, XEG_SpatialUpscale xegSpatialUpscale,
                    VkImageView inputImageView, VkImageView outputImageView) {
    XEG_SpatialUpscaleDescription description = {};
    description.inputImage = inputImageView;
    description.outputImage = outputImageView;
    
    HMS_XEG_CmdRenderSpatialUpscale(cmdBuff, xegSpatialUpscale, &description);
}
```

#### 步骤4: 销毁超分实例

```cpp
void cleanupUpscaleInstance(XEG_SpatialUpscale xegSpatialUpscale) {
    if (xegSpatialUpscale != VK_NULL_HANDLE) {
        HMS_XEG_DestroySpatialUpscale(xegSpatialUpscale);
    }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| VK_ERROR_OUT_OF_HOST_MEMORY | 主机内存不足 | 检查系统内存使用,释放不必要的资源 |
| VK_ERROR_OUT_OF_DEVICE_MEMORY | 设备内存不足 | 减少纹理分辨率或超分倍率 |
| VK_ERROR_INITIALIZATION_FAILED | 初始化失败 | 检查Vulkan设备状态和参数有效性 |
| VK_ERROR_EXTENSION_NOT_PRESENT | 扩展特性不存在 | 使用前查询扩展支持,不支持时降级处理 |
| VK_INVALID_HANDLE | 无效句柄 | 确保超分实例已成功创建 |
| GL_INVALID_OPERATION | OpenGL操作无效 | 检查纹理状态和FBO绑定 |
| GL_INVALID_VALUE | OpenGL参数值无效 | 检查锐化度和裁剪区域参数范围 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt (OpenGL ES)**:
```cmake
find_library(xengine-lib xengine)
find_library(EGL-lib EGL)
find_library(GLES-lib GLESv3)

target_link_libraries(nativerender PUBLIC
    ${EGL-lib} ${GLES-lib} ${xengine-lib})
```

**CMakeLists.txt (Vulkan)**:
```cmake
find_library(xengine-lib xengine)
find_library(Vulkan-lib vulkan)

target_link_libraries(nativerender PUBLIC
    ${Vulkan-lib} ${xengine-lib})
```

> **HMS sysroot 说明(实测)**: XEngine 头文件与 `libxengine.so` 位于 **HMS sysroot**(`sdk/default/hms/native/sysroot/usr/include/xengine/` 与 `.../usr/lib/aarch64-linux-ohos/libxengine.so`),而非 openharmony NDK sysroot(`sdk/default/openharmony/native/...`)。`EGL`、`GLESv3`、`vulkan` 头文件/库则在 openharmony NDK sysroot 中。**DevEco Studio 的 hvigor 构建会自动将 HMS sysroot 加入搜索路径**,因此上面的 `find_library(xengine-lib xengine)` 与 `#include <xengine/...>` 无需手动添加 include/link 路径即可解析成功(`libxengine.so` 出现在最终产物的 NEEDED 列表)。

> **模块构建配置(必需)**: 使用 Native(C++)模块时,需在 `entry/build-profile.json5` 的 `buildOption.externalNativeOptions` 中声明 CMake 路径与编译选项,否则 hvigor 不会编译 C++ 代码:
> ```json5
> "externalNativeOptions": {
>   "path": "./src/main/cpp/CMakeLists.txt",
>   "arguments": "",
>   "cppFlags": "-std=c++17 -fno-exceptions -fno-rtti",
>   "cFlags": ""
> }
> ```

### 环境要求
- **HarmonyOS SDK**: 5.0.0(12)或更高版本(`compatibleSdkVersion` 需 ≥ 12,XEngine 接口标注 `__availability__(ohos, introduced=12.0.0)`,低于此版本编译期会报可用性错误)
- **NDK**: HMS sysroot 提供 `libxengine.so` 与 `xengine/*.h`;openharmony NDK sysroot 提供 `EGL`、`GLESv3`、`vulkan`
- **设备支持**: 需支持 SystemCapability.Graphic.XEngine 系统能力
- **工程路径长度**: Native C++ 构建会在 `entry/.cxx/<product>/<target>/<build-mode>/<abi>/...` 下生成深层中间产物。Windows 默认路径上限为 260 字符,工程根目录路径过长会导致 CMake/Ninja 报 `The object file directory has N characters. The maximum full path to an object file is 250 characters` 或 `The system cannot find the path specified`。建议工程根目录路径控制在 80 字符以内。

### 常见编译问题

**问题1: 头文件找不到**
```
fatal error: xengine/xeg_gles_extension.h: No such file or directory
```
**解决方法**: 确认使用 DevEco Studio 自带 hvigor 构建(会自动包含 HMS sysroot)。若在非 DevEco 环境编译,需手动将 `sdk/default/hms/native/sysroot/usr/include` 加入 include 路径。

**问题2: 库链接失败**
```
undefined reference to `HMS_XEG_GetString'
```
**解决方法**: 在 CMakeLists.txt 中通过 `find_library(xengine-lib xengine)` 并 `target_link_libraries(... ${xengine-lib})` 链接 `libxengine.so`(位于 HMS sysroot 的 `usr/lib/<abi>/` 下,hvigor 自动搜索)。

**问题3: Vulkan扩展查询失败**
```
VK_INCOMPLETE returned from HMS_XEG_EnumerateDeviceExtensionProperties
```
**解决方法**: 增加propertyCount或使用两次调用法(先查数量再查详情)

**问题4: 运行时扩展不支持**
```
Extension XEG_spatial_upscale not found
```
**解决方法**: 添加扩展查询逻辑,不支持时使用降级方案

**问题5: Native 构建路径过长(Windows)**
```
The object file directory has N characters. The maximum full path to an object file is 250 characters
ninja: error: build.ninja: ... loading 'CMakeFiles/rules.ninja': The system cannot find the path specified.
```
**解决方法**: 缩短工程根目录路径(将工程移动到如 `D:\xx` 这类短路径),避免在深层目录或含长名称的目录下创建 Native 工程;不要依赖 junction/符号链接(hvigor 会解析为真实长路径)。

**问题6: C++ 代码未被编译**
**原因**: `entry/build-profile.json5` 未配置 `externalNativeOptions`,或 `path` 指向的 CMakeLists.txt 路径错误。
**解决方法**: 按“模块构建配置”小节在 `buildOption.externalNativeOptions` 中正确声明 CMake 路径与 `cppFlags`。

## 常见问题与解决方法

### Q1: 如何确定最佳的超分倍率?
**原因**: 超分倍率影响画质和性能
**解决方法**:
- 建议使用[1.2, 1.5]范围
- 从1.2开始测试,逐步调整
- 观察画质变化和性能开销
- 根据设备性能调整倍率

### Q2: 锐化度参数设置不当导致画面问题?
**原因**: 锐化度过高导致噪点,过低导致模糊
**解决方法**:
- 使用建议值0.3f作为起点
- 根据画面风格调整(动漫风格用较低值,写实风格用较高值)
- 观察不同场景的锐化效果
- 避免>1.0的极端值

### Q3: 超分后出现黑屏或画面异常?
**原因**: 纹理未正确创建或参数配置错误
**解决方法**:
- 检查输入纹理是否已创建并绑定
- 确认FBO配置正确(OpenGL ES)
- 验证Vulkan ImageView是否有效
- 检查裁剪区域参数是否在纹理范围内

### Q4: Vulkan超分实例创建失败?
**原因**: 参数配置错误或设备内存不足
**解决方法**:
- 检查VkDevice是否有效
- 验证XEG_SpatialUpscaleCreateInfo参数合理性
- 减小超分分辨率降低内存需求
- 使用错误码判断具体原因

### Q5: 如何处理设备不支持超分的情况?
**原因**: 设备硬件或系统版本限制
**解决方法**:
- 使用HMS_XEG_GetString或HMS_XEG_EnumerateDeviceExtensionProperties查询支持
- 检测不支持时跳过超分调用
- 实现降级渲染方案(如glBlitFramebuffer)
- 提示用户设备限制

### Q6: 性能开销过大导致帧率下降?
**原因**: 超分倍率过高或每帧多次调用
**解决方法**:
- 降低超分倍率至合理范围
- 确保每帧只调用一次渲染接口
- 优化渲染管线减少GPU负载
- 考虑仅在关键场景使用超分

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "upscale_mode": "OpenGL ES" | "Vulkan",
  "input_resolution": "800x600",
  "output_resolution": "1200x900",
  "upscale_ratio": 1.5,
  "sharpness": 0.3,
  "extension_supported": true,
  "apiUsed": [
    "HMS_XEG_GetString",
    "HMS_XEG_SpatialUpscaleParameter",
    "HMS_XEG_RenderSpatialUpscale"
  ]
}
```

## 参考文档

- [空域GPU超分开发指南](references/xengine-kit-gpu-spatial-upscaling.md)
- [XEngine API参考说明](references/xengine-kit-xengine.md)

## 完整示例代码

- [OpenGL ES完整示例](assets/example_gles.cpp)
- [Vulkan完整示例](assets/example_vulkan.cpp)
- [CMake配置示例](assets/cmake_example.txt)
