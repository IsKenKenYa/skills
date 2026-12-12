---
name: hmos-arkgraphics-2d-effectkit-filter-c
description: 使用滤镜为图像添加视觉效果，支持模糊、亮度调节、灰度和反色处理，基于C/C++ API，适用于离线图像处理场景
---

# 添加图像效果（C/C++）技能

## 功能描述

本技能提供基于HarmonyOS EffectKit的图像滤镜效果处理能力，通过C/C++ API为离线图像添加多种视觉效果。支持模糊、亮度调节、灰度转换、反色处理等效果，并可组合多种效果应用于同一图像。

核心功能包括：
- 创建基于像素图的滤镜对象
- 添加模糊效果（支持设置模糊半径）
- 添加亮度调节效果（支持设置亮度值0-1）
- 添加灰度效果
- 添加反色效果
- 获取滤镜处理后的像素图
- 释放滤镜资源

## 使用场景

### 触发词
- "添加图像效果"
- "图像滤镜"
- "图像模糊"
- "图像亮度调节"
- "图像灰度"
- "图像反色"
- "EffectKit"
- "OH_Filter"

### 能做
- 为离线处理的图像添加模糊效果
- 调节图像亮度（0-1范围）
- 将图像转换为灰度图
- 对图像进行反色处理
- 组合多种滤镜效果（模糊+亮度+灰度等）
- 获取滤镜处理后的像素图对象

### 绝不做
- 不处理实时视频流的滤镜效果
- 不支持动态滤镜效果切换
- 不直接处理文件路径，必须先创建OH_PixelmapNative对象
- 不替代图像编解码功能

### 补充
- 仅支持C/C++ Native开发，不支持ArkTS直接调用
- 滤镜效果可叠加使用，按照添加顺序依次生效
- 需要手动管理滤镜对象的生命周期，使用后必须释放
- API起始版本：12，部分功能（BlurWithTileMode）起始版本：14

## 调用规范和规则

### 输入约束
- 图像像素数据：必须为有效的像素缓冲区，RGBA_8888格式每个像素占4字节
- 图像尺寸：宽度和高度必须大于0
- 模糊半径：radius参数建议范围1.0-100.0，过大可能导致性能问题
- 亮度值：brightness参数必须为0.0-1.0范围，超出范围可能产生异常效果
- 颜色格式：推荐使用PIXEL_FORMAT_RGBA_8888

### 执行约束
- 最大图像尺寸：受系统内存限制，建议不超过4096x4096像素
- 滤镜效果数量：可叠加多个效果，但建议不超过5个以保证性能
- 内存管理：必须及时释放OH_Filter对象和OH_PixelmapNative对象
- 资源释放：使用OH_Filter_Release释放滤镜，避免内存泄漏

### 内容约束
- 禁止使用已释放的滤镜对象
- 禁止在滤镜未创建时调用效果添加接口
- 禁止在获取结果前释放滤镜对象
- 禁止对空指针调用滤镜接口

### 降级约束
- 参数无效时：返回EFFECT_BAD_PARAMETER错误码，检查参数有效性
- 不支持的操作：返回EFFECT_UNSUPPORTED_OPERATION，检查API版本兼容性
- 内存不足时：建议减小图像尺寸或降低滤镜效果数量
- 处理失败时：保留原始图像数据，提示用户重新尝试

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 验证Native开发环境已配置
2. 验证依赖库已链接（libnative_effect.so、libpixelmap.so）
3. 验证头文件已导入
4. 验证像素数据缓冲区有效且格式正确

**依赖添加**：
在Native工程的src/main/cpp/CMakeLists.txt中添加链接库：
```cmake
target_link_libraries(entry PUBLIC libhilog_ndk.z.so)
target_link_libraries(entry PUBLIC libnative_effect.so)
target_link_libraries(entry PUBLIC libpixelmap.so)
target_link_libraries(entry PUBLIC libace_napi.z.so)
```
注意：`libnative_drawing.so` 并非 EffectKit 滤镜所必需，仅在需要 2D 绘制能力时才链接；若仅做滤镜效果处理可省略。若通过 NAPI 暴露给 ArkTS 调用，必须链接 `libace_napi.z.so`。

