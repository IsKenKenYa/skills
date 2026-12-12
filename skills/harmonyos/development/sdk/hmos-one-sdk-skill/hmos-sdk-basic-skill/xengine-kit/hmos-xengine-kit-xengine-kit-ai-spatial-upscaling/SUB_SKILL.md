---
name: hmos-xengine-kit-xengine-kit-ai-spatial-upscaling
description: 实现基于单帧图像的空域AI超分，支持OpenGL ES和Vulkan协议，推荐超分倍率1.0-1.5倍，适用于游戏画质增强、视频渲染优化场景
---

# 空域AI超分技能

## 功能描述

本技能提供XEngine Kit空域AI超分能力的完整实现方案，基于单帧图像使用AI推理生成滤波参数进行超采样，通过GPU、NPU协同工作，实现比空域GPU超分更好的画质。支持OpenGL ES和Vulkan两种图形API协议，推荐超分倍率在1.5倍以下时使用。

**核心特性**：
- AI推理增强画质，优于传统GPU超分
- 支持OpenGL ES和Vulkan双协议
- GPU、NPU协同处理
- 支持Phone、Tablet、PC/2in1、TV设备
- API版本：5.0.0(12)起支持，26.0.0新增Vulkan协议

## 使用场景

### 触发词
- "空域AI超分" - 使用AI推理的单帧图像超分辨率处理
- "XEngine AI超分" - XEngine Kit的AI超分能力
- "单帧超分辨率" - 基于单帧图像的超分处理
- "游戏画质增强" - 游戏渲染画面的超分增强
- "视频渲染优化" - 视频播放画面的超分处理
- "OpenGL ES超分" - 使用OpenGL ES协议的AI超分
- "Vulkan超分" - 使用Vulkan协议的AI超分

### 能做
- 实现基于AI推理的单帧图像超分处理
- 支持OpenGL ES和Vulkan两种图形API
- 可查询设备是否支持空域AI超分特性
- 可配置超分参数（锐化度、裁剪窗口等）
- 可创建输入纹理并关联OH_NativeBuffer
- 可执行超分渲染命令并输出到帧缓冲
- 可创建和销毁超分实例（Vulkan）
- 支持1.0-1.5倍超分倍率，获得更优画质

### 绝不做
- 不支持超过1.5倍的超分倍率（推荐范围）
- 不处理实时视频流的连续超分（建议使用时域AI超分）
- 不替代空域GPU超分（超过1.5倍推荐使用GPU超分）
- 不在设备不支持时强制启用超分特性
- 不处理非OH_NativeBuffer关联的纹理（OpenGL ES）
- 不支持未查询扩展特性的直接调用

### 补充
- 需要先查询XEG_NEURAL_UPSCALE_EXTENSION_NAME扩展特性是否支持
- OpenGL ES需要关联OH_NativeBuffer创建输入纹理
- Vulkan需要创建和销毁XEG_NeuralUpscale实例
- 超分锐化度参数建议范围[0, 1]，默认0.3-0.5
- 需配置SystemCapability.Graphic.XEngine系统能力
- 从26.0.0版本开始支持Vulkan协议

## 调用规范和规则

### 输入约束
- 输入纹理格式：RGBA_8888
- 输入纹理尺寸：用户自定义，需创建对应的OH_NativeBuffer
- 输入纹理宽度有效范围：[448, 1728]（来自 `xeg_gles_neural_upscale.h` 头文件约束），超出该范围 AI 推理结果可能不正确
- 超分倍率：推荐[1.0, 1.5]，最大不超过1.5倍
- 锐化度参数：[0, 1]，建议0.3-0.5（未设置时默认0.2）
- 裁剪窗口：需指定输入纹理采样区域，格式为[x, y, width, height]
- OH_NativeBuffer使用标志：NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_READ_OFTEN | NATIVEBUFFER_USAGE_HW_TEXTURE | NATIVEBUFFER_USAGE_HW_RENDER | NATIVEBUFFER_USAGE_ALIGNMENT_512

### 执行约束
- 必须先查询扩展特性是否支持
- OpenGL ES：每帧调用超分渲染命令
- Vulkan：需先创建超分实例，每帧下发渲染命令
- 最大纹理尺寸：受设备GPU限制
- 内存占用：需创建OH_NativeBuffer和纹理对象
- API调用顺序：查询扩展 -> 创建资源 -> 配置参数 -> 执行超分

