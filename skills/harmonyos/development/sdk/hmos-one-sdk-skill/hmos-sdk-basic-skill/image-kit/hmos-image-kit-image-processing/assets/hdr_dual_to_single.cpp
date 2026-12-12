/**
 * HDR双层转单层示例代码
 * 功能：将双层HDR图片（SDR基础图+Gainmap）转换为单层HDR图片
 * 
 * 编译依赖：
 * - libimage_processing.so
 * - libpixelmap.so
 * - libnative_color_space_manager.so
 * 
 * 环境要求：
 * - HarmonyOS API 13及以上
 * - 支持HDR处理的设备
 */

#include <multimedia/image_framework/image_mdk_common.h>
#include <multimedia/image_framework/image_pixel_map_mdk.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>
#include <native_color_space_manager/native_color_space_manager.h>
#include <hilog/log.h>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x3200
#define LOG_TAG "HDRDualToSingle"

/**
 * HDR双层转单层处理类
 */
class HDRDualToSingleProcessor {
public:
    HDRDualToSingleProcessor() : instance_(nullptr), initialized_(false) {}
    
    ~HDRDualToSingleProcessor() {
        cleanup();
    }
    
    /**
     * 初始化环境（可选，建议在进程启动时调用）
     * @return true表示成功，false表示失败
     */
    bool initializeEnvironment() {
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_InitializeEnvironment();
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "InitializeEnvironment failed: %{public}d", ret);
            return false;
        }
        
        initialized_ = true;
        OH_LOG_INFO(LOG_APP, "InitializeEnvironment success");
        return true;
    }
    
    /**
     * 反初始化环境（可选，如果调用了initializeEnvironment，则必须在进程退出时调用）
     */
    void deinitializeEnvironment() {
        if (!initialized_) {
            OH_LOG_WARN(LOG_APP, "Environment not initialized, skip deinitialize");
            return;
        }
        
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_DeinitializeEnvironment();
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DeinitializeEnvironment failed: %{public}d", ret);
            return;
        }
        
        initialized_ = false;
        OH_LOG_INFO(LOG_APP, "DeinitializeEnvironment success");
    }
    
    /**
     * 查询设备是否支持HDR双层转单层能力
     * @param srcColorSpace 输入色彩空间
     * @param dstColorSpace 输出色彩空间
     * @param srcPixelFormat 输入像素格式
     * @param dstPixelFormat 输出像素格式
     * @return true表示支持，false表示不支持
     */
    bool isCompositionSupported(
        ColorSpaceName srcColorSpace,
        ColorSpaceName dstColorSpace,
        PIXEL_FORMAT srcPixelFormat,
        PIXEL_FORMAT dstPixelFormat
    ) {
        // 配置输入基础图信息
        ImageProcessing_ColorSpaceInfo srcInfo;
        srcInfo.colorSpace = srcColorSpace;
        srcInfo.metadataType = HDR_METADATA_TYPE_BASE;
        srcInfo.pixelFormat = srcPixelFormat;
        
        // 配置输入Gainmap图信息
        ImageProcessing_ColorSpaceInfo srcGainInfo;
        srcGainInfo.colorSpace = srcColorSpace;
        srcGainInfo.metadataType = HDR_METADATA_TYPE_GAINMAP;
        srcGainInfo.pixelFormat = srcPixelFormat;
        
        // 配置输出HDR图信息
        ImageProcessing_ColorSpaceInfo dstInfo;
        dstInfo.colorSpace = dstColorSpace;
        dstInfo.metadataType = HDR_METADATA_TYPE_ALTERNATE;
        dstInfo.pixelFormat = dstPixelFormat;
        
        bool isSupported = OH_ImageProcessing_IsCompositionSupported(&srcInfo, &srcGainInfo, &dstInfo);
        
        OH_LOG_INFO(LOG_APP, "Composition supported: %{public}d", isSupported);
        return isSupported;
    }
    
    /**
     * 处理HDR双层转单层转换
     * @param env NAPI环境
     * @param sdrPixelMapNapi SDR基础图（ArkTS侧传入）
     * @param gainmapPixelMapNapi Gainmap图（ArkTS侧传入）
     * @param hdrPixelMapNapi HDR输出图（ArkTS侧传入）
     * @return 处理结果，IMAGE_PROCESSING_SUCCESS表示成功
     */
    ImageProcessing_ErrorCode processHDRDualToSingle(
        napi_env env,
        napi_value sdrPixelMapNapi,
        napi_value gainmapPixelMapNapi,
        napi_value hdrPixelMapNapi
    ) {
        // 步骤1：转换PixelMap对象（ArkTS到Native）
        OH_PixelmapNative* sdr = nullptr;
        OH_PixelmapNative* gainmap = nullptr;
        OH_PixelmapNative* hdr = nullptr;
        
        Image_ErrorCode imgRet = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, sdrPixelMapNapi, &sdr);
        if (imgRet != IMAGE_SUCCESS || sdr == nullptr) {
            OH_LOG_ERROR(LOG_APP, "Convert SDR PixelMap failed: %{public}d", imgRet);
            return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
        }
        
        imgRet = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, gainmapPixelMapNapi, &gainmap);
        if (imgRet != IMAGE_SUCCESS || gainmap == nullptr) {
            OH_LOG_ERROR(LOG_APP, "Convert Gainmap PixelMap failed: %{public}d", imgRet);
            if (sdr) OH_PixelmapNative_Destroy(&sdr);
            return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
        }
        
        imgRet = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, hdrPixelMapNapi, &hdr);
        if (imgRet != IMAGE_SUCCESS || hdr == nullptr) {
            OH_LOG_ERROR(LOG_APP, "Convert HDR PixelMap failed: %{public}d", imgRet);
            if (sdr) OH_PixelmapNative_Destroy(&sdr);
            if (gainmap) OH_PixelmapNative_Destroy(&gainmap);
            return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
        }
        
        OH_LOG_INFO(LOG_APP, "All PixelMaps converted successfully");
        
        // 步骤2：创建ImageProcessing实例
        ImageProcessing_ErrorCode ret = OH_ImageProcessing_Create(&instance_, IMAGE_PROCESSING_TYPE_COMPOSITION);
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "Create ImageProcessing instance failed: %{public}d", ret);
            cleanupPixelMaps(sdr, gainmap, hdr);
            return ret;
        }
        
        OH_LOG_INFO(LOG_APP, "ImageProcessing instance created");
        
        // 步骤3：执行HDR合成算法（8bit SDR + Gainmap → 10bit HDR；PixelMap须为DMA内存）
        ret = OH_ImageProcessing_Compose(instance_, sdr, gainmap, hdr);
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "Compose failed: %{public}d", ret);
            cleanup();
            cleanupPixelMaps(sdr, gainmap, hdr);
            return ret;
        }
        
        OH_LOG_INFO(LOG_APP, "HDR Compose success");
        
        // 步骤4：释放ImageProcessing实例
        cleanup();
        
        // 步骤5：清理PixelMap对象（从ArkTS转换来的不需要手动释放）
        // sdr, gainmap, hdr由ArkTS侧管理，不需要手动释放
        
        return IMAGE_PROCESSING_SUCCESS;
    }
    
    /**
     * 获取错误码描述
     * @param errorCode 错误码
     * @return 错误描述字符串
     */
    static const char* getErrorDescription(ImageProcessing_ErrorCode errorCode) {
        switch (errorCode) {
            case IMAGE_PROCESSING_SUCCESS:
                return "Success";
            case IMAGE_PROCESSING_ERROR_INVALID_PARAMETER:
                return "Invalid parameter";
            case IMAGE_PROCESSING_ERROR_UNKNOWN:
                return "Unknown error";
            case IMAGE_PROCESSING_ERROR_INITIALIZE_FAILED:
                return "Initialize failed";
            case IMAGE_PROCESSING_ERROR_CREATE_FAILED:
                return "Create instance failed";
            case IMAGE_PROCESSING_ERROR_PROCESS_FAILED:
                return "Process failed";
            case IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING:
                return "Unsupported processing";
            case IMAGE_PROCESSING_ERROR_OPERATION_NOT_PERMITTED:
                return "Operation not permitted";
            case IMAGE_PROCESSING_ERROR_NO_MEMORY:
                return "No memory";
            case IMAGE_PROCESSING_ERROR_INVALID_INSTANCE:
                return "Invalid instance";
            case IMAGE_PROCESSING_ERROR_INVALID_VALUE:
                return "Invalid value";
            default:
                return "Unknown error code";
        }
    }

