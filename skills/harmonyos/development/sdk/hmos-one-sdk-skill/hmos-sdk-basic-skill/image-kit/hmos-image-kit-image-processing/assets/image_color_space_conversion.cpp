#include <multimedia/image_framework/image_mdk_common.h>
#include <multimedia/image_framework/image_pixel_map_mdk.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>
#include <native_color_space_manager/native_color_space_manager.h>
#include <hilog/log.h>

#define LOG_TAG "ImageColorSpaceConversion"
#define LOG_DOMAIN 0xD002800

class ImageColorSpaceConverter {
public:
    ImageColorSpaceConverter() : instance(nullptr), isInitialized(false) {}
    
    ~ImageColorSpaceConverter() {
        cleanup();
    }
    
    bool initialize() {
        // 初始化环境（可选，进程首次使用时调用可减少后续Create耗时）
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_InitializeEnvironment();
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "InitializeEnvironment failed: %{public}d", ret);
            return false;
        }
        isInitialized = true;
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
            "InitializeEnvironment succeeded");
        return true;
    }
    
    bool checkColorSpaceConversionSupport(
        ColorSpaceName srcColorSpace,
        OH_Pixelmap_HdrMetadataType srcMetadataType,
        PIXEL_FORMAT srcPixelFormat,
        ColorSpaceName dstColorSpace,
        OH_Pixelmap_HdrMetadataType dstMetadataType,
        PIXEL_FORMAT dstPixelFormat
    ) {
        ImageProcessing_ColorSpaceInfo srcInfo;
        srcInfo.colorSpace = srcColorSpace;
        srcInfo.metadataType = srcMetadataType;
        srcInfo.pixelFormat = srcPixelFormat;
        
        ImageProcessing_ColorSpaceInfo dstInfo;
        dstInfo.colorSpace = dstColorSpace;
        dstInfo.metadataType = dstMetadataType;
        dstInfo.pixelFormat = dstPixelFormat;
        
        // 配置色彩空间信息并查询能力（不应跳过IsXxxSupported能力查询直接执行转换）
        bool isSupported = OH_ImageProcessing_IsColorSpaceConversionSupported(&srcInfo, &dstInfo);
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
            "Color space conversion supported: %{public}d", isSupported);
        return isSupported;
    }
    
    bool createInstance() {
        if (instance != nullptr) {
            OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, LOG_TAG, 
                "Instance already exists");
            return true;
        }
        
        // 创建实例（type决定子功能，此处为色彩空间转换）
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_Create(&instance, 
            IMAGE_PROCESSING_TYPE_COLOR_SPACE_CONVERSION);
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "Create instance failed: %{public}d", ret);
            return false;
        }
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
            "Create instance succeeded");
        return true;
    }
    
    bool convertColorSpace(
        napi_env env,
        napi_value srcPixelMapNapi,
        napi_value dstPixelMapNapi
    ) {
        if (instance == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "Instance is null, please create instance first");
            return false;
        }
        
        OH_PixelmapNative* srcImg = nullptr;
        OH_PixelmapNative* dstImg = nullptr;
        
        Image_ErrorCode ret1 = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(
            env, srcPixelMapNapi, &srcImg);
        if (ret1 != IMAGE_SUCCESS || srcImg == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "Convert source PixelMap failed: %{public}d", ret1);
            return false;
        }
        
        Image_ErrorCode ret2 = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(
            env, dstPixelMapNapi, &dstImg);
        if (ret2 != IMAGE_SUCCESS || dstImg == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "Convert destination PixelMap failed: %{public}d", ret2);
            if (srcImg) OH_PixelmapNative_Destroy(&srcImg);
            return false;
        }
        
        // 执行色彩空间转换（PixelMap须为DMA内存，分辨率须在32*32~8880*8880范围内）
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_ConvertColorSpace(
            instance, srcImg, dstImg);
        
        if (srcImg) OH_PixelmapNative_Destroy(&srcImg);
        if (dstImg) OH_PixelmapNative_Destroy(&dstImg);
        
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                "ConvertColorSpace failed: %{public}d", ret);
            handleError(ret);
            return false;
        }
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
            "ConvertColorSpace succeeded");
        return true;
    }
    
    void cleanup() {
        if (instance != nullptr) {
            ImageProcessing_ErrorCode ret = OH_ImageProcessing_Destroy(instance);
            if (ret != IMAGE_PROCESSING_SUCCESS) {
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Destroy instance failed: %{public}d", ret);
            }
            instance = nullptr;
            OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
                "Instance destroyed");
        }
        
        if (isInitialized) {
            ImageProcessing_ErrorCode ret = OH_ImageProcessing_DeinitializeEnvironment();
            if (ret != IMAGE_PROCESSING_SUCCESS) {
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "DeinitializeEnvironment failed: %{public}d", ret);
            }
            isInitialized = false;
            OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, 
                "Environment deinitialized");
        }
    }
    
