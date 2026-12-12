#include <cstdio>
#include <cstring>
#include <memory>
#include "multimedia/drm_framework/native_drm_common.h"
#include "multimedia/drm_framework/native_drm_err.h"
#include "multimedia/drm_framework/native_mediakeysession.h"
#include "multimedia/drm_framework/native_mediakeysystem.h"

#define MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE 24576
#define MAX_DRM_PROVISION_BUF_SIZE 24576
#define MAX_DRM_SYSTEM_COUNT 8

class DrmAvCodecPlayer {
public:
    DrmAvCodecPlayer() : mediaKeySystem(nullptr), mediaKeySession(nullptr) {}
    
    ~DrmAvCodecPlayer() {
        releaseResources();
    }
    
    int initialize(const char* drmSchemeName, const unsigned char* psshData, int32_t psshDataLen, 
                   const char* mimeType, DRM_MediaKeyType keyType) {
        if (!drmSchemeName || !psshData || psshDataLen <= 0 || !mimeType) {
            printf("Error: Invalid input parameters\n");
            return DRM_ERR_INVALID_VAL;
        }
        
        if (psshDataLen > MAX_INIT_DATA_LEN) {
            printf("Error: PSSH data length exceeds limit (%d > %d)\n", psshDataLen, MAX_INIT_DATA_LEN);
            return DRM_ERR_INVALID_VAL;
        }
        
        int ret = querySupportedDrmSystems();
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to query supported DRM systems\n");
            return ret;
        }
        
        ret = createMediaKeySystem(drmSchemeName);
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to create MediaKeySystem\n");
            return ret;
        }
        
        ret = checkDrmSupport(drmSchemeName, mimeType);
        if (!ret) {
            printf("Error: DRM scheme '%s' with mimeType '%s' is not supported\n", drmSchemeName, mimeType);
            releaseResources();
            return DRM_ERR_UNSUPPORTED;
        }
        
        ret = createMediaKeySession();
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to create MediaKeySession\n");
            releaseResources();
            return ret;
        }
        
        ret = setupSessionCallback();
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to setup session callback\n");
        }
        
        ret = generateAndProcessMediaKeyRequest(psshData, psshDataLen, mimeType, keyType);
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to generate/process media key request\n");
            releaseResources();
            return ret;
        }
        
        return DRM_ERR_OK;
    }
    
    // 查询是否需要安全解码，根据结果选择解码模式（Buffer/Surface）
    bool checkRequireSecureDecoder(const char* mimeType) {
        if (!mediaKeySession) {
            printf("Error: MediaKeySession is null\n");
            return false;
        }
        
        bool requireSecureDecoder = false;
        Drm_ErrCode ret = OH_MediaKeySession_RequireSecureDecoderModule(mediaKeySession, mimeType, &requireSecureDecoder);
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to check secure decoder requirement, error code: %d\n", ret);
            return false;
        }
        
        printf("Secure decoder required: %s\n", requireSecureDecoder ? "true" : "false");
        return requireSecureDecoder;
    }
    
    // 检查媒体密钥状态
    Drm_ErrCode checkMediaKeyStatus() {
        if (!mediaKeySession) {
            return DRM_ERR_INVALID_VAL;
        }
        
        DRM_MediaKeyStatus mediaKeyStatus;
        Drm_ErrCode ret = OH_MediaKeySession_CheckMediaKeyStatus(mediaKeySession, &mediaKeyStatus);
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to check media key status\n");
            return ret;
        }
        
        printf("Media key status checked successfully\n");
        return DRM_ERR_OK;
    }
    
    // 获取会话的内容保护级别
    Drm_ErrCode getContentProtectionLevel(DRM_ContentProtectionLevel& level) {
        if (!mediaKeySession) {
            return DRM_ERR_INVALID_VAL;
        }
        
        Drm_ErrCode ret = OH_MediaKeySession_GetContentProtectionLevel(mediaKeySession, &level);
        if (ret != DRM_ERR_OK) {
            printf("Error: Failed to get content protection level\n");
            return ret;
        }
        
        return DRM_ERR_OK;
    }
    
    // 销毁MediaKeySession和MediaKeySystem实例
    void releaseResources() {
        if (mediaKeySession) {
            Drm_ErrCode ret = OH_MediaKeySession_Destroy(mediaKeySession);
            if (ret != DRM_ERR_OK) {
                printf("Warning: Failed to destroy MediaKeySession, error code: %d\n", ret);
            }
            mediaKeySession = nullptr;
        }
        
        if (mediaKeySystem) {
            Drm_ErrCode ret = OH_MediaKeySystem_Destroy(mediaKeySystem);
            if (ret != DRM_ERR_OK) {
                printf("Warning: Failed to destroy MediaKeySystem, error code: %d\n", ret);
            }
            mediaKeySystem = nullptr;
        }
    }
    
    MediaKeySession* getMediaKeySession() const { return mediaKeySession; }
    MediaKeySystem* getMediaKeySystem() const { return mediaKeySystem; }