**头文件导入**：
```cpp
#include "multimedia/image_framework/image/pixelmap_native.h"
#include "multimedia/image_framework/image/image_common.h"
#include "native_effect/effect_filter.h"
#include "native_effect/effect_types.h"
#include <hilog/log.h>
```

**重要：错误码类型区分**：
EffectKit 相关 API 涉及两种不同的错误码类型，不可混用，否则在 C++ 中会产生类型不匹配的编译错误：
- `Image_ErrorCode`（定义于 `image_common.h`）：用于 `OH_PixelmapNative_*` 和 `OH_PixelmapInitializationOptions_*` 系列接口。常用值：`IMAGE_SUCCESS=0`、`IMAGE_BAD_PARAMETER=401`、`IMAGE_UNSUPPORTED_OPERATION=7600201`、`IMAGE_UNKNOWN_ERROR=7600901`。
- `EffectErrorCode`（定义于 `effect_types.h`）：用于 `OH_Filter_*` 系列接口。常用值：`EFFECT_SUCCESS=0`、`EFFECT_BAD_PARAMETER=401`、`EFFECT_UNSUPPORTED_OPERATION=7600201`、`EFFECT_UNKNOWN_ERROR=7600901`。
两者数值相同的常量（如 0 和 401）含义一致，但属于不同枚举类型，C++ 中不能相互赋值。

### 步骤2：创建OH_PixelmapNative像素图对象

**参数准备**：
```cpp
uint32_t width = 600;
uint32_t height = 400;
const uint16_t RGBA_MIN = 0x00;
const uint16_t RGBA_MAX = 0xFF;
const uint16_t RGBA_SIZE = 4;
size_t bufferSize = width * height * RGBA_SIZE;

uint8_t *pixels = new uint8_t[bufferSize];
for (uint32_t i = 0; i < width * height; ++i) {
    uint32_t n = i / 20 % 3;
    pixels[i * RGBA_SIZE] = RGBA_MIN;
    pixels[i * RGBA_SIZE + 1] = RGBA_MIN;
    pixels[i * RGBA_SIZE + 2] = RGBA_MIN;
    pixels[i * RGBA_SIZE + 3] = RGBA_MAX;
    if (n == 0) {
        pixels[i * RGBA_SIZE] = RGBA_MAX;
    } else if (n == 1) {
        pixels[i * RGBA_SIZE + 1] = RGBA_MAX;
    } else {
        pixels[i * RGBA_SIZE + 2] = RGBA_MAX;
    }
}
```

**创建像素图**：
```cpp
OH_Pixelmap_InitializationOptions *createOps = nullptr;
Image_ErrorCode errCode = OH_PixelmapInitializationOptions_Create(&createOps);
OH_PixelmapInitializationOptions_SetWidth(createOps, width);
OH_PixelmapInitializationOptions_SetHeight(createOps, height);
OH_PixelmapInitializationOptions_SetPixelFormat(createOps, PIXEL_FORMAT_RGBA_8888);
OH_PixelmapInitializationOptions_SetAlphaType(createOps, PIXELMAP_ALPHA_TYPE_UNKNOWN);

OH_PixelmapNative *pixelMapNative = nullptr;
errCode = OH_PixelmapNative_CreatePixelmap(pixels, bufferSize, createOps, &pixelMapNative);
if (errCode != IMAGE_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Create pixelmap failed: %{public}d", errCode);
    OH_PixelmapInitializationOptions_Release(createOps);
    delete[] pixels;
    return;
}
OH_PixelmapInitializationOptions_Release(createOps);
delete[] pixels;
```
注意：`OH_PixelmapNative_CreatePixelmap` 和 `OH_PixelmapInitializationOptions_*` 返回 `Image_ErrorCode`（非 `EffectErrorCode`），成功值用 `IMAGE_SUCCESS` 判断。`createOps` 使用完毕后必须调用 `OH_PixelmapInitializationOptions_Release` 释放。

### 步骤3：创建滤镜对象

