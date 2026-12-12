---
name: hmos-xengine-kit-xengine-kit-ai-temporal-upscaling
description: 实现时域AI超分能力，利用相机抖动获取不同位置采样信息，融合时域实现超采样率和超分辨率功能，超分倍率[1.25, 2.0]，适用于游戏渲染、图形增强场景
---

# 时域AI超分技能

## 功能描述

XEngine Kit提供时域AI超分能力，利用相机的抖动获取不同位置的采样信息，融合时域实现超采样率和超分辨率功能，并利用神经网络达到抗锯齿效果。支持OpenGL ES和Vulkan两种图形API，推荐超分倍率为[1.25, 2.0]。从6.0.0(20)版本开始，新增支持OpenGL ES协议。

**核心特性**:
- 利用时域信息实现高质量超分辨率
- 支持神经网络抗锯齿
- 支持OpenGL ES和Vulkan图形API
- 推荐超分倍率[1.25, 2.0]
- 支持多种设备类型（Phone/Tablet/PC/2in1/TV）

**系统能力**: SystemCapability.Graphic.XEngine

**起始版本**: 5.0.0(12)

## 使用场景

### 触发词
- "时域AI超分"
- "temporal upscale"
- "游戏超分辨率"
- "渲染质量增强"
- "XEngine超分"
- "GPU加速渲染"

### 能做
- 实现基于时域信息的AI超分辨率渲染
- 通过相机抖动获取高质量采样信息
- 利用神经网络实现抗锯齿效果
- 支持1.25x到2.0x的超分倍率
- 集成到OpenGL ES和Vulkan渲染管线
- 提升游戏和图形应用渲染质量

### 绝不做
- 不支持超过2.0x的超分倍率
- 不处理实时视频流（需要逐帧处理）
- 不替代空域AI超分（时域和空域适用场景不同）
- 不支持非OpenGL ES/Vulkan的图形API
- 不处理静态图像超分（需要时域信息）

### 补充
- 支持设备类型：Phone（5.0.0+）, Tablet/PC/2in1（5.1.0+）, TV（5.1.1+）
- 需要设备支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME扩展特性
- 推荐使用Halton算法生成Jitter序列
- 需要准备depth、motion vector、dynamic mask等输入纹理

## 调用规范和规则

### 输入约束

**OpenGL ES接口参数约束**:
- 输入纹理尺寸: 最大2048 * 1024
- 输入纹理类型: GL_TEXTURE_2D, mipLevels=1
- 抖动周期数(JitterNum): [4, 16], 推荐8
- 超分倍率: [1.25, 2.0]
- 动态遮罩格式: GL_RED或兼容格式, R通道值[0.0, 0.2, 1.0]
- 稳定度参数(steadyLevel): [0.0, 1.0]

**Vulkan接口参数约束**:
- 输入尺寸: 用户自定义（示例800x600）
- 输出尺寸: 用户自定义（示例1200x900）
- 抖动周期数(JitterNum): [4, 16], 推荐8
- 输出格式: VK_FORMAT_R8G8B8A8_UNORM等
- 稳定度参数(steadyLevel): [0.0, 1.0]

### 执行约束

**性能约束**:
- 每帧必须调用渲染接口
- 最大渲染分辨率: 2048 * 1024（OpenGL ES）
- 需要在渲染完成待超分纹理后立即调用
- 建议在历史帧未使用超分时设置resetHistory=true

**流程约束**:
- 必须先查询扩展特性支持
- 必须在支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME时才能使用
- OpenGL ES需要先设置参数再渲染
- Vulkan需要先创建实例再渲染

### 内容约束

**禁止操作**:
- 不使用超出推荐倍率的超分（会导致质量下降）
- 不在查询失败后强制使用超分接口
- 不使用错误的纹理格式（会导致渲染失败）
- 不使用错误的Jitter序列（会影响超分质量）

**数据约束**:
- 运动矢量必须正确计算（NDC坐标差值）
- 动态遮罩必须正确标记物体类型
- Jitter序列必须使用低差异序列（如Halton）

### 降级约束

**扩展不支持降级**:
- 检测到不支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME时，提示用户设备不支持
- 提供空域GPU超分作为备选方案
- 建议用户降低渲染分辨率以提升性能

**参数错误降级**:
- 纹理尺寸超出限制时，建议调整输入尺寸
- Jitter序列错误时，使用默认Halton序列
- 稳定度参数超出范围时，使用默认0.5

