---
name: hmos-drm-kit-c-drm-protection
description: 实现数字版权保护功能，包括DRM证书管理、许可证管理、节目授权和解密，支持WisePlay DRM，适用于DRM节目播放、在线视频保护场景
---

# 数字版权保护(C/C++)技能

## 功能描述

本技能提供完整的数字版权保护(DRM)功能实现，包括：
- **DRM证书管理**：生成和处理设备DRM证书请求
- **许可证管理**：生成和处理媒体密钥请求，管理离线媒体密钥
- **节目授权**：通过许可证请求完成DRM节目授权
- **节目解密**：支持Media Kit或AVCodec Kit实现DRM节目解密

支持WisePlay DRM解决方案，提供软件和硬件安全级别的内容保护，适用于在线视频播放、付费内容保护等场景。

## 使用场景

### 触发词
- "实现DRM保护"
- "播放DRM节目"
- "数字版权保护"
- "许可证管理"
- "DRM证书"
- "WisePlay DRM"

### 能做
- 创建和管理MediaKeySystem实例
- 创建和管理MediaKeySession实例
- 生成和处理设备DRM证书请求
- 生成和处理媒体密钥请求
- 管理离线媒体密钥
- 检查媒体密钥状态和DRM证书状态
- 查询设备支持的DRM解决方案

### 绝不做
- 不处理非DRM内容的播放
- 不实现视频解码器（需要配合Media Kit或AVCodec Kit）
- 不处理超出设备支持范围的内容保护级别

### 补充
- 需要设备支持特定的DRM解决方案（如com.wiseplay.drm）
- 需要网络连接获取DRM证书和许可证
- 最大支持64个MediaKeySystem实例和每个MediaKeySystem下64个MediaKeySession实例

## 调用规范和规则

### 输入约束
- DRM解决方案名称：必须为设备支持的名称（如"com.wiseplay.drm"）
- 媒体类型：支持video/mp4、video/avc、video/hevc等
- 初始化数据长度：最大2048字节（MAX_INIT_DATA_LEN）
- 媒体密钥请求响应长度：最大24576字节（2*12*1024）
- 设备DRM证书请求长度：最大24576字节

### 执行约束
- 必须先创建MediaKeySystem实例再创建MediaKeySession实例
- 必须先获取设备DRM证书再处理媒体密钥请求
- 网络请求最大耗时：建议不超过30秒
- 最大实例数：64个MediaKeySystem，每个MediaKeySystem下64个MediaKeySession

### 内容约束
- 禁止使用已销毁的MediaKeySystem或MediaKeySession实例
- 禁止在未完成DRM证书处理前生成媒体密钥请求
- 禁止使用不支持的DRM解决方案名称

### 降级约束
- DRM证书请求失败：提示用户检查网络连接，重试或降级为非DRM播放
- 许可证请求失败：提示用户许可证获取失败，检查账号权限
- 设备不支持特定保护级别：自动降级到设备支持的最高保护级别
- 实例创建达到上限：释放不需要的实例后重试

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查设备是否支持所需DRM解决方案
2. 检查网络连接状态
3. 准备DRM节目初始化数据（pssh数据）

**参数准备**：
```c
// DRM解决方案名称
const char* drmName = "com.wiseplay.drm";

// 媒体类型
const char* mimeType = "video/mp4";

// 内容保护级别
DRM_ContentProtectionLevel protectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
```

### 步骤2：导入接口和链接动态库

**导入接口**：
```c
#include "multimedia/drm_framework/native_drm_common.h"
#include "multimedia/drm_framework/native_drm_err.h"
#include "multimedia/drm_framework/native_mediakeysession.h"
#include "multimedia/drm_framework/native_mediakeysystem.h"
```

**链接动态库**：
在CMake脚本中添加：
```cmake
target_link_libraries(PUBLIC libnative_drm.so)
```

### 步骤3：查询设备支持的DRM解决方案

