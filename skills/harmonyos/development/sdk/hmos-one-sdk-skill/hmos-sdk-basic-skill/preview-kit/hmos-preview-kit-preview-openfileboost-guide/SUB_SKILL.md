---
name: hmos-preview-kit-preview-openfileboost-guide
description: 提供HarmonyOS文件打开加速能力，支持应用注册文件预加载回调、文件扫描回调和动态参数配置，缩短文件打开时间，适用于文档编辑器、图片查看器等需要快速打开文件的场景，仅在PC/2in1设备上可用
---

# 文件打开加速技能

## 功能描述

本技能提供HarmonyOS文件打开加速功能的完整实现方案，通过预加载机制和文件扫描加速，显著缩短用户打开文件的时间，提升应用响应速度和用户体验。

### 核心能力

1. **文件预加载**：系统预测用户可能打开的文件，提前加载到内存，减少打开延迟
2. **文件扫描加速**：应用扫描文件并同步结果给加速服务，提升预加载准确性
3. **动态参数配置**：应用可根据需求定制预加载策略（文件后缀、大小范围）
4. **服务可用性查询**：查询加速特性是否使能
5. **操作事件上报**：上报文件操作事件，优化预测算法

### 版本要求

- 基础预加载功能：5.0.3(15)版本开始
- 文件扫描、动态参数配置、可用性查询、事件上报：26.0.0版本开始
- 设备要求：仅支持PC/2in1设备
- 系统能力：SystemCapability.PCService.OpenFileBoost

> **重要（SDK可用性提示）**：经实测，DevEco Studio 6.1.1（API 24）的 HMS native sysroot 中 `PreviewKit/open_file_boost.h` 仅包含基础预加载接口（`HMS_OpenFileBoost_*`，introduced=15.0.0），即 `HMS_OpenFileBoost_RegisterFilePreload`、`HMS_OpenFileBoost_UnregisterFilePreload`、`HMS_OpenFileBoost_NotifyPreloadHit`、`HMS_OpenFileBoost_GetFdFromPreloadFileInfo`、`HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo`。本文档步骤4-9、步骤8中提到的 `HMS_Preview_OpenFileBoost_*`（SupportFile/Options/IsEnabled/NotifyFileOperation）和 `HMS_Preview_FileScanBoost_*`（文件扫描）接口需要 API 26 及以上的 SDK，当前 6.1.1(24) SDK 头文件中**未声明**这些符号，直接调用会导致编译失败（`use of undeclared identifier`）。若你的目标 SDK 低于 26，请仅使用基础预加载接口完成步骤2、3、7、10；高级接口需在 API 26+ 的 SDK 下编译。

## 使用场景

### 触发词
- "文件打开加速"
- "文件预加载"
- "文件扫描加速"
- "优化文件打开速度"
- "Preview Kit"
- "OpenFileBoost"

### 能做
- 注册和取消注册文件预加载回调，接收系统推荐的预加载文件
- 配置支持预加载的文件类型和大小范围
- 实现文件扫描回调，向系统报告扫描结果
- 查询文件打开加速服务是否可用
- 上报文件操作事件和预加载命中事件
- 获取预加载文件的文件描述符和沙箱路径

### 绝不做
- 不支持移动设备（仅PC/2in1设备）
- 不处理非文件类型的预加载
- 不支持后台应用强制预加载
- 不提供文件内容解析功能
- 不替代应用的文件管理逻辑

### 补充
- 需要申请ohos.permission.PRELOAD_FILE权限（受限权限）
- 应用需在合适的生命周期注册和注销回调
- 预加载回调需同步完成处理
- 文件扫描结果需准确上报资源消耗

## 调用规范和规则

### 输入约束
- 文件路径：必须是有效的沙箱路径，最大长度1024字符
- 文件后缀：必须是有效的文件扩展名（如.pptx、.docx）
- 文件大小范围：最小1KB，最大无限制
- 回调函数：必须提供有效的回调函数指针
- 缓冲区大小：必须足够容纳路径信息

