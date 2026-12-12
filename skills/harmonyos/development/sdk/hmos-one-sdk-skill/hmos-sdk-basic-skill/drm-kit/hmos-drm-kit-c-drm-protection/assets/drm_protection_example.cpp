/**
 * @file drm_protection_example.cpp
 * @brief DRM数字版权保护完整示例
 * 
 * 本示例演示了完整的DRM数字版权保护流程：
 * 1. 查询设备支持的DRM解决方案
 * 2. 创建MediaKeySystem和MediaKeySession实例
 * 3. 处理设备DRM证书
 * 4. 生成和处理媒体密钥请求
 * 5. 管理离线媒体密钥
 * 6. 销毁实例
 */

#include "multimedia/drm_framework/native_drm_common.h"
#include "multimedia/drm_framework/native_drm_err.h"
#include "multimedia/drm_framework/native_mediakeysession.h"
#include "multimedia/drm_framework/native_mediakeysystem.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>

#define MAX_DRM_PROVISION_BUF_SIZE 24576
#define MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE 24576

static MediaKeySystem *g_mediaKeySystem = nullptr;
static MediaKeySession *g_mediaKeySession = nullptr;

/**
 * 错误处理函数
 */
void HandleDrmError(Drm_ErrCode errorCode, const char* operation) {
    if (errorCode == DRM_ERR_OK) {
        return;
    }
    
    printf("[%s] Error occurred: ", operation);
    
    switch (errorCode) {
        case DRM_ERR_NO_MEMORY:
            printf("Memory allocation failed\n");
            break;
        case DRM_ERR_INVALID_VAL:
            printf("Invalid parameter\n");
            break;
        case DRM_ERR_IO:
            printf("IO operation failed\n");
            break;
        case DRM_ERR_TIMEOUT:
            printf("Network timeout\n");
            break;
        case DRM_ERR_SERVICE_DIED:
            printf("DRM service died\n");
            break;
        case DRM_ERR_MAX_SYSTEM_NUM_REACHED:
            printf("Maximum MediaKeySystem instances reached\n");
            break;
        case DRM_ERR_MAX_SESSION_NUM_REACHED:
            printf("Maximum MediaKeySession instances reached\n");
            break;
        case DRM_ERR_UNSUPPORTED:
            printf("Unsupported operation\n");
            break;
        default:
            printf("Unknown error code %d\n", errorCode);
            break;
    }
}

/**
 * MediaKeySystem事件回调函数
 */
static Drm_ErrCode SystemCallBackWithObj(
    MediaKeySystem *mediaKeySystem, 
    DRM_EventType eventType,
    uint8_t *info, 
    int32_t infoLen, 
    char *extra
) {
    printf("MediaKeySystem Event: type=%d, infoLen=%d, extra=%s\n", 
        eventType, infoLen, extra ? extra : "null");
    
    if (eventType == EVENT_PROVISION_REQUIRED) {
        printf("DRM certificate provision required\n");
    } else if (eventType == EVENT_KEY_EXPIRED) {
        printf("Media key expired\n");
    }
    
    return DRM_ERR_OK;
}

/**
 * MediaKeySession事件回调函数
 */
static Drm_ErrCode SessionEventCallBackWithObj(
    MediaKeySession *mediaKeySession, 
    DRM_EventType eventType, 
    uint8_t *info, 
    int32_t infoLen, 
    char *extra
) {
    printf("MediaKeySession Event: type=%d, infoLen=%d, extra=%s\n", 
        eventType, infoLen, extra ? extra : "null");
    
    if (eventType == EVENT_KEY_REQUIRED) {
        printf("Media key request required\n");
    }
    
    return DRM_ERR_OK;
}

/**
 * MediaKeySession密钥变更回调函数
 */
