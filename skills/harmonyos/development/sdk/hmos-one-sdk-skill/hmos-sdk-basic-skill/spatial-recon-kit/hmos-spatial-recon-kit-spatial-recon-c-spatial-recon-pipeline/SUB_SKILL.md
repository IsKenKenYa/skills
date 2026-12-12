---
name: hmos-spatial-recon-kit-spatial-recon-c-spatial-recon-pipeline
description: 使用C/C++进行三维场景重建，支持通过AR Engine或自定义数据帧输入，输出PLY点云或MP4运镜视频，适用于空间建模、AR/VR场景重建、三维扫描场景
---

# 重建三维场景（C/C++）技能

## 功能描述

从HarmonyOS 6.1.0(23)版本开始，Spatial Recon Kit（`SystemCapability.Graphics.SpatialRecon`）支持通过视觉输入对三维场景进行重建。本技能提供完整的C/C++实现流程：开发者输入一系列 1080×1440 RGB 图像及其相机内参/位姿，系统自动选取关键帧进行 3D Gaussian Splatting 重建，可输出 PLY 点云文件或 MP4 运镜视频文件。

**核心能力**：
- 支持AR Engine数据结构输入（`HMS_SpatialRecon_PushARFrame`）
- 支持自定义数据帧输入（`HMS_SpatialRecon_PushFrame`）
- 支持重建过程暂停与继续（`HMS_SpatialRecon_PauseSession` / `ResumeSession`）
- 支持自动保存（`StartSession` 传 `writeInfo`）与手动保存（`SaveResultToFile`）
- 支持进度查询（`HMS_SpatialRecon_GetProgress`）与完成回调
- 支持前台/后台运行模式切换（`HMS_SpatialRecon_SetRunningMode`）

**技术特点**：
- 仅支持宽度1080像素、高度1440像素的 RGB 图像输入（`SPATIAL_RECON_IMAGEDATA_FORMAT_RGB`）
- 同一时刻仅支持一个 session 进行重建或保存 MP4
- 仅支持 3D Gaussian Splatting 模型（`SPATIAL_RECON_MODEL_TYPE_GS`）
- 创建 session 时必须传入可写工作目录 `workPath`
- 当前 SDK 版本（6.1.1(24)）的头文件 `spatial/spatial_recon_interface.h` 中**未提供** `HMS_SpatialRecon_RegisterNGCallbackFunc` / `HMS_SpatialReconNGCallbackFunc`（文档中标注为 26.0.0+ 特性）；完成回调通过 `HMS_SpatialReconCallbackFunc` 直接传给 `StartSession` / `SaveResultToFile`。

## 使用场景

### 触发词
- "三维场景重建"
- "3D重建"
- "空间建模"
- "Spatial Recon"
- "场景扫描"
- "点云生成"
- "PLY点云"
- "运镜视频"

### 能做
- 查询设备是否支持三维重建（`HMS_SpatialRecon_IsSupport`）
- 使用AR Engine数据进行实时三维重建
- 使用自定义相机参数和图像进行三维重建
- 将重建结果保存为PLY点云文件
- 将重建结果保存为MP4运镜视频文件
- 监听重建进度和阶段变化
- 暂停和继续重建过程
- 获取优化后的相机帧（`HMS_SpatialRecon_GetRefinedFrame`）
- 注册完成回调函数接收重建/保存结束通知

### 绝不做
- 不支持非1080x1440尺寸的图像输入
- 不支持同时运行多个session进行重建
- 不支持同时保存多个MP4文件
- 不支持YUV或其他格式的图像输入（仅支持RGB）
- 不支持直接处理视频文件（需要逐帧输入）
- 不在 native 层做权限申请（权限由 ArkTS 侧通过 `abilityAccessCtrl` 申请）

### 补充
- 图像尺寸必须为1080x1440像素，其他尺寸结果未定义
- 建议订阅热公共事件 `COMMON_EVENT_THERMAL_LEVEL_CHANGED`，高温时自动暂停
- 推送AR帧前，必须先调用 `HMS_AREngine_ARSession_Update` 更新计算结果
- `StartSession` 后再 `PushFrame` / `PushARFrame` 会失败（建模期间不可再推帧）
- `SetRunningMode` 必须在 `StartSession` 之后、重建结束之前调用

## 调用规范和规则