private:
    OH_ImageProcessing* instance_;
    bool initialized_;
    
    /**
     * 清理资源
     */
    void cleanup() {
        if (instance_) {
            ImageProcessing_ErrorCode ret = OH_ImageProcessing_Destroy(instance_);
            if (ret != IMAGE_PROCESSING_SUCCESS) {
                OH_LOG_ERROR(LOG_APP, "Destroy instance failed: %{public}d", ret);
            } else {
                OH_LOG_INFO(LOG_APP, "Instance destroyed");
            }
            instance_ = nullptr;
        }
    }
    
    /**
     * 清理PixelMap对象
     */
    void cleanupPixelMaps(OH_PixelmapNative* sdr, OH_PixelmapNative* gainmap, OH_PixelmapNative* hdr) {
        if (sdr) {
            OH_PixelmapNative_Destroy(&sdr);
        }
        if (gainmap) {
            OH_PixelmapNative_Destroy(&gainmap);
        }
        if (hdr) {
            OH_PixelmapNative_Destroy(&hdr);
        }
    }
};

/**
 * NAPI接口：处理HDR双层转单层转换
 */
static napi_value HDRDualToSingle(napi_env env, napi_callback_info info) {
    // 获取参数
    size_t argc = 3;
    napi_value args[3] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 3) {
        OH_LOG_ERROR(LOG_APP, "Invalid argument count: %{public}zu", argc);
        napi_value undefined;
        napi_get_undefined(env, &undefined);
        return undefined;
    }
    
    // 创建处理器
    HDRDualToSingleProcessor processor;
    
    // 处理HDR转换
    ImageProcessing_ErrorCode ret = processor.processHDRDualToSingle(env, args[0], args[1], args[2]);
    
    // 返回结果
    napi_value result;
    napi_create_int32(env, ret, &result);
    
    return result;
}

