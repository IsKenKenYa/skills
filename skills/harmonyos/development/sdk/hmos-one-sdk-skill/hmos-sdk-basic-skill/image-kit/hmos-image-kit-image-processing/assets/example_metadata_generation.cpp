#include <multimedia/image_framework/image_mdk_common.h>
#include <multimedia/image_framework/image_pixel_map_mdk.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>
#include <native_color_space_manager/native_color_space_manager.h>
#include <napi/native_api.h>
#include <stdio.h>
#include <string>

static bool g_envInitialized = false;

static ImageProcessing_ErrorCode InitializeEnvironmentOnce() {
    if (!g_envInitialized) {
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_InitializeEnvironment();
        if (ret == IMAGE_PROCESSING_SUCCESS) {
            g_envInitialized = true;
            printf("Environment initialized successfully\n");
        } else {
            printf("Environment initialization failed: %d, continuing...\n", ret);
        }
        return ret;
    }
    return IMAGE_PROCESSING_SUCCESS;
}

static ImageProcessing_ErrorCode QueryMetadataGenerationCapability(
    ColorSpaceName colorSpace,
    OH_Pixelmap_HdrMetadataType metadataType,
    PIXEL_FORMAT pixelFormat) {
    
    ImageProcessing_ColorSpaceInfo srcInfo;
    srcInfo.colorSpace = colorSpace;
    srcInfo.metadataType = metadataType;
    srcInfo.pixelFormat = pixelFormat;
    
    bool isSupported = OH_ImageProcessing_IsMetadataGenerationSupported(&srcInfo);
    if (!isSupported) {
        printf("Metadata generation not supported:\n");
        printf("  ColorSpace: %d\n", colorSpace);
        printf("  MetadataType: %d\n", metadataType);
        printf("  PixelFormat: %d\n", pixelFormat);
        return IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING;
    }
    
    printf("Metadata generation capability supported\n");
    return IMAGE_PROCESSING_SUCCESS;
}

static napi_value GenerateMetadata(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value args[1];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 1) {
        napi_throw_error(env, "INVALID_PARAM", "Requires one PixelMap argument");
        return nullptr;
    }
    
    napi_value pixelmapNapi = args[0];
    napi_valuetype valueType;
    napi_typeof(env, pixelmapNapi, &valueType);
    
    if (valueType != napi_object) {
        napi_throw_error(env, "INVALID_TYPE", "Argument must be a PixelMap object");
        return nullptr;
    }
    
    InitializeEnvironmentOnce();
    
    OH_PixelmapNative* hdrPixelmap = nullptr;
    Image_ErrorCode imgErr = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(
        env, pixelmapNapi, &hdrPixelmap);
    
    if (imgErr != IMAGE_SUCCESS || hdrPixelmap == nullptr) {
        napi_throw_error(env, "CONVERT_FAILED", "Failed to convert PixelMap from NAPI");
        return nullptr;
    }
    
    OH_Pixelmap_ImageInfo* imageInfo = nullptr;
    imgErr = OH_PixelmapImageInfo_Create(&imageInfo);
    if (imgErr != IMAGE_SUCCESS) {
        OH_PixelmapNative_Destroy(&hdrPixelmap);
        napi_throw_error(env, "INFO_CREATE_FAILED", "Failed to create image info");
        return nullptr;
    }
    
    imgErr = OH_PixelmapNative_GetImageInfo(hdrPixelmap, imageInfo);
    if (imgErr != IMAGE_SUCCESS) {
        OH_PixelmapImageInfo_Release(imageInfo);
        OH_PixelmapNative_Destroy(&hdrPixelmap);
        napi_throw_error(env, "GET_INFO_FAILED", "Failed to get image info");
        return nullptr;
    }
    
    uint32_t width = 0, height = 0;
    int32_t pixelFormat = 0;
    bool isHdr = false;
    
    OH_PixelmapImageInfo_GetWidth(imageInfo, &width);
    OH_PixelmapImageInfo_GetHeight(imageInfo, &height);
    OH_PixelmapImageInfo_GetPixelFormat(imageInfo, &pixelFormat);
    OH_PixelmapImageInfo_GetDynamicRange(imageInfo, &isHdr);
    
    printf("Image info: width=%u, height=%u, format=%d, isHdr=%d\n",
           width, height, pixelFormat, isHdr);
    
    OH_PixelmapImageInfo_Release(imageInfo);
    
    if (width < 32 || width > 8880 || height < 32 || height > 8880) {
        OH_PixelmapNative_Destroy(&hdrPixelmap);
        napi_throw_error(env, "RESOLUTION_ERROR", 
            "Resolution must be between 32x32 and 8880x8880");
        return nullptr;
    }
    
    OH_NativeColorSpaceManager* colorSpaceNative = nullptr;
    imgErr = OH_PixelmapNative_GetColorSpaceNative(hdrPixelmap, &colorSpaceNative);
    if (imgErr != IMAGE_SUCCESS || colorSpaceNative == nullptr) {
        OH_PixelmapNative_Destroy(&hdrPixelmap);
        napi_throw_error(env, "COLORSPACE_ERROR", "Failed to get color space");
        return nullptr;
    }
    
    int colorSpaceName = OH_NativeColorSpaceManager_GetColorSpaceName(colorSpaceNative);
    OH_NativeColorSpaceManager_Destroy(colorSpaceNative);
    
    printf("ColorSpace name: %d\n", colorSpaceName);
    
    // 创建实例（动态元数据生成：仅HDR(BT2020)、需10bit格式、PixelMap须为DMA内存）
    OH_ImageProcessing* instance = nullptr;
    ImageProcessing_ErrorCode procErr = OH_ImageProcessing_Create(
        &instance, IMAGE_PROCESSING_TYPE_METADATA_GENERATION);
    
    if (procErr != IMAGE_PROCESSING_SUCCESS) {
        OH_PixelmapNative_Destroy(&hdrPixelmap);
        napi_throw_error(env, "CREATE_FAILED", "Failed to create ImageProcessing instance");
        return nullptr;
    }
    
    // 生成HDR动态元数据（分辨率须在32*32~8880*8880范围内）
    procErr = OH_ImageProcessing_GenerateMetadata(instance, hdrPixelmap);
    
    napi_value result;
    napi_create_object(env, &result);
    
    napi_value statusValue;
    if (procErr == IMAGE_PROCESSING_SUCCESS) {
        napi_create_string_latin1(env, "success", NAPI_AUTO_LENGTH, &statusValue);
        printf("Metadata generation completed successfully\n");
    } else {
        napi_create_string_latin1(env, "failed", NAPI_AUTO_LENGTH, &statusValue);
        printf("Metadata generation failed: %d\n", procErr);
        
        napi_value errorCodeValue;
        napi_create_int32(env, procErr, &errorCodeValue);
        napi_set_named_property(env, result, "errorCode", errorCodeValue);
    }
    napi_set_named_property(env, result, "status", statusValue);
    
    napi_value widthValue, heightValue;
    napi_create_uint32(env, width, &widthValue);
    napi_create_uint32(env, height, &heightValue);
    napi_set_named_property(env, result, "width", widthValue);
    napi_set_named_property(env, result, "height", heightValue);
    
    ImageProcessing_ErrorCode destroyErr = OH_ImageProcessing_Destroy(instance);
    if (destroyErr != IMAGE_PROCESSING_SUCCESS) {
        printf("Warning: Failed to destroy instance: %d\n", destroyErr);
    }
    instance = nullptr;
    
    OH_PixelmapNative_Destroy(&hdrPixelmap);
    hdrPixelmap = nullptr;
    
    return result;
}