### 输入约束
- 图像宽度：必须为1080像素
- 图像高度：必须为1440像素
- 图像格式：仅支持RGB格式（`SPATIAL_RECON_IMAGEDATA_FORMAT_RGB`）
- 数据帧数量：至少需要多帧数据（系统自动选取关键帧）
- 相机内参：必须提供 `focalX`、`focalY`、`principalX`、`principalY`
- 相机位姿：必须提供 `position[3]`（相机位置）与 `rotation[4]`（四元数 [x,y,z,w]）
- 工作目录：`CreateSession` 的 `workPath` 必须是应用沙箱内可写目录（如 `getContext(this).filesDir`）
- 输出文件：`ModelWriteInfo.modelFile` 必须为沙箱内可写路径，扩展名匹配格式

### 执行约束
- Session限制：同一时刻只能有一个 session 进行重建
- MP4保存限制：同一时刻只能有一个 session 保存 MP4
- 运行模式：必须根据应用前后台状态调用 `SetRunningMode`（前台 `SPATIAL_RECON_RUNNING_FOREGROUND_MODE`，后台 `SPATIAL_RECON_RUNNING_BACKGROUND_MODE`）
- 回调线程：`HMS_SpatialReconCallbackFunc` 在异步线程触发，回调内不可阻塞或操作 UI

### 内容约束
- 禁止使用非RGB格式的图像数据
- 禁止使用无效的相机内参或位姿数据
- 禁止在未更新AR Engine计算结果的情况下推送AR帧
- 禁止在 `StartSession` 之后再 `PushFrame`（会返回 `SPATIAL_RECON_STATUS_FAILED`）

### 降级约束
- 设备不支持：`HMS_SpatialRecon_IsSupport` 返回 `SPATIAL_RECON_STATUS_DEVICE_NOT_SUPPORT`，提示用户并退出
- 设备过热：通过热公共事件自动暂停重建并提示用户
- 重建失败：检查数据帧有效性（`INVALID_FRAME_DATA`），打印错误码
- 保存失败：检查存储路径可写性与空间
- 回调未触发：使用 `GetProgress` 主动轮询作为降级方案

## 调用流程和步骤

### 步骤1：导入接口与链接动态库

**导入接口**：
```cpp
#include "spatial/spatial_recon_interface.h"   // Spatial Recon Kit C 接口
#include "ar/ar_engine_core.h"                 // AR Engine（仅 PushARFrame 路径需要）
#include "napi/native_api.h"                   // NAPI 运行时（封装为 ArkTS 可调用库时必需）
```

**链接动态库**（CMake）：
```cmake
# HMS NDK 库位于独立 sysroot（与 OpenHarmony sysroot 分离），见"编译和修复问题"
target_link_libraries(<target> PUBLIC
    <绝对路径>/libspatial_recon_ndk.z.so   # Spatial Recon Kit
    <绝对路径>/libarengine_ndk.z.so        # AR Engine（PushARFrame 路径需要）
    libace_napi.z.so                       # NAPI 运行时
)
```

### 步骤2：查询设备支持

```cpp
HMS_SpatialReconStatus ret = HMS_SpatialRecon_IsSupport(SPATIAL_RECON_MODEL_TYPE_GS);
if (ret != SPATIAL_RECON_STATUS_SUCCESS) {
    // 设备不支持，ret == SPATIAL_RECON_STATUS_DEVICE_NOT_SUPPORT
    return ret;
}
```

### 步骤3：创建 Session（必须传 workPath）

```cpp
HMS_SpatialRecon_Session *session = nullptr;
// workPath 必须是应用沙箱内可写目录，由 ArkTS 层通过 getContext(this).filesDir 传入
HMS_SpatialReconStatus ret = HMS_SpatialRecon_CreateSession(
    SPATIAL_RECON_MODEL_TYPE_GS, workPath.c_str(), &session);
if (ret != SPATIAL_RECON_STATUS_SUCCESS || session == nullptr) {
    // 失败常见原因：DEVICE_NOT_SUPPORT / INVALID_WORK_PATH
    return ret;
}
```

### 步骤4：推送数据帧