static Drm_ErrCode SessionKeyChangeCallBackWithObj(
    MediaKeySession *mediaKeySession, 
    DRM_KeysInfo *keysInfo, 
    bool hasNewGoodKeys
) {
    printf("Key Change Event: hasNewGoodKeys=%d, count=%d\n", 
        hasNewGoodKeys, keysInfo->keysInfoCount);
    
    if (hasNewGoodKeys && keysInfo->keysInfoCount > 0) {
        printf("New keys available:\n");
        for (int i = 0; i < keysInfo->keysInfoCount; i++) {
            printf("  Key %d: status=%s\n", i, keysInfo->keyStatusValue[i]);
        }
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤1：查询设备支持的DRM解决方案
 */
Drm_ErrCode QuerySupportedDrmSystems() {
    printf("\n=== Step 1: Query Supported DRM Systems ===\n");
    
    uint32_t count = 8;
    DRM_MediaKeySystemDescription descriptions[MAX_MEDIA_KEY_SYSTEM_NUM];
    memset(descriptions, 0, sizeof(descriptions));
    
    Drm_ErrCode ret = OH_MediaKeySystem_GetMediaKeySystems(descriptions, &count);
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "QuerySupportedDrmSystems");
        return ret;
    }
    
    printf("Found %d DRM systems:\n", count);
    for (uint32_t i = 0; i < count; i++) {
        printf("  %d. Name: %s, UUID: ", i, descriptions[i].name);
        for (int j = 0; j < DRM_UUID_LEN; j++) {
            printf("%02x", descriptions[i].uuid[j]);
        }
        printf("\n");
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤2：验证DRM支持能力
 */
bool VerifyDrmCapability(const char* drmName, const char* mimeType, 
                        DRM_ContentProtectionLevel level) {
    printf("\n=== Step 2: Verify DRM Capability ===\n");
    
    bool isSupported = OH_MediaKeySystem_IsSupported3(drmName, mimeType, level);
    printf("DRM=%s, MimeType=%s, Level=%d -> Supported: %s\n", 
        drmName, mimeType, level, isSupported ? "YES" : "NO");
    
    return isSupported;
}

/**
 * 步骤3：创建MediaKeySystem实例
 */
Drm_ErrCode CreateMediaKeySystem(const char* drmName) {
    printf("\n=== Step 3: Create MediaKeySystem ===\n");
    
    Drm_ErrCode ret = OH_MediaKeySystem_Create(drmName, &g_mediaKeySystem);
    if (ret != DRM_ERR_OK || g_mediaKeySystem == nullptr) {
        HandleDrmError(ret, "CreateMediaKeySystem");
        return ret;
    }
    
    printf("MediaKeySystem created successfully for DRM: %s\n", drmName);
    
    ret = OH_MediaKeySystem_SetCallback(g_mediaKeySystem, SystemCallBackWithObj);
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "SetMediaKeySystemCallback");
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤4：检查并处理设备DRM证书
 */
Drm_ErrCode ProcessDrmCertificate() {
    printf("\n=== Step 4: Process DRM Certificate ===\n");
    
    DRM_CertificateStatus certStatus = CERT_STATUS_INVALID;
    Drm_ErrCode ret = OH_MediaKeySystem_GetCertificateStatus(g_mediaKeySystem, &certStatus);
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "GetCertificateStatus");
        return ret;
    }
    
    printf("Certificate status: %d\n", certStatus);
    
    if (certStatus == CERT_STATUS_PROVISIONED) {
        printf("Certificate already provisioned\n");
        return DRM_ERR_OK;
    }
    
    printf("Certificate needs to be provisioned, generating request...\n");
    
    unsigned char request[MAX_DRM_PROVISION_BUF_SIZE] = {0};
    int32_t requestLen = MAX_DRM_PROVISION_BUF_SIZE;
    char defaultUrl[MAX_DEFAULT_URL_LEN] = {0};
    int32_t defaultUrlLen = MAX_DEFAULT_URL_LEN;
    
    ret = OH_MediaKeySystem_GenerateKeySystemRequest(
        g_mediaKeySystem, 
        request, 
        &requestLen, 
        defaultUrl, 
        defaultUrlLen
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "GenerateKeySystemRequest");
        return ret;
    }
    
    printf("Certificate request generated: len=%d, URL=%s\n", requestLen, defaultUrl);
    
    printf("Simulating network request to DRM service...\n");
    unsigned char response[MAX_DRM_PROVISION_BUF_SIZE] = {0};
    int32_t responseLen = 0;
    
    ret = OH_MediaKeySystem_ProcessKeySystemResponse(
        g_mediaKeySystem, 
        response, 
        responseLen
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "ProcessKeySystemResponse");
        return ret;
    }
    
    printf("Certificate provisioned successfully\n");
    return DRM_ERR_OK;
}

/**
 * 步骤5：创建MediaKeySession实例
 */