private:
    MediaKeySystem* mediaKeySystem;
    MediaKeySession* mediaKeySession;
    DRM_MediaKeySystemDescription systemDescriptions[MAX_DRM_SYSTEM_COUNT];
    uint32_t systemCount;
    
    // 查询设备支持的DRM解决方案列表
    int querySupportedDrmSystems() {
        systemCount = MAX_DRM_SYSTEM_COUNT;
        memset(systemDescriptions, 0, sizeof(systemDescriptions));
        
        Drm_ErrCode ret = OH_MediaKeySystem_GetMediaKeySystems(systemDescriptions, &systemCount);
        if (ret != DRM_ERR_OK) {
            printf("Error: OH_MediaKeySystem_GetMediaKeySystems failed, error code: %d\n", ret);
            return ret;
        }
        
        printf("Found %d supported DRM systems:\n", systemCount);
        for (uint32_t i = 0; i < systemCount; i++) {
            printf("  [%d] Name: %s, UUID: %s\n", i, systemDescriptions[i].name, systemDescriptions[i].uuid);
        }
        
        return DRM_ERR_OK;
    }
    
    // 创建MediaKeySystem实例（最大支持64个实例）
    int createMediaKeySystem(const char* name) {
        Drm_ErrCode ret = OH_MediaKeySystem_Create(name, &mediaKeySystem);
        if (ret != DRM_ERR_OK || mediaKeySystem == nullptr) {
            printf("Error: OH_MediaKeySystem_Create failed for '%s', error code: %d\n", name, ret);
            if (ret == DRM_ERR_MAX_SYSTEM_NUM_REACHED) {
                printf("Hint: MediaKeySystem instance limit (64) reached. Release unused instances.\n");
            }
            return ret;
        }
        
        printf("MediaKeySystem created successfully for '%s'\n", name);
        return DRM_ERR_OK;
    }
    
    // 查询设备是否支持对应的DRM解决方案名称及媒体类型
    bool checkDrmSupport(const char* name, const char* mimeType) {
        bool isSupported = OH_MediaKeySystem_IsSupported2(name, mimeType);
        if (!isSupported) {
            printf("DRM scheme '%s' with mimeType '%s' is not supported\n", name, mimeType);
            return false;
        }
        return true;
    }
    
    // 创建MediaKeySession实例（最大支持64个实例），需根据设备支持的内容保护级别选择合适参数
    int createMediaKeySession() {
        DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
        
        Drm_ErrCode ret = OH_MediaKeySystem_CreateMediaKeySession(mediaKeySystem, &contentProtectionLevel, &mediaKeySession);
        if (ret != DRM_ERR_OK || mediaKeySession == nullptr) {
            printf("Error: OH_MediaKeySystem_CreateMediaKeySession failed, error code: %d\n", ret);
            if (ret == DRM_ERR_MAX_SESSION_NUM_REACHED) {
                printf("Hint: MediaKeySession instance limit (64) reached. Release unused instances.\n");
            }
            return ret;
        }
        
        printf("MediaKeySession created successfully with protection level: %d\n", contentProtectionLevel);
        return DRM_ERR_OK;
    }
    
    // 设置MediaKeySession事件回调，监听密钥过期、密钥变更等事件
    int setupSessionCallback() {
        static Drm_ErrCode eventCallback(MediaKeySession* session, DRM_EventType eventType, 
                                          uint8_t* info, int32_t infoLen, char* extra) {
            printf("Session event received: type=%d\n", eventType);
            if (eventType == EVENT_KEY_REQUIRED) {
                printf("Key required event - need to request new media key\n");
            } else if (eventType == EVENT_KEY_EXPIRED) {
                printf("Key expired event - need to renew media key\n");
            }
            return DRM_ERR_OK;
        }
        
        static Drm_ErrCode keyChangeCallback(MediaKeySession* session, DRM_KeysInfo* keysInfo, bool hasNewGoodKeys) {
            printf("Key change event: hasNewGoodKeys=%s\n", hasNewGoodKeys ? "true" : "false");
            return DRM_ERR_OK;
        }
        
        OH_MediaKeySession_Callback callback = {eventCallback, keyChangeCallback};
        Drm_ErrCode ret = OH_MediaKeySession_SetCallback(mediaKeySession, &callback);
        if (ret != DRM_ERR_OK) {
            printf("Warning: Failed to set session callback, error code: %d\n", ret);
        }
        
        return ret;
    }
    
    int generateAndProcessMediaKeyRequest(const unsigned char* psshData, int32_t psshDataLen, 
                                           const char* mimeType, DRM_MediaKeyType keyType) {
        DRM_MediaKeyRequest mediaKeyRequest;
        DRM_MediaKeyRequestInfo info;
        
        memset(&info, 0, sizeof(DRM_MediaKeyRequestInfo));
        info.initDataLen = psshDataLen;
        info.type = keyType;
        
        if (strlen(mimeType) >= MAX_MIMETYPE_LEN) {
            printf("Error: mimeType too long\n");
            return DRM_ERR_INVALID_VAL;
        }
        memcpy(info.mimeType, mimeType, strlen(mimeType) + 1);
        
        if (info.initDataLen > MAX_INIT_DATA_LEN) {
            printf("Error: initData too long\n");
            return DRM_ERR_INVALID_VAL;
        }
        memcpy(info.initData, psshData, info.initDataLen);
        
        info.optionsCount = 0;
        
        // 生成媒体密钥请求
        Drm_ErrCode ret = OH_MediaKeySession_GenerateMediaKeyRequest(mediaKeySession, &info, &mediaKeyRequest);
        if (ret != DRM_ERR_OK) {
            printf("Error: OH_MediaKeySession_GenerateMediaKeyRequest failed, error code: %d\n", ret);
            return ret;
        }
        
        printf("Media key request generated successfully\n");
        printf("Request type: %d, Data length: %d, Default URL: %s\n", 
               mediaKeyRequest.type, mediaKeyRequest.dataLen, mediaKeyRequest.defaultUrl);
        
        unsigned char mediaKeyResponse[MAX_DRM_MEDIA_KEY_RESPONSE_BUF_SIZE] = {0};
        int32_t mediaKeyResponseLen = 0;
        
        printf("Note: Application should send mediaKeyRequest.data to DRM server and get response\n");
        printf("Simulating response processing for demonstration...\n");
        
        unsigned char mediaKeyId[128] = {0};
        int32_t mediaKeyIdLen = 128;
        
        // 处理媒体密钥请求响应（应用层通过网络请求DRM服务获取响应后调用）
        ret = OH_MediaKeySession_ProcessMediaKeyResponse(mediaKeySession, mediaKeyResponse, 
                                                          mediaKeyResponseLen, mediaKeyId, &mediaKeyIdLen);
        if (ret != DRM_ERR_OK) {
            printf("Warning: Process media key response returned error: %d (expected for simulation)\n", ret);
        } else {
            printf("Media key response processed successfully\n");
            if (keyType == MEDIA_KEY_TYPE_OFFLINE && mediaKeyIdLen > 0) {
                printf("Offline media key ID obtained, length: %d\n", mediaKeyIdLen);
            }
        }
        
        return DRM_ERR_OK;
    }
};

static Drm_ErrCode systemCallback(MediaKeySystem* system, DRM_EventType eventType, 
                                   uint8_t* info, int32_t infoLen, char* extra) {
    printf("System event received: type=%d\n", eventType);
    if (eventType == EVENT_PROVISION_REQUIRED) {
        printf("Provision required - need to request DRM certificate\n");
    }
    return DRM_ERR_OK;
}

int main() {
    printf("=== DRM AVCodec Playback Example ===\n\n");
    
    const char* drmSchemeName = "com.wiseplay.drm";
    const char* mimeType = "video/mp4";
    
    unsigned char mockPsshData[64] = {0};
    int32_t mockPsshDataLen = 64;
    
    DrmAvCodecPlayer player;
    
    printf("Step 1: Initialize DRM player...\n");
    int ret = player.initialize(drmSchemeName, mockPsshData, mockPsshDataLen, mimeType, MEDIA_KEY_TYPE_ONLINE);
    if (ret != DRM_ERR_OK) {
        printf("Initialization failed with error: %d\n", ret);
        return -1;
    }
    printf("Initialization successful!\n\n");
    
    printf("Step 2: Check secure decoder requirement...\n");
    bool needSecureDecoder = player.checkRequireSecureDecoder("video/avc");
    printf("Need secure decoder for H.264: %s\n\n", needSecureDecoder ? "Yes" : "No");
    
    printf("Step 3: Check media key status...\n");
    ret = player.checkMediaKeyStatus();
    printf("Media key status check: %s\n\n", ret == DRM_ERR_OK ? "Success" : "Failed");
    
    printf("Step 4: Get content protection level...\n");
    DRM_ContentProtectionLevel protectionLevel;
    ret = player.getContentProtectionLevel(protectionLevel);
    if (ret == DRM_ERR_OK) {
        printf("Content protection level: %d\n\n", protectionLevel);
    }
    
    printf("Step 5: Cleanup resources...\n");
    player.releaseResources();
    printf("Resources released successfully!\n\n");
    
    printf("=== Example completed ===\n");
    return 0;
}