### 执行约束
- 最大预加载文件数：由系统内存和策略决定
- 回调执行时间：必须在回调上下文中同步完成，建议<100ms
- 文件描述符生命周期：仅在回调上下文有效
- 注册时机：应用启动后尽早注册
- 注销时机：应用退出前必须注销

### 内容约束
- 禁止在回调中执行耗时操作（网络请求、大量计算）
- 禁止在回调中阻塞系统线程
- 禁止保存fileInfo指针供回调外使用
- 禁止在未注册状态下调用相关接口
- 禁止使用无效的文件描述符

### 降级约束
- 服务不可用：降级到普通文件打开流程
- 权限未授予：提示用户授权或禁用加速功能
- 内存不足：系统自动取消部分预加载，应用应正确处理取消回调
- 预加载失败：不影响正常文件打开功能

## 调用流程和步骤

### 步骤1：开发准备

**前置校验**：
1. 检查目标设备是否支持SystemCapability.PCService.OpenFileBoost系统能力
2. 确认设备类型为PC/2in1
3. 确认API版本符合要求（基础功能>=5.0.3(15)，高级功能>=26.0.0）

**权限配置**：
在module.json5文件中添加权限声明：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.PRELOAD_FILE"
    }
  ]
}
```

**依赖配置**：
`libopen_file_boost.so` 位于 HMS native sysroot（`sdk/default/hms/native/sysroot/usr/lib/<arch>/`），**不在** OpenHarmony 默认 sysroot 中，直接 `-lopen_file_boost` 会报 `unable to find library -lopen_file_boost`。需在 CMakeLists.txt 中用 `find_library` 指向 HMS sysroot，并做 ABI→目录名映射（arm64-v8a→aarch64-linux-ohos，armeabi-v7a→arm-linux-ohos，x86_64→x86_64-linux-ohos）：
```cmake
cmake_minimum_required(VERSION 3.5)
project(openfileboost_napi)
set(CMAKE_CXX_STANDARD 17)

# HMOS_SDK_NATIVE 由 HarmonyOS CMake 工具链注入（sdk/default/hms/native）
if(NOT HMOS_SDK_NATIVE)
    set(HMOS_SDK_NATIVE "$ENV{DEVECO_HOME}/sdk/default/hms/native")
endif()

if(OHOS_ARCH STREQUAL "arm64-v8a")
    set(HMS_LIB_ARCH "aarch64-linux-ohos")
elseif(OHOS_ARCH STREQUAL "armeabi-v7a")
    set(HMS_LIB_ARCH "arm-linux-ohos")
elseif(OHOS_ARCH STREQUAL "x86_64")
    set(HMS_LIB_ARCH "x86_64-linux-ohos")
else()
    set(HMS_LIB_ARCH "${OHOS_ARCH}")
endif()

find_library(open_file_boost-lib
    open_file_boost
    PATHS "${HMOS_SDK_NATIVE}/sysroot/usr/lib/${HMS_LIB_ARCH}"
    NO_DEFAULT_PATH)

add_library(openfileboost_napi SHARED napi_init.cpp open_file_boost_native.cpp)

target_include_directories(openfileboost_napi PRIVATE
    "${HMOS_SDK_NATIVE}/sysroot/usr/include")