**示例代码**：
```c
// 获取设备支持的DRM解决方案列表
uint32_t count = 3; // count是当前设备实际支持的DRM插件的个数
DRM_MediaKeySystemDescription descriptions[3];
memset(descriptions, 0, sizeof(descriptions));
Drm_ErrCode ret = OH_MediaKeySystem_GetMediaKeySystems(descriptions, &count);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySystem_GetMediaKeySystems failed, error code: %d\n", ret);
    return ret;
}

// 打印支持的DRM解决方案
for (uint32_t i = 0; i < count; i++) {
    printf("DRM solution %d: name=%s, uuid=", i, descriptions[i].name);
    for (int j = 0; j < DRM_UUID_LEN; j++) {
        printf("%02x", descriptions[i].uuid[j]);
    }
    printf("\n");
}
```

### 步骤4：验证DRM支持能力（可选）

**示例代码**：
```c
// 查询是否支持特定DRM解决方案、媒体类型和内容保护级别
bool isSupported = OH_MediaKeySystem_IsSupported3(
    "com.wiseplay.drm", 
    "video/mp4", 
    CONTENT_PROTECTION_LEVEL_SW_CRYPTO
);
if (!isSupported) {
    printf("Device does not support the specified DRM configuration\n");
    // 降级处理：尝试其他保护级别或提示用户
    return DRM_ERR_UNSUPPORTED;
}
```

### 步骤5：创建MediaKeySystem实例

**示例代码**：
```c
MediaKeySystem *mediaKeySystem = nullptr;
Drm_ErrCode ret = OH_MediaKeySystem_Create("com.wiseplay.drm", &mediaKeySystem);
if (ret != DRM_ERR_OK || mediaKeySystem == nullptr) {
    printf("OH_MediaKeySystem_Create failed, error code: %d\n", ret);
    return ret;
}
printf("MediaKeySystem created successfully\n");
```

### 步骤6：设置MediaKeySystem事件回调（可选）

**示例代码**：
```c
static Drm_ErrCode SystemCallBackWithObj(
    MediaKeySystem *mediaKeySystem, 
    DRM_EventType eventType,
    uint8_t *info, 
    int32_t infoLen, 
    char *extra
) {
    printf("SystemCallBackWithObj triggered, eventType=%d\n", eventType);
    
    if (eventType == EVENT_PROVISION_REQUIRED) {
        printf("DRM certificate request required\n");
        // 在此处理DRM证书请求
        // 可调用 OH_MediaKeySystem_GenerateKeySystemRequest
    }
    
    return DRM_ERR_OK;
}

Drm_ErrCode ret = OH_MediaKeySystem_SetCallback(mediaKeySystem, SystemCallBackWithObj);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySystem_SetCallback failed, error code: %d\n", ret);
}
```

### 步骤7：获取设备DRM证书状态（可选）

**示例代码**：
```c
DRM_CertificateStatus certStatus = CERT_STATUS_INVALID;
Drm_ErrCode ret = OH_MediaKeySystem_GetCertificateStatus(mediaKeySystem, &certStatus);
if (ret == DRM_ERR_OK) {
    printf("Certificate status: %d\n", certStatus);
    
    if (certStatus != CERT_STATUS_PROVISIONED) {
        printf("DRM certificate needs to be provisioned\n");
        // 执行DRM证书请求和处理流程
    }
}
```

### 步骤8：生成和处理设备DRM证书请求（可选）

**示例代码**：
```c
#define MAX_DRM_PROVISION_BUF_SIZE 24576

unsigned char request[MAX_DRM_PROVISION_BUF_SIZE] = {0};
int32_t requestLen = MAX_DRM_PROVISION_BUF_SIZE;
char defaultUrl[2048] = {0};
int32_t defaultUrlLen = 2048;

// 生成设备DRM证书请求
Drm_ErrCode ret = OH_MediaKeySystem_GenerateKeySystemRequest(
    mediaKeySystem, 
    request, 
    &requestLen, 
    defaultUrl,
    defaultUrlLen
);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySystem_GenerateKeySystemRequest failed, error: %d\n", ret);
    return ret;
}

printf("Certificate request generated, length=%d, URL=%s\n", requestLen, defaultUrl);

// 应用通过网络请求，将证书请求发送到DRM服务URL(defaultUrl)
// 获取证书响应数据 keySystemResponse
// 这里需要实现网络请求逻辑，示例：
// unsigned char keySystemResponse[MAX_DRM_PROVISION_BUF_SIZE] = {0};
// int32_t responseLen = NetworkRequest(defaultUrl, request, requestLen, keySystemResponse);

// 处理设备DRM证书响应
unsigned char keySystemResponse[MAX_DRM_PROVISION_BUF_SIZE] = {0x00}; // 实际数据通过网络获取
Drm_ErrCode ret = OH_MediaKeySystem_ProcessKeySystemResponse(
    mediaKeySystem, 
    keySystemResponse, 
    sizeof(keySystemResponse)
);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySystem_ProcessKeySystemResponse failed, error: %d\n", ret);
    return ret;
}
printf("DRM certificate provisioned successfully\n");
```

