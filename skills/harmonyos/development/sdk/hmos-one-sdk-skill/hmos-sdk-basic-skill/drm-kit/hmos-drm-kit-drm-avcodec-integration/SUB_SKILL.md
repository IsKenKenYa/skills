---
name: hmos-drm-kit-drm-avcodec-integration
description: 基于AVCodec播放DRM节目，支持AAC音频和H.264/H.265视频解密，封装DRM方案查询、MediaKeySystem和MediaKeySession创建管理、媒体密钥请求与响应处理、安全解码判断等核心功能，适用于DRM加密节目播放场景
---

# hmos-drm-kit-avcodec-playback

## 功能描述

实现基于AVCodec的DRM节目播放功能，支持AAC音频和H.264/H.265视频解密。该技能封装了完整的DRM节目播放流程，包括DRM方案查询、MediaKeySystem和MediaKeySession实例创建与管理、媒体密钥请求与响应处理、安全解码判断等核心功能。

**支持的解密能力：**
- 音频：mp4容器/AAC编码
- 视频：ts容器/AVC(H.264)、mp4容器/AVC(H.264)、mp4容器/HEVC(H.265)

**实例限制：**
- 最大支持64个MediaKeySystem实例
- 最大支持64个MediaKeySession实例

## 使用场景

**触发词：** DRM播放、解密节目、安全解码、数字版权保护播放、加密媒体播放、DRM许可证请求、MediaKeySession创建

**能做：**
1. 查询设备支持的DRM解决方案列表并匹配DRM信息
2. 创建和管理MediaKeySystem实例（最多64个）
3. 创建和管理MediaKeySession实例（最多64个）
4. 生成在线/离线媒体密钥请求
5. 处理媒体密钥响应完成DRM节目授权
6. 查询是否需要安全视频解码
7. 管理离线媒体密钥（获取、恢复、清除）
8. 设置事件回调监听密钥过期、密钥变更等事件

**绝不做：**
1. 不支持非DRM加密内容的解密处理
2. 不支持超出实例限制（64个）的创建请求
3. 不处理不支持的媒体格式（如非AAC音频、非H.264/H.265视频）
4. 不直接处理网络请求获取DRM证书或媒体密钥响应（需应用层自行处理）
5. 不在DRM服务异常时继续执行解密操作

**补充说明：**
1. 在创建DRM实例前，需先通过媒体数据解析获取DRM信息（包括DRM方案UUID和pssh数据）
2. DRM信息可通过AVDemuxer获取，或直接解析媒体协议/媒体数据得到
3. 媒体密钥请求生成后，需应用层通过网络请求DRM服务获取响应，再调用处理响应接口
4. 需根据设备支持的内容保护级别选择合适的保护级别参数

## 调用规范和规则

### 输入约束

| 约束项 | 要求 | 说明 |
|--------|------|------|
| DRM解决方案名称 | 必须非空且长度大于0 | 如"com.wiseplay.drm" |
| pssh数据长度 | 0 < len <= MAX_INIT_DATA_LEN (2048) | PSSH初始化数据长度限制 |
| mimeType长度 | <= MAX_MIMETYPE_LEN (64) | 媒体类型如"video/mp4"、"video/avc" |
| 媒体密钥响应长度 | <= MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE (24576) | 响应数据最大长度 |
| 离线媒体密钥ID长度 | <= MAX_OFFLINE_MEDIA_KEY_ID_LEN (64) | 离线密钥标识长度限制 |
| 配置属性名称 | 必须非空 | 具体支持的属性名由DRM解决方案决定 |
| 选项数据数量 | <= MAX_MEDIA_KEY_REQUEST_OPTION_COUNT (16) | 可选数据最大数量 |

### 执行约束