target_link_libraries(openfileboost_napi PUBLIC
    libace_napi.z.so
    ${open_file_boost-lib}
)
```

> **ArkTS 工程集成说明**：OpenFileBoost 是 C/C++ API，在 ArkTS 应用中无法直接调用，必须通过 NAPI 封装为 native 模块。完整流程：
> 1. 在 `entry/build-profile.json5` 的 `buildOption` 中添加 `externalNativeOptions.path` 指向 `./src/main/cpp/CMakeLists.txt`；
> 2. 在 `entry/src/main/cpp/` 下创建 CMakeLists.txt、`napi_init.cpp`（含 `napi_module_register`，`nm_modname` 例如 `openfileboost_napi`）、业务 cpp 文件；
> 3. 把回调（`AppQueryAppStateCb`、`AppOnFilePreload`、`AppCancelFilePreload`）和注册/注销/通知函数放在业务 cpp 中，**并在对应头文件中声明所有跨文件调用的函数**，否则 NAPI 层调用会报 `use of undeclared identifier`；
> 4. ArkTS 侧通过 `import xxx from 'lib.openfileboost_napi.so'` 导入并调用（首次编译会有 "module not verified" 的 WARN，属正常，不影响出包）；
> 5. 在 `module.json5` 的 `requestPermissions` 中声明 `ohos.permission.PRELOAD_FILE` 并提供 `reason` 字符串资源。

**头文件引用**：
```cpp
#include "PreviewKit/open_file_boost.h"
```

### 步骤2：实现回调函数

**应用状态查询回调**：
```cpp
OpenFileBoost_AppState AppQueryAppStateCb(void)
{
    if (CanPreload()) {
        return OPEN_FILE_BOOST_APP_STATE_ALLOW_PRELOAD;
    } else {
        return OPEN_FILE_BOOST_APP_STATE_REJECT_PRELOAD;
    }
}
```

**文件预加载回调**：
```cpp
#define MAX_BUFFER_LENGTH 1024