**创建OH_Filter**：
```cpp
OH_Filter *filter = nullptr;
EffectErrorCode errCodeCreate = OH_Filter_CreateEffect(pixelMapNative, &filter);
if (errCodeCreate != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Create filter failed: %{public}d", errCodeCreate);
    OH_PixelmapNative_Release(pixelMapNative);
    return;
}
```

### 步骤4：添加滤镜效果

**添加模糊效果**：
```cpp
float radius = 20.0;
EffectErrorCode errCodeBlur = OH_Filter_Blur(filter, radius);
if (errCodeBlur != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Blur effect failed: %{public}d", errCodeBlur);
}
```

**添加亮度调节效果**：
```cpp
float brightness = 0.5;
EffectErrorCode errCodeBrighten = OH_Filter_Brighten(filter, brightness);
if (errCodeBrighten != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Brighten effect failed: %{public}d", errCodeBrighten);
}
```

**添加灰度效果**：
```cpp
EffectErrorCode errCodeGray = OH_Filter_GrayScale(filter);
if (errCodeGray != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "GrayScale effect failed: %{public}d", errCodeGray);
}
```

**添加反色效果**：
```cpp
EffectErrorCode errCodeInvert = OH_Filter_Invert(filter);
if (errCodeInvert != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Invert effect failed: %{public}d", errCodeInvert);
}
```

**组合多种效果**：
```cpp
void ApplyMultipleEffects(OH_Filter* filter) {
    EffectErrorCode err1 = OH_Filter_Blur(filter, 10.0);
    EffectErrorCode err2 = OH_Filter_Brighten(filter, 0.3);
    EffectErrorCode err3 = OH_Filter_GrayScale(filter);
    
    if (err1 != EFFECT_SUCCESS || err2 != EFFECT_SUCCESS || err3 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Some effects failed");
    }
}
```

### 步骤5：获取处理后的像素图

**获取结果**：
```cpp
OH_PixelmapNative* filterResult = nullptr;
EffectErrorCode errCodeResult = OH_Filter_GetEffectPixelMap(filter, &filterResult);
if (errCodeResult != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Get result failed: %{public}d", errCodeResult);
    OH_Filter_Release(filter);
    OH_PixelmapNative_Release(pixelMapNative);
    return;
}
```

### 步骤6：释放资源

**释放滤镜对象**：
```cpp
EffectErrorCode errCodeRelease = OH_Filter_Release(filter);
if (errCodeRelease != EFFECT_SUCCESS) {
    OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Release filter failed: %{public}d", errCodeRelease);
}
filter = nullptr;
```

**释放像素图对象**：
```cpp
OH_PixelmapNative_Release(pixelMapNative);
OH_PixelmapNative_Release(filterResult);
pixelMapNative = nullptr;
filterResult = nullptr;
```

### 步骤7：错误处理

**统一错误处理函数**：
```cpp
void HandleEffectError(EffectErrorCode errCode, const char* operation) {
    switch (errCode) {
        case EFFECT_SUCCESS:
            OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, "EffectKit", "%{public}s succeeded", operation);
            break;
        case EFFECT_BAD_PARAMETER:
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "%{public}s failed: invalid parameter", operation);
            break;
        case EFFECT_UNSUPPORTED_OPERATION:
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "%{public}s failed: unsupported operation", operation);
            break;
        case EFFECT_UNKNOWN_ERROR:
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "%{public}s failed: unknown error", operation);
            break;
        default:
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "%{public}s failed: error code %{public}d", operation, errCode);
            break;
    }
}
```

### 步骤8：降级处理