Drm_ErrCode CreateMediaKeySession(DRM_ContentProtectionLevel level) {
    printf("\n=== Step 5: Create MediaKeySession ===\n");
    
    Drm_ErrCode ret = OH_MediaKeySystem_CreateMediaKeySession(
        g_mediaKeySystem, 
        &level, 
        &g_mediaKeySession
    );
    
    if (ret != DRM_ERR_OK || g_mediaKeySession == nullptr) {
        HandleDrmError(ret, "CreateMediaKeySession");
        return ret;
    }
    
    printf("MediaKeySession created with protection level: %d\n", level);
    
    OH_MediaKeySession_Callback sessionCallback = {
        SessionEventCallBackWithObj,
        SessionKeyChangeCallBackWithObj
    };
    
    ret = OH_MediaKeySession_SetCallback(g_mediaKeySession, &sessionCallback);
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "SetMediaKeySessionCallback");
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤6：生成和处理媒体密钥请求
 */
Drm_ErrCode ProcessMediaKeyRequest(unsigned char* initData, int32_t initDataLen, 
                                    const char* mimeType, DRM_MediaKeyType keyType) {
    printf("\n=== Step 6: Process Media Key Request ===\n");
    
    DRM_MediaKeyRequest mediaKeyRequest;
    DRM_MediaKeyRequestInfo info;
    
    memset(&info, 0, sizeof(DRM_MediaKeyRequestInfo));
    info.initDataLen = initDataLen;
    info.type = keyType;
    memcpy(info.mimeType, mimeType, strlen(mimeType) + 1);
    memcpy(info.initData, initData, initDataLen);
    info.optionsCount = 0;
    
    Drm_ErrCode ret = OH_MediaKeySession_GenerateMediaKeyRequest(
        g_mediaKeySession, 
        &info, 
        &mediaKeyRequest
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "GenerateMediaKeyRequest");
        return ret;
    }
    
    printf("Media key request generated:\n");
    printf("  Type: %d\n", mediaKeyRequest.type);
    printf("  Data length: %d\n", mediaKeyRequest.dataLen);
    printf("  Default URL: %s\n", mediaKeyRequest.defaultUrl);
    
    printf("Simulating network request to license server...\n");
    unsigned char response[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0};
    int32_t responseLen = 0;
    unsigned char mediaKeyId[MAX_OFFLINE_MEDIA_KEY_ID_LEN] = {0};
    int32_t mediaKeyIdLen = MAX_OFFLINE_MEDIA_KEY_ID_LEN;
    
    ret = OH_MediaKeySession_ProcessMediaKeyResponse(
        g_mediaKeySession, 
        response, 
        responseLen, 
        mediaKeyId, 
        &mediaKeyIdLen
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "ProcessMediaKeyResponse");
        return ret;
    }
    
    printf("Media key processed successfully\n");
    
    if (keyType == MEDIA_KEY_TYPE_OFFLINE && mediaKeyIdLen > 0) {
        printf("Offline media key ID: ");
        for (int i = 0; i < mediaKeyIdLen; i++) {
            printf("%02x", mediaKeyId[i]);
        }
        printf("\n");
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤7：检查媒体密钥状态
 */
Drm_ErrCode CheckMediaKeyStatus() {
    printf("\n=== Step 7: Check Media Key Status ===\n");
    
    DRM_MediaKeyStatus mediaKeyStatus;
    Drm_ErrCode ret = OH_MediaKeySession_CheckMediaKeyStatus(
        g_mediaKeySession, 
        &mediaKeyStatus
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "CheckMediaKeyStatus");
        return ret;
    }
    
    printf("Media key status count: %d\n", mediaKeyStatus.statusCount);
    for (int i = 0; i < mediaKeyStatus.statusCount; i++) {
        printf("  %d: %s = %s\n", i, 
            mediaKeyStatus.statusName[i], 
            mediaKeyStatus.statusValue[i]);
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤8：管理离线媒体密钥（可选）
 */
Drm_ErrCode ManageOfflineMediaKeys() {
    printf("\n=== Step 8: Manage Offline Media Keys ===\n");
    
    DRM_OfflineMediakeyIdArray offlineMediaKeyIds;
    Drm_ErrCode ret = OH_MediaKeySystem_GetOfflineMediaKeyIds(
        g_mediaKeySystem, 
        &offlineMediaKeyIds
    );
    
    if (ret != DRM_ERR_OK) {
        HandleDrmError(ret, "GetOfflineMediaKeyIds");
        return ret;
    }
    
    printf("Offline media key count: %d\n", offlineMediaKeyIds.idsCount);
    
    if (offlineMediaKeyIds.idsCount > 0) {
        printf("Offline keys:\n");
        for (int i = 0; i < offlineMediaKeyIds.idsCount; i++) {
            printf("  %d: ID=", i);
            for (int j = 0; j < offlineMediaKeyIds.idsLen[i]; j++) {
                printf("%02x", offlineMediaKeyIds.ids[i][j]);
            }
            printf("\n");
            
            DRM_OfflineMediaKeyStatus status = OFFLINE_MEDIA_KEY_STATUS_UNKNOWN;
            ret = OH_MediaKeySystem_GetOfflineMediaKeyStatus(
                g_mediaKeySystem, 
                offlineMediaKeyIds.ids[i], 
                offlineMediaKeyIds.idsLen[i], 
                &status
            );
            
            if (ret == DRM_ERR_OK) {
                printf("    Status: %d\n", status);
            }
        }
    }
    
    return DRM_ERR_OK;
}

/**
 * 步骤9：销毁实例
 */
void DestroyInstances() {
    printf("\n=== Step 9: Destroy Instances ===\n");
    
    if (g_mediaKeySession != nullptr) {
        Drm_ErrCode ret = OH_MediaKeySession_Destroy(g_mediaKeySession);
        if (ret == DRM_ERR_OK) {
            printf("MediaKeySession destroyed\n");
        } else {
            HandleDrmError(ret, "DestroyMediaKeySession");
        }
        g_mediaKeySession = nullptr;
    }
    
    if (g_mediaKeySystem != nullptr) {
        Drm_ErrCode ret = OH_MediaKeySystem_Destroy(g_mediaKeySystem);
        if (ret == DRM_ERR_OK) {
            printf("MediaKeySystem destroyed\n");
        } else {
            HandleDrmError(ret, "DestroyMediaKeySystem");
        }
        g_mediaKeySystem = nullptr;
    }
}

/**
 * 主函数：完整DRM流程演示
 */
int main() {
    printf("========================================\n");
    printf("  DRM Digital Rights Management Example\n");
    printf("========================================\n\n");
    
    const char* drmName = "com.wiseplay.drm";
    const char* mimeType = "video/mp4";
    DRM_ContentProtectionLevel protectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
    
    Drm_ErrCode ret = DRM_ERR_OK;
    
    ret = QuerySupportedDrmSystems();
    if (ret != DRM_ERR_OK) {
        printf("Failed to query DRM systems, exit\n");
        return -1;
    }
    
    if (!VerifyDrmCapability(drmName, mimeType, protectionLevel)) {
        printf("DRM capability not supported, exit\n");
        return -1;
    }
    
    ret = CreateMediaKeySystem(drmName);
    if (ret != DRM_ERR_OK) {
        printf("Failed to create MediaKeySystem, exit\n");
        return -1;
    }
    
    ret = ProcessDrmCertificate();
    if (ret != DRM_ERR_OK) {
        printf("Failed to process DRM certificate, continue anyway\n");
    }
    
    ret = CreateMediaKeySession(protectionLevel);
    if (ret != DRM_ERR_OK) {
        printf("Failed to create MediaKeySession, cleanup and exit\n");
        DestroyInstances();
        return -1;
    }
    
    unsigned char initData[512] = {0};
    int32_t initDataLen = sizeof(initData);
    
    ret = ProcessMediaKeyRequest(initData, initDataLen, mimeType, MEDIA_KEY_TYPE_ONLINE);
    if (ret != DRM_ERR_OK) {
        printf("Failed to process media key request\n");
    }
    
    ret = CheckMediaKeyStatus();
    if (ret != DRM_ERR_OK) {
        printf("Failed to check media key status\n");
    }
    
    ret = ManageOfflineMediaKeys();
    if (ret != DRM_ERR_OK) {
        printf("Failed to manage offline media keys\n");
    }
    
    DestroyInstances();
    
    printf("\n========================================\n");
    printf("  DRM Example Completed\n");
    printf("========================================\n");
    
    return 0;
}