### 步骤9：创建MediaKeySession实例

**示例代码**：
```c
MediaKeySession *mediaKeySession = nullptr;
DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;

Drm_ErrCode ret = OH_MediaKeySystem_CreateMediaKeySession(
    mediaKeySystem, 
    &contentProtectionLevel, 
    &mediaKeySession
);
if (ret != DRM_ERR_OK || mediaKeySession == nullptr) {
    printf("OH_MediaKeySystem_CreateMediaKeySession failed, error: %d\n", ret);
    return ret;
}
printf("MediaKeySession created with protection level: %d\n", contentProtectionLevel);
```

### 步骤10：设置MediaKeySession事件回调（可选）

**示例代码**：
```c
static Drm_ErrCode SessionEventCallBackWithObj(
    MediaKeySession *mediaKeySession, 
    DRM_EventType eventType, 
    uint8_t *info, 
    int32_t infoLen, 
    char *extra
) {
    printf("Session event callback, eventType=%d\n", eventType);
    
    if (eventType == EVENT_KEY_REQUIRED) {
        printf("Media key request required\n");
        // 在此处理媒体密钥请求
    }
    
    return DRM_ERR_OK;
}

static Drm_ErrCode SessionKeyChangeCallBackWithObj(
    MediaKeySession *mediaKeySession, 
    DRM_KeysInfo *keysInfo, 
    bool hasNewGoodKeys
) {
    printf("Key change callback, hasNewGoodKeys=%d\n", hasNewGoodKeys);
    
    if (hasNewGoodKeys) {
        printf("New keys available, count=%d\n", keysInfo->keysInfoCount);
        // 处理新密钥可用事件
    }
    
    return DRM_ERR_OK;
}

OH_MediaKeySession_Callback sessionCallback = {
    SessionEventCallBackWithObj, 
    SessionKeyChangeCallBackWithObj
};

Drm_ErrCode ret = OH_MediaKeySession_SetCallback(mediaKeySession, &sessionCallback);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySession_SetCallback failed, error: %d\n", ret);
}
```

### 步骤11：生成和处理媒体密钥请求

**示例代码**：
```c
#define MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE 24576

DRM_MediaKeyRequest mediaKeyRequest;
DRM_MediaKeyRequestInfo info;

// 初始化数据对应码流中的pssh数据，需要从媒体源获取
unsigned char initData[512] = {0x00}; // 实际pssh数据
int32_t initDataLen = 512; // 实际pssh数据长度

memset(&info, 0, sizeof(DRM_MediaKeyRequestInfo));
info.initDataLen = initDataLen;
info.type = MEDIA_KEY_TYPE_ONLINE; // 在线许可证类型
memcpy(info.mimeType, "video/mp4", sizeof("video/mp4"));
memcpy(info.initData, initData, initDataLen);

// 可选参数
memcpy(info.optionName[0], "optionalDataName", sizeof("optionalDataName"));
memcpy(info.optionData[0], "optionalDataValue", sizeof("optionalDataValue"));
info.optionsCount = 1;

// 生成媒体密钥请求
Drm_ErrCode ret = OH_MediaKeySession_GenerateMediaKeyRequest(
    mediaKeySession, 
    &info, 
    &mediaKeyRequest
);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySession_GenerateMediaKeyRequest failed, error: %d\n", ret);
    return ret;
}

printf("Media key request generated successfully\n");
printf("Request type: %d, data length: %d\n", 
    mediaKeyRequest.type, 
    mediaKeyRequest.dataLen
);

// 应用通过网络请求DRM许可证服务
// 使用 mediaKeyRequest.data 和 mediaKeyRequest.defaultUrl
// 获取媒体密钥响应 mediaKeyResponse
// unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0};
// int32_t responseLen = NetworkRequest(...);

// 处理媒体密钥响应
unsigned char mediaKeyId[128] = {0};
int32_t mediaKeyIdLen = 128;
unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0}; // 实际响应数据

Drm_ErrCode ret = OH_MediaKeySession_ProcessMediaKeyResponse(
    mediaKeySession, 
    mediaKeyResponse,
    MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE, 
    mediaKeyId, 
    &mediaKeyIdLen
);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySession_ProcessMediaKeyResponse failed, error: %d\n", ret);
    return ret;
}

printf("Media key processed successfully, keyId length=%d\n", mediaKeyIdLen);

// 如果是离线许可证，保存mediaKeyId用于后续恢复
if (info.type == MEDIA_KEY_TYPE_OFFLINE && mediaKeyIdLen > 0) {
    printf("Offline media key saved, ID=");
    for (int i = 0; i < mediaKeyIdLen; i++) {
        printf("%02x", mediaKeyId[i]);
    }
    printf("\n");
}
```

