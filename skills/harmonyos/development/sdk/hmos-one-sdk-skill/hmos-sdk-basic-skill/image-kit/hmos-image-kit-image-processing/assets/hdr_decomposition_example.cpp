/**
 * @file hdr_decomposition_example.cpp
 * @brief HDR单层图片转换为双层HDR图片的完整示例代码（C++）
 * 
 * 本示例演示如何使用HarmonyOS ImageProcessing C API将单层HDR图片
 * 分解为SDR基础图和Gainmap增益图的双层结构。
 * 
 * 编译要求：
 * - HarmonyOS API 13及以上
 * - 需链接libimage_processing.so、libpixelmap.so、libnative_color_space_manager.so
 */

#include <hilog/log.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>
#include <native_color_space_manager/native_color_space_manager.h>
#include <napi/native_api.h>

#define LOG_TAG "HDRDecomposition"
#define LOG_DOMAIN 0xFF00

/**
 * @brief 处理napi返回值
 */
napi_value GetJsResult(napi_env env, int result) {
    napi_value resultNapi = nullptr;
    napi_create_int32(env, result, &resultNapi);
    return resultNapi;
}

/**
 * @brief HDR单层转双层分解完整示例
 * 
 * @param env napi环境
 * @param info napi回调信息
 * @return napi_value 返回处理结果
 */