OpenFileBoost_CbErrCode AppOnFilePreload(void* fileInfo)
{
    int32_t fileDescriptor = 0;
    OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
        fileInfo, &fileDescriptor);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        return OPEN_FILE_BOOST_CALLBACK_FAILURE;
    }
    
    char sandboxPath[MAX_BUFFER_LENGTH] = {0};
    ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
        fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        return OPEN_FILE_BOOST_CALLBACK_FAILURE;
    }
    
    // 同步预加载文件（示例：读取文件头部信息）
    // 应用自定义预加载逻辑
    PreloadFileContent(fileDescriptor, sandboxPath);
    
    return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
}
```

**取消预加载回调**：
```cpp
OpenFileBoost_CbErrCode AppCancelFilePreload(void* fileInfo)
{
    int32_t fileDescriptor = 0;
    OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
        fileInfo, &fileDescriptor);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        return OPEN_FILE_BOOST_CALLBACK_FAILURE;
    }
    
    char sandboxPath[MAX_BUFFER_LENGTH] = {0};
    ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
        fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        return OPEN_FILE_BOOST_CALLBACK_FAILURE;
    }
    
    // 取消预加载逻辑
    CancelFilePreload(fileDescriptor, sandboxPath);
    
    return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
}
```

### 步骤3：注册文件预加载回调（基础版本）

**示例代码**：
```cpp
OpenFileBoost_ErrCode RegisterBasicPreload()
{
    OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_RegisterFilePreload(
        AppQueryAppStateCb,
        AppOnFilePreload,
        AppCancelFilePreload);
    
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        // 注册失败处理
        OH_LOG_ERROR(LOG_APP, "Register preload failed: %{public}d", ret);
        return ret;
    }
    
    OH_LOG_INFO(LOG_APP, "Register preload success");
    return OPEN_FILE_BOOST_SUCCESS;
}
```

### 步骤4：注册文件预加载回调（带配置选项）

**创建支持文件配置**：
```cpp
OpenFileBoost_ErrCode RegisterPreloadWithOption()
{
    OpenFileBoost_SupportFile* supportFiles[2] = {nullptr};
    
    // 创建.pptx文件配置（20KB-2MB）
    OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_SupportFileCreate(
        ".pptx", 5, 20 * 1024, 2 * 1024 * 1024, &supportFiles[0]);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Create support file failed: %{public}d", ret);
        return ret;
    }
    
    // 创建.docx文件配置（5KB-2MB）
    ret = HMS_Preview_OpenFileBoost_SupportFileCreate(
        ".docx", 5, 5 * 1024, 2 * 1024 * 1024, &supportFiles[1]);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[0]);
        OH_LOG_ERROR(LOG_APP, "Create support file failed: %{public}d", ret);
        return ret;
    }
    
    // 创建选项
    OpenFileBoost_Options* options = nullptr;
    ret = HMS_Preview_OpenFileBoost_OptionsCreate(&options);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[0]);
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[1]);
        OH_LOG_ERROR(LOG_APP, "Create options failed: %{public}d", ret);
        return ret;
    }
    
    // 添加文件类型到选项
    ret = HMS_Preview_OpenFileBoost_OptionsAddSupportFile(options, supportFiles[0]);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        HMS_Preview_OpenFileBoost_OptionsDestroy(options);
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[0]);
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[1]);
        OH_LOG_ERROR(LOG_APP, "Add support file failed: %{public}d", ret);
        return ret;
    }
    
    ret = HMS_Preview_OpenFileBoost_OptionsAddSupportFile(options, supportFiles[1]);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        HMS_Preview_OpenFileBoost_OptionsDestroy(options);
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[0]);
        HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[1]);
        OH_LOG_ERROR(LOG_APP, "Add support file failed: %{public}d", ret);
        return ret;
    }
    
    // 注册预加载回调
    ret = HMS_Preview_OpenFileBoost_RegisterFilePreloadWithOption(
        AppQueryAppStateCb,
        AppOnFilePreload,
        AppCancelFilePreload,
        options);
    
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Register preload with option failed: %{public}d", ret);
    } else {
        OH_LOG_INFO(LOG_APP, "Register preload with option success");
    }
    
    // 清理资源
    HMS_Preview_OpenFileBoost_OptionsDestroy(options);
    HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[0]);
    HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFiles[1]);
    
    return ret;
}
```

### 步骤5：查询加速特性是否可用

**示例代码**：
```cpp
void CheckBoostEnabled()
{
    bool isEnabled = HMS_Preview_OpenFileBoost_IsEnabled();
    if (isEnabled) {
        OH_LOG_INFO(LOG_APP, "OpenFileBoost feature is enabled");
        // 可以启用加速相关功能
    } else {
        OH_LOG_INFO(LOG_APP, "OpenFileBoost feature is disabled");
        // 降级到普通文件打开流程
    }
}
```

### 步骤6：上报文件操作事件

**创建文件操作信息并上报**：
```cpp
OpenFileBoost_ErrCode ReportFileOperation(const char* filePath, const char* operationType)
{
    OpenFileBoost_FileOperationInfo* fileOpInfo = nullptr;
    OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_FileOperationInfoCreate(
        filePath, static_cast<uint32_t>(strlen(filePath)),
        operationType, static_cast<uint32_t>(strlen(operationType)),
        &fileOpInfo);
    
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Create file operation info failed: %{public}d", ret);
        return ret;
    }
    
    ret = HMS_Preview_OpenFileBoost_NotifyFileOperation(fileOpInfo);
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Notify file operation failed: %{public}d", ret);
    } else {
        OH_LOG_INFO(LOG_APP, "Notify file operation success");
    }
    
    HMS_Preview_OpenFileBoost_FileOperationInfoDestroy(fileOpInfo);
    return ret;
}