| 约束项 | 限制 | 错误码 |
|--------|------|--------|
| MediaKeySystem实例数 | 最大64个 | DRM_ERR_MAX_SYSTEM_NUM_REACHED (24700510) |
| MediaKeySession实例数 | 最大64个 | DRM_ERR_MAX_SESSION_NUM_REACHED (24700511) |
| 内存分配 | 需确保内存充足 | DRM_ERR_NO_MEMORY (24700501) |
| 服务状态 | DRM服务必须正常 | DRM_ERR_SERVICE_DIED (24700507) |
| 调用顺序 | 必须按流程顺序调用 | DRM_ERR_INVALID_STATE (24700508) |

### 内容约束

| 约束项 | 限制 | 说明 |
|--------|------|------|
| 音频格式 | 仅支持AAC编码 | 容器格式为mp4 |
| 视频格式 | 仅支持H.264/H.265编码 | 容器格式为ts或mp4 |
| DRM方案 | 必须与设备支持的方案匹配 | 通过GetMediaKeySystems查询 |
| 内容保护级别 | 需设备支持对应级别 | SW_CRYPTO/HW_CRYPTO/ENHANCED_HW_CRYPTO/MAX |

### 降级约束

| 异常场景 | 降级方案 | 说明 |
|----------|----------|------|
| 网络请求失败 | 提示用户检查网络连接 | 应用层处理网络请求 |
| DRM服务异常 | 重试机制或提示用户重启应用 | DRM_ERR_SERVICE_DIED |
| 实例数达上限 | 释放无用实例后重新创建 | DRM_ERR_MAX_SYSTEM_NUM_REACHED/DRM_ERR_MAX_SESSION_NUM_REACHED |
| 证书状态异常 | 重新请求DRM证书 | CERT_STATUS_NOT_PROVISIONED/EXPIRED/INVALID |
| 密钥过期 | 触发EVENT_KEY_EXPIRED回调，重新请求密钥 | 需设置事件监听 |

## 调用流程和步骤

### 步骤1：导入DRM Kit接口

```cpp
#include "multimedia/drm_framework/native_drm_common.h"
#include "multimedia/drm_framework/native_drm_err.h"
#include "multimedia/drm_framework/native_mediakeysession.h"
#include "multimedia/drm_framework/native_mediakeysystem.h"
```

### 步骤2：获取设备支持的DRM解决方案列表

```cpp
uint32_t count = 3; // 根据实际情况设置
DRM_MediaKeySystemDescription descriptions[3];
memset(descriptions, 0, sizeof(descriptions));
Drm_ErrCode ret = OH_MediaKeySystem_GetMediaKeySystems(descriptions, &count);
if (ret != DRM_ERR_OK) {
    // 处理错误
}
// 与DRM信息匹配，选择对应的DRM方案名称
```

### 步骤3：创建MediaKeySystem实例

```cpp
MediaKeySystem *mediaKeySystem = nullptr;
ret = OH_MediaKeySystem_Create("com.wiseplay.drm", &mediaKeySystem);
if (ret != DRM_ERR_OK || mediaKeySystem == nullptr) {
    // 处理创建失败
}
```

### 步骤4：创建MediaKeySession实例

```cpp
MediaKeySession *mediaKeySession = nullptr;
DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
ret = OH_MediaKeySystem_CreateMediaKeySession(mediaKeySystem, &contentProtectionLevel, &mediaKeySession);
if (ret != DRM_ERR_OK || mediaKeySession == nullptr) {
    // 处理创建失败
}
```

### 步骤5：查询是否需要安全解码

```cpp
bool requireSecureDecoder;
ret = OH_MediaKeySession_RequireSecureDecoderModule(mediaKeySession, "video/avc", &requireSecureDecoder);
if (ret != DRM_ERR_OK) {
    // 处理查询失败
}
// 根据requireSecureDecoder选择解码模式
```

### 步骤6：生成媒体密钥请求与处理响应