### 步骤12：检查媒体密钥状态（可选）

**示例代码**：
```c
DRM_MediaKeyStatus mediaKeyStatus;
Drm_ErrCode ret = OH_MediaKeySession_CheckMediaKeyStatus(mediaKeySession, &mediaKeyStatus);
if (ret == DRM_ERR_OK) {
    printf("Media key status checked, count=%d\n", mediaKeyStatus.statusCount);
    
    for (int i = 0; i < mediaKeyStatus.statusCount; i++) {
        printf("Key %d: name=%s, value=%s\n", 
            i, 
            mediaKeyStatus.statusName[i], 
            mediaKeyStatus.statusValue[i]
        );
    }
}
```

### 步骤13：管理离线媒体密钥（可选）

**获取离线媒体密钥列表**：
```c
DRM_OfflineMediakeyIdArray offlineMediaKeyIds;
Drm_ErrCode ret = OH_MediaKeySystem_GetOfflineMediaKeyIds(mediaKeySystem, &offlineMediaKeyIds);
if (ret == DRM_ERR_OK) {
    printf("Offline media key count: %d\n", offlineMediaKeyIds.idsCount);
    
    for (int i = 0; i < offlineMediaKeyIds.idsCount; i++) {
        printf("Offline key %d: ID=", i);
        for (int j = 0; j < offlineMediaKeyIds.idsLen[i]; j++) {
            printf("%02x", offlineMediaKeyIds.ids[i][j]);
        }
        printf("\n");
    }
}
```

**查询离线媒体密钥状态**：
```c
DRM_OfflineMediaKeyStatus offlineStatus = OFFLINE_MEDIA_KEY_STATUS_UNKNOWN;
Drm_ErrCode ret = OH_MediaKeySystem_GetOfflineMediaKeyStatus(
    mediaKeySystem, 
    offlineMediaKeyIds.ids[0], 
    offlineMediaKeyIds.idsLen[0], 
    &offlineStatus
);
if (ret == DRM_ERR_OK) {
    printf("Offline media key status: %d\n", offlineStatus);
}
```

**恢复离线媒体密钥**：
```c
Drm_ErrCode ret = OH_MediaKeySession_RestoreOfflineMediaKeys(
    mediaKeySession, 
    mediaKeyId, 
    mediaKeyIdLen
);
if (ret == DRM_ERR_OK) {
    printf("Offline media keys restored successfully\n");
}
```

**清除离线媒体密钥**：
```c
Drm_ErrCode ret = OH_MediaKeySystem_ClearOfflineMediaKeys(
    mediaKeySystem, 
    offlineMediaKeyIds.ids[0], 
    offlineMediaKeyIds.idsLen[0]
);
if (ret == DRM_ERR_OK) {
    printf("Offline media keys cleared successfully\n");
}
```

### 步骤14：销毁实例

**销毁MediaKeySession**：
```c
Drm_ErrCode ret = OH_MediaKeySession_Destroy(mediaKeySession);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySession_Destroy failed, error: %d\n", ret);
} else {
    printf("MediaKeySession destroyed successfully\n");
    mediaKeySession = nullptr;
}
```