**自定义数据帧**：
```cpp
// 图像缓冲：1080 * 1440 * 3 = 4665600 字节
uint8_t imageData[IMAGE_WIDTH * IMAGE_HEIGHT * 3];  // 填充 RGB 数据

HMS_SpatialRecon_DataFrame frame;
memset(&frame, 0, sizeof(HMS_SpatialRecon_DataFrame));
frame.focalX = 1000.0f;
frame.focalY = 1000.0f;
frame.principalX = 540.0f;   // width / 2
frame.principalY = 720.0f;   // height / 2
frame.imageWidth = 1080;
frame.imageHeight = 1440;
frame.position[0] = 0.0f; frame.position[1] = 0.0f; frame.position[2] = 0.0f;
frame.rotation[0] = 0.0f; frame.rotation[1] = 0.0f; frame.rotation[2] = 0.0f; frame.rotation[3] = 1.0f;
frame.timestamp = frameIndex * 33000000LL;  // 纳秒
frame.imageData = imageData;
frame.format = SPATIAL_RECON_IMAGEDATA_FORMAT_RGB;

HMS_SpatialReconStatus ret = HMS_SpatialRecon_PushFrame(session, &frame);
// 系统自动选取关键帧；输入无效返回 SPATIAL_RECON_STATUS_INVALID_FRAME_DATA
```

**AR Engine 数据帧**：
```cpp
#include "ar/ar_engine_core.h"

AREngine_ARSession *arSession = nullptr;
AREngine_ARFrame *arFrame = nullptr;
HMS_AREngine_ARSession_Create(nullptr, nullptr, &arSession);
AREngine_ARConfig *arConfig = nullptr;
HMS_AREngine_ARConfig_Create(arSession, &arConfig);
HMS_AREngine_ARConfig_SetPreviewSize(arSession, arConfig, 1080, 1440);
HMS_AREngine_ARConfig_SetUpdateMode(arSession, arConfig, ARENGINE_UPDATE_MODE_LATEST);
HMS_AREngine_ARConfig_SetFocusMode(arSession, arConfig, ARENGINE_FOCUS_MODE_AUTO);
HMS_AREngine_ARSession_Configure(arSession, arConfig);
HMS_AREngine_ARConfig_Destroy(arConfig);
HMS_AREngine_ARFrame_Create(arSession, &arFrame);

// 推送前必须先更新 AR 引擎计算结果
AREngine_ARStatus arRet = HMS_AREngine_ARSession_Update(arSession, arFrame);
HMS_SpatialReconStatus ret = HMS_SpatialRecon_PushARFrame(session, arSession, arFrame);
```

### 步骤5：注册完成回调并启动重建

```cpp
// 完成回调（异步线程触发）
auto OnFinished = [](HMS_SpatialReconStatus status) {
    // status 为重建或保存的最终状态
};

HMS_SpatialRecon_ModelWriteInfo writeInfo;
memset(&writeInfo, 0, sizeof(HMS_SpatialRecon_ModelWriteInfo));
writeInfo.longitude = 0.0f;
writeInfo.latitude = 0.0f;
writeInfo.audioFile = nullptr;        // 可选音频路径
writeInfo.modelFile = modelFile.c_str();
writeInfo.modelFormat = SPATIAL_RECON_OUTPUT_FORMAT_PLY;  // 或 SPATIAL_RECON_OUTPUT_FORMAT_MP4

// writeInfo 非空：重建完成自动保存；writeInfo 为空：仅重建，之后用 SaveResultToFile 手动保存
HMS_SpatialReconStatus ret = HMS_SpatialRecon_StartSession(session, &writeInfo, OnFinished);
if (ret != SPATIAL_RECON_STATUS_SUCCESS) {
    // 失败常见原因：STAGE_NOT_INITIALIZED / SESSION 忙
}

// StartSession 之后必须设置运行模式（前台）
HMS_SpatialRecon_SetRunningMode(session, SPATIAL_RECON_RUNNING_FOREGROUND_MODE);
```

### 步骤6：查询进度

```cpp
float progress = 0.0f;
HMS_SpatialReconStage stage = SPATIAL_RECON_STAGE_UNKNOWN;
HMS_SpatialReconStatus ret = HMS_SpatialRecon_GetProgress(session, &progress, &stage);
// progress: 0.0 ~ 1.0；stage: INIT / BUILDING / PAUSED / FINISHED / SAVING / UNKNOWN
```

### 步骤7：暂停与继续

