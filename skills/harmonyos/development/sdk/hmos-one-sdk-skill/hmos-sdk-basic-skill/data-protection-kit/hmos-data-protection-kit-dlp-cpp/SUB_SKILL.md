---
name: hmos-data-protection-kit-dlp-cpp
description: 查询DLP沙箱权限信息、获取DLP文件原始文件名、检测沙箱环境、管理沙箱应用配置（设置/获取/清理），基于C/C++ NDK开发，适用于跨设备数据防泄漏文件权限管理与沙箱应用配置场景
---

# 数据防泄漏服务开发指导（C/C++）技能

## 功能描述

本技能提供 HarmonyOS 数据防泄漏（Data Loss Prevention，DLP）服务的 C/C++ NDK 接口调用能力。DLP 是系统提供的系统级数据防泄漏解决方案，提供跨设备文件的权限管理、加密存储、授权访问等能力。

**核心能力**：

| 能力 | API | 说明 |
|------|-----|------|
| 权限管理 | OH_DLP_GetDlpPermissionInfo | 查询当前 DLP 沙箱的权限信息 |
| 文件信息获取 | OH_DLP_GetOriginalFileName | 获取 DLP 文件的原始文件名 |
| 沙箱环境检测 | OH_DLP_IsInSandbox | 查询当前应用是否运行在 DLP 沙箱环境 |
| 配置管理-设置 | OH_DLP_SetSandboxAppConfig | 设置沙箱应用配置信息 |
| 配置管理-获取 | OH_DLP_GetSandboxAppConfig | 获取沙箱应用配置信息 |
| 配置管理-清理 | OH_DLP_CleanSandboxAppConfig | 清理沙箱应用配置信息 |

**技术规格**：

| 项目 | 值 |
|------|-----|
| 库文件 | libohdlp_permission.so |
| 头文件 | DataProtectionKit/dlp_permission_api.h |
| 系统能力 | SystemCapability.Security.DataLossPrevention |
| 起始版本 | 14 |
| 语言 | C/C++ (NDK) |

## 使用场景

### 触发词
- "DLP权限查询" / "DLP permission info"
- "DLP文件原始文件名" / "DLP original file name"
- "DLP沙箱检测" / "DLP sandbox detection"
- "沙箱应用配置" / "sandbox app config"
- "数据防泄漏" / "Data Loss Prevention"
- "OH_DLP_" 开头的 API 名称

### 能做
- 查询当前 DLP 沙箱的文件授权类型（只读/编辑/完全控制）和详细操作权限标志
- 获取指定 DLP 文件名（如 test.txt.dlp）对应的原始文件名
- 检测当前应用是否运行在 DLP 沙箱环境中
- 设置、获取、清理沙箱应用的配置信息（JSON 格式）
- 在 NAPI 层封装 DLP C API 供 ArkTS 调用

### 绝不做
- 不处理 DLP 文件的加密/解密（需使用其他 DLP 加密接口）
- 不管理 DLP 策略配置（需使用 DLP 管理端接口）
- 不处理 ArkTS 层的 DLP 接口（本技能仅覆盖 C/C++ NDK 层）
- 不处理 DLP 文件的打开/读取/写入操作（本技能仅覆盖权限查询和配置管理）

### 补充
- 部分接口（GetDlpPermissionInfo、GetSandboxAppConfig）仅在 DLP 沙箱应用中可调用，非沙箱应用调用返回 ERR_OH_API_ONLY_FOR_SANDBOX (19100006)
- 部分接口（SetSandboxAppConfig、CleanSandboxAppConfig）在 DLP 沙箱应用中不可调用，沙箱应用调用返回 ERR_OH_API_NOT_FOR_SANDBOX (19100007)
- OH_DLP_GetOriginalFileName 的 fileName 参数长度不超过 256 字节
- originalFileName 和 configInfo 输出参数由系统分配内存，使用后必须调用 free() 释放

## 调用规范和规则

### 输入约束
- 文件名长度：fileName 参数最大 256 字节（含末尾 '\0'）
- 配置信息：configInfo 参数为 JSON 格式字符串，长度无硬限制但建议不超过 4KB
- 参数非空校验：所有输出指针参数不可为 nullptr
- 字符编码：文件名和配置信息使用 UTF-8 编码