**销毁MediaKeySystem**：
```c
Drm_ErrCode ret = OH_MediaKeySystem_Destroy(mediaKeySystem);
if (ret != DRM_ERR_OK) {
    printf("OH_MediaKeySystem_Destroy failed, error: %d\n", ret);
} else {
    printf("MediaKeySystem destroyed successfully\n");
    mediaKeySystem = nullptr;
}
```

### 步骤15：错误处理

**示例代码**：
```c
void HandleDrmError(Drm_ErrCode errorCode) {
    switch (errorCode) {
        case DRM_ERR_OK:
            printf("Operation succeeded\n");
            break;
        case DRM_ERR_NO_MEMORY:
            printf("Error: Memory allocation failed\n");
            // 释放资源并重试
            break;
        case DRM_ERR_INVALID_VAL:
            printf("Error: Invalid parameter\n");
            // 检查参数有效性
            break;
        case DRM_ERR_IO:
            printf("Error: IO operation failed\n");
            // 检查文件或网络IO
            break;
        case DRM_ERR_TIMEOUT:
            printf("Error: Network timeout\n");
            // 重试或降级处理
            break;
        case DRM_ERR_SERVICE_DIED:
            printf("Error: DRM service died\n");
            // 重新创建实例
            break;
        case DRM_ERR_MAX_SYSTEM_NUM_REACHED:
            printf("Error: Maximum MediaKeySystem instances reached\n");
            // 释放不需要的实例
            break;
        case DRM_ERR_MAX_SESSION_NUM_REACHED:
            printf("Error: Maximum MediaKeySession instances reached\n");
            // 释放不需要的会话
            break;
        default:
            printf("Error: Unknown error code %d\n", errorCode);
            break;
    }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| DRM_ERR_OK (0) | 操作成功 | 无需处理 |
| DRM_ERR_NO_MEMORY (24700501) | 内存不足 | 释放资源，减小数据大小 |
| DRM_ERR_OPERATION_NOT_PERMITTED (24700502) | 不支持的操作 | 检查操作是否合法 |
| DRM_ERR_INVALID_VAL (24700503) | 无效参数 | 检查参数是否为空指针或超出范围 |
| DRM_ERR_IO (24700504) | IO错误 | 检查文件和网络IO状态 |
| DRM_ERR_TIMEOUT (24700505) | 网络超时 | 增加超时时间，检查网络连接 |
| DRM_ERR_UNKNOWN (24700506) | 未知错误 | 查看日志详细信息 |
| DRM_ERR_SERVICE_DIED (24700507) | DRM服务死亡 | 重新创建实例 |
| DRM_ERR_INVALID_STATE (24700508) | 无效操作状态 | 检查当前实例状态 |
| DRM_ERR_UNSUPPORTED (24700509) | 不支持的操作 | 检查设备是否支持该功能 |
| DRM_ERR_MAX_SYSTEM_NUM_REACHED (24700510) | MediaKeySystem实例数达到上限 | 释放不需要的MediaKeySystem实例 |
| DRM_ERR_MAX_SESSION_NUM_REACHED (24700511) | MediaKeySession实例数达到上限 | 释放不需要的MediaKeySession实例 |

## 编译和修复问题

### 依赖声明

实际 HarmonyOS 应用中，DRM C/C++ 接口需封装为 NAPI 共享库供 ArkTS 调用，而非可执行文件。CMakeLists.txt 必须使用 `add_library(... SHARED ...)`，链接 `libnative_drm.so` 与 NAPI 运行库 `libace_napi.z.so`：

```cmake
# entry/src/main/cpp/CMakeLists.txt
cmake_minimum_required(VERSION 3.5.0)
project(drmprotection_native)

set(CMAKE_CXX_STANDARD 17)
include_directories(${CMAKE_CURRENT_SOURCE_DIR})

# NAPI 共享库（库名即 ArkTS 导入名 lib<库名>.so）
add_library(drmprotection SHARED
    napi_init.cpp
)

