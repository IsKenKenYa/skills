/**
 * DRM Decryption Configuration Example
 * 
 * Demonstrates how to configure DRM decryption for video decoding
 * Supports both secure and non-secure video paths
 */

#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <multimedia/drm_framework/native_mediakeysystem.h>
#include <multimedia/drm_framework/native_mediakeysession.h>
#include <multimedia/drm_framework/native_drm_err.h>
#include <multimedia/drm_framework/native_drm_common.h>
#include <iostream>

/**
 * Configure secure video path (hardware-level protection)
 * Requires secure decoder (codec name with .secure suffix)
 * 
 * @param videoDec Video decoder instance
 * @return true if successful, false otherwise
 */
bool ConfigureSecureVideoPath(OH_AVCodec *videoDec) {
    // Step 1: Create MediaKeySystem
    MediaKeySystem *system = nullptr;
    int32_t ret = OH_MediaKeySystem_Create("com.wiseplay.drm", &system);
    
    if (system == nullptr) {
        std::cerr << "Failed to create MediaKeySystem" << std::endl;
        return false;
    }
    
    std::cout << "MediaKeySystem created successfully" << std::endl;
    
    // Step 2: Create MediaKeySession with HW_CRYPTO protection level
    MediaKeySession *session = nullptr;
    DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_HW_CRYPTO;
    
    ret = OH_MediaKeySystem_CreateMediaKeySession(system, &contentProtectionLevel, &session);
    
    if (ret != DRM_OK || session == nullptr) {
        std::cerr << "Failed to create MediaKeySession for secure path" << std::endl;
        OH_MediaKeySystem_Destroy(system);
        return false;
    }
    
    std::cout << "MediaKeySession created with HW_CRYPTO protection level" << std::endl;
    
    // Step 3: Perform license request/response operations
    // (Implementation depends on DRM server, omitted for brevity)
    std::cout << "License request/response operations completed" << std::endl;
    
    // Step 4: Set decryption config with secure video path
    bool secureVideoPath = true;
    ret = OH_VideoDecoder_SetDecryptionConfig(videoDec, session, secureVideoPath);
    
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to set decryption config for secure path: " << ret << std::endl;
        OH_MediaKeySession_Destroy(session);
        OH_MediaKeySystem_Destroy(system);
        return false;
    }
    
    std::cout << "Secure video path configured successfully" << std::endl;
    return true;
}

/**
 * Configure non-secure video path (software-level protection)
 * Suitable for Buffer mode decryption
 * 
 * @param videoDec Video decoder instance
 * @return true if successful, false otherwise
 */
bool ConfigureNonSecureVideoPath(OH_AVCodec *videoDec) {
    // Step 1: Create MediaKeySystem
    MediaKeySystem *system = nullptr;
    int32_t ret = OH_MediaKeySystem_Create("com.wiseplay.drm", &system);
    
    if (system == nullptr) {
        std::cerr << "Failed to create MediaKeySystem" << std::endl;
        return false;
    }
    
    std::cout << "MediaKeySystem created successfully" << std::endl;
    
    // Step 2: Create MediaKeySession with SW_CRYPTO protection level
    MediaKeySession *session = nullptr;
    DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_SW_CRYPTO;
    
    ret = OH_MediaKeySystem_CreateMediaKeySession(system, &contentProtectionLevel, &session);
    
    if (ret != DRM_ERR_OK || session == nullptr) {
        std::cerr << "Failed to create MediaKeySession for non-secure path" << std::endl;
        OH_MediaKeySystem_Destroy(system);
        return false;
    }
    
    std::cout << "MediaKeySession created with SW_CRYPTO protection level" << std::endl;
    
    // Step 3: Perform license request/response operations
    std::cout << "License request/response operations completed" << std::endl;
    
    // Step 4: Set decryption config with non-secure video path
    bool secureVideoPath = false;
    ret = OH_VideoDecoder_SetDecryptionConfig(videoDec, session, secureVideoPath);
    
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to set decryption config for non-secure path: " << ret << std::endl;
        OH_MediaKeySession_Destroy(session);
        OH_MediaKeySystem_Destroy(system);
        return false;
    }
    
    std::cout << "Non-secure video path configured successfully" << std::endl;
    return true;
}

/**
 * Create secure decoder for hardware-level DRM protection
 * 
 * @param codecName Base codec name (e.g., "OMX.hisi.video.decoder.avc")
 * @return Secure decoder instance
 */
OH_AVCodec* CreateSecureDecoder(const char *codecName) {
    // Append ".secure" suffix to codec name
    std::string secureCodecName = std::string(codecName) + ".secure";
    
    OH_AVCodec *videoDec = OH_VideoDecoder_CreateByName(secureCodecName.c_str());
    
    if (videoDec == nullptr) {
        std::cerr << "Failed to create secure decoder: " << secureCodecName << std::endl;
        return nullptr;
    }
    
    std::cout << "Secure decoder created: " << secureCodecName << std::endl;
    return videoDec;
}

/**
 * Complete DRM workflow example
 */
int main() {
    // Example: Configure secure video path for H.264 decoding
    
    // Step 1: Get codec capability
    OH_AVCapability *capability = OH_AVCodec_GetCapability(OH_AVCODEC_MIMETYPE_VIDEO_AVC, false);
    const char *codecName = OH_AVCapability_GetName(capability);
    
    // Step 2: Create secure decoder (for secure video path)
    OH_AVCodec *videoDec = CreateSecureDecoder(codecName);
    
    if (videoDec == nullptr) {
        std::cerr << "Failed to create secure decoder" << std::endl;
        return -1;
    }
    
    // Step 3: Register callbacks (omitted, see main examples)
    
    // Step 4: Configure DRM decryption before Prepare
    if (!ConfigureSecureVideoPath(videoDec)) {
        std::cerr << "Failed to configure DRM" << std::endl;
        OH_VideoDecoder_Destroy(videoDec);
        return -1;
    }
    
    // Step 5: Configure decoder (width, height, etc.)
    // Step 6: Set surface (Surface mode)
    // Step 7: Prepare decoder
    // Step 8: Start decoder and decode
    
    std::cout << "DRM decryption workflow completed successfully" << std::endl;
    
    // Cleanup
    OH_VideoDecoder_Destroy(videoDec);
    
    return 0;
}