// 使用示例
void OnUserOpenFile(const char* filePath)
{
    ReportFileOperation(filePath, "open");
}
```

### 步骤7：上报预加载命中事件

**示例代码**：
```cpp
OpenFileBoost_ErrCode NotifyPreloadHit(int32_t fd, const char* sandboxPath)
{
    OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_NotifyPreloadHit(
        fd, const_cast<char*>(sandboxPath), static_cast<int32_t>(strlen(sandboxPath)));
    
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Notify preload hit failed: %{public}d", ret);
        return ret;
    }
    
    OH_LOG_INFO(LOG_APP, "Notify preload hit success");
    return OPEN_FILE_BOOST_SUCCESS;
}
```

### 步骤8：实现文件扫描回调（26.0.0+）

**文件扫描回调函数**：
```cpp
FileScanBoost_CbErrCode AppOnFileScan(int32_t fd, const char* path, uint32_t pathLen)
{
    // 在回调中同步完成文件扫描
    // 返回FILE_SCAN_BOOST_CALLBACK_SUCCESS表示接受扫描任务
    // 返回其他值表示拒绝
    
    OH_LOG_INFO(LOG_APP, "File scan task received: fd=%{public}d, path=%{public}s", fd, path);
    
    // 执行文件扫描逻辑
    FileScanBoost_ScanResult* scanResult = nullptr;
    FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanResultCreate(&scanResult);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        return FILE_SCAN_BOOST_CALLBACK_FAILURE;
    }
    
    // 设置扫描状态为成功
    res = HMS_Preview_FileScanBoost_ScanResultSetState(
        scanResult, FILE_SCAN_BOOST_SCAN_STATE_SUCCESS);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
        return FILE_SCAN_BOOST_CALLBACK_FAILURE;
    }
    
    // 设置最大原子耗时（单位：ms）
    res = HMS_Preview_FileScanBoost_ScanResultSetMaxAtomicTime(scanResult, 1500);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
        return FILE_SCAN_BOOST_CALLBACK_FAILURE;
    }
    
    // 设置内存占用（单位：MB）
    res = HMS_Preview_FileScanBoost_ScanResultSetMemSize(scanResult, 3);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
        return FILE_SCAN_BOOST_CALLBACK_FAILURE;
    }
    
    // 向系统报告扫描结果
    res = HMS_Preview_FileScanBoost_ReportScanResult(
        path, pathLen, scanResult);
    
    HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
    
    return (res == FILE_SCAN_BOOST_SUCCESS) ? 
        FILE_SCAN_BOOST_CALLBACK_SUCCESS : FILE_SCAN_BOOST_CALLBACK_FAILURE;
}
```

### 步骤9：注册文件扫描回调

**示例代码**：
```cpp
FileScanBoost_ErrCode RegisterFileScan()
{
    // 创建扫描选项
    FileScanBoost_ScanOption* scanOption = nullptr;
    FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanOptionCreate(&scanOption);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Create scan option failed: %{public}d", res);
        return res;
    }
    
    // 添加支持的文件类型
    res = HMS_Preview_FileScanBoost_ScanOptionAddSupportFile(scanOption, "xlsx", 4);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Add support file failed: %{public}d", res);
        HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
        return res;
    }
    
    res = HMS_Preview_FileScanBoost_ScanOptionAddSupportFile(scanOption, "xls", 3);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Add support file failed: %{public}d", res);
        HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
        return res;
    }
    
    // 注册文件扫描回调
    res = HMS_Preview_FileScanBoost_RegisterFileScan(AppOnFileScan, scanOption);
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Register file scan failed: %{public}d", res);
    } else {
        OH_LOG_INFO(LOG_APP, "Register file scan success");
    }
    
    // 销毁扫描选项
    HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
    
    return res;
}
```

### 步骤10：注销回调

**注销文件预加载回调**：
```cpp
void UnregisterFilePreload()
{
    OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_UnregisterFilePreload();
    if (ret != OPEN_FILE_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Unregister preload failed: %{public}d", ret);
    } else {
        OH_LOG_INFO(LOG_APP, "Unregister preload success");
    }
}
```

**注销文件扫描回调**：
```cpp
void UnregisterFileScan()
{
    FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_UnregisterFileScan();
    if (res != FILE_SCAN_BOOST_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Unregister file scan failed: %{public}d", res);
    } else {
        OH_LOG_INFO(LOG_APP, "Unregister file scan success");
    }
}
```

### 步骤11：错误处理

**统一错误处理**：
```cpp
const char* GetErrorMessage(OpenFileBoost_ErrCode errorCode)
{
    switch (errorCode) {
        case OPEN_FILE_BOOST_SUCCESS:
            return "Success";
        case OPEN_FILE_BOOST_PERMISSION_NOT_GRANTED:
            return "Permission not granted";
        case OPEN_FILE_BOOST_INVALID_PARAM:
            return "Invalid parameter";
        case OPEN_FILE_BOOST_INTERNAL_ERROR:
            return "Internal error";
        case OPEN_FILE_BOOST_INSUFFICIENT_BUFFER:
            return "Insufficient buffer";
        case OPEN_FILE_BOOST_SERVICE_UNAVAILABLE:
            return "Service unavailable";
        case OPEN_FILE_BOOST_NO_MEMORY:
            return "No memory";
        default:
            return "Unknown error";
    }
}