target_link_libraries(drmprotection PUBLIC
    libnative_drm.so      # DRM Kit C 接口库
    libace_napi.z.so      # NAPI 运行时（提供 napi_env/napi_value 等）
)
```

### NAPI 模块工程集成

将 DRM C 接口暴露给 ArkTS 需完成以下四步配置（缺一不可，否则 ArkTS 导入报错或白屏）：

1. **启用原生构建**：在 `entry/build-profile.json5` 的 `buildOption` 中添加 `externalNativeOptions`：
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

2. **注册 NAPI 模块**：在 cpp 源码中用 `napi_module` 结构体注册，`nm_modname` 必须与库名一致（此处为 `drmprotection`，对应 `libdrmprotection.so`）：
```cpp
#include "napi/native_api.h"   // 必需：提供 napi_value/napi_env/napi_callback_info 等类型
// ... DRM 头文件 ...
static napi_module drmprotectionModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "drmprotection",
    .nm_priv = ((void *)0),
    .reserved = {0},
};
extern "C" __attribute__((constructor)) void RegisterDrmProtectionModule(void) {
    napi_module_register(&drmprotectionModule);
}
```

3. **声明 TypeScript 类型**：在 `entry/src/main/ets/types/libdrmprotection.so/libdrmprotection.d.ts` 中声明导出接口，否则 ArkTS 侧无法静态检查：
```ts
export interface DrmProtectionNative {
  queryDrmSystems(): string;
  verifyCapability(drmName: string, mimeType: string, level: number): string;
  runFullFlow(drmName: string, mimeType: string, level: number, initDataLen: number): string;
}
export default function DrmProtection(): DrmProtectionNative;
```

4. **ArkTS 导入与调用**：
```ts
import drmprotection from 'libdrmprotection.so';
const result: string = drmprotection.queryDrmSystems();  // 显式标注返回类型
```

### 环境要求
- HarmonyOS API版本：11及以上（`OH_MediaKeySystem_SetCallback`/`OH_MediaKeySession_SetCallback` 返回实例的回调版本起始为 12）
- 系统能力：SystemCapability.Multimedia.Drm.Core
- 库文件：libnative_drm.so、libace_napi.z.so
- 回调 API 版本区分：`OH_MediaKeySystem_SetMediaKeySystemCallback`（v11，回调无实例指针）与 `OH_MediaKeySystem_SetCallback`（v12，回调首参为 `MediaKeySystem*`）；MediaKeySession 同理。本技能示例采用 v12 版本，需 API ≥ 12。

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: multimedia/drm_framework/native_drm_common.h: No such file or directory
```
**解决方法**：确保HarmonyOS SDK已正确安装，并在CMake中配置正确的include路径

**问题2：链接错误**
```
undefined reference to `OH_MediaKeySystem_Create'
```
**解决方法**：在CMakeLists.txt中添加 `target_link_libraries(PUBLIC libnative_drm.so)`

**问题3：实例创建失败**
```
OH_MediaKeySystem_Create failed with error DRM_ERR_MAX_SYSTEM_NUM_REACHED
```
**解决方法**：检查是否已创建过多的MediaKeySystem实例，释放不需要的实例

**问题4：NAPI 类型未定义（unknown type name 'napi_value'/'napi_env'）**
```
error: unknown type name 'napi_value'
error: use of undeclared identifier 'NAPI_AUTO_LENGTH'
```
**原因**：缺少 NAPI 头文件包含。
**解决方法**：在 cpp 源文件顶部添加 `#include "napi/native_api.h"`，并在 CMakeLists.txt 链接 `libace_napi.z.so`。`napi_env`/`napi_value`/`napi_callback_info`/`NAPI_AUTO_LENGTH` 均由该头文件提供。

**问题5：CMake 对象文件路径超长（构建中断在 BuildNativeWithCmake）**
```
CMake Warning: The object file directory ... has 271 characters.
The maximum full path to an object file is 250 characters (CMAKE_OBJECT_PATH_MAX).
ninja: error: build.ninja: loading 'CMakeFiles/rules.ninja': The system cannot find the path specified.
```
**原因**：工程位于层级很深的目录时，`.cxx/.../CMakeFiles/.../*.o` 全路径超过 CMake 250 字符上限；CMake 构建时 hvigor 会把 junction 解析回真实长路径，仍会超限。
**解决方法**：在短路径下构建。例如用 `robocopy` 将源码（排除 `build`/`.cxx`/`.hvigor`/`node_modules`/`oh_modules`）镜像到 `C:\xxx`，在该目录构建；构建成功后把源码同步回原工作目录即可。对象文件全路径应控制在 250 字符以内。