napi_value HDRSingleToDualDecomposition(napi_env env, napi_callback_info info) {
    OH_LOG_INFO(LOG_APP, "HDRSingleToDualDecomposition start");
    
    // 获取参数：输入HDR PixelMap、输出SDR PixelMap、输出Gainmap PixelMap
    napi_value argValue[3] = {nullptr};
    size_t argCount = 3;
    if (napi_get_cb_info(env, info, &argCount, argValue, nullptr, nullptr) != napi_ok || 
        argCount < 3 || argValue[0] == nullptr || argValue[1] == nullptr || argValue[2] == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Invalid parameters");
        return GetJsResult(env, IMAGE_PROCESSING_ERROR_INVALID_PARAMETER);
    }
    
    // 转换ArkTS PixelMap为Native PixelMap
    OH_PixelmapNative* hdrPixelmap = nullptr;
    OH_PixelmapNative* sdrPixelmap = nullptr;
    OH_PixelmapNative* gainmapPixelmap = nullptr;
    
    Image_ErrorCode err = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, argValue[0], &hdrPixelmap);
    if (err != IMAGE_SUCCESS || hdrPixelmap == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Convert HDR PixelMap failed: %{public}d", err);
        return GetJsResult(env, IMAGE_PROCESSING_ERROR_INVALID_PARAMETER);
    }
    
    err = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, argValue[1], &sdrPixelmap);
    if (err != IMAGE_SUCCESS || sdrPixelmap == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Convert SDR PixelMap failed: %{public}d", err);
        if (hdrPixelmap) OH_PixelmapNative_Release(hdrPixelmap);
        return GetJsResult(env, IMAGE_PROCESSING_ERROR_INVALID_PARAMETER);
    }
    
    err = OH_PixelmapNative_ConvertPixelmapNativeFromNapi(env, argValue[2], &gainmapPixelmap);
    if (err != IMAGE_SUCCESS || gainmapPixelmap == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Convert Gainmap PixelMap failed: %{public}d", err);
        if (hdrPixelmap) OH_PixelmapNative_Release(hdrPixelmap);
        if (sdrPixelmap) OH_PixelmapNative_Release(sdrPixelmap);
        return GetJsResult(env, IMAGE_PROCESSING_ERROR_INVALID_PARAMETER);
    }
    
    OH_LOG_INFO(LOG_APP, "PixelMap conversion completed");
    
    // 步骤1：初始化环境（可选，建议在应用启动时调用）
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_InitializeEnvironment();
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_WARN(LOG_APP, "Environment initialization failed: %{public}d, will continue without it", ret);
        // 可以继续处理，只是首次创建实例可能耗时更长
    } else {
        OH_LOG_INFO(LOG_APP, "Environment initialized successfully");
    }
    
    // 步骤2：查询能力支持（建议）
    ImageProcessing_ColorSpaceInfo srcInfo;
    srcInfo.colorSpace = BT2020_HLG;
    srcInfo.metadataType = HDR_METADATA_TYPE_ALTERNATE;
    srcInfo.pixelFormat = PIXEL_FORMAT_RGBA_1010102;
    
    ImageProcessing_ColorSpaceInfo dstInfo;
    dstInfo.colorSpace = DISPLAY_P3;
    dstInfo.metadataType = HDR_METADATA_TYPE_BASE;
    dstInfo.pixelFormat = PIXEL_FORMAT_RGBA_8888;
    
    ImageProcessing_ColorSpaceInfo dstGainInfo;
    dstGainInfo.colorSpace = DISPLAY_P3;
    dstGainInfo.metadataType = HDR_METADATA_TYPE_GAINMAP;
    dstGainInfo.pixelFormat = PIXEL_FORMAT_RGBA_8888;
    
    bool isSupported = OH_ImageProcessing_IsDecompositionSupported(&srcInfo, &dstInfo, &dstGainInfo);
    if (!isSupported) {
        OH_LOG_ERROR(LOG_APP, "Decomposition not supported for this color space combination");
        OH_PixelmapNative_Release(hdrPixelmap);
        OH_PixelmapNative_Release(sdrPixelmap);
        OH_PixelmapNative_Release(gainmapPixelmap);
        OH_ImageProcessing_DeinitializeEnvironment();
        return GetJsResult(env, IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING);
    }
    OH_LOG_INFO(LOG_APP, "Decomposition capability check passed");
    
    // 步骤3：创建ImageProcessing实例
    OH_ImageProcessing* instance = nullptr;
    ret = OH_ImageProcessing_Create(&instance, IMAGE_PROCESSING_TYPE_DECOMPOSITION);
    if (ret != IMAGE_PROCESSING_SUCCESS || instance == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Create instance failed: %{public}d", ret);
        OH_PixelmapNative_Release(hdrPixelmap);
        OH_PixelmapNative_Release(sdrPixelmap);
        OH_PixelmapNative_Release(gainmapPixelmap);
        OH_ImageProcessing_DeinitializeEnvironment();
        return GetJsResult(env, ret);
    }
    OH_LOG_INFO(LOG_APP, "ImageProcessing instance created");
    
    // 步骤4：执行分解算法（10bit HDR → 8bit SDR + Gainmap；PixelMap须为DMA内存）
    ret = OH_ImageProcessing_Decompose(instance, hdrPixelmap, sdrPixelmap, gainmapPixelmap);
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Decompose failed: %{public}d", ret);
        OH_ImageProcessing_Destroy(instance);
        OH_PixelmapNative_Release(hdrPixelmap);
        OH_PixelmapNative_Release(sdrPixelmap);
        OH_PixelmapNative_Release(gainmapPixelmap);
        OH_ImageProcessing_DeinitializeEnvironment();
        return GetJsResult(env, ret);
    }
    OH_LOG_INFO(LOG_APP, "HDR decomposition completed successfully");
    
    // 步骤5：销毁实例
    ret = OH_ImageProcessing_Destroy(instance);
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_WARN(LOG_APP, "Destroy instance failed: %{public}d", ret);
    }
    instance = nullptr;
    OH_LOG_INFO(LOG_APP, "ImageProcessing instance destroyed");
    
    // 步骤6：反初始化环境（可选）
    ret = OH_ImageProcessing_DeinitializeEnvironment();
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_WARN(LOG_APP, "Deinitialize environment failed: %{public}d", ret);
    }
    
    // 释放PixelMap对象
    // 注意：这里不释放PixelMap，因为它们是从ArkTS侧传入的，
    // 需要在ArkTS侧由用户决定何时释放
    // OH_PixelmapNative_Release(hdrPixelmap);
    // OH_PixelmapNative_Release(sdrPixelmap);
    // OH_PixelmapNative_Release(gainmapPixelmap);
    
    OH_LOG_INFO(LOG_APP, "HDRSingleToDualDecomposition completed");
    return GetJsResult(env, IMAGE_PROCESSING_SUCCESS);
}

/**
 * @brief 创建空的PixelMap示例（用于准备输出SDR和Gainmap）
 * 
 * @param env napi环境
 * @param info napi回调信息（参数：width, height）
 * @return napi_value 返回创建的PixelMap
 */