```cpp
HMS_SpatialRecon_PauseSession(session);   // → STAGE_PAUSED
HMS_SpatialRecon_ResumeSession(session);  // → STAGE_BUILDING
```

### 步骤8：手动保存结果（若 StartSession 传 writeInfo=nullptr）

```cpp
HMS_SpatialRecon_ModelWriteInfo saveInfo;
memset(&saveInfo, 0, sizeof(HMS_SpatialRecon_ModelWriteInfo));
saveInfo.modelFile = modelFile.c_str();
saveInfo.modelFormat = SPATIAL_RECON_OUTPUT_FORMAT_MP4;  // 或 PLY
HMS_SpatialReconStatus ret = HMS_SpatialRecon_SaveResultToFile(session, &saveInfo, OnFinished);
// 仅在重建完成（STAGE_FINISHED）后调用，否则返回错误
```

### 步骤9：获取优化后的相机帧（可选）

```cpp
HMS_SpatialRecon_DataFrame refined;
for (int i = 0; ; i++) {
    HMS_SpatialReconStatus ret = HMS_SpatialRecon_GetRefinedFrame(session, i, &refined);
    if (ret != SPATIAL_RECON_STATUS_SUCCESS) break;
    // refined.imageData 为 nullptr（此接口不返回像素数据）
}
```

### 步骤10：销毁 Session

```cpp
HMS_SpatialRecon_DestroySession(session);  // 释放资源，未保存数据将丢失
session = nullptr;
```

### 步骤11：错误处理

```cpp
void HandleError(HMS_SpatialReconStatus status) {
    switch (status) {
        case SPATIAL_RECON_STATUS_SUCCESS: break;
        case SPATIAL_RECON_STATUS_DEVICE_NOT_SUPPORT:
            // 提示设备不支持，退出
            break;
        case SPATIAL_RECON_STATUS_INVALID_WORK_PATH:
            // 检查 workPath 可写性
            break;
        case SPATIAL_RECON_STATUS_INVALID_FRAME_DATA:
            // 检查图像尺寸/格式/内参/位姿
            break;
        case SPATIAL_RECON_STATUS_EXCEEDS_MAXIMUM:
            // 推帧数量超上限
            break;
        case SPATIAL_RECON_STATUS_STAGE_NOT_INITIALIZED:
            // StartSession 顺序错误
            break;
        case SPATIAL_RECON_STATUS_STAGE_BUILDING:
        case SPATIAL_RECON_STATUS_STAGE_NOT_FINISHED:
            // 仍在重建中，保存需等待
            break;
        case SPATIAL_RECON_STATUS_FAILED:
        default:
            // 内部错误，查看日志
            break;
    }
}
```

## 错误码说明

> 以下为 `spatial/spatial_recon_interface.h` 中 `HMS_SpatialReconStatus` 枚举的**实际定义值**（与本 Kit 早期文档中提及的 `INVALID_PARAM` / `NOT_SUPPORTED` / `SESSION_BUSY` / `NO_MEMORY` / `PERMISSION_DENIED` 等名称**不同**，请以头文件为准）。

| 错误码 | 名称 | 值 | 说明 | 解决方法 |
|-------|------|----|------|---------|
| SPATIAL_RECON_STATUS_SUCCESS | 成功 | 0 | 操作成功 | 无需处理 |
| SPATIAL_RECON_STATUS_DEVICE_NOT_SUPPORT | 设备不支持 | 801 | 当前设备不支持空间重建 | `HMS_SpatialRecon_IsSupport` 预检，提示用户 |
| SPATIAL_RECON_STATUS_EXCEEDS_MAXIMUM | 超过最大帧数 | 1023700001 | 推送帧数超过上限 | 停止推帧 |
| SPATIAL_RECON_STATUS_INVALID_WORK_PATH | 工作路径无效 | 1023700002 | `workPath` 不可写或不存在 | 使用沙箱目录 `getContext(this).filesDir` |
| SPATIAL_RECON_STATUS_INVALID_FRAME_DATA | 帧数据无效 | 1023700003 | 图像尺寸/格式/内参/位姿不正确 | 确认 1080×1440 RGB、内参位姿非空 |
| SPATIAL_RECON_STATUS_STAGE_NOT_INITIALIZED | 阶段未初始化 | 1023700004 | 调用顺序错误（如未 StartSession 就 Save） | 按步骤1→10顺序调用 |
| SPATIAL_RECON_STATUS_STAGE_BUILDING | 仍在重建中 | 1023700005 | 重建未完成时调用保存 | 等待 `STAGE_FINISHED` |
| SPATIAL_RECON_STATUS_STAGE_NOT_FINISHED | 重建未完成 | 1023700006 | 重建未结束 | 轮询 `GetProgress` 等待完成 |
| SPATIAL_RECON_STATUS_FAILED | 重建失败 | 1023700007 | 内部错误或输入无效 | 查看日志，检查数据有效性 |