**问题6：ArkTS 严格模式禁止 any/unknown（arkts-no-any-unknown）**
```
ArkTS Compiler Error: Use explicit types instead of "any", "unknown" (arkts-no-any-unknown)
```
**原因**：NAPI 模块在当前 SDK 下"未验证"，其 `.d.ts` 声明的返回类型会被推断为 `any`；`JSON.parse` 返回的 `ESObject` 若显式标注为 `object` 也会触发该规则。
**解决方法**：对 NAPI 调用结果显式标注类型，如 `const result: string = drmprotection.queryDrmSystems();`；`JSON.parse` 结果用 `const obj: ESObject = JSON.parse(raw)`。`ESObject` 是 ArkTS 内置类型，不受该规则限制。

**问题7：hilog 宏未定义（use of undeclared identifier 'OH_LOGI'/'OH_LOGE'）**
**原因**：`OH_LOGI`/`OH_LOGE` 等便捷宏依赖 `hilog/log.h` 且需链接 `hilog_ndk.z`，宏名与包含方式在不同 SDK 版本存在差异。
**解决方法**：若仅需将结果回传 UI 展示，可不在 native 层使用 hilog——直接以 JSON 字符串返回结果，由 ArkTS 侧 `hilog`/`console` 打印，避免头文件与宏名差异导致的编译失败。若必须使用，请确保 `#include "hilog/log.h"` 且 CMake `find_library(hilog_lib hilog_ndk.z)` 后链接 `${hilog_lib}`。

**问题8：网络依赖型接口在无许可证服务器时返回错误**
`OH_MediaKeySystem_ProcessKeySystemResponse` 与 `OH_MediaKeySession_ProcessMediaKeyResponse` 在无真实 DRM 服务、响应为空时返回 `DRM_ERR_INVALID_VAL`/`DRM_ERR_UNKNOWN`，属正常现象。示例中已用"模拟空响应"演示调用链，应以错误码形式上报而非中断流程。

## 常见问题与解决方法

### Q1：设备不支持指定的DRM解决方案
**原因**：设备上未安装对应的DRM插件或解决方案
**解决方法**：
- 使用 `OH_MediaKeySystem_GetMediaKeySystems` 查询设备支持的DRM解决方案列表
- 选择设备支持的DRM方案，或提示用户安装相应插件

### Q2：DRM证书请求失败
**原因**：网络连接问题或DRM服务不可用
**解决方法**：
- 检查网络连接状态
- 检查DRM服务URL是否可访问
- 增加超时时间或重试机制
- 提供降级方案（如非DRM播放）

### Q3：媒体密钥请求失败
**原因**：许可证服务不可用或账号权限不足
**解决方法**：
- 检查许可证服务URL和请求参数
- 验证用户账号权限
- 检查初始化数据（pssh）是否正确
- 提供错误提示和重试选项

### Q4：实例创建达到上限
**原因**：已创建64个MediaKeySystem或每个MediaKeySystem下64个MediaKeySession
**解决方法**：
- 及时销毁不再使用的实例
- 实现实例池管理机制
- 避免重复创建实例

### Q5：离线媒体密钥恢复失败
**原因**：离线密钥标识无效或已过期
**解决方法**：
- 使用 `OH_MediaKeySystem_GetOfflineMediaKeyIds` 查询有效的离线密钥列表
- 检查离线密钥状态（使用 `OH_MediaKeySystem_GetOfflineMediaKeyStatus`）
- 清除无效的离线密钥

## 输出结果报告

执行完成后输出以下信息（示例为无真实许可证服务器的演示环境，证书/许可证类步骤返回非 OK 属预期行为）：