static napi_value DeinitializeEnvironment(napi_env env, napi_callback_info info) {
    if (g_envInitialized) {
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_DeinitializeEnvironment();
        if (ret == IMAGE_PROCESSING_SUCCESS) {
            g_envInitialized = false;
            printf("Environment deinitialized successfully\n");
        } else {
            printf("Environment deinitialization failed: %d\n", ret);
        }
        
        napi_value result;
        napi_create_int32(env, ret, &result);
        return result;
    }
    
    napi_value result;
    napi_create_int32(env, IMAGE_PROCESSING_SUCCESS, &result);
    return result;
}

static napi_value IsMetadataGenerationSupported(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value args[3];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 3) {
        napi_throw_error(env, "INVALID_PARAM", 
            "Requires colorSpace, metadataType, pixelFormat arguments");
        return nullptr;
    }
    
    int32_t colorSpace, metadataType, pixelFormat;
    napi_get_value_int32(env, args[0], &colorSpace);
    napi_get_value_int32(env, args[1], &metadataType);
    napi_get_value_int32(env, args[2], &pixelFormat);
    
    ImageProcessing_ColorSpaceInfo srcInfo;
    srcInfo.colorSpace = static_cast<ColorSpaceName>(colorSpace);
    srcInfo.metadataType = static_cast<OH_Pixelmap_HdrMetadataType>(metadataType);
    srcInfo.pixelFormat = static_cast<PIXEL_FORMAT>(pixelFormat);
    
    bool isSupported = OH_ImageProcessing_IsMetadataGenerationSupported(&srcInfo);
    
    napi_value result;
    napi_get_boolean(env, isSupported, &result);
    return result;
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        { "generateMetadata", nullptr, GenerateMetadata, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "deinitializeEnvironment", nullptr, DeinitializeEnvironment, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "isMetadataGenerationSupported", nullptr, IsMetadataGenerationSupported, nullptr, nullptr, nullptr, napi_default, nullptr },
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
    .nm_modname = "entry",
    .nm_priv = ((void*)0),
    .reserved = { 0 },
};

extern "C" __attribute__((constructor)) void RegisterEntryModule(void) {
    napi_module_register(&demoModule);
}