## 编译和修复问题

### 依赖声明（NAPI 共享库形态，非可执行文件）

实际 HarmonyOS 应用中，Spatial Recon C 接口需封装为 NAPI 共享库供 ArkTS 调用，**不能**用 `add_executable`。CMakeLists.txt 必须使用 `add_library(... SHARED ...)`，并链接 `libace_napi.z.so`。

```cmake
# entry/src/main/cpp/CMakeLists.txt
cmake_minimum_required(VERSION 3.5.0)
project(spatialrecon_native)

set(CMAKE_CXX_STANDARD 17)
include_directories(${CMAKE_CURRENT_SOURCE_DIR})

add_library(spatialrecon SHARED
    napi_init.cpp
)

# 关键：HMS NDK 库位于独立 sysroot（${HMOS_SDK_NATIVE}），与 OpenHarmony sysroot 分离。
# 且交叉编译下 CMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY，find_library 会返回 NOTFOUND，
# 因此必须用绝对路径直接指向 .so 文件。
if("${CMAKE_OHOS_ARCH_ABI}" STREQUAL "arm64-v8a")
    set(HMS_LIB_ARCH "aarch64-linux-ohos")
elseif("${CMAKE_OHOS_ARCH_ABI}" STREQUAL "armeabi-v7a")
    set(HMS_LIB_ARCH "arm-linux-ohos")
elseif("${CMAKE_OHOS_ARCH_ABI}" STREQUAL "x86_64")
    set(HMS_LIB_ARCH "x86_64-linux-ohos")
else()
    set(HMS_LIB_ARCH "${CMAKE_OHOS_ARCH_ABI}-linux-ohos")
endif()

set(HMS_LIB_DIR "${HMOS_SDK_NATIVE}/sysroot/usr/lib/${HMS_LIB_ARCH}")
target_link_libraries(spatialrecon PUBLIC
    ${HMS_LIB_DIR}/libspatial_recon_ndk.z.so
    ${HMS_LIB_DIR}/libarengine_ndk.z.so
    libace_napi.z.so
)
```

### NAPI 模块工程集成（四步，缺一不可）

1. **启用原生构建**：`entry/build-profile.json5` 的 `buildOption` 添加 `externalNativeOptions`：
```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": "-std=c++17 -fno-exceptions -fno-rtti",
      "cFlags": ""
    }
  }
}
```

2. **注册 NAPI 模块**：cpp 源码用 `napi_module` 注册，`nm_modname` 必须与库名一致（`spatialrecon` → `libspatialrecon.so`）：
```cpp
#include "napi/native_api.h"
static napi_module spatialreconModule = {
    .nm_version = 1, .nm_flags = 0, .nm_filename = nullptr,
    .nm_register_func = Init, .nm_modname = "spatialrecon",
    .nm_priv = ((void *)0), .reserved = {0},
};
extern "C" __attribute__((constructor)) void RegisterSpatialReconModule(void) {
    napi_module_register(&spatialreconModule);
}
```

3. **声明 TypeScript 类型**：`entry/src/main/ets/types/libspatialrecon.so/libspatialrecon.d.ts` 声明导出接口。

4. **ArkTS 导入与调用**：
```ts
import spatialrecon from 'libspatialrecon.so';
const result: string = spatialrecon.checkSupport();  // 必须显式标注 : string
```

### 环境要求
- HarmonyOS SDK: ≥6.1.0(23)（本技能以 6.1.1(24) 验证）
- 系统能力：`SystemCapability.Graphics.SpatialRecon`
- 库文件：`libspatial_recon_ndk.z.so`、`libarengine_ndk.z.so`（PushARFrame 路径）、`libace_napi.z.so`
- 头文件：`spatial/spatial_recon_interface.h`、`ar/ar_engine_core.h`