```json
{
  "status": "success",
  "drmSolution": "com.wiseplay.drm",
  "mimeType": "video/mp4",
  "contentProtectionLevel": "CONTENT_PROTECTION_LEVEL_SW_CRYPTO",
  "steps": [
    {"step": "OH_MediaKeySystem_Create", "code": 0, "name": "DRM_ERR_OK"},
    {"step": "OH_MediaKeySystem_SetCallback", "code": 0, "name": "DRM_ERR_OK"},
    {"step": "OH_MediaKeySystem_GetCertificateStatus", "code": 0, "name": "DRM_ERR_OK", "certStatus": 4},
    {"step": "OH_MediaKeySystem_GenerateKeySystemRequest", "code": 0, "name": "DRM_ERR_OK", "requestLen": 0, "defaultUrl": ""},
    {"step": "OH_MediaKeySystem_ProcessKeySystemResponse", "code": 24700503, "name": "DRM_ERR_INVALID_VAL", "note": "simulated empty response, expected to fail without license server"},
    {"step": "OH_MediaKeySystem_GetMaxContentProtectionLevel", "code": 0, "name": "DRM_ERR_OK", "maxLevel": 1},
    {"step": "OH_MediaKeySystem_CreateMediaKeySession", "code": 0, "name": "DRM_ERR_OK", "sessionLevel": 1},
    {"step": "OH_MediaKeySession_SetCallback", "code": 0, "name": "DRM_ERR_OK"},
    {"step": "OH_MediaKeySession_RequireSecureDecoderModule", "code": 0, "name": "DRM_ERR_OK", "requireSecure": 0},
    {"step": "OH_MediaKeySession_GenerateMediaKeyRequest", "code": 0, "name": "DRM_ERR_OK", "requestType": 0, "dataLen": 0},
    {"step": "OH_MediaKeySession_ProcessMediaKeyResponse", "code": 24700503, "name": "DRM_ERR_INVALID_VAL", "mediaKeyIdLen": 64, "note": "simulated empty response, expected to fail without license server"},
    {"step": "OH_MediaKeySession_CheckMediaKeyStatus", "code": 0, "name": "DRM_ERR_OK", "statusCount": 0},
    {"step": "OH_MediaKeySystem_GetOfflineMediaKeyIds", "code": 0, "name": "DRM_ERR_OK", "offlineCount": 0},
    {"step": "OH_MediaKeySession_Destroy", "code": 0, "name": "DRM_ERR_OK"},
    {"step": "OH_MediaKeySystem_Destroy", "code": 0, "name": "DRM_ERR_OK"}
  ],
  "apiUsed": [
    "OH_MediaKeySystem_GetMediaKeySystems",
    "OH_MediaKeySystem_IsSupported3",
    "OH_MediaKeySystem_Create",
    "OH_MediaKeySystem_SetCallback",
    "OH_MediaKeySystem_GetCertificateStatus",
    "OH_MediaKeySystem_GenerateKeySystemRequest",
    "OH_MediaKeySystem_ProcessKeySystemResponse",
    "OH_MediaKeySystem_GetMaxContentProtectionLevel",
    "OH_MediaKeySystem_CreateMediaKeySession",
    "OH_MediaKeySession_SetCallback",
    "OH_MediaKeySession_RequireSecureDecoderModule",
    "OH_MediaKeySession_GenerateMediaKeyRequest",
    "OH_MediaKeySession_ProcessMediaKeyResponse",
    "OH_MediaKeySession_CheckMediaKeyStatus",
    "OH_MediaKeySystem_GetOfflineMediaKeyIds",
    "OH_MediaKeySession_Destroy",
    "OH_MediaKeySystem_Destroy"
  ]
}
```

> 说明：上述 error code 与 name 仅为典型演示值，实际值取决于设备是否安装对应 DRM 插件、是否联网及许可证服务可用性。流程设计应保证单步失败不中断后续步骤（仅当 `OH_MediaKeySystem_Create` 或 `OH_MediaKeySystem_CreateMediaKeySession` 失败时跳过依赖步骤）。

## 参考文档

- [API开发指南：数字版权保护(C/C++)](references/drm-c-dev-guide.md)
- [API参考：Drm模块](references/capi-drm.md)
- [API参考：native_drm_common.h](references/capi-native-drm-common-h.md)
- [API参考：native_drm_err.h](references/capi-native-drm-err-h.md)
- [API参考：native_mediakeysession.h](references/capi-native-mediakeysession-h.md)
- [API参考：native_mediakeysystem.h](references/capi-native-mediakeysystem-h.md)

## 完整示例代码

- [C++完整示例：DRM节目保护](assets/drm_protection_example.cpp)
- [配置文件示例：CMakeLists.txt](assets/CMakeLists.txt)