**渲染失败降级**:
- 捕获VkResult错误码，提供错误提示
- 建议检查纹理格式和参数设置
- 提供降级渲染方案（不使用超分）

## 调用流程和步骤

### OpenGL ES集成流程

#### 步骤1：准备阶段 - 查询扩展特性

**前置校验**:
1. 检查设备是否支持SystemCapability.Graphic.XEngine系统能力
2. 确认图形API为OpenGL ES
3. 准备查询接口调用环境

**参数准备**:
```cpp
// 头文件引用
#include <cstring>
#include <cstdlib>
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_temporal_upscale.h>
```

**查询扩展特性**:
```cpp
// 查询XEngine支持的GLES扩展信息
const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
if (!extensions) {
    // 查询失败处理
    return false;
}

// 检查是否支持时域AI超分
if (!strstr(extensions, XEG_TEMPORAL_UPSCALE_EXTENSION_NAME)) {
    // 设备不支持时域AI超分特性
    return false;
}

// 设备支持，可以继续集成
return true;
```

#### 步骤2：设置超分参数

**参数设置示例**:
```cpp
// 设置渲染分辨率（低分辨率）
uint32_t m_lowResWidth = 800;
uint32_t m_lowResHeight = 600;

// 设置抖动周期数
GLuint jitterNum = 8;

// 设置输入尺寸
GLsizei inputSize[2] = {static_cast<GLsizei>(m_lowResWidth), static_cast<GLsizei>(m_lowResHeight)};
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_INPUT_SIZE, inputSize);

// 设置抖动周期数
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_JITTER_NUM, &jitterNum);

// 设置深度反转标志
GLboolean isDepthReversed = GL_FALSE;
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_DEPTH_REVERSED, &isDepthReversed);

// 设置重置历史帧标志
GLboolean resetHistory = GL_TRUE;
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_RESET_HISTORY, &resetHistory);

// 设置稳定度参数
GLfloat steadyLevel = 0.5;
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_STEADY_LEVEL, &steadyLevel);
```

#### 步骤3：生成Jitter序列

**Halton算法实现**:
```cpp
// Halton序列生成函数
float GetHaltonSequence(uint32_t index, uint32_t base) {
    float result = 0.0;
    float fraction = 1.0 / base;
    while (index > 0) {
        result += fraction * (index % base);
        index /= base;
        fraction /= base;
    }
    return result;
}

// 当前帧计数
uint64_t frameNum = 0;
float jitterX = 0.0;
float jitterY = 0.0;

// 生成Jitter值（范围[-0.5, 0.5]）
jitterX = GetHaltonSequence((frameNum % jitterNum) + 1, 2) - 0.5;
jitterY = GetHaltonSequence((frameNum % jitterNum) + 1, 3) - 0.5;

// 转换到UV坐标系
jitterX = jitterX / m_lowResWidth;
jitterY = jitterY / m_lowResHeight;
```

#### 步骤4：调用时域AI超分渲染

**渲染命令调用**:
```cpp
// 每帧更新重置历史帧标志
resetHistory = (frameNum == 0) ? GL_TRUE : GL_FALSE;
HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_RESET_HISTORY, &resetHistory);

// 绑定超分输出FBO
glBindFramebuffer(GL_FRAMEBUFFER, m_upscaleFBO);
glViewport(0, 0, m_highResWidth, m_highResHeight);
glScissor(0, 0, m_highResWidth, m_highResHeight);

// 调用时域AI超分渲染接口
HMS_XEG_RenderTemporalUpscale(
    m_lowLightColorTexture,      // 输入纹理
    m_lowGboDepth,                // 深度纹理
    m_motionVectorTexture,        // 运动矢量纹理
    m_dynamicMaskTexture,         // 动态遮罩纹理
    -0.5 * jitterX,               // X方向抖动
    -0.5 * jitterY                // Y方向抖动
);

// 增加帧计数
frameNum++;
```

#### 步骤5：后续渲染和送显

**完整渲染流程**:
```cpp
// 超分完成后继续渲染UI等纹理
RenderUITextures();

// 当前帧全部渲染完成，进行送显
PresentFrame();
```

### Vulkan集成流程

#### 步骤1：准备阶段 - 查询扩展特性