### 常见编译问题（已在本技能构建中实际遇到并修复）

**问题1：链接器找不到 HMS 库（`unable to find library -lspatial_recon_ndk.z` / `-larengine_ndk.z`）**
```
ld.lld: error: unable to find library -lspatial_recon_ndk.z
ld.lld: error: unable to find library -larengine_ndk.z
```
**原因**：`libspatial_recon_ndk.z.so` / `libarengine_ndk.z.so` 位于 **HMS sysroot**（`${HMOS_SDK_NATIVE}/sysroot/usr/lib/<triple>`），而 clang++ 默认 `--sysroot` 指向 **OpenHarmony sysroot**（`${OHOS_SDK_NATIVE}/sysroot`），不搜索 HMS 路径。`libnative_drm.so` 之所以能直接 `-lnative_drm`，是因为它恰好在 OpenHarmony sysroot 下；HMS Kit 的库则不行。
**解决方法**：CMakeLists 中用 `${HMOS_SDK_NATIVE}`（hvigor 注入的 CMake 变量）拼接绝对路径直接传给 `target_link_libraries`（见上文）。注意库名带 `.z` 中缀，文件全名为 `libspatial_recon_ndk.z.so`。

**问题2：`find_library` 返回 `NOTFOUND`**
```
CMake Error: The following variables are used in this project, but they are set to NOTFOUND:
spatial_recon_lib
```
**原因**：交叉编译工具链设置 `CMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY`，`find_library` 仅在 `CMAKE_FIND_ROOT_PATH`（`.cxx/.../hvigor/<abi>`）内搜索，不会搜索 HMS sysroot 绝对路径。
**解决方法**：放弃 `find_library`，改用绝对路径字符串直接传入 `target_link_libraries`（绝对路径绕过 find 机制）。

**问题3：ABI 名与 sysroot 目录名不匹配**
```
Spatial Recon lib not found: .../sysroot/usr/lib/arm64-v8a-linux-ohos/libspatial_recon_ndk.z.so
```
**原因**：`CMAKE_OHOS_ARCH_ABI` 为 `arm64-v8a`（Android 风格 ABI 名），但 sysroot lib 目录使用 GNU 三元组 `aarch64-linux-ohos`。
**解决方法**：在 CMakeLists 中做映射：`arm64-v8a`→`aarch64-linux-ohos`、`armeabi-v7a`→`arm-linux-ohos`、`x86_64`→`x86_64-linux-ohos`（见上文完整 CMakeLists）。

**问题4：ArkTS `Property 'getContext' does not exist on type 'Index'`**
```
ArkTS Compiler Error: Property 'getContext' does not exist on type 'Index'. Did you mean 'getUIContext'?
```
**原因**：`@Entry @Component` 结构体上没有 `this.getContext()` 方法。
**解决方法**：使用全局函数 `getContext(this).filesDir`（返回 `common.Context`），并显式标注类型：
```ts
const workPath: string = getContext(this).filesDir;
const modelFile: string = `${workPath}/reconstruction.ply`;
```
（注：`getContext` 在高版本 SDK 标记 deprecated，可改用 `UIAbility.context` 经 AppStorage 传递，但当前仍可用。）

**问题5：ArkTS 严格模式禁止 `any`/`unknown`（`arkts-no-any-unknown`）**
```
Use explicit types instead of "any", "unknown"
```
**原因**：NAPI 模块在当前 SDK 下"未验证"（WARN: module for 'libspatialrecon.so' is not verified），其 `.d.ts` 声明的返回类型会被推断为 `any`；裸 `const x = napi.func()` 触发该规则。
**解决方法**：对 NAPI 调用结果显式标注类型，如 `const result: string = spatialrecon.checkSupport();`；`JSON.parse` 结果用 `const obj: ESObject = JSON.parse(raw)`（`ESObject` 是 ArkTS 内置类型，不受该规则限制）。