napi_value CreateEmptyPixelMap(napi_env env, napi_callback_info info) {
    napi_value argValue[2] = {nullptr};
    size_t argCount = 2;
    if (napi_get_cb_info(env, info, &argCount, argValue, nullptr, nullptr) != napi_ok || 
        argCount < 2 || argValue[0] == nullptr || argValue[1] == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Invalid parameters for CreateEmptyPixelMap");
        return nullptr;
    }
    
    int32_t width = 0;
    int32_t height = 0;
    napi_get_value_int32(env, argValue[0], &height);
    napi_get_value_int32(env, argValue[1], &width);
    
    OH_LOG_INFO(LOG_APP, "CreateEmptyPixelMap: width=%{public}d, height=%{public}d", width, height);
    
    // 创建初始化选项
    OH_Pixelmap_InitializationOptions* options = nullptr;
    Image_ErrorCode err = OH_PixelmapInitializationOptions_Create(&options);
    if (err != IMAGE_SUCCESS || options == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Create options failed: %{public}d", err);
        return nullptr;
    }
    
    // 设置参数
    OH_PixelmapInitializationOptions_SetWidth(options, width);
    OH_PixelmapInitializationOptions_SetHeight(options, height);
    OH_PixelmapInitializationOptions_SetPixelFormat(options, PIXEL_FORMAT_RGBA_8888);
    OH_PixelmapInitializationOptions_SetAlphaType(options, PIXELMAP_ALPHA_TYPE_OPAQUE);
    
    // 使用DMA内存创建空的PixelMap
    OH_PixelmapNative* pixelmap = nullptr;
    err = OH_PixelmapNative_CreateEmptyPixelmapUsingAllocator(
        options,
        IMAGE_ALLOCATOR_TYPE_DMA,
        &pixelmap
    );
    
    OH_PixelmapInitializationOptions_Release(options);
    
    if (err != IMAGE_SUCCESS || pixelmap == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Create empty PixelMap failed: %{public}d", err);
        return nullptr;
    }
    
    OH_LOG_INFO(LOG_APP, "Empty PixelMap created successfully");
    
    // 设置色彩空间和元数据
    OH_NativeColorSpaceManager* colorSpace = OH_NativeColorSpaceManager_CreateFromName(DISPLAY_P3);
    if (colorSpace) {
        OH_PixelmapNative_SetColorSpaceNative(pixelmap, colorSpace);
        OH_NativeColorSpaceManager_Destroy(colorSpace);
    }
    
    // 转换为napi对象返回
    napi_value pixelmapNapi = nullptr;
    err = OH_PixelmapNative_ConvertPixelmapNativeToNapi(env, pixelmap, &pixelmapNapi);
    
    // 释放Native对象（已转换为napi对象，由ArkTS管理生命周期）
    OH_PixelmapNative_Release(pixelmap);
    
    return pixelmapNapi;
}

/**
 * @brief 查询分解能力是否支持
 * 
 * @param env napi环境
 * @param info napi回调信息
 * @return napi_value 返回是否支持（boolean）
 */
napi_value IsDecompositionSupported(napi_env env, napi_callback_info info) {
    // 设置查询参数
    ImageProcessing_ColorSpaceInfo srcInfo;
    srcInfo.colorSpace = BT2020_HLG;
    srcInfo.metadataType = HDR_METADATA_TYPE_ALTERNATE;
    srcInfo.pixelFormat = PIXEL_FORMAT_RGBA_1010102;
    
    ImageProcessing_ColorSpaceInfo dstInfo;
    dstInfo.colorSpace = DISPLAY_P3;
    dstInfo.metadataType = HDR_METADATA_TYPE_BASE;
    dstInfo.pixelFormat = PIXEL_FORMAT_RGBA_8888;
    
    ImageProcessing_ColorSpaceInfo dstGainInfo;
    dstGainInfo.colorSpace = DISPLAY_P3;
    dstGainInfo.metadataType = HDR_METADATA_TYPE_GAINMAP;
    dstGainInfo.pixelFormat = PIXEL_FORMAT_RGBA_8888;
    
    bool isSupported = OH_ImageProcessing_IsDecompositionSupported(&srcInfo, &dstInfo, &dstGainInfo);
    
    napi_value result = nullptr;
    napi_get_boolean(env, isSupported, &result);
    return result;
}

/**
 * @brief NAPI模块注册
 */
EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"hdrSingleToDualDecomposition", nullptr, HDRSingleToDualDecomposition, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"createEmptyPixelMap", nullptr, CreateEmptyPixelMap, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"isDecompositionSupported", nullptr, IsDecompositionSupported, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module nativeModule = {
    .nm_version = 1,
    .nm_flags = NAPI_VERSION_1,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "HDRDecomposition",
    .nm_priv = ((void*)0),
    .reserved = { 0 },
};

extern __attribute__((visibility("default"))) void* NAPI_HDRDecomposition_Get(void) {
    return (void*)&nativeModule;
}