**前置校验**:
1. 检查设备是否支持SystemCapability.Graphic.XEngine系统能力
2. 确认图形API为Vulkan
3. 准备Vulkan物理设备和逻辑设备

**参数准备**:
```cpp
// 头文件引用
#include <algorithm>
#include <string>
#include <vector>
#include "xengine/xeg_vulkan_temporal_upscale.h"
#include "xengine/xeg_vulkan_extension.h"

// Vulkan设备初始化
VkPhysicalDevice physicalDevice;
VkDevice device;
```

**查询扩展特性**:
```cpp
// 查询XEngine支持的Vulkan扩展列表
std::vector<std::string> supportedExtensions;
uint32_t pPropertyCount;

// 第一次调用：获取扩展数量
HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount, nullptr);

if (pPropertyCount > 0) {
    // 第二次调用：获取扩展详情
    std::vector<XEG_ExtensionProperties> pProperties(pPropertyCount);
    if (HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount,
        &pProperties.front()) == VK_SUCCESS) {
        for (auto ext : pProperties) {
            supportedExtensions.push_back(ext.extensionName);
        }
    }
}

// 查询是否支持时域AI超分
if (std::find(supportedExtensions.begin(), supportedExtensions.end(), 
    XEG_TEMPORAL_UPSCALE_EXTENSION_NAME) == supportedExtensions.end()) {
    // 设备不支持时域AI超分特性
    return false;
}

return true;
```

#### 步骤2：创建时域AI超分实例

**实例创建示例**:
```cpp
// 声明实例句柄
XEG_TemporalUpscale xegTemporalUpscale;

// 设置渲染参数
uint32_t lowResWidth = 800;
uint32_t lowResHeight = 600;
uint32_t highResWidth = 1200;
uint32_t highResHeight = 900;
const uint32_t jitterNum = 8;

// 设置输出区域
VkRect2D dstRect2D;
dstRect2D.offset.x = 0;
dstRect2D.offset.y = 0;
dstRect2D.extent.width = highResWidth;
dstRect2D.extent.height = highResHeight;

// 填充创建信息结构体
XEG_TemporalUpscaleCreateInfo createInfo;
createInfo.inputSize = {lowResWidth, lowResHeight};
createInfo.outputSize = {highResWidth, highResHeight};
createInfo.outputRegion = dstRect2D;
createInfo.outputFormat = VK_FORMAT_R8G8B8A8_UNORM;
createInfo.jitterNum = jitterNum;
createInfo.isDepthReversed = true;

// 创建实例
VkResult res = HMS_XEG_CreateTemporalUpscale(device, &createInfo, &xegTemporalUpscale);
if (res != VK_SUCCESS) {
    // 创建失败处理
    return false;
}

return true;
```

#### 步骤3：生成Jitter序列

**Halton算法实现**:
```cpp
float GetHaltonSequence(uint32_t index, uint32_t base) {
    float result = 0.0;
    float fraction = 1.0 / base;
    while (index > 0) {
        result += fraction * (index % base);
        index /= base;
        fraction /= base;
    }
    return result;
}
```

#### 步骤4：调用时域AI超分渲染

**渲染命令调用**:
```cpp
// 当前帧计数
uint64_t frameNum = 0;
float jitterX = 0.0;
float jitterY = 0.0;

// 定义渲染描述结构体
XEG_TemporalUpscaleDescription xegDescription;

// 设置输入纹理
xegDescription.inputImage = inputImageView;
xegDescription.depthImage = depthImageView;
xegDescription.motionVectorImage = motionVectorImageView;
xegDescription.dynamicMaskImage = dynamicMaskImageView;
xegDescription.outputImage = outputImageView;

// 生成Jitter值
jitterX = GetHaltonSequence((frameNum % jitterNum) + 1, 2) - 0.5;
jitterY = GetHaltonSequence((frameNum % jitterNum) + 1, 3) - 0.5;
jitterX = jitterX / lowResWidth;
jitterY = jitterY / lowResHeight;

xegDescription.jitterX = -jitterX;
xegDescription.jitterY = -jitterY;

// 设置重置历史帧标志
xegDescription.resetHistory = (frameNum == 0) ? true : false;

// 设置稳定度参数
xegDescription.steadyLevel = 0.5;

// 录制超分渲染命令
HMS_XEG_CmdRenderTemporalUpscale(commandBuffer, xegTemporalUpscale, &xegDescription);

// 增加帧计数
frameNum++;
```