### 内容约束
- 禁止在未查询扩展特性时调用超分接口
- 禁止使用未关联OH_NativeBuffer的纹理（OpenGL ES）
- 禁止超分倍率超过推荐范围1.5倍
- 禁止锐化度参数超出[0, 1]范围
- 禁止跳过初始化步骤直接执行超分
- 禁止使用高危函数：不使用eval、exec、system等

### 降级约束
- 设备不支持：提示用户并退出，或使用空域GPU超分替代
- 扩展特性未启用：提示用户查询扩展特性或降级使用GPU超分
- 纹理创建失败：检查内存和参数，提示用户并释放资源
- 超分渲染失败：检查纹理绑定和参数配置，记录日志并降级
- Vulkan实例创建失败：检查参数合法性，记录错误码并退出

## 调用流程和步骤

### OpenGL ES流程

#### 步骤1：查询扩展特性支持

**判定条件**：进入游戏初始化场景时，必须查询扩展特性

```cpp
// 查询XEngine支持的GLES扩展信息
const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
if (!extensions) {
    // 异常处理：查询失败，记录日志并退出
    return false;
}

// 检查是否支持空域AI超分扩展
if (!strstr(extensions, XEG_NEURAL_UPSCALE_EXTENSION_NAME)) {
    // 降级处理：不支持空域AI超分，提示用户或使用GPU超分替代
    return false;
}
```

#### 步骤2：创建输入纹理和OH_NativeBuffer

**前置校验**：
1. 确认已获取EGL函数指针
2. 确认设备支持RGBA_8888格式
3. 确认渲染宽高和显示宽高参数合法

```cpp
// 用户自定义渲染和显示宽高参数（示例：800x600超分到1200x900）
uint32_t renderWidth = 800;
uint32_t renderHeight = 600;
uint32_t displayWidth = 1200;
uint32_t displayHeight = 900;

// 获取EGL函数指针
PFNEGLCREATEIMAGEKHRPROC fp_eglCreateImageKHR = 
    reinterpret_cast<PFNEGLCREATEIMAGEKHRPROC>(eglGetProcAddress("eglCreateImageKHR"));
PFNEGLDESTROYIMAGEKHRPROC fp_eglDestroyImageKHR = 
    reinterpret_cast<PFNEGLDESTROYIMAGEKHRPROC>(eglGetProcAddress("eglDestroyImageKHR"));
PFNGLEGLIMAGETARGETTEXTURE2DOESPROC fp_glEGLImageTargetTexture2DOES = 
    reinterpret_cast<PFNGLEGLIMAGETARGETTEXTURE2DOESPROC>(eglGetProcAddress("glEGLImageTargetTexture2DOES"));

if (!fp_eglCreateImageKHR || !fp_eglDestroyImageKHR || !fp_glEGLImageTargetTexture2DOES) {
    // 异常处理：函数指针获取失败
    return false;
}

// 创建OH_NativeBuffer配置
OH_NativeBuffer_Config config = {};
config.width = renderWidth;
config.height = renderHeight;
config.usage = NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_READ_OFTEN | 
               NATIVEBUFFER_USAGE_HW_TEXTURE | NATIVEBUFFER_USAGE_HW_RENDER | 
               NATIVEBUFFER_USAGE_ALIGNMENT_512;
config.format = NATIVEBUFFER_PIXEL_FMT_RGBA_8888;

// 分配OH_NativeBuffer
OH_NativeBuffer* bufferHandle = OH_NativeBuffer_Alloc(&config);
if (bufferHandle == nullptr) {
    // 异常处理：创建失败，记录日志
    return false;
}

// 创建NativeWindowBuffer和EGLImage
OHNativeWindowBuffer *nativeWindowBuffer = 
    OH_NativeWindow_CreateNativeWindowBufferFromNativeBuffer(bufferHandle);
EGLImageKHR eglImage = fp_eglCreateImageKHR(
    eglGetCurrentDisplay(), EGL_NO_CONTEXT, EGL_NATIVE_BUFFER_OHOS, 
    static_cast<EGLClientBuffer>(nativeWindowBuffer), nullptr);

if (eglImage == EGL_NO_IMAGE_KHR) {
    // 异常处理：EGLImage创建失败，释放资源
    OH_NativeWindow_DestroyNativeWindowBuffer(nativeWindowBuffer);
    OH_NativeBuffer_Unreference(bufferHandle);
    return false;
}

// 创建超分输入纹理
GLuint textureID;
glGenTextures(1, &textureID);
glBindTexture(GL_TEXTURE_2D, textureID);
glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

// 关联超分输入纹理和eglImage
fp_glEGLImageTargetTexture2DOES(GL_TEXTURE_2D, eglImage);
```