### 执行约束
- API 调用为同步阻塞模式，无超时限制
- 内存释放：OH_DLP_GetOriginalFileName 和 OH_DLP_GetSandboxAppConfig 返回的字符串必须由调用方 free()
- 线程安全：建议在单线程中调用，多线程场景需调用方自行加锁
- 沙箱检测：调用权限查询接口前，建议先调用 OH_DLP_IsInSandbox 确认沙箱环境

### 内容约束
- 禁止硬编码敏感配置信息到源码中
- 禁止在日志中输出完整的配置信息（应脱敏处理）
- 禁止跳过错误码检查直接使用返回值
- 禁止忽略内存释放（会导致内存泄漏）

### 降级约束
- 非沙箱环境调用受限接口：捕获 ERR_OH_API_ONLY_FOR_SANDBOX，提示用户需在沙箱环境运行
- 系统服务异常：捕获 ERR_OH_SYSTEM_SERVICE_EXCEPTION，重试一次后提示系统服务不可用
- 内存不足：捕获 ERR_OH_OUT_OF_MEMORY，释放非必要资源后重试
- 应用未授权：捕获 ERR_OH_APPLICATION_NOT_AUTHORIZED，提示用户检查应用权限配置

## 调用流程和步骤

### 步骤 1：开发准备

**前置校验**：
1. 确认目标 HarmonyOS 版本 >= 14
2. 确认系统能力 SystemCapability.Security.DataLossPrevention 可用
3. 确认项目使用 NDK 开发模式（C/C++ + NAPI）

**CMake 配置**：

在 CMakeLists.txt 中导入数据防泄漏的共享库并链接：

```cmake
cmake_minimum_required(VERSION 3.5.0)
project(DlpApiTest)
set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()
include_directories(${NATIVERENDER_ROOT_PATH}
                    ${NATIVERENDER_ROOT_PATH}/include)
add_library(entry SHARED napi_init.cpp)
target_link_libraries(entry PUBLIC libace_napi.z.so libohdlp_permission.so)
```

> 完整 CMake 模板见 [assets/CMakeLists.txt](assets/CMakeLists.txt)

**头文件导入**：

```cpp
#include "napi/native_api.h"
#include <cstdint>
#include <cstdlib>
#include "DataProtectionKit/dlp_permission_api.h"
```

### 步骤 2：查询 DLP 沙箱权限信息

**判定条件**：调用前无需特殊检测，非沙箱应用将返回 ERR_OH_API_ONLY_FOR_SANDBOX。