#### 步骤5：销毁实例

**资源清理**:
```cpp
// 游戏退出时销毁实例
if (xegTemporalUpscale) {
    HMS_XEG_DestroyTemporalUpscale(xegTemporalUpscale);
    xegTemporalUpscale = nullptr;
}
```

## ArkTS 集成与 napi 桥接

时域AI超分为原生 C/C++ 能力，必须在 `XComponent` 渲染面或独立 napi 模块中调用。推荐通过 napi 模块把"查询扩展/配置参数/生成 Jitter/渲染/销毁"暴露为 JS 可调用函数，由 ArkTS UI 驱动。

### napi 模块注册

在 `entry/src/main/cpp/napi_init.cpp` 中注册模块，导出函数：

```cpp
#include <napi/native_api.h>

static napi_value QueryExtension(napi_env env, napi_callback_info info) { /* ... */ }
static napi_value GenerateJitter(napi_env env, napi_callback_info info) { /* ... */ }
static napi_value RenderGles(napi_env env, napi_callback_info info) { /* ... */ }
static napi_value CreateVulkanInstance(napi_env env, napi_callback_info info) { /* ... */ }
static napi_value DestroyVulkanInstance(napi_env env, napi_callback_info info) { /* ... */ }

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"queryExtension", nullptr, QueryExtension, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"generateJitter", nullptr, GenerateJitter, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"renderGles", nullptr, RenderGles, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"createVulkanInstance", nullptr, CreateVulkanInstance, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"destroyVulkanInstance", nullptr, DestroyVulkanInstance, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module nativerenderModule = {
    .nm_version = 1, .nm_flags = 0, .nm_filename = nullptr,
    .nm_register_func = Init, .nm_modname = "nativerender",
    .nm_priv = nullptr, .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterNativerenderModule(void) {
    napi_module_register(&nativerenderModule);
}
```

### TypeScript 声明（.d.ts）

在 `entry/src/main/cpp/types/libnativerender/Index.d.ts` 声明导出，使用 **命名导出**（与 `napi_define_properties` 对齐，避免默认导出导致 ArkTS 侧推断为 `any` 触发 `arkts-no-any-unknown`）：

```typescript
export interface JitterResult { jitterX: number; jitterY: number; rawX: number; rawY: number; }
export interface RenderResult { success: boolean; code: number; message: string; frameNum: number; jitterX: number; jitterY: number; steadyLevel: number; jitterNum: number; }
export interface GlesOptions { lowW?: number; lowH?: number; highW?: number; highH?: number; jitterNum?: number; steadyLevel?: number; resetHistory?: boolean; isDepthReversed?: boolean; colorTex?: number; depthTex?: number; motionTex?: number; maskTex?: number; fbo?: number; frameNum?: number; }
export interface VulkanOptions { lowW?: number; lowH?: number; highW?: number; highH?: number; jitterNum?: number; isDepthReversed?: boolean; steadyLevel?: number; resetHistory?: boolean; frameNum?: number; }

export const queryExtension: (apiType: 'gles' | 'vulkan') => boolean;
export const generateJitter: (frameNum: number, jitterNum: number, lowW: number, lowH: number) => JitterResult;
export const renderGles: (options: GlesOptions) => RenderResult;
export const createVulkanInstance: (options: VulkanOptions) => RenderResult;
export const destroyVulkanInstance: () => RenderResult;
```

配套 `entry/src/main/cpp/types/libnativerender/oh-package.json5`:
```json5
{
  "name": "libnativerender.so",
  "types": "./Index.d.ts",
  "version": "1.0.0",
  "description": "XEngine temporal AI upscaling native bridge"
}
```

ArkTS 侧使用 **命名导入** 并显式标注类型（防止 `any` 推断）：
```typescript
import { queryExtension, renderGles, getInfo, JitterResult, RenderResult, GlesOptions } from 'libnativerender.so';
const info = getInfo();           // ❌ 隐式 any → ✅ 显式: const info: ModuleInfo = getInfo();
const result: RenderResult = renderGles(options);
```

### 构建配置（必需）

在 `entry/build-profile.json5` 添加 `externalNativeOptions` 指向 CMakeLists.txt：
```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": "",
      "abiFilters": ["arm64-v8a"]
    }
  }
}
```

在 `entry/oh-package.json5` 声明本地 napi 依赖：
```json5
{
  "dependencies": {
    "libnativerender.so": "file:./src/main/cpp/types/libnativerender"
  }
}
```

### 头文件可移植性（`__has_include` 守卫）

XEngine 头文件位于 **HMS native sysroot**（`sdk/default/hms/native/sysroot/usr/include/xengine/`），而非 `openharmony/native/sysroot`。DevEco 自动注入该 include 路径。若需在不确定头文件是否存在的环境下编译，用 `__has_include` 守卫，并配合可选 `find_library` 链接：

```cpp
#if defined(__has_include)
#  if __has_include(<xengine/xeg_gles_extension.h>) && __has_include(<xengine/xeg_gles_temporal_upscale.h>)
#    define XEG_HEADERS_AVAILABLE 1
#    include <xengine/xeg_gles_extension.h>
#    include <xengine/xeg_gles_temporal_upscale.h>
#  endif
#endif
#ifndef XEG_HEADERS_AVAILABLE
#  define XEG_HEADERS_AVAILABLE 0
#endif
```

CMakeLists 中 `find_library(xengine-lib xengine)`（**不要加 `REQUIRED`**），并通过 `if(xengine-lib)` 条件链接 + 编译宏，使无 xengine 环境下仍可编译（运行时降级返回"扩展不可用"）。

### 运行时安全约束

- **GLES 路径必须先校验当前 EGL 上下文**：在无 `XComponent` 渲染面的 napi 模块中调用 `HMS_XEG_GetString` / `HMS_XEG_TemporalUpscaleParameter` / `HMS_XEG_RenderTemporalUpscale` 前先判断 `eglGetCurrentContext() != EGL_NO_CONTEXT`，否则可能返回 null 或静默失败。
- **Vulkan 路径必须传入真实 `VkPhysicalDevice`/`VkDevice`**：无 Vulkan 设备时跳过 `HMS_XEG_EnumerateDeviceExtensionProperties` / `HMS_XEG_CreateTemporalUpscale`，返回明确状态，不要传 nullptr 强制调用。
- **首帧必须 `resetHistory=true`**：`frameNum==0` 时将历史帧置为重置，避免无历史数据导致鬼影。



## 错误码说明

### OpenGL ES错误处理

| 错误类型 | 说明 | 解决方法 |
|---------|------|---------|
| 扩展不支持 | HMS_XEG_GetString返回的扩展列表中不包含XEG_TEMPORAL_UPSCALE_EXTENSION_NAME | 检查设备是否支持时域AI超分特性，如不支持则使用降级方案 |
| 纹理格式错误 | 输入纹理不是GL_TEXTURE_2D类型或mipLevels不为1 | 重新创建符合要求的纹理对象 |
| 纹理尺寸超限 | 输入纹理尺寸超过2048 * 1024 | 调整输入纹理尺寸到限制范围内 |
| 参数设置错误 | 向HMS_XEG_TemporalUpscaleParameter传递错误类型的参数指针 | 检查参数类型，确保传递正确类型的指针 |

### Vulkan错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| VK_SUCCESS | 操作成功完成 | 正常执行流程 |
| VK_INCOMPLETE | 查询扩展特性不完整 | 重新查询，确保传入的propertyCount大于实际扩展数量 |
| VK_ERROR_OUT_OF_HOST_MEMORY | 主机内存不足 | 检查系统内存，释放不必要的资源 |
| VK_ERROR_OUT_OF_DEVICE_MEMORY | 设备内存不足 | 检查GPU内存，优化纹理资源 |
| VK_ERROR_INITIALIZATION_FAILED | 初始化失败 | 检查Vulkan设备初始化状态 |
| VK_ERROR_DEVICE_LOST | 设备丢失 | 重新初始化Vulkan设备 |

### 参数错误说明

| 参数错误 | 说明 | 解决方法 |
|---------|------|---------|
| JitterNum超出范围 | 抖动周期数不在[4, 16]范围内 | 设置JitterNum为推荐值8 |
| steadyLevel超出范围 | 稳定度参数不在[0.0, 1.0]范围内 | 设置steadyLevel为默认值0.5 |
| 动态遮罩值错误 | R通道值不在[0.0, 0.2, 1.0]范围内 | 修正动态遮罩纹理数据 |
| 运动矢量计算错误 | 运动矢量计算方式不正确 | 使用正确的NDC坐标差值计算方法 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置（OpenGL ES）**:
```cmake
find_library(EGL-lib EGL REQUIRED)
find_library(GLES-lib GLESv3 REQUIRED)
find_library(hilog-lib hilog_ndk.z REQUIRED)
find_library(xengine-lib xengine)   # 不加 REQUIRED：HMS sysroot 提供则链接，否则降级
target_link_libraries(nativerender PUBLIC
    ${hilog-lib} ${EGL-lib} ${GLES-lib})
if(xengine-lib)
    target_link_libraries(nativerender PUBLIC ${xengine-lib})
    target_compile_definitions(nativerender PRIVATE XEG_LINK_LIBXENGINE=1)
endif()
```

**CMakeLists.txt配置（Vulkan）**:
```cmake
find_library(hilog-lib hilog_ndk.z REQUIRED)
find_library(vulkan-lib vulkan REQUIRED)   # Vulkan 路径必需，XEngine 接口接收 VkDevice/VkImage
find_library(xengine-lib xengine)
target_link_libraries(nativerender PUBLIC
    ${hilog-lib} ${vulkan-lib} ${xengine-lib} libnative_window.so libc++.a)
```

### 日志 API（hilog）

NDK hilog 宏为 `OH_LOG_*`（**非 `HILOG_*`**），需先定义 `LOG_DOMAIN` 与 `LOG_TAG`：
```cpp
#define LOG_DOMAIN 0x0509
#define LOG_TAG "TemporalUpscale"
#include <hilog/log.h>
OH_LOG_INFO(LOG_APP, "jitter frame %{public}llu", static_cast<unsigned long long>(frameNum));
OH_LOG_ERROR(LOG_APP, "no EGL context, render skipped");
```
错误写法 `HILOG_INFO(...)` 会报 `use of undeclared identifier 'HILOG_INFO'`。

### 环境要求

**开发环境**:
- HarmonyOS SDK版本: 5.0.0(12)或更高（XEngine 头文件由 HMS native sysroot 提供，DevEco 自动注入 include 路径）
- NDK版本: 支持XEngine库（HarmonyOS 6.1.1(24) NDK 已含 `libxengine.so`）
- 编译工具: CMake 3.5+（DevEco 自带 ninja + clang）

**运行环境**:
- 设备类型: Phone/Tablet/PC/2in1/TV（module.json5 的 `deviceTypes` 按需配置）
- 系统版本: 5.0.0(12)或更高
- GPU支持: 支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME扩展

### 常见编译问题

**问题1：找不到xengine库**
```
CMake Error: Could not find xengine library
```
**解决方法**: HarmonyOS 6.1.1(24) 起 NDK 的 `hms/native/sysroot/usr/lib` 已含 `libxengine.so`，正常 `find_library(xengine-lib xengine)` 即可命中。若环境较旧或仅为 HMS sysroot 未安装，将 `find_library` 设为非 `REQUIRED` 并用 `__has_include` 守卫头文件，让代码降级编译（见"头文件可移植性"）。

**问题2：头文件引用错误**
```
fatal error: xengine/xeg_gles_temporal_upscale.h: No such file or directory
```
**解决方法**: XEngine 头文件在 **HMS** sysroot（`sdk/default/hms/native/sysroot/usr/include/xengine/`），不在 `openharmony/native/sysroot`。确认 DevEco 已安装 HMS SDK 组件；`__has_include` 守卫可避免硬失败。

**问题3：链接错误**
```
undefined reference to 'HMS_XEG_GetString'
```
**解决方法**: 确认 `find_library(xengine-lib xengine)` 命中并加入 `target_link_libraries`；Vulkan 路径还需链接 `libvulkan.so`。

**问题4：`use of undeclared identifier 'HILOG_INFO'/'HILOG_ERROR'`**
**解决方法**: NDK hilog 宏为 `OH_LOG_INFO`/`OH_LOG_ERROR`，需先 `#define LOG_DOMAIN` 与 `LOG_TAG` 再 `#include <hilog/log.h>`（见"日志 API"）。

**问题5：ArkTS 侧 `arkts-no-any-unknown`**
**解决方法**: napi `.d.ts` 用命名导出（`export const`），ArkTS 侧 `import { fn } from 'libnativerender.so'` 命名导入并对返回值显式标注类型（`const info: ModuleInfo = getInfo();`），避免默认导入推断为 `any`。