void HandleError(OpenFileBoost_ErrCode errorCode, const char* operation)
{
    OH_LOG_ERROR(LOG_APP, "%{public}s failed: %{public}s (%{public}d)",
        operation, GetErrorMessage(errorCode), errorCode);
    
    // 根据错误码进行降级处理
    switch (errorCode) {
        case OPEN_FILE_BOOST_PERMISSION_NOT_GRANTED:
            // 提示用户授权
            break;
        case OPEN_FILE_BOOST_SERVICE_UNAVAILABLE:
            // 降级到普通模式
            break;
        case OPEN_FILE_BOOST_NO_MEMORY:
            // 释放资源后重试
            break;
        default:
            break;
    }
}
```

## 错误码说明

### OpenFileBoost错误码

| 错误码 | 值 | 说明 | 解决方法 |
|-------|-----|------|---------|
| OPEN_FILE_BOOST_SUCCESS | 0 | 成功 | 无需处理 |
| OPEN_FILE_BOOST_PERMISSION_NOT_GRANTED | 201 | 未授权 | 检查module.json5中是否添加ohos.permission.PRELOAD_FILE权限 |
| OPEN_FILE_BOOST_INVALID_PARAM | 401 | 无效输入参数 | 检查参数是否为空、缓冲区大小是否足够 |
| OPEN_FILE_BOOST_INTERNAL_ERROR | 1017200001 | 内部错误 | 重试或降级到普通文件打开流程 |
| OPEN_FILE_BOOST_INSUFFICIENT_BUFFER | 1017200002 | 缓冲区不足 | 增加缓冲区大小，建议使用MAX_BUFFER_LENGTH(1024) |
| OPEN_FILE_BOOST_SERVICE_UNAVAILABLE | 1017200003 | 服务不可用 | 检查设备是否支持，降级到普通流程 |
| OPEN_FILE_BOOST_NO_MEMORY | 1017200004 | 内存不足 | 释放资源后重试或取消部分预加载 |

### OpenFileBoost回调错误码

| 错误码 | 值 | 说明 | 解决方法 |
|-------|-----|------|---------|
| OPEN_FILE_BOOST_CALLBACK_SUCCESS | 0 | 回调执行成功 | 无需处理 |
| OPEN_FILE_BOOST_CALLBACK_FAILURE | 1017210000 | 回调执行失败 | 检查回调逻辑，返回失败状态 |

### FileScanBoost错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| FILE_SCAN_BOOST_SUCCESS | 成功 | 无需处理 |
| FILE_SCAN_BOOST_ERROR_ALREADY_REGISTERED | 已注册 | 先注销再注册 |
| FILE_SCAN_BOOST_ERROR_NOT_REGISTERED | 未注册 | 先注册再操作 |
| FILE_SCAN_BOOST_ERROR_INVALID_PARAM | 无效参数 | 检查参数有效性 |
| FILE_SCAN_BOOST_ERROR_NO_MEMORY | 内存不足 | 释放资源后重试 |

## 编译和修复问题

### 依赖声明
`libopen_file_boost.so` 位于 HMS native sysroot（不在默认 OpenHarmony sysroot），简单的 `find_library(open_file_boost-lib open_file_boost)` 会因搜索路径不含 HMS sysroot 而失败。需显式指定 PATHS 并做 ABI 映射（完整模板见上文"步骤1：依赖配置"）：
```cmake
# 关键片段（完整版见 步骤1 依赖配置）
if(NOT HMOS_SDK_NATIVE)
    set(HMOS_SDK_NATIVE "$ENV{DEVECO_HOME}/sdk/default/hms/native")