#### 步骤3：创建帧缓冲并在输入纹理上渲染

**判定条件**：需要创建FBO用于渲染到输入纹理

```cpp
GLuint fboID = 0;
glGenFramebuffers(1, &fboID);
glBindFramebuffer(GL_FRAMEBUFFER, fboID);
glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, textureID, 0);

GLenum framebufferStatus = glCheckFramebufferStatus(GL_FRAMEBUFFER);
if (framebufferStatus != GL_FRAMEBUFFER_COMPLETE) {
    // 异常处理：FBO创建失败，释放资源
    glDeleteFramebuffers(1, &fboID);
    glDeleteTextures(1, &textureID);
    fp_eglDestroyImageKHR(eglGetCurrentDisplay(), eglImage);
    OH_NativeWindow_DestroyNativeWindowBuffer(nativeWindowBuffer);
    OH_NativeBuffer_Unreference(bufferHandle);
    return false;
}

// 设置视口为渲染宽高
glViewport(0, 0, renderWidth, renderHeight);

// 在此处执行游戏渲染逻辑，渲染到输入纹理
// 用户自定义渲染代码...

// 渲染完成后，解绑FBO
glBindFramebuffer(GL_FRAMEBUFFER, 0);
```

#### 步骤4：配置超分参数

**参数准备**：
1. 锐化度参数：建议0.3
2. 裁剪窗口参数：指定输入纹理采样区域
3. OH_NativeBuffer句柄：关联输入纹理

```cpp
// 设置锐化度参数（用户自定义，示例值0.3）
float sharpness = 0.3f;
HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SHARPNESS, &sharpness);

// 设置裁剪窗口参数（示例：整个输入纹理）
GLuint inputScissor[4] = {0, 0, renderWidth, renderHeight};
HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SCISSOR, inputScissor);

// 设置超分输入纹理对应的OH_NativeBuffer句柄
HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_INPUT_HANDLE, bufferHandle);
```

#### 步骤5：执行空域AI超分渲染

**执行条件**：输入纹理已渲染完成，参数已配置

```cpp
// 绑定绘制超分结果的帧缓冲（使用默认帧缓冲或用户自定义帧缓冲）
glBindFramebuffer(GL_FRAMEBUFFER, 0);
glViewport(0, 0, displayWidth, displayHeight);

// 执行空域AI超分渲染命令
HMS_XEG_RenderNeuralUpscale(textureID);

// 超分结果已写入当前绑定的帧缓冲
// 可继续渲染UI等后续流程
```

#### 步骤6：销毁资源

**终止条件**：游戏退出或不需要超分时

```cpp
// 销毁帧缓冲
glDeleteFramebuffers(1, &fboID);

// 销毁纹理
glDeleteTextures(1, &textureID);

// 销毁EGLImage
if (eglImage != nullptr) {
    fp_eglDestroyImageKHR(eglGetCurrentDisplay(), eglImage);
}

// 销毁NativeWindowBuffer
if (nativeWindowBuffer != nullptr) {
    OH_NativeWindow_DestroyNativeWindowBuffer(nativeWindowBuffer);
}

// 释放OH_NativeBuffer
if (bufferHandle != nullptr) {
    OH_NativeBuffer_Unreference(bufferHandle);
}
```

### Vulkan流程

#### 步骤1：查询扩展特性支持

**判定条件**：初始化Vulkan设备时，必须查询扩展特性

```cpp
// Vulkan物理设备（用户需进行初始化）
VkPhysicalDevice physicalDevice;

// 查询XEngine支持的Vulkan扩展列表
std::vector<std::string> supportedExtensions;
uint32_t pPropertyCount;

// 第一次调用获取扩展数量
VkResult result = HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount, nullptr);
if (result != VK_SUCCESS || pPropertyCount == 0) {
    // 异常处理：查询失败或无扩展支持
    return false;
}

// 第二次调用获取扩展详情
std::vector<XEG_ExtensionProperties> pProperties(pPropertyCount);
result = HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount, &pProperties.front());
if (result == VK_SUCCESS) {
    for (auto ext : pProperties) {
        supportedExtensions.push_back(ext.extensionName);
    }
}

// 查询是否支持空域AI超分扩展
if (std::find(supportedExtensions.begin(), supportedExtensions.end(), 
              XEG_NEURAL_UPSCALE_EXTENSION_NAME) == supportedExtensions.end()) {
    // 降级处理：不支持空域AI超分，提示用户
    return false;
}
```