```cpp
static napi_value GetDlpPermissionInfo(napi_env env, napi_callback_info info)
{
    DLP_FileAccess dlpFileAccess = NO_PERMISSION;
    uint32_t flags = 0;
    DLP_ErrCode ret = OH_DLP_GetDlpPermissionInfo(&dlpFileAccess, &flags);
    if (ret == ERR_OH_SUCCESS) {
        napi_value result[2] = {nullptr};
        napi_create_int32(env, dlpFileAccess, &result[0]);
        napi_create_int32(env, flags, &result[1]);
        return result[1];
    }
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

**flags 权限位说明**：

| 位值 | 权限 |
|------|------|
| 0x00000001 | 查看权限 |
| 0x00000002 | 保存权限 |
| 0x00000004 | 另存为权限 |
| 0x00000008 | 编辑权限 |
| 0x00000010 | 截屏权限 |
| 0x00000020 | 共享屏幕权限 |
| 0x00000040 | 录屏权限 |
| 0x00000080 | 复制权限 |
| 0x00000100 | 打印权限 |
| 0x00000200 | 导出权限 |
| 0x00000400 | 修改文件权限 |

### 步骤 3：获取 DLP 文件原始文件名

**判定条件**：fileName 长度不超过 256 字节，非空。

```cpp
static napi_value GetOriginalFileName(napi_env env, napi_callback_info info)
{
    const char *fileName = "test.txt.dlp";
    char *originalFileName = nullptr;
    DLP_ErrCode ret = OH_DLP_GetOriginalFileName(fileName, &originalFileName);
    if (ret == ERR_OH_SUCCESS) {
        napi_value result = nullptr;
        napi_create_string_utf8(env, originalFileName, NAPI_AUTO_LENGTH, &result);
        free(originalFileName);
        return result;
    }
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

**关键点**：originalFileName 由系统分配内存，使用后必须 free() 释放。

### 步骤 4：检测沙箱环境

```cpp
static napi_value IsInSandbox(napi_env env, napi_callback_info info)
{
    bool isInSandbox = false;
    DLP_ErrCode ret = OH_DLP_IsInSandbox(&isInSandbox);
    if (ret == ERR_OH_SUCCESS) {
        napi_value result = nullptr;
        napi_get_boolean(env, isInSandbox, &result);
        return result;
    }
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

### 步骤 5：管理沙箱应用配置

**设置配置**：

```cpp
static napi_value SetSandboxAppConfig(napi_env env, napi_callback_info info)
{
    const char *configInfo = R"({"key":"value"})";
    DLP_ErrCode ret = OH_DLP_SetSandboxAppConfig(configInfo);
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

**获取配置**：

```cpp
static napi_value GetSandboxAppConfig(napi_env env, napi_callback_info info)
{
    char *configInfo = nullptr;
    DLP_ErrCode ret = OH_DLP_GetSandboxAppConfig(&configInfo);
    if (ret == ERR_OH_SUCCESS) {
        napi_value result = nullptr;
        napi_create_string_utf8(env, configInfo, NAPI_AUTO_LENGTH, &result);
        free(configInfo);
        return result;
    }
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

**清理配置**：

```cpp
static napi_value CleanSandboxAppConfig(napi_env env, napi_callback_info info)
{
    DLP_ErrCode ret = OH_DLP_CleanSandboxAppConfig();
    napi_value result = nullptr;
    napi_create_int32(env, ret, &result);
    return result;
}
```

### 步骤 6：错误处理

```cpp
static const char *GetDlpErrCodeMsg(DLP_ErrCode code)
{
    switch (code) {
        case ERR_OH_SUCCESS:                   return "操作成功";
        case ERR_OH_INVALID_PARAMETER:         return "入参错误";
        case ERR_OH_API_ONLY_FOR_SANDBOX:      return "非DLP沙箱应用";
        case ERR_OH_API_NOT_FOR_SANDBOX:       return "DLP沙箱应用不允许调用此接口";
        case ERR_OH_SYSTEM_SERVICE_EXCEPTION:  return "系统服务工作异常";
        case ERR_OH_OUT_OF_MEMORY:             return "内存申请失败";
        case ERR_OH_APPLICATION_NOT_AUTHORIZED:return "应用未授权";
        default:                               return "未知错误";
    }
}
```

> 完整示例代码见 [assets/dlp_permission_example.cpp](assets/dlp_permission_example.cpp)

## 错误码说明

| 错误码 | 常量名 | 说明 | 触发场景 | 解决方法 |
|--------|--------|------|----------|----------|
| 0 | ERR_OH_SUCCESS | 操作成功 | 正常执行 | - |
| 19100001 | ERR_OH_INVALID_PARAMETER | 入参错误 | 参数为空、文件名超长 | 校验参数非空且长度合规 |
| 19100006 | ERR_OH_API_ONLY_FOR_SANDBOX | 非DLP沙箱应用 | 非沙箱应用调用沙箱专属接口 | 先调用 OH_DLP_IsInSandbox 确认环境 |
| 19100007 | ERR_OH_API_NOT_FOR_SANDBOX | DLP沙箱应用不允许调用此接口 | 沙箱应用调用非沙箱接口 | 确认接口使用场景 |
| 19100011 | ERR_OH_SYSTEM_SERVICE_EXCEPTION | 系统服务工作异常 | DLP 系统服务异常 | 重试一次，仍失败则提示服务不可用 |
| 19100012 | ERR_OH_OUT_OF_MEMORY | 内存申请失败 | 系统内存不足 | 释放非必要资源后重试 |
| 19100018 | ERR_OH_APPLICATION_NOT_AUTHORIZED | 应用未授权 | 应用未获得 DLP 权限 | 检查应用权限配置 |

## 枚举类型说明

### DLP_FileAccess（文件授权类型）

| 枚举值 | 常量名 | 说明 |
|--------|--------|------|
| 0 | NO_PERMISSION | 无文件权限 |
| 1 | READ_ONLY | 只读权限 |
| 2 | CONTENT_EDIT | 编辑权限 |
| 3 | FULL_CONTROL | 完全控制权限 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt 依赖**：

```cmake
target_link_libraries(entry PUBLIC
    libace_napi.z.so        # NAPI 基础库
    libohdlp_permission.so  # DLP 权限库
)
```

**头文件依赖**：

```cpp
#include "napi/native_api.h"                      # NAPI 接口
#include "DataProtectionKit/dlp_permission_api.h"  # DLP 权限接口
```

### 环境要求

| 项目 | 要求 |
|------|------|
| HarmonyOS 版本 | >= 14 |
| DevEco Studio | >= 5.0 |
| CMake | >= 3.5.0 |
| NDK | HarmonyOS NDK |
| 系统能力 | SystemCapability.Security.DataLossPrevention |

### 常见编译问题

**问题 1：找不到 dlp_permission_api.h 头文件**

```
fatal error: DataProtectionKit/dlp_permission_api.h: No such file or directory
```

**解决方法**：确认 CMakeLists.txt 中已正确配置 include_directories，且 NDK 版本 >= 14。

**问题 2：链接错误找不到 libohdlp_permission.so**

```
error: cannot find -lohdlp_permission
```

**解决方法**：确认 CMakeLists.txt 中 target_link_libraries 包含 libohdlp_permission.so，且目标设备系统版本 >= 14。

**问题 3：undefined reference to OH_DLP_***

```
undefined reference to `OH_DLP_GetDlpPermissionInfo'
```

**解决方法**：确认链接库顺序正确，libohdlp_permission.so 在 target_link_libraries 中已声明。

## 常见问题与解决方法

### Q1：调用 GetDlpPermissionInfo 返回 19100006

**原因**：当前应用未运行在 DLP 沙箱环境中，该接口仅沙箱应用可调用。

**解决方法**：
- 先调用 OH_DLP_IsInSandbox 确认是否在沙箱环境
- 非沙箱环境下不调用此接口，或降级处理返回默认权限值

### Q2：调用 SetSandboxAppConfig 返回 19100007

**原因**：当前应用运行在 DLP 沙箱环境中，该接口沙箱应用不可调用。

**解决方法**：
- 沙箱应用不应调用此接口，配置设置应由管理端完成
- 确认接口使用场景是否正确

### Q3：GetOriginalFileName 返回的字符串乱码

**原因**：文件名可能包含非 UTF-8 编码字符，或未正确释放上一次的内存。

**解决方法**：
- 确认输入 fileName 为 UTF-8 编码
- 确认每次调用后都 free(originalFileName)
- 检查文件名长度是否超过 256 字节

### Q4：内存泄漏告警

**原因**：OH_DLP_GetOriginalFileName 和 OH_DLP_GetSandboxAppConfig 返回的字符串未释放。

**解决方法**：
- 在使用完 originalFileName 和 configInfo 后立即调用 free()
- 使用 RAII 模式或智能指针管理内存

### Q5：调用接口后应用崩溃

**原因**：输出参数传入 nullptr，或内存已被提前释放。

**解决方法**：
- 校验所有输出指针参数非空
- 确保不在 free 后继续使用返回的字符串指针

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "module": "dlp",
  "functionsExported": [
    "getDlpPermissionInfo",
    "getOriginalFileName",
    "isInSandbox",
    "setSandboxAppConfig",
    "getSandboxAppConfig",
    "cleanSandboxAppConfig"
  ],
  "apiUsed": [
    "OH_DLP_GetDlpPermissionInfo",
    "OH_DLP_GetOriginalFileName",
    "OH_DLP_IsInSandbox",
    "OH_DLP_SetSandboxAppConfig",
    "OH_DLP_GetSandboxAppConfig",
    "OH_DLP_CleanSandboxAppConfig"
  ],
  "library": "libohdlp_permission.so",
  "headerFile": "DataProtectionKit/dlp_permission_api.h",
  "minApiVersion": 14
}
```

## 参考文档

| 类型 | 文件 | 用途 |
|------|------|------|
| 开发指南 | [references/dlp-guidelines-ndk.md](references/dlp-guidelines-ndk.md) | 原始 API 开发指南 |
| API 参考 | [references/dlp-permission-api-h.md](references/dlp-permission-api-h.md) | dlp_permission_api.h 接口定义 |
| 模块参考 | [references/DlpPermissionApi.md](references/DlpPermissionApi.md) | DlpPermissionApi 模块说明 |

## 完整示例代码

| 文件 | 说明 |
|------|------|
| [assets/dlp_permission_example.cpp](assets/dlp_permission_example.cpp) | 完整 NAPI 模块示例，包含 6 个 DLP 接口封装 |
| [assets/CMakeLists.txt](assets/CMakeLists.txt) | CMake 构建配置模板 |