**问题6：CMake 对象文件路径超长（构建中断在 BuildNativeWithCmake）**
```
CMake Warning: The object file directory ... has 271 characters.
ninja: error: build.ninja: loading 'CMakeFiles/rules.ninja': The system cannot find the path specified.
```
**原因**：工程位于层级很深的目录时，`.cxx/.../CMakeFiles/.../*.o` 全路径超过 CMake 250 字符上限（`CMAKE_OBJECT_PATH_MAX`）；构建时 hvigor 会把 junction 解析回真实长路径仍会超限。
**解决方法**：在短路径下构建。例如用 `robocopy` 将源码（排除 `build`/`.cxx`/`.hvigor`/`node_modules`/`oh_modules`）镜像到 `C:\xxx`，在该目录构建；构建成功后源码已在原工作目录，无需回拷（构建产物留在短路径即可）。对象文件全路径应控制在 250 字符以内。

**问题7：找不到头文件**
```
fatal error: 'spatial/spatial_recon_interface.h' file not found
```
**原因**：未安装 HMS Native SDK 或 SDK 版本低于 6.1.0(23)。
**解决方法**：确认 `DEVECO_SDK_HOME` 指向的 `default/hms/native/sysroot/usr/include/spatial/spatial_recon_interface.h` 存在；CMake 工具链（`hmos.toolchain.cmake`）会自动把 HMS sysroot 加入 include 路径，无需手动 `include_directories`。

**问题8：无真实设备时部分步骤返回非 SUCCESS（预期行为）**
`HMS_SpatialRecon_IsSupport` 在模拟器/不支持设备返回 `DEVICE_NOT_SUPPORT(801)`；`PushFrame` 在数据无效时返回 `INVALID_FRAME_DATA`；`StartSession` 在无有效关键帧时返回 `FAILED`。这些是运行期预期行为，不影响编译验证。示例流程设计为保证单步失败不中断后续步骤（仅当 `CreateSession` 失败时跳过依赖步骤）。

## 常见问题与解决方法

### Q1：图像尺寸不是1080x1440会怎样？
**原因**：Spatial Recon Kit仅支持宽度1080像素、高度1440像素的图像输入。
**解决方法**：在推送前缩放至1080×1440；使用AR Engine时设置 `HMS_AREngine_ARConfig_SetPreviewSize(arSession, arConfig, 1080, 1440)`。其他尺寸会导致 `INVALID_FRAME_DATA` 或未定义行为。

### Q2：推送数据帧时返回 `SPATIAL_RECON_STATUS_INVALID_FRAME_DATA`
**解决方法**：检查内参（focalX/Y、principalX/Y）非零、`imageData` 非空、图像为 1080×1440 RGB、`position[3]` 与 `rotation[4]`（四元数，w 分量建议为1）有效；使用AR Engine时确认已调用 `HMS_AREngine_ARSession_Update`。

### Q3：`StartSession` 之后再 `PushFrame` 失败
**原因**：建模期间不可再推帧（头文件注：If `HMS_SpatialRecon_StartSession` is called, frame data will no longer be successfully pushed）。
**解决方法**：在 `StartSession` 之前完成所有 `PushFrame` / `PushARFrame`。

### Q4：`SaveResultToFile` 返回错误
**原因**：未在 `STAGE_FINISHED` 后调用，或 `modelFile` 路径不可写。
**解决方法**：先用 `GetProgress` 确认 `stage == SPATIAL_RECON_STAGE_FINISHED`；`modelFile` 用沙箱路径（`getContext(this).filesDir` 拼接）。

### Q5：设备过热导致卡顿
**解决方法**：订阅 `COMMON_EVENT_THERMAL_LEVEL_CHANGED`；高温时 `PauseSession`，温度回落后 `ResumeSession`；提供 UI 开关让用户手动控制。

### Q6：如何正确设置 RunningMode？
**解决方法**：`SetRunningMode(session, mode)` **必须传 session 指针**（两个参数），在 `StartSession` 之后、重建结束之前调用。前台 `SPATIAL_RECON_RUNNING_FOREGROUND_MODE`，后台 `SPATIAL_RECON_RUNNING_BACKGROUND_MODE`，在 `onForeground` / `onBackground` 回调中切换。

### Q7：`HMS_SpatialRecon_RegisterNGCallbackFunc` 找不到？
**原因**：该接口与 `HMS_SpatialReconNGCallbackFunc` 为 26.0.0+ 特性，当前 SDK（6.1.1(24)）头文件 `spatial/spatial_recon_interface.h` 中**未提供**。
**解决方法**：使用旧风格 `HMS_SpatialReconCallbackFunc`，直接作为 `StartSession` / `SaveResultToFile` 的第三参数传入；当前 SDK 下不存在 NG 回调与旧回调的覆盖关系。