```cpp
// 定义最大缓冲区大小
#define MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE 24576

// 准备媒体密钥请求信息
DRM_MediaKeyRequest mediaKeyRequest;
DRM_MediaKeyRequestInfo info;
unsigned char initData[512] = {0x00}; // pssh数据，按实际填入
memset(&info, 0, sizeof(DRM_MediaKeyRequestInfo));
info.initDataLen = sizeof(initData);
info.type = MEDIA_KEY_TYPE_ONLINE; // 或MEDIA_KEY_TYPE_OFFLINE
memcpy(info.mimeType, "video/mp4", sizeof("video/mp4"));
memcpy(info.initData, initData, info.initDataLen);
info.optionsCount = 1;
memcpy(info.optionName[0], "optionalDataName", sizeof("optionalDataName"));
memcpy(info.optionData[0], "optionalDataValue", sizeof("optionalDataValue"));

// 生成媒体密钥请求
ret = OH_MediaKeySession_GenerateMediaKeyRequest(mediaKeySession, &info, &mediaKeyRequest);
if (ret != DRM_ERR_OK) {
    // 处理生成失败
}

// 应用层通过网络请求DRM服务获取响应mediaKeyResponse
// 处理媒体密钥响应
unsigned char mediaKeyId[128] = {0x00};
int32_t mediaKeyIdLen = 128;
unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0x00};
int32_t mediaKeyResponseLen = MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE;
ret = OH_MediaKeySession_ProcessMediaKeyResponse(mediaKeySession, mediaKeyResponse,
    mediaKeyResponseLen, mediaKeyId, &mediaKeyIdLen);
if (ret != DRM_ERR_OK) {
    // 处理响应失败
}
```

### 步骤7：销毁MediaKeySession和MediaKeySystem实例

```cpp
// 销毁MediaKeySession
ret = OH_MediaKeySession_Destroy(mediaKeySession);
if (ret != DRM_ERR_OK) {
    // 处理销毁失败
}

// 销毁MediaKeySystem
ret = OH_MediaKeySystem_Destroy(mediaKeySystem);
if (ret != DRM_ERR_OK) {
    // 处理销毁失败
}
```

## 错误码说明

| 错误码 | 名称 | 说明 | 处理建议 |
|--------|------|------|----------|
| 0 | DRM_ERR_OK | 操作成功 | 无需处理 |
| 24700501 | DRM_ERR_NO_MEMORY | 内存不足 | 检查内存使用，释放无用资源 |
| 24700502 | DRM_ERR_OPERATION_NOT_PERMITTED | 不支持的操作 | 检查操作是否合法 |
| 24700503 | DRM_ERR_INVALID_VAL | 无效参数 | 检查参数是否正确 |
| 24700504 | DRM_ERR_IO | IO错误 | 检查IO操作 |
| 24700505 | DRM_ERR_TIMEOUT | 网络超时 | 检查网络连接，重试请求 |
| 24700506 | DRM_ERR_UNKNOWN | 未知错误 | 查看日志详细信息 |
| 24700507 | DRM_ERR_SERVICE_DIED | DRM服务死亡 | 重启应用或重新初始化 |
| 24700508 | DRM_ERR_INVALID_STATE | 无效操作状态 | 检查调用顺序 |
| 24700509 | DRM_ERR_UNSUPPORTED | 不支持的操作 | 检查DRM方案支持能力 |
| 24700510 | DRM_ERR_MAX_SYSTEM_NUM_REACHED | MediaKeySystem数量达上限(64) | 释放无用实例 |
| 24700511 | DRM_ERR_MAX_SESSION_NUM_REACHED | MediaKeySession数量达上限(64) | 释放无用实例 |
| 24700101 | 未知错误 | 输入参数格式/数据类型错误 | 检查异常描述和系统日志 |
| 24700103 | MediaKeySystem数量达极限 | 实例超过64个上限 | 释放无用MediaKeySystem资源 |
| 24700104 | MediaKeySession数量达极限 | 实例超过64个上限 | 释放无用MediaKeySession资源 |
| 24700201 | 服务异常 | DRM服务异常/崩溃 | 查看日志，处理异常 |

## 编译和修复问题

### CMake配置

在CMake脚本中链接动态库：

```cmake
target_link_libraries(sample PUBLIC libnative_drm.so)
```

### 依赖声明