private:
    OH_ImageProcessing* instance;
    bool isInitialized;
    
    void handleError(ImageProcessing_ErrorCode error) {
        switch (error) {
            case IMAGE_PROCESSING_ERROR_INVALID_PARAMETER:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Invalid parameter: image buffer is null");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_VALUE:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Invalid value: color space or pixel format not supported");
                break;
            case IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Unsupported processing: this conversion is not supported");
                break;
            case IMAGE_PROCESSING_ERROR_PROCESS_FAILED:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Process failed: timeout or GPU error");
                break;
            case IMAGE_PROCESSING_ERROR_NO_MEMORY:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "No memory: memory allocation failed");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_INSTANCE:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Invalid instance: instance is null or destroyed");
                break;
            default:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
                    "Unknown error: %{public}d", error);
                break;
        }
    }
};

napi_value ConvertColorSpace(napi_env env, napi_callback_info info) {
    napi_value result = nullptr;
    napi_get_undefined(env, &result);
    
    size_t argc = 2;
    napi_value args[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 2) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
            "Invalid argument count: %{public}zu", argc);
        return result;
    }
    
    ImageColorSpaceConverter converter;
    
    if (!converter.initialize()) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
            "Initialize failed");
        return result;
    }
    
    if (!converter.createInstance()) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
            "Create instance failed");
        converter.cleanup();
        return result;
    }
    
    if (!converter.convertColorSpace(env, args[0], args[1])) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, 
            "Convert color space failed");
        converter.cleanup();
        return result;
    }
    
    converter.cleanup();
    
    napi_value success = nullptr;
    napi_get_boolean(env, true, &success);
    return success;
}

napi_value CheckSupport(napi_env env, napi_callback_info info) {
    size_t argc = 6;
    napi_value args[6] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 6) {
        napi_value result = nullptr;
        napi_get_boolean(env, false, &result);
        return result;
    }
    
    int32_t srcColorSpace, srcMetadataType, srcPixelFormat;
    int32_t dstColorSpace, dstMetadataType, dstPixelFormat;
    
    napi_get_value_int32(env, args[0], &srcColorSpace);
    napi_get_value_int32(env, args[1], &srcMetadataType);
    napi_get_value_int32(env, args[2], &srcPixelFormat);
    napi_get_value_int32(env, args[3], &dstColorSpace);
    napi_get_value_int32(env, args[4], &dstMetadataType);
    napi_get_value_int32(env, args[5], &dstPixelFormat);
    
    ImageColorSpaceConverter converter;
    
    bool isSupported = converter.checkColorSpaceConversionSupport(
        (ColorSpaceName)srcColorSpace,
        (OH_Pixelmap_HdrMetadataType)srcMetadataType,
        (PIXEL_FORMAT)srcPixelFormat,
        (ColorSpaceName)dstColorSpace,
        (OH_Pixelmap_HdrMetadataType)dstMetadataType,
        (PIXEL_FORMAT)dstPixelFormat
    );
    
    napi_value result = nullptr;
    napi_get_boolean(env, isSupported, &result);
    return result;
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"convertColorSpace", nullptr, ConvertColorSpace, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"checkSupport", nullptr, CheckSupport, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = NAPI_MODULE_VERSION_1,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = ((void*)0),
    .reserved = {0},
};

extern napi_module* NAPI_GetNativedemoModule(void) {
    return &demoModule;
}