**问题6：API版本不匹配**
```
XEG_TEMPORAL_UPSCALE_EXTENSION_NAME not found
```
**解决方法**: 检查设备/SDK是否支持时域AI超分特性（5.0.0(12)+），运行时先查询扩展再使用。

## 常见问题与解决方法

### Q1：如何判断设备是否支持时域AI超分？

**原因**: 不同设备支持的扩展特性不同，需要先查询才能使用

**解决方法**:
- OpenGL ES：调用HMS_XEG_GetString(XEG_EXTENSIONS)查询扩展列表
- Vulkan：调用HMS_XEG_EnumerateDeviceExtensionProperties查询扩展列表
- 检查返回结果是否包含XEG_TEMPORAL_UPSCALE_EXTENSION_NAME

### Q2：超分渲染出现黑屏问题？

**原因**: 纹理未正确创建或绑定

**解决方法**:
- 检查输入纹理是否正确创建（GL_TEXTURE_2D, mipLevels=1）
- 确保纹理在调用超分接口前已初始化
- 验证FBO绑定是否正确
- 检查纹理格式是否符合要求

### Q3：超分质量不佳，出现鬼影？

**原因**: 稳定度参数设置不当或历史帧处理错误

**解决方法**:
- 调整steadyLevel参数（0.0减少鬼影但可能闪烁，1.0增加稳定但可能鬼影）
- 在首次使用超分时设置resetHistory=true
- 确保Jitter序列使用低差异序列（Halton）
- 检查运动矢量计算是否正确

### Q4：动态遮罩纹理如何创建？

**原因**: 动态遮罩需要正确标记物体类型

**解决方法**:
- 创建GL_RED格式的纹理
- R通道值设置：0.0（静态物体）、0.2（运动物体）、1.0（特效/半透明）
- 确保纹理尺寸与输入纹理匹配
- 每帧更新动态遮罩数据

### Q5：运动矢量如何计算？

**原因**: 运动矢量需要正确的计算方式

**解决方法**:
- 计算方式：当前像素NDC坐标XY - 上一帧NDC坐标XY
- 使用投影矩阵和观察矩阵计算
- 确保每帧更新运动矢量纹理
- 验证坐标转换是否正确

### Q6：超分倍率如何选择？

**原因**: 不同倍率对质量和性能影响不同

**解决方法**:
- 推荐倍率范围：[1.25, 2.0]
- 1.5倍率平衡质量和性能
- 2.0倍率最高质量但性能开销大
- 根据设备性能调整倍率

### Q7：如何在游戏退出时正确清理资源？

**原因**: Vulkan需要手动销毁创建的实例

**解决方法**:
- OpenGL ES：超分资源会自行释放
- Vulkan：调用HMS_XEG_DestroyTemporalUpscale销毁实例
- 确保实例句柄不为nullptr
- 销毁后将句柄置为nullptr

## 输出结果报告

执行时域AI超分后，输出以下信息：

```json
{
  "status": "success",
  "upscale_ratio": "1.5x",
  "input_resolution": "800x600",
  "output_resolution": "1200x900",
  "api_type": "Vulkan",
  "extension_supported": true,
  "frame_count": 1000,
  "steady_level": 0.5,
  "jitter_num": 8,
  "apiUsed": [
    "HMS_XEG_EnumerateDeviceExtensionProperties",
    "HMS_XEG_CreateTemporalUpscale",
    "HMS_XEG_CmdRenderTemporalUpscale",
    "HMS_XEG_DestroyTemporalUpscale"
  ],
  "performance_metrics": {
    "upscale_time_ms": 2.5,
    "quality_score": 95
  }
}
```

## 参考文档

- [时域AI超分开发指南](references/xengine-kit-ai-temporal-upscaling-guide.md)
- [XEngine API参考文档](references/xengine-kit-xengine.md)

## 完整示例代码

- [OpenGL ES完整示例](assets/xengine_gles_temporal_upscale.cpp) - 包含扩展查询、参数配置、抖动计算、超分渲染的完整流程
- [Vulkan完整示例](assets/xengine_vulkan_temporal_upscale.cpp) - 包含扩展查询、实例创建、渲染命令录制、资源销毁的完整流程
- [Halton算法实现](assets/halton_sequence.cpp) - 用于生成相机抖动序列的工具函数
- [CMake配置示例](assets/cmakelists_template.txt) - XEngine项目的CMakeLists.txt配置示例