**参数校验降级**：
```cpp
EffectErrorCode SafeAddBlur(OH_Filter* filter, float radius) {
    if (filter == nullptr) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "EffectKit", "Filter is null");
        return EFFECT_BAD_PARAMETER;
    }
    if (radius <= 0.0 || radius > 100.0) {
        OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, "EffectKit", "Radius out of range, using default 20.0");
        radius = 20.0;
    }
    return OH_Filter_Blur(filter, radius);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| EFFECT_SUCCESS = 0 | 操作成功 | 继续执行后续步骤 |
| EFFECT_BAD_PARAMETER = 401 | 无效的参数 | 检查参数有效性，确保参数不为空指针且在有效范围内 |
| EFFECT_UNSUPPORTED_OPERATION = 7600201 | 不支持的操作 | 检查API版本兼容性，确保系统版本>=12（部分功能>=14） |
| EFFECT_UNKNOWN_ERROR = 7600901 | 未知错误 | 检查系统日志，尝试重新执行操作或重启应用 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置**：
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(entry)

set(CMAKE_CXX_STANDARD 17)

add_library(entry SHARED
    napi_init.cpp
)

target_link_libraries(entry PUBLIC
    libhilog_ndk.z.so
    libnative_effect.so
    libpixelmap.so
    libace_napi.z.so
)

target_include_directories(entry PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)
```
说明：
- `libnative_effect.so` 提供 `OH_Filter_*` 系列滤镜接口。
- `libpixelmap.so` 提供 `OH_PixelmapNative_*` 和 `OH_PixelmapInitializationOptions_*` 系列像素图接口。
- `libhilog_ndk.z.so` 提供日志输出。
- `libace_napi.z.so` 提供 NAPI 接口，用于将 C/C++ 函数暴露给 ArkTS 调用（若不通过 NAPI 暴露可省略）。
- `libnative_drawing.so` 并非滤镜必需，仅在需要 2D 绘制能力时才链接。

### 环境要求
- HarmonyOS SDK版本：API 12或更高（BlurWithTileMode需要API 14）
- DevEco Studio版本：4.0或更高
- CMake版本：3.4.1或更高
- C++标准：C++17

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: 'native_effect/effect_filter.h' file not found
```
**解决方法**：确保HarmonyOS Native SDK已正确安装，检查SDK路径配置

**问题2：链接库失败**
```
undefined reference to 'OH_Filter_CreateEffect'
```
**解决方法**：在CMakeLists.txt中添加libnative_effect.so和libpixelmap.so链接

**问题3：内存泄漏**
```
Potential memory leak detected
```
**解决方法**：确保所有OH_Filter和OH_PixelmapNative对象在使用后都调用Release函数释放

**问题4：API版本不兼容**
```
EFFECT_UNSUPPORTED_OPERATION error
```
**解决方法**：检查系统版本，BlurWithTileMode需要API 14，其他功能需要API 12

**问题5：错误码类型不匹配（C++编译错误）**
```
error: cannot initialize a variable of type 'EffectErrorCode' with an lvalue of type 'Image_ErrorCode'
```
**原因**：`OH_PixelmapNative_*` 和 `OH_PixelmapInitializationOptions_*` 返回 `Image_ErrorCode`（定义于 `image_common.h`），而 `OH_Filter_*` 返回 `EffectErrorCode`（定义于 `effect_types.h`）。两者是不同的枚举类型，C++ 中不能相互赋值。
**解决方法**：
- 像素图相关接口用 `Image_ErrorCode` 接收，用 `IMAGE_SUCCESS` 判断成功
- 滤镜相关接口用 `EffectErrorCode` 接收，用 `EFFECT_SUCCESS` 判断成功
- 注意包含两个头文件：`image_common.h` 和 `effect_types.h`

**问题6：示例代码使用 int main() 在 HarmonyOS Native 工程中不可用**
**原因**：HarmonyOS Native 模块编译为动态库（.so），没有 `main` 入口；C/C++ 代码需通过 NAPI 暴露给 ArkTS 调用。
**解决方法**：
- 使用 `napi_module_register` 注册 NAPI 模块
- 通过 `napi_property_descriptor` 导出函数给 ArkTS
- 在 ArkTS 侧通过 `import xxx from 'libxxx.so'` 导入并调用
- 链接 `libace_napi.z.so` 库
- 在 `entry/src/main/ets/types/libxxx.so/libxxx.d.ts` 中提供 TypeScript 声明文件

## 常见问题与解决方法

### Q1：如何从外部图像文件创建像素图？
**原因**：OH_PixelmapNative需要像素数据缓冲区，不能直接从文件路径创建
**解决方法**：
- 使用图像解码接口（如OH_ImageDecoder）先将文件解码为像素数据
- 或者通过OH_PixelmapNative_ConvertPixelmapNativeFromNapi()从ArkTS层传递PixelMap对象

### Q2：滤镜效果叠加顺序有影响吗？
**原因**：滤镜效果按添加顺序依次应用
**解决方法**：
- 根据需求调整添加顺序，例如先灰度后反色会产生不同效果
- 测试不同顺序的效果差异，选择最佳方案

### Q3：模糊半径设置多大合适？
**原因**：模糊半径影响性能和视觉效果
**解决方法**：
- 一般场景推荐10.0-30.0
- 轻度模糊：5.0-10.0
- 重度模糊：50.0-100.0（注意性能）

### Q4：亮度值超出0-1范围会怎样？
**原因**：brightness参数必须为0.0-1.0范围
**解决方法**：
- 使用前校验参数范围
- 建议实现参数自动修正：
```cpp
brightness = std::max(0.0f, std::min(1.0f, brightness));
```

### Q5：如何处理大尺寸图像？
**原因**：大尺寸图像占用内存多，可能导致性能问题
**解决方法**：
- 限制图像尺寸不超过4096x4096
- 对超大图像先进行缩放处理
- 减少滤镜效果叠加数量

### Q6：滤镜对象忘记释放会怎样？
**原因**：未释放滤镜对象会导致内存泄漏
**解决方法**：
- 使用RAII模式封装滤镜对象
- 在函数结束前确保调用OH_Filter_Release
- 使用智能指针管理资源生命周期

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "originalImage": {
    "width": 600,
    "height": 400,
    "format": "RGBA_8888"
  },
  "appliedEffects": [
    "blur(radius=20.0)",
    "brighten(brightness=0.5)",
    "grayscale",
    "invert"
  ],
  "resultImage": "OH_PixelmapNative object created",
  "apiUsed": [
    "OH_PixelmapNative_CreatePixelmap",
    "OH_Filter_CreateEffect",
    "OH_Filter_Blur",
    "OH_Filter_Brighten",
    "OH_Filter_GrayScale",
    "OH_Filter_Invert",
    "OH_Filter_GetEffectPixelMap",
    "OH_Filter_Release",
    "OH_PixelmapNative_Release"
  ],
  "errorCodes": {
    "createPixelmap": "IMAGE_SUCCESS",
    "createFilter": "EFFECT_SUCCESS",
    "applyEffects": "EFFECT_SUCCESS",
    "getResult": "EFFECT_SUCCESS",
    "release": "EFFECT_SUCCESS"
  }
}
```

## NAPI 集成说明

HarmonyOS Native 工程编译为动态库（.so），C/C++ 代码需通过 NAPI 暴露给 ArkTS 调用，不能使用 `int main()` 入口。

### NAPI 模块注册模板
```cpp
#include "napi/native_api.h"

static napi_value NapiApplyBlur(napi_env env, napi_callback_info info) {
    return CreateString(env, ApplySingleBlurEffect());
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"applySingleBlur", nullptr, NapiApplyBlur, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "skilldemo",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterDemoModule(void) {
    napi_module_register(&demoModule);
}
```

### ArkTS 侧调用
1. 在 `entry/src/main/ets/types/libskilldemo.so/libskilldemo.d.ts` 提供 TypeScript 声明：
```typescript
export interface SkillDemoNative {
  applySingleBlur(): string;
}
export default function SkillDemo(): SkillDemoNative;
```
2. 在 ArkTS 页面中导入并调用：
```typescript
import skilldemo from 'libskilldemo.so';
let result: string = skilldemo.applySingleBlur();
```

## 参考文档

- [API开发指南：添加图像效果（C/C++）](references/effectkit-filter-c.md)
- [API参考：effect_filter.h](references/capi-effect-filter-h.md)
- [API参考：effect_types.h](references/capi-effect-types-h.md)
- [API参考：OH_PixelmapNative](references/capi-drawing-oh-pixelmapnative.md)
- [API参考：OH_Filter](references/capi-effectkit-oh-filter.md)

## 完整示例代码

- [完整C++示例：单一滤镜效果](assets/effect_single.cpp)
- [完整C++示例：组合滤镜效果](assets/effect_combined.cpp)
- [完整C++示例：错误处理封装](assets/effect_safe_wrapper.cpp)
- [CMake配置示例](assets/CMakeLists.txt)