#### 步骤2：创建超分实例

**前置校验**：
1. 确认Vulkan逻辑设备已初始化
2. 确认渲染和超分宽高参数合法
3. 确认输入输出区域参数配置正确

```cpp
// 声明超分实例句柄
XEG_NeuralUpscale xegNeuralUpscale;

// 用户自定义渲染和超分宽高（示例：800x600超分到1200x900）
uint32_t m_renderWidth = 800;
uint32_t m_renderHeight = 600;
uint32_t m_upscaleWidth = 1200;
uint32_t m_upscaleHeight = 900;

// Vulkan逻辑设备（用户需进行初始化）
VkDevice device = VK_NULL_HANDLE;

// 配置输入纹理区域（示例：整个纹理）
VkRect2D srcRect2D;
srcRect2D.offset.x = 0;
srcRect2D.offset.y = 0;
srcRect2D.extent.width = m_renderWidth;
srcRect2D.extent.height = m_renderHeight;

// 配置输出纹理区域（示例：整个纹理）
VkRect2D dstRect2D;
dstRect2D.offset.x = 0;
dstRect2D.offset.y = 0;
dstRect2D.extent.width = m_upscaleWidth;
dstRect2D.extent.height = m_upscaleHeight;

// 创建超分实例参数
XEG_NeuralUpscaleCreateInfo createInfo;
createInfo.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_CREATE_INFO;
createInfo.pNext = nullptr;
createInfo.inputRegion = srcRect2D;
createInfo.outputRegion = dstRect2D;
createInfo.inputSize = srcRect2D.extent;
createInfo.outputSize = dstRect2D.extent;
createInfo.outputFormat = VK_FORMAT_R8G8B8A8_UNORM;

// 创建超分实例
VkResult result = HMS_XEG_CreateNeuralUpscale(device, &createInfo, &xegNeuralUpscale);
if (result != VK_SUCCESS) {
    // 异常处理：创建失败，记录错误码并退出
    return false;
}
```

#### 步骤3：执行超分渲染（每帧调用）

**执行条件**：待超分纹理已渲染完成

```cpp
// 用户创建的超分输入输出图像VkImageView（需提前初始化）
VkImageView inputImageView = VK_NULL_HANDLE;
VkImageView outputImageView = VK_NULL_HANDLE;

// Vulkan命令缓冲区（用户需进行初始化）
VkCommandBuffer cmdBuff = VK_NULL_HANDLE;

// 配置超分渲染参数
XEG_NeuralUpscaleDescription description;
description.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_DESCRIPTION;
description.pNext = nullptr;
description.inputImage = inputImageView;
description.outputImage = outputImageView;

// 设置锐化度参数（用户自定义，示例值0.5）
description.sharpness = 0.5f;

// 执行空域AI超分渲染命令
VkResult res = HMS_XEG_CmdRenderNeuralUpscale(cmdBuff, xegNeuralUpscale, &description);
if (res != VK_SUCCESS) {
    // 异常处理：超分渲染失败，记录错误码
    return false;
}

// 超分结果已写入outputImage，可继续渲染UI等后续流程
```

#### 步骤4：销毁超分实例

**终止条件**：游戏退出或不再需要超分时

```cpp
// 销毁超分实例
HMS_XEG_DestroyNeuralUpscale(xegNeuralUpscale);
```

## 错误码说明

### OpenGL ES错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| EGL_NO_IMAGE_KHR | EGLImage创建失败 | 检查EGL函数指针是否正确获取，检查OH_NativeBuffer参数配置 |
| GL_FRAMEBUFFER_INCOMPLETE | FBO创建不完整 | 检查纹理格式是否支持RGBA_8888，检查FBO绑定是否正确 |
| GL_INVALID_OPERATION | 无效的OpenGL操作 | 检查纹理是否已绑定，检查参数配置是否合法 |
| nullptr | OH_NativeBuffer创建失败 | 检查内存是否充足，检查usage和format参数配置 |

