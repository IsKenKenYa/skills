/**
 * @file drm_avcodec_integration.cpp
 * @brief DRM Kit与AVCodec集成完整示例代码
 * @details 演示如何使用DRM Kit的Native API完成DRM节目播放,包括:
 *          - 获取设备支持的DRM解决方案列表
 *          - 创建MediaKeySystem和MediaKeySession
 *          - 生成媒体密钥请求和处理响应
 *          - 查询是否需要安全解码
 *          - 销毁资源
 */

#include <iostream>
#include <cstring>
#include <vector>
#include <thread>
#include <chrono>

// DRM Kit头文件
#include "multimedia/drm_framework/native_drm_common.h"
#include "multimedia/drm_framework/native_drm_err.h"
#include "multimedia/drm_framework/native_mediakeysession.h"
#include "multimedia/drm_framework/native_mediakeysystem.h"

#define MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE 24576 // 24576: (2 * 12 * 1024)

// 辅助函数:打印错误信息
void PrintError(const char* functionName, Drm_ErrCode errorCode) {
    std::cerr << functionName << " failed with error code: " << errorCode << std::endl;
    
    switch (errorCode) {
        case DRM_ERR_OK:
            std::cerr << "  Description: Operation successful" << std::endl;
            break;
        case DRM_ERR_NO_MEMORY:
            std::cerr << "  Description: Memory allocation failed" << std::endl;
            break;
        case DRM_ERR_INVALID_VAL:
            std::cerr << "  Description: Invalid parameter" << std::endl;
            break;
        case DRM_ERR_UNKNOWN:
            std::cerr << "  Description: Unknown error, check logs" << std::endl;
            break;
        case DRM_ERR_SERVICE_DIED:
            std::cerr << "  Description: DRM service died" << std::endl;
            break;
        case DRM_ERR_MAX_SYSTEM_NUM_REACHED:
            std::cerr << "  Description: Maximum MediaKeySystem count reached (64)" << std::endl;
            break;
        case DRM_ERR_MAX_SESSION_NUM_REACHED:
            std::cerr << "  Description: Maximum MediaKeySession count reached (64)" << std::endl;
            break;
        default:
            std::cerr << "  Description: Unknown error code" << std::endl;
    }
}

// 辅助函数:打印DRM解决方案列表
void PrintMediaKeySystems(const DRM_MediaKeySystemDescription* descs, uint32_t count) {
    std::cout << "Device supports " << count << " DRM solutions:" << std::endl;
    for (uint32_t i = 0; i < count; i++) {
        std::cout << "  [" << i << "] Name: " << descs[i].name << ", UUID: ";
        for (int j = 0; j < DRM_UUID_LEN; j++) {
            printf("%02x", descs[i].uuid[j]);
        }
        std::cout << std::endl;
    }
}

// 模拟网络请求DRM服务器的函数
// 实际应用中需要使用真实的HTTP客户端实现
bool MockNetworkRequestToDRMServer(
    const unsigned char* requestData,
    int32_t requestLen,
    const char* defaultUrl,
    unsigned char* responseData,
    int32_t* responseLen
) {
    std::cout << "Mocking network request to DRM server..." << std::endl;
    std::cout << "  URL: " << defaultUrl << std::endl;
    std::cout << "  Request data length: " << requestLen << " bytes" << std::endl;
    
    // 模拟网络延迟
    std::this_thread::sleep_for(std::chrono::milliseconds(500));
    
    // 模拟成功响应(实际应用中从真实DRM服务器获取)
    // 这里仅作为示例,填充假数据
    if (*responseLen > 100) {
        memset(responseData, 0xAA, 100); // 填充模拟响应数据
        *responseLen = 100;
        std::cout << "  Response received: " << *responseLen << " bytes" << std::endl;
        return true;
    }
    
    std::cerr << "  Response buffer too small" << std::endl;
    return false;
}

// DRM播放完整流程示例
int DrmPlaybackExample() {
    std::cout << "=== DRM Kit with AVCodec Integration Example ===" << std::endl;
    
    Drm_ErrCode ret;
    
    // ========== 步骤1: 获取设备支持的DRM解决方案列表 ==========
    std::cout << "\n[Step 1] Getting supported DRM solutions..." << std::endl;
    
    uint32_t count = 8; // 设置最大预期数量
    DRM_MediaKeySystemDescription descriptions[MAX_MEDIA_KEY_SYSTEM_NUM];
    memset(descriptions, 0, sizeof(descriptions));
    
    ret = OH_MediaKeySystem_GetMediaKeySystems(descriptions, &count);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySystem_GetMediaKeySystems", ret);
        return ret;
    }
    
    PrintMediaKeySystems(descriptions, count);
    
    // 选择第一个支持的DRM方案(实际应用中需与DRM信息匹配)
    const char* drmName = descriptions[0].name;
    std::cout << "\nSelected DRM solution: " << drmName << std::endl;
    
    // ========== 步骤2: 创建MediaKeySystem实例 ==========
    std::cout << "\n[Step 2] Creating MediaKeySystem instance..." << std::endl;
    
    MediaKeySystem* mediaKeySystem = nullptr;
    ret = OH_MediaKeySystem_Create(drmName, &mediaKeySystem);
    if (ret != DRM_ERR_OK || mediaKeySystem == nullptr) {
        PrintError("OH_MediaKeySystem_Create", ret);
        return ret;
    }
    
    std::cout << "MediaKeySystem created successfully" << std::endl;
    
    // 可选:查询设备支持的最大内容保护级别
    DRM_ContentProtectionLevel maxLevel;
    ret = OH_MediaKeySystem_GetMaxContentProtectionLevel(mediaKeySystem, &maxLevel);
    if (ret == DRM_ERR_OK) {
        std::cout << "Max content protection level: " << maxLevel << std::endl;
    }
    
    // ========== 步骤3: 创建MediaKeySession实例 ==========
    std::cout << "\n[Step 3] Creating MediaKeySession instance..." << std::endl;
    
    MediaKeySession* mediaKeySession = nullptr;
    DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
    
    // 可根据设备支持的最大级别调整
    if (maxLevel >= CONTENT_PROTECTION_LEVEL_HW_CRYPTO) {
        contentProtectionLevel = CONTENT_PROTECTION_LEVEL_HW_CRYPTO;
        std::cout << "Using hardware protection level" << std::endl;
    }
    
    ret = OH_MediaKeySystem_CreateMediaKeySession(mediaKeySystem, &contentProtectionLevel, &mediaKeySession);
    if (ret != DRM_ERR_OK || mediaKeySession == nullptr) {
        PrintError("OH_MediaKeySystem_CreateMediaKeySession", ret);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return ret;
    }
    
    std::cout << "MediaKeySession created successfully with protection level: " << contentProtectionLevel << std::endl;
    
    // ========== 步骤4: 查询是否需要安全解码 ==========
    std::cout << "\n[Step 4] Checking secure decoder requirement..." << std::endl;
    
    bool requireSecureDecoder = false;
    const char* mimeType = "video/avc"; // H.264
    
    ret = OH_MediaKeySession_RequireSecureDecoderModule(mediaKeySession, mimeType, &requireSecureDecoder);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySession_RequireSecureDecoderModule", ret);
        // 继续执行,使用默认值
    } else {
        if (requireSecureDecoder) {
            std::cout << "Secure decoder REQUIRED for " << mimeType << std::endl;
            std::cout << "  Must use Surface mode with secure decoder" << std::endl;
        } else {
            std::cout << "Non-secure decoder can be used for " << mimeType << std::endl;
            std::cout << "  Can use Buffer mode or Surface mode" << std::endl;
        }
    }
    
    // ========== 步骤5: 生成媒体密钥请求 ==========
    std::cout << "\n[Step 5] Generating media key request..." << std::endl;
    
    DRM_MediaKeyRequest mediaKeyRequest;
    DRM_MediaKeyRequestInfo info;
    
    // 模拟PSSH数据(实际应用中从媒体数据解析获取)
    unsigned char initData[512] = {0x00};
    memset(initData, 0xAA, sizeof(initData)); // 填充模拟PSSH数据
    
    memset(&info, 0, sizeof(DRM_MediaKeyRequestInfo));
    info.initDataLen = sizeof(initData);
    info.type = MEDIA_KEY_TYPE_ONLINE; // 在线密钥请求
    
    // 设置MIME类型
    strncpy(info.mimeType, "video/mp4", MAX_MIMETYPE_LEN - 1);
    
    // 设置初始化数据
    if (info.initDataLen <= MAX_INIT_DATA_LEN) {
        memcpy(info.initData, initData, info.initDataLen);
    }
    
    // 设置可选参数(可选)
    strncpy(info.optionName[0], "optionalDataName", MAX_MEDIA_KEY_REQUEST_OPTION_NAME_LEN - 1);
    strncpy(info.optionData[0], "optionalDataValue", MAX_MEDIA_KEY_REQUEST_OPTION_DATA_LEN - 1);
    info.optionsCount = 1;
    
    ret = OH_MediaKeySession_GenerateMediaKeyRequest(mediaKeySession, &info, &mediaKeyRequest);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySession_GenerateMediaKeyRequest", ret);
        OH_MediaKeySession_Destroy(mediaKeySession);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return ret;
    }
    
    std::cout << "Media key request generated successfully:" << std::endl;
    std::cout << "  Request type: " << mediaKeyRequest.type << std::endl;
    std::cout << "  Data length: " << mediaKeyRequest.dataLen << " bytes" << std::endl;
    std::cout << "  Default URL: " << mediaKeyRequest.defaultUrl << std::endl;
    
    // ========== 步骤6: 网络请求DRM服务器并处理响应 ==========
    std::cout << "\n[Step 6] Requesting DRM server and processing response..." << std::endl;
    
    unsigned char mediaKeyId[MAX_OFFLINE_MEDIA_KEY_ID_LEN] = {0x00};
    int32_t mediaKeyIdLen = MAX_OFFLINE_MEDIA_KEY_ID_LEN;
    
    unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0x00};
    int32_t mediaKeyResponseLen = MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE;
    
    // 模拟网络请求(实际应用中需实现真实HTTP请求)
    bool networkSuccess = MockNetworkRequestToDRMServer(
        mediaKeyRequest.data,
        mediaKeyRequest.dataLen,
        mediaKeyRequest.defaultUrl,
        mediaKeyResponse,
        &mediaKeyResponseLen
    );
    
    if (!networkSuccess) {
        std::cerr << "Network request failed!" << std::endl;
        OH_MediaKeySession_Destroy(mediaKeySession);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return DRM_ERR_TIMEOUT;
    }
    
    // 处理媒体密钥响应
    ret = OH_MediaKeySession_ProcessMediaKeyResponse(
        mediaKeySession,
        mediaKeyResponse,
        mediaKeyResponseLen,
        mediaKeyId,
        &mediaKeyIdLen
    );
    
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySession_ProcessMediaKeyResponse", ret);
        OH_MediaKeySession_Destroy(mediaKeySession);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return ret;
    }
    
    std::cout << "Media key response processed successfully!" << std::endl;
    if (info.type == MEDIA_KEY_TYPE_OFFLINE) {
        std::cout << "  Offline media key ID length: " << mediaKeyIdLen << " bytes" << std::endl;
    }
    
    // ========== 步骤7: 配置解密参数(示例) ==========
    std::cout << "\n[Step 7] Decrypt configuration for AVCodec..." << std::endl;
    std::cout << "  Note: Actual implementation requires AVCodec Kit integration" << std::endl;
    std::cout << "  Reference: Audio decoding guide step 4, Video decoding guide step 4" << std::endl;
    
    // 实际应用中需:
    // 1. 创建AVCodec解码器
    // 2. 配置解密参数到解码器
    // 3. 根据requireSecureDecoder选择解码模式(Buffer/Surface)
    // 参考AVCodec Kit开发指南
    
    // ========== 步骤8: 销毁MediaKeySession实例 ==========
    std::cout << "\n[Step 8] Destroying MediaKeySession..." << std::endl;
    
    ret = OH_MediaKeySession_Destroy(mediaKeySession);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySession_Destroy", ret);
    } else {
        std::cout << "MediaKeySession destroyed successfully" << std::endl;
        mediaKeySession = nullptr;
    }
    
    // ========== 步骤9: 销毁MediaKeySystem实例 ==========
    std::cout << "\n[Step 9] Destroying MediaKeySystem..." << std::endl;
    
    ret = OH_MediaKeySystem_Destroy(mediaKeySystem);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySystem_Destroy", ret);
    } else {
        std::cout << "MediaKeySystem destroyed successfully" << std::endl;
        mediaKeySystem = nullptr;
    }
    
    std::cout << "\n=== DRM Playback Example Completed Successfully ===" << std::endl;
    
    return DRM_ERR_OK;
}