/**
 * NAPI接口：查询设备支持能力
 */
static napi_value IsCompositionSupported(napi_env env, napi_callback_info info) {
    size_t argc = 4;
    napi_value args[4] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    if (argc < 4) {
        OH_LOG_ERROR(LOG_APP, "Invalid argument count: %{public}zu", argc);
        napi_value undefined;
        napi_get_undefined(env, &undefined);
        return undefined;
    }
    
    // 获取参数
    int32_t srcColorSpace, dstColorSpace, srcPixelFormat, dstPixelFormat;
    napi_get_value_int32(env, args[0], &srcColorSpace);
    napi_get_value_int32(env, args[1], &dstColorSpace);
    napi_get_value_int32(env, args[2], &srcPixelFormat);
    napi_get_value_int32(env, args[3], &dstPixelFormat);
    
    // 创建处理器
    HDRDualToSingleProcessor processor;
    
    // 查询能力
    bool isSupported = processor.isCompositionSupported(
        static_cast<ColorSpaceName>(srcColorSpace),
        static_cast<ColorSpaceName>(dstColorSpace),
        static_cast<PIXEL_FORMAT>(srcPixelFormat),
        static_cast<PIXEL_FORMAT>(dstPixelFormat)
    );
    
    // 返回结果
    napi_value result;
    napi_get_boolean(env, isSupported, &result);
    
    return result;
}

/**
 * NAPI模块导出
 */
extern "C" __attribute__((visibility("default"))) napi_value NapiModuleExport(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"hdrDualToSingle", nullptr, HDRDualToSingle, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"isCompositionSupported", nullptr, IsCompositionSupported, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    
    return exports;
}