### Vulkan错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| VK_ERROR_OUT_OF_HOST_MEMORY | 主机内存不足 | 检查系统内存，释放不必要的资源 |
| VK_ERROR_OUT_OF_DEVICE_MEMORY | 设备内存不足 | 检查GPU内存，减少纹理尺寸或超分倍率 |
| VK_ERROR_INITIALIZATION_FAILED | 初始化失败 | 检查Vulkan设备和参数配置是否正确 |
| VK_ERROR_DEVICE_LOST | 设备丢失 | 检查GPU驱动状态，重新初始化Vulkan设备 |
| VK_ERROR_INVALID_EXTERNAL_HANDLE | 外部句柄无效 | 检查VkImageView是否正确创建和初始化 |

## 编译和修复问题

### 依赖声明

> **重要（实测）**：`libxengine.so` 和 `xengine/*.h` 头文件并不在标准 openharmony sysroot（`sdk/default/openharmony/native/sysroot`）中，而是位于 **HMS native sysroot**：`sdk/default/hms/native/sysroot`。CMakeLists.txt 必须显式追加该 sysroot 的 include / link 路径，否则 `find_library(xengine-lib xengine)` 会失败，`#include <xengine/...>` 也会找不到头文件。`OHOS_SDK_NATIVE` 由 OHOS 工具链指向 `openharmony/native`，因此 HMS sysroot 路径为 `${OHOS_SDK_NATIVE}/../../hms/native/sysroot`。

**OpenGL ES依赖**：
```cmake
# HMS sysroot：libxengine.so 与 xengine 头文件位于此，需显式追加
set(HMS_SYSROOT "${OHOS_SDK_NATIVE}/../../hms/native/sysroot")
include_directories(${HMS_SYSROOT}/usr/include)
link_directories(${HMS_SYSROOT}/usr/lib/${OHOS_TOOLCHAIN_NAME})  # aarch64-linux-ohos

find_library(native-buffer-lib native_buffer)
find_library(native-window-lib native_window)
# xengine 仅存在于 HMS sysroot，加 HINT 确保命中
find_library(xengine-lib xengine HINTS "${HMS_SYSROOT}/usr/lib/${OHOS_TOOLCHAIN_NAME}")
find_library(EGL-lib EGL)
find_library(GLES-lib GLESv3)
find_library(hilog-lib hilog_ndk.z)
find_library(ace-lib ace_ndk.z)
find_library(napi-lib ace_napi.z)

add_library(neuralupscale SHARED
    napi_init.cpp
    xengine_neural_upscale.cpp
    xcomponent_render.cpp
)

target_link_libraries(neuralupscale PUBLIC
    ${EGL-lib} ${GLES-lib} ${xengine-lib}
    ${native-window-lib} ${native-buffer-lib}
    ${hilog-lib} ${ace-lib} ${napi-lib})
```

**Vulkan依赖**：
```cmake
find_library(hilog-lib hilog_ndk.z)
find_library(libace-lib ace_ndk.z)
find_library(libnapi-lib ace_napi.z)
find_library(libuv-lib uv)
find_library(xengine-lib xengine)

add_library(libassimp SHARED IMPORTED)
set_target_properties(libassimp PROPERTIES
    IMPORTED_LOCATION ${CMAKE_CURRENT_SOURCE_DIR}/libs/arm64-v8a/libassimp.so)

target_link_libraries(nativerender PUBLIC
    ${hilog-lib} ${libace-lib} ${libnapi-lib} ${libuv-lib} 
    libnative_window.so libc++.a libktx librawfile.z.so 
    libassimp ${xengine-lib})
```

### 头文件引用

> **重要（实测）**：真实的 `xeg_gles_neural_upscale.h` 内部 `#include <GLES3/gl3.h>`，因此工程应使用 `<GLES3/gl3.h>` 而非 `<GLES2/gl2.h>`，否则会与 xengine 头文件产生 include 冲突。`glEGLImageTargetTexture2DOES` 的函数指针类型 `PFNGLEGLIMAGETARGETTEXTURE2DOESPROC` 定义在 `<GLES2/gl2ext.h>`（OES 扩展），需一并引入。`EGL_NATIVE_BUFFER_OHOS`（0x34E1）与 `PFNEGLCREATEIMAGEKHRPROC` 定义在 `<EGL/eglext.h>`。`hilog` 宏 `OH_LOG_INFO(LOG_APP, ...)` 需在使用前 `#define LOG_DOMAIN` 与 `#define LOG_TAG` 再 `#include <hilog/log.h>`。