需要在项目配置中添加以下依赖：
- 系统能力：SystemCapability.Multimedia.Drm.Core
- 库文件：libnative_drm.so
- 头文件路径：multimedia/drm_framework/

### 常见编译问题

1. **找不到头文件**
   - 检查NDK路径配置是否正确
   - 确认头文件路径包含multimedia/drm_framework/

2. **链接失败**
   - 确保CMake中正确链接libnative_drm.so
   - 检查库文件路径是否在搜索路径中

3. **API未定义**
   - 检查HarmonyOS版本是否支持（起始版本11）
   - 确认系统能力配置正确

## 常见问题与解决方法

### Q1：创建MediaKeySystem失败

**可能原因：**
1. DRM方案名称错误或为空
2. 设备不支持该DRM方案
3. MediaKeySystem实例已达上限(64个)

**解决方法：**
1. 先通过OH_MediaKeySystem_GetMediaKeySystems查询支持的方案
2. 使用OH_MediaKeySystem_IsSupported检查是否支持
3. 释放无用实例后重新创建

### Q2：创建MediaKeySession失败

**可能原因：**
1. MediaKeySystem实例无效或为空
2. 内容保护级别不支持
3. MediaKeySession实例已达上限(64个)

**解决方法：**
1. 检查MediaKeySystem是否正确创建
2. 通过OH_MediaKeySystem_GetMaxContentProtectionLevel查询支持的最高级别
3. 释放无用Session实例

### Q3：生成媒体密钥请求失败

**可能原因：**
1. pssh数据长度超过限制(2048)
2. mimeType不正确
3. MediaKeySession状态异常

**解决方法：**
1. 确保pssh数据长度在限制范围内
2. 使用正确的mimeType("video/mp4"、"video/avc"、"audio/mp4"等)
3. 检查MediaKeySession是否正确创建

### Q4：处理媒体密钥响应失败

**可能原因：**
1. 响应数据长度超过限制(24576)
2. 响应数据格式错误
3. DRM方案不支持该响应

**解决方法：**
1. 确保响应数据在限制范围内
2. 检查响应数据是否来自正确的DRM服务
3. 查看日志详细信息分析原因

### Q5：需要安全解码但解码失败

**可能原因：**
1. 设备不支持安全解码
2. 解码器配置不正确

**解决方法：**
1. 查询设备是否支持安全解码(OH_MediaKeySession_RequireSecureDecoderModule)
2. 根据结果配置正确的解码器模式
3. 使用Surface模式进行安全解码

## 输出结果报告格式

### 成功执行报告

```json
{
  "status": "success",
  "operation": "drm_playback_setup",
  "details": {
    "mediaKeySystemCreated": true,
    "mediaKeySessionCreated": true,
    "secureDecoderRequired": false,
    "mediaKeyRequestGenerated": true,
    "mediaKeyResponseProcessed": true,
    "drmScheme": "com.wiseplay.drm",
    "contentProtectionLevel": "CONTENT_PROTECTION_LEVEL_SW_CRYPTO"
  },
  "timestamp": "2026-07-03T16:44:00Z"
}
```

### 错误报告

```json
{
  "status": "error",
  "operation": "drm_playback_setup",
  "errorCode": 24700510,
  "errorMessage": "DRM_ERR_MAX_SYSTEM_NUM_REACHED",
  "suggestion": "Release unused MediaKeySystem instances before creating new ones",
  "timestamp": "2026-07-03T16:44:00Z"
}
```

## 相关参考文档

- [DRM Kit开发指南(C/C++)](references/drm-c-dev-guide.md)
- [基于AVCodec播放DRM节目(C/C++)](references/drm-avcodec-integration.md)
- [DRM C API参考](references/capi-drm.md)
- [DRM错误码](references/errorcode-drm.md)
- [native_drm_common.h头文件](references/capi-native-drm-common-h.md)
- [native_drm_err.h头文件](references/capi-native-drm-err-h.md)
- [native_mediakeysystem.h头文件](references/capi-native-mediakeysystem-h.md)
- [native_mediakeysession.h头文件](references/capi-native-mediakeysession-h.md)