### Q8：DataFrame 用 `pose[16]` 还是 `position[3]`+`rotation[4]`？
**原因**：本 Kit 的 `HMS_SpatialRecon_DataFrame` 位姿字段为 `position[3]`（相机位置 x,y,z）与 `rotation[4]`（四元数 x,y,z,w），**不是** 4×4 矩阵 `pose[16]`。
**解决方法**：按头文件结构体定义组装（见步骤4示例代码）。

## 输出结果报告

执行完成后输出以下信息（示例为无真实设备/相机的演示环境，部分步骤返回非 SUCCESS 属预期行为）：

```json
{
  "status": "success",
  "modelType": "SPATIAL_RECON_MODEL_TYPE_GS",
  "supported": true,
  "workPath": "/data/storage/el2/base/haps/entry/files",
  "modelFile": "/data/storage/el2/base/haps/entry/files/reconstruction_custom.ply",
  "imageSize": "1080x1440",
  "frameCount": 5,
  "pushedSuccess": 5,
  "lastCallbackStatus": 0,
  "lastCallbackName": "SPATIAL_RECON_STATUS_SUCCESS",
  "steps": [
    {"step": "HMS_SpatialRecon_IsSupport", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS"},
    {"step": "HMS_SpatialRecon_CreateSession", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS", "workPath": "..."},
    {"step": "HMS_SpatialRecon_PushFrame", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS", "frameIndex": 0, "pushedTotal": 1},
    {"step": "HMS_SpatialRecon_StartSession", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS", "modelFormat": "PLY"},
    {"step": "HMS_SpatialRecon_SetRunningMode", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS", "mode": "FOREGROUND"},
    {"step": "HMS_SpatialRecon_GetProgress", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS", "progress": 0.0, "stage": "BUILDING"},
    {"step": "HMS_SpatialRecon_PauseSession", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS"},
    {"step": "HMS_SpatialRecon_ResumeSession", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS"},
    {"step": "HMS_SpatialRecon_SaveResultToFile", "code": 1023700006, "name": "SPATIAL_RECON_STATUS_STAGE_NOT_FINISHED"},
    {"step": "HMS_SpatialRecon_DestroySession", "code": 0, "name": "SPATIAL_RECON_STATUS_SUCCESS"}
  ],
  "apiUsed": [
    "HMS_SpatialRecon_IsSupport",
    "HMS_SpatialRecon_CreateSession",
    "HMS_SpatialRecon_PushFrame",
    "HMS_SpatialRecon_PushARFrame",
    "HMS_SpatialRecon_StartSession",
    "HMS_SpatialRecon_SetRunningMode",
    "HMS_SpatialRecon_GetProgress",
    "HMS_SpatialRecon_PauseSession",
    "HMS_SpatialRecon_ResumeSession",
    "HMS_SpatialRecon_SaveResultToFile",
    "HMS_SpatialRecon_GetRefinedFrame",
    "HMS_SpatialRecon_DestroySession",
    "HMS_AREngine_ARSession_Create",
    "HMS_AREngine_ARConfig_Create",
    "HMS_AREngine_ARConfig_SetPreviewSize",
    "HMS_AREngine_ARConfig_SetUpdateMode",
    "HMS_AREngine_ARConfig_SetFocusMode",
    "HMS_AREngine_ARSession_Configure",
    "HMS_AREngine_ARFrame_Create",
    "HMS_AREngine_ARSession_Update"
  ]
}
```

> 说明：上述 error code 与 name 仅为典型演示值，实际值取决于设备是否支持、是否接入真实相机/AR 数据。流程设计保证单步失败不中断后续步骤（仅当 `CreateSession` 失败时跳过依赖步骤）。

## 参考文档

- [重建三维场景开发指南（C/C++）](references/spatial-recon-c-spatial-recon-pipeline.md)
- [API参考：spatial_recon_interface.h](references/capi-spatial-recon-interface-h.md)
- [HMS_SpatialRecon_DataFrame 结构体](references/capi-spatialrecon-hms-spatialrecon-dataframe.md)

## 完整示例代码

- [C++完整示例：使用AR Engine重建](assets/spatial_recon_ar_engine_example.cpp)
- [C++完整示例：使用自定义数据帧重建](assets/spatial_recon_custom_frame_example.cpp)