**OpenGL ES头文件**：
```cpp
#include <cstring>
#include <cstdlib>
#include <cstdint>
#include <EGL/egl.h>
#include <EGL/eglext.h>          // PFNEGLCREATEIMAGEKHRPROC, EGL_NATIVE_BUFFER_OHOS
#include <GLES3/gl3.h>           // xeg_gles_neural_upscale.h 内部需要
#include <GLES2/gl2ext.h>        // PFNGLEGLIMAGETARGETTEXTURE2DOESPROC (OES)
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_neural_upscale.h>
#include <native_buffer/native_buffer.h>
#include <native_window/external_window.h>
#include <ace/xcomponent/native_interface_xcomponent.h>  // XComponent 回调
```

**Vulkan头文件**：
```cpp
#include <string>
#include <vector>
#include <algorithm>
#include <xengine/xeg_vulkan_extension.h>
#include <xengine/xeg_vulkan_neural_upscale.h>
```

### 环境要求
- HarmonyOS API版本：5.0.0(12)及以上
- 设备类型：Phone、Tablet、PC/2in1、TV
- SystemCapability：SystemCapability.Graphic.XEngine
- NDK版本：支持libxengine.so
- **SDK路径**：`libxengine.so` 与 `xengine/*.h` 头文件位于 `<sdk>/default/hms/native/sysroot`（HMS native sysroot），不在标准 openharmony sysroot；CMake 需显式追加该路径（见“依赖声明”）

### 常见编译问题

**问题1：找不到xengine库**
```
ninja: error: 'libxengine.so', ... and argument unused ... 或 find_library 返回 NOTFOUND
```
**解决方法（实测）**：`libxengine.so` 不在 openharmony sysroot，而在 **HMS native sysroot**。在 CMakeLists.txt 中显式追加 `set(HMS_SYSROOT "${OHOS_SDK_NATIVE}/../../hms/native/sysroot")`，并 `link_directories(${HMS_SYSROOT}/usr/lib/${OHOS_TOOLCHAIN_NAME})` + `include_directories(${HMS_SYSROOT}/usr/include)`，对 xengine 的 `find_library` 加 `HINTS` 指向该路径。

**问题2：`static_cast from 'void *' to 'EGLNativeWindowType' (aka 'unsigned long') is not allowed`**
```cpp
auto nativeWindow = static_cast<EGLNativeWindowType>(window);  // 编译失败
```
**解决方法（实测）**：HarmonyOS 的 `EGLNativeWindowType` 为 `khronos_uintptr_t`（`unsigned long`），不能从 `void*` 直接 `static_cast`。须先转 `uintptr_t` 再转 `EGLNativeWindowType`：
```cpp
EGLNativeWindowType nativeWindow =
    reinterpret_cast<EGLNativeWindowType>(reinterpret_cast<uintptr_t>(window));
```

**问题3：`xeg_gles_neural_upscale.h` include 冲突（GLES2/GLES3）**
**解决方法（实测）**：该头文件内部 `#include <GLES3/gl3.h>`，工程统一使用 `<GLES3/gl3.h>`；OES 扩展 `PFNGLEGLIMAGETARGETTEXTURE2DOESPROC` 在 `<GLES2/gl2ext.h>`，需同时引入。

**问题4：XComponent 加载 .so 后未触发 OnSurfaceCreated（NAPI 模块未注册）**
**解决方法（实测）**：仅有 `NapiInit` 函数不够，还需用 `napi_module_register` 注册模块，`nm_modname` 取库名去掉 `lib` 前缀（`neuralupscale`），并通过 `__attribute__((constructor))` 在加载时自动注册：
```cpp
static napi_module g_module = {
    .nm_version = 1, .nm_flags = 0, .nm_filename = nullptr,
    .nm_register_func = NapiInit, .nm_modname = "neuralupscale",
    .nm_priv = nullptr, .reserved = {0},
};
extern "C" __attribute__((constructor)) void RegisterModule(void) {
    napi_module_register(&g_module);
}
```

**问题5：ArkTS `import { ... } from 'libneuralupscale'` 解析失败（`hvigor_ignore_...` OhmUrl）**
```
Failed to resolve OhmUrl for "hvigor_ignore_..._Index.d.ts"
```
**解决方法（实测）**：在 `useNormalizedOHMUrl: true` 的工程中，对仅含 `.d.ts` 的 `file:` 依赖（native NAPI 类型声明）hvigor 会生成 `hvigor_ignore_` 内部名，导致 OhmUrl 无法解析。**推荐方案**：不通过 ArkTS `import` 直接调用 NAPI 函数，而是借助 XComponent 的 `libraryname: 'neuralupscale'` 加载 .so，由 Native 侧的 `OH_NativeXComponent_Callback`（OnSurfaceCreated / DispatchTouchEvent）驱动超分渲染与交互，规避模块解析问题。

**问题6：EGL函数指针获取失败**
```
fp_eglCreateImageKHR is nullptr
```
**解决方法**：检查EGL库是否正确链接，确保使用eglGetProcAddress动态获取函数指针

**问题7：OH_NativeBuffer创建失败**
```
OH_NativeBuffer_Alloc returns nullptr
```
**解决方法**：检查usage参数配置是否合法，确保设备支持RGBA_8888格式和512字节对齐；同时输入纹理宽度有效范围为 [448, 1728]（来自头文件约束），超出可能导致 AI 推理结果不正确。

**问题8：Vulkan扩展查询失败**
```
VK_ERROR_INITIALIZATION_FAILED
```
**解决方法**：检查VkPhysicalDevice是否正确初始化，确保Vulkan设备支持XEngine扩展

## 常见问题与解决方法

### Q1：设备不支持空域AI超分扩展特性
**原因**：设备GPU不支持XEG_NEURAL_UPSCALE_EXTENSION_NAME扩展或API版本过低
**解决方法**：
- 查询设备API版本是否达到5.0.0(12)
- 使用HMS_XEG_GetString或HMS_XEG_EnumerateDeviceExtensionProperties查询扩展特性
- 如果不支持，降级使用空域GPU超分或提示用户升级设备

### Q2：超分画质不如预期
**原因**：锐化度参数配置不当或超分倍率超出推荐范围
**解决方法**：
- 调整锐化度参数，建议范围[0.3, 0.5]
- 确认超分倍率在1.0-1.5倍范围内
- 检查输入纹理质量是否足够
- 考虑使用时域AI超分替代（支持1.25-2.0倍）

### Q3：内存不足导致创建失败
**原因**：OH_NativeBuffer或纹理对象占用大量内存
**解决方法**：
- 减少纹理尺寸或超分倍率
- 检查设备内存和GPU内存状态
- 及时释放不需要的资源（FBO、纹理、EGLImage等）
- 使用内存监控工具排查内存泄漏

### Q4：Vulkan超分实例创建失败
**原因**：参数配置错误或设备不支持指定格式
**解决方法**：
- 检查VkDevice是否正确初始化
- 确认inputSize和outputSize参数合法
- 检查outputFormat是否支持VK_FORMAT_R8G8B8A8_UNORM
- 记录错误码并根据错误类型处理

### Q5：超分渲染性能不足
**原因**：每帧超分耗时较长或资源未优化
**解决方法**：
- 减少超分倍率，降低计算量
- 检查GPU和NPU协同是否正常
- 优化纹理尺寸和裁剪窗口参数
- 使用性能分析工具定位瓶颈

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "upscaleRatio": "1.5",
  "inputResolution": "800x600",
  "outputResolution": "1200x900",
  "apiUsed": [
    "HMS_XEG_GetString",
    "HMS_XEG_NeuralUpscaleParameter",
    "HMS_XEG_RenderNeuralUpscale",
    "OH_NativeBuffer_Alloc",
    "OH_NativeWindow_CreateNativeWindowBufferFromNativeBuffer"
  ],
  "protocol": "OpenGL ES",
  "sharpness": "0.3",
  "deviceSupported": true,
  "extensionEnabled": true
}
```

## 参考文档

- [API开发指南](references/xengine-kit-ai-spatial-upscaling.md)
- [API参考说明](references/xengine-kit-xengine.md)
- [XEngine Kit概述](references/xengine-kit-xengine.md)

## 完整示例代码

- [OpenGL ES示例](assets/example_gles.cpp)
- [Vulkan示例](assets/example_vulkan.cpp)
- [CMake配置示例](assets/cmake_config.txt)