// 离线密钥管理示例
int OfflineKeyManagementExample() {
    std::cout << "\n=== Offline Media Key Management Example ===" << std::endl;
    
    Drm_ErrCode ret;
    
    // 创建MediaKeySystem(使用第一个支持的DRM方案)
    uint32_t count = 8;
    DRM_MediaKeySystemDescription descriptions[MAX_MEDIA_KEY_SYSTEM_NUM];
    ret = OH_MediaKeySystem_GetMediaKeySystems(descriptions, &count);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySystem_GetMediaKeySystems", ret);
        return ret;
    }
    
    MediaKeySystem* mediaKeySystem = nullptr;
    ret = OH_MediaKeySystem_Create(descriptions[0].name, &mediaKeySystem);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySystem_Create", ret);
        return ret;
    }
    
    // 创建MediaKeySession用于离线密钥
    MediaKeySession* mediaKeySession = nullptr;
    DRM_ContentProtectionLevel level = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
    ret = OH_MediaKeySystem_CreateMediaKeySession(mediaKeySystem, &level, &mediaKeySession);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySystem_CreateMediaKeySession", ret);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return ret;
    }
    
    // 生成离线密钥请求
    DRM_MediaKeyRequest mediaKeyRequest;
    DRM_MediaKeyRequestInfo info;
    memset(&info, 0, sizeof(info));
    
    unsigned char initData[512] = {0x00};
    memset(initData, 0xAA, sizeof(initData));
    
    info.initDataLen = sizeof(initData);
    info.type = MEDIA_KEY_TYPE_OFFLINE; // 离线密钥类型
    strncpy(info.mimeType, "video/mp4", MAX_MIMETYPE_LEN - 1);
    memcpy(info.initData, initData, info.initDataLen);
    
    ret = OH_MediaKeySession_GenerateMediaKeyRequest(mediaKeySession, &info, &mediaKeyRequest);
    if (ret != DRM_ERR_OK) {
        PrintError("OH_MediaKeySession_GenerateMediaKeyRequest", ret);
        OH_MediaKeySession_Destroy(mediaKeySession);
        OH_MediaKeySystem_Destroy(mediaKeySystem);
        return ret;
    }
    
    // 模拟网络请求并处理响应
    unsigned char mediaKeyId[MAX_OFFLINE_MEDIA_KEY_ID_LEN] = {0x00};
    int32_t mediaKeyIdLen = MAX_OFFLINE_MEDIA_KEY_ID_LEN;
    unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0x00};
    int32_t mediaKeyResponseLen = MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE;
    
    bool networkSuccess = MockNetworkRequestToDRMServer(
        mediaKeyRequest.data,
        mediaKeyRequest.dataLen,
        mediaKeyRequest.defaultUrl,
        mediaKeyResponse,
        &mediaKeyResponseLen
    );
    
    if (networkSuccess) {
        ret = OH_MediaKeySession_ProcessMediaKeyResponse(
            mediaKeySession,
            mediaKeyResponse,
            mediaKeyResponseLen,
            mediaKeyId,
            &mediaKeyIdLen
        );
        
        if (ret == DRM_ERR_OK) {
            std::cout << "Offline media key saved successfully, ID length: " << mediaKeyIdLen << std::endl;
            
            // 查询离线密钥列表
            DRM_OfflineMediakeyIdArray offlineKeyIds;
            ret = OH_MediaKeySystem_GetOfflineMediaKeyIds(mediaKeySystem, &offlineKeyIds);
            if (ret == DRM_ERR_OK) {
                std::cout << "Total offline media keys: " << offlineKeyIds.count << std::endl;
            }
            
            // 查询离线密钥状态
            DRM_OfflineMediaKeyStatus keyStatus;
            ret = OH_MediaKeySystem_GetOfflineMediaKeyStatus(
                mediaKeySystem,
                mediaKeyId,
                mediaKeyIdLen,
                &keyStatus
            );
            if (ret == DRM_ERR_OK) {
                std::cout << "Offline key status: " << keyStatus << std::endl;
            }
            
            // 恢复离线密钥到当前会话
            ret = OH_MediaKeySession_RestoreOfflineMediaKeys(
                mediaKeySession,
                mediaKeyId,
                mediaKeyIdLen
            );
            if (ret == DRM_ERR_OK) {
                std::cout << "Offline media key restored to current session" << std::endl;
            }
            
            // 清除离线密钥(可选)
            // ret = OH_MediaKeySystem_ClearOfflineMediaKeys(mediaKeySystem, mediaKeyId, mediaKeyIdLen);
        }
    }
    
    // 销毁资源
    OH_MediaKeySession_Destroy(mediaKeySession);
    OH_MediaKeySystem_Destroy(mediaKeySystem);
    
    std::cout << "Offline key management example completed" << std::endl;
    
    return DRM_ERR_OK;
}

int main() {
    std::cout << "HarmonyOS DRM Kit Integration Examples" << std::endl;
    std::cout << "API Version: 11+" << std::endl;
    std::cout << "Library: libnative_drm.so" << std::endl;
    
    int result = DrmPlaybackExample();
    
    if (result == DRM_ERR_OK) {
        OfflineKeyManagementExample();
    }
    
    return result;
}