endif()
# arm64-v8a -> aarch64-linux-ohos；armeabi-v7a -> arm-linux-ohos；x86_64 -> x86_64-linux-ohos
find_library(open_file_boost-lib open_file_boost
    PATHS "${HMOS_SDK_NATIVE}/sysroot/usr/lib/${HMS_LIB_ARCH}" NO_DEFAULT_PATH)
target_link_libraries(openfileboost_napi PUBLIC libace_napi.z.so ${open_file_boost-lib})
```

### 环境要求
- HarmonyOS SDK：>=5.0.3(15)（基础功能）或 >=26.0.0（完整功能）
- 设备类型：PC/2in1设备
- 系统能力：SystemCapability.PCService.OpenFileBoost
- 权限：ohos.permission.PRELOAD_FILE（受限权限）

### 常见编译问题

**问题1：找不到open_file_boost.h头文件**
```
fatal error: PreviewKit/open_file_boost.h: No such file or directory
```
**解决方法**：
- 确认HarmonyOS SDK版本>=5.0.3(15)
- 检查SDK路径配置是否正确
- 在CMakeLists.txt中添加正确的include路径

**问题2：链接libopen_file_boost.so失败**
```
ld.lld: error: unable to find library -lopen_file_boost
```
**原因**：该 so 位于 HMS native sysroot（`sdk/default/hms/native/sysroot/usr/lib/<arch>/`），不在 OpenHarmony 默认 sysroot，`-lopen_file_boost` 默认搜索路径找不到。
**解决方法**：
- 在 CMakeLists.txt 中用 `find_library` 并通过 `PATHS "${HMOS_SDK_NATIVE}/sysroot/usr/lib/${HMS_LIB_ARCH}"` 显式定位（见步骤1依赖配置）
- `HMOS_SDK_NATIVE` 由 HarmonyOS CMake 工具链注入，无需手动设置；`HMS_LIB_ARCH` 需按 ABI 映射（arm64-v8a→aarch64-linux-ohos）
- 不要直接写 `target_link_libraries(... libopen_file_boost.so)`，那会按文件名查找仍失败

**问题5：NAPI层调用业务函数报 use of undeclared identifier**
```
error: use of undeclared identifier 'NativeRegisterFilePreload'
```
**原因**：把回调/业务实现放在单独 .cpp 文件，但未在头文件中声明这些函数，NAPI init 文件 include 头文件后找不到符号。
**解决方法**：
- 在 `open_file_boost_native.h` 中声明所有跨文件调用的函数（如 `int32_t NativeRegisterFilePreload();`、`int32_t NativeUnregisterFilePreload();`、`int32_t NativeNotifyPreloadHit(int32_t, const std::string&);`）
- NAPI init 文件 `#include "open_file_boost_native.h"` 后即可调用

**问题6：调用 HMS_Preview_OpenFileBoost_* / HMS_Preview_FileScanBoost_* 报 undeclared**
```
error: use of undeclared identifier 'HMS_Preview_OpenFileBoost_SupportFileCreate'
```
**原因**：这些接口属于 API 26+，当前 SDK（如 6.1.1(24)）头文件 `open_file_boost.h` 中**未声明**。
**解决方法**：
- 确认目标 SDK 版本 >= 26.0.0；低于该版本时仅使用基础接口 `HMS_OpenFileBoost_*`
- 不要在低版本 SDK 下调用高级接口，否则编译失败
- 可用 `#if` 宏或 CMake 选项做版本隔离，条件启用高级特性

**问题3：权限未授予**
```
OPEN_FILE_BOOST_PERMISSION_NOT_GRANTED (201)
```
**解决方法**：
- 在module.json5中添加权限声明
- ohos.permission.PRELOAD_FILE为受限权限，需申请ACL权限

**问题4：服务不可用**
```
OPEN_FILE_BOOST_SERVICE_UNAVAILABLE (1017200003)
```
**解决方法**：
- 检查设备是否为PC/2in1类型
- 使用HMS_Preview_OpenFileBoost_IsEnabled()查询服务可用性
- 降级到普通文件打开流程

## 常见问题与解决方法

### Q1：如何在多线程环境中使用文件打开加速？
**原因**：回调函数可能在系统线程中调用，需要注意线程安全
**解决方法**：
- 在回调中避免阻塞操作
- 使用线程安全的数据结构存储文件信息
- 避免在回调中进行跨线程通信

### Q2：文件预加载回调执行时间有限制吗？
**原因**：回调在系统线程中执行，影响系统性能
**解决方法**：
- 回调必须同步完成，建议执行时间<100ms
- 只进行必要的预加载操作（如读取文件头部）
- 避免网络请求、大量计算等耗时操作

### Q3：如何判断设备是否支持文件打开加速？
**原因**：功能仅支持PC/2in1设备
**解决方法**：
- 使用HMS_Preview_OpenFileBoost_IsEnabled()查询
- 检查SystemCapability.PCService.OpenFileBoost系统能力
- 不支持时降级到普通文件打开流程

### Q4：fileInfo指针可以保存到回调外使用吗？
**原因**：fileInfo仅在回调上下文有效
**解决方法**：
- 在回调内立即获取需要的信息（文件描述符、沙箱路径）
- 不要保存fileInfo指针供外部使用
- 文件描述符在回调外使用需要dup复制

### Q5：如何处理预加载文件的取消？
**原因**：系统可能在内存不足时取消预加载
**解决方法**：
- 实现AppCancelFilePreload回调
- 正确清理预加载资源
- 不要阻止系统的取消请求

### Q6：文件扫描回调的作用是什么？
**原因**：提升预加载准确性
**解决方法**：
- 注册文件扫描回调，响应系统扫描请求
- 准确报告扫描结果（状态、耗时、内存占用）
- 帮助系统判断文件是否具备加速条件

### Q7：如何申请ohos.permission.PRELOAD_FILE权限？
**原因**：这是受限权限，需要特殊申请
**解决方法**：
- 在module.json5中添加权限声明
- 申请ACL权限配置

### Q8：多次注册会有什么问题？
**原因**：注册状态会覆盖，可能导致资源泄漏
**解决方法**：
- 注册前确保已注销之前的回调
- 使用全局变量记录注册状态
- 应用退出前必须注销

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "feature": "文件打开加速",
  "registered_callbacks": {
    "preload": true,
    "scan": true
  },
  "supported_file_types": [".pptx", ".docx", ".xlsx"],
  "enabled": true,
  "apiUsed": [
    "HMS_OpenFileBoost_RegisterFilePreload",
    "HMS_OpenFileBoost_GetFdFromPreloadFileInfo",
    "HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo",
    "HMS_OpenFileBoost_NotifyPreloadHit",
    "HMS_OpenFileBoost_UnregisterFilePreload",
    "HMS_Preview_OpenFileBoost_SupportFileCreate",
    "HMS_Preview_OpenFileBoost_OptionsCreate",
    "HMS_Preview_OpenFileBoost_RegisterFilePreloadWithOption",
    "HMS_Preview_OpenFileBoost_IsEnabled",
    "HMS_Preview_OpenFileBoost_NotifyFileOperation",
    "HMS_Preview_FileScanBoost_RegisterFileScan",
    "HMS_Preview_FileScanBoost_ReportScanResult"
  ]
}
```

## 参考文档

- [文件打开加速开发指南](references/preview-openfileboost.md)
- [文件打开加速接口文档](references/openfileboost_preview.md)

## 完整示例代码

- [C++示例代码（基础预加载）](assets/example_basic_preload.cpp)
- [C++示例代码（带配置预加载）](assets/example_preload_with_option.cpp)
- [C++示例代码（文件扫描）](assets/example_file_scan.cpp)
- [C++示例代码（完整流程）](assets/example_complete.cpp)
- [权限配置示例](assets/module.json5)
- [CMake配置示例](assets/CMakeLists.txt)
