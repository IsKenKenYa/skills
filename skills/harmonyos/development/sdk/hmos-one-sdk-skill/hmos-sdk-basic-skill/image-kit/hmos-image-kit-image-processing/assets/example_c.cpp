/**
 * 图片缩放与清晰度增强完整示例
 * 功能:对SDR图片进行缩放处理,并提供清晰度增强
 * 使用场景:图片编辑、图片超分、图片缩放
 */

#include <hilog/log.h>
#include <multimedia/image_framework/image_pixel_map_mdk.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>
#include <multimedia/player_framework/native_avformat.h>
#include <napi/native_api.h>

// 日志标签
#define LOG_TAG "ImageScaling"
#define LOG_DOMAIN 0x002000

// 全局环境初始化标志
static bool g_envInitialized = false;

/**
 * 初始化图片处理环境
 * 可选操作,提前初始化可减少后续创建实例耗时
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode InitImageProcessingEnvironment() {
    if (g_envInitialized) {
        OH_LOG_INFO(LOG_APP, "Environment already initialized");
        return IMAGE_PROCESSING_SUCCESS;
    }
    
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_InitializeEnvironment();
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        g_envInitialized = true;
        OH_LOG_INFO(LOG_APP, "Image processing environment initialized successfully");
    } else {
        OH_LOG_ERROR(LOG_APP, "InitializeEnvironment failed: %{public}d", ret);
        // 降级处理:继续执行,不中断流程
        OH_LOG_WARN(LOG_APP, "Proceeding without environment initialization");
    }
    
    return ret;
}

/**
 * 反初始化图片处理环境
 * 如果调用了初始化,退出前必须调用此函数
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode DeinitImageProcessingEnvironment() {
    if (!g_envInitialized) {
        OH_LOG_INFO(LOG_APP, "Environment not initialized, skip deinitialization");
        return IMAGE_PROCESSING_SUCCESS;
    }
    
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_DeinitializeEnvironment();
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        g_envInitialized = false;
        OH_LOG_INFO(LOG_APP, "Image processing environment deinitialized successfully");
    } else {
        OH_LOG_ERROR(LOG_APP, "DeinitializeEnvironment failed: %{public}d", ret);
    }
    
    return ret;
}

/**
 * 创建图片处理实例
 * 使用IMAGE_PROCESSING_TYPE_DETAIL_ENHANCER类型创建细节增强实例
 * @param imageProcessor 输出参数,指向创建的实例
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode CreateImageProcessor(OH_ImageProcessing** imageProcessor) {
    if (imageProcessor == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Invalid parameter: imageProcessor pointer is null");
        return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
    }
    
    // 实例指针必须为空
    *imageProcessor = nullptr;
    
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_Create(imageProcessor, IMAGE_PROCESSING_TYPE_DETAIL_ENHANCER);
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_INFO(LOG_APP, "ImageProcessor created successfully");
    } else {
        OH_LOG_ERROR(LOG_APP, "Create ImageProcessor failed: %{public}d", ret);
        switch (ret) {
            case IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING:
                OH_LOG_ERROR(LOG_APP, "DETAIL_ENHANCER type not supported on this device");
                break;
            case IMAGE_PROCESSING_ERROR_CREATE_FAILED:
                OH_LOG_ERROR(LOG_APP, "Create failed: instance limit or resource unavailable");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_PARAMETER:
                OH_LOG_ERROR(LOG_APP, "Invalid type parameter");
                break;
            default:
                OH_LOG_ERROR(LOG_APP, "Unknown error");
        }
    }
    
    return ret;
}

/**
 * 配置质量档位
 * 设置细节增强的质量级别(NONE/LOW/MEDIUM/HIGH)
 * @param imageProcessor 图片处理实例
 * @param qualityLevel 质量档位
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode SetQualityLevel(OH_ImageProcessing* imageProcessor, 
                                          ImageDetailEnhancer_QualityLevel qualityLevel) {
    if (imageProcessor == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Invalid parameter: imageProcessor is null");
        return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
    }
    
    // 创建参数格式
    OH_AVFormat* parameter = OH_AVFormat_Create();
    if (parameter == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Create OH_AVFormat failed: no memory");
        return IMAGE_PROCESSING_ERROR_NO_MEMORY;
    }
    
    // 设置质量档位参数（NONE/LOW/MEDIUM/HIGH四档；HIGH档要求图片分辨率512~2000像素）
    OH_AVFormat_SetIntValue(parameter, IMAGE_DETAIL_ENHANCER_PARAMETER_KEY_QUALITY_LEVEL, qualityLevel);
    
    // 配置参数到实例
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_SetParameter(imageProcessor, parameter);
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_INFO(LOG_APP, "Quality level set to %{public}d successfully", qualityLevel);
    } else {
        OH_LOG_ERROR(LOG_APP, "SetParameter failed: %{public}d", ret);
        switch (ret) {
            case IMAGE_PROCESSING_ERROR_INVALID_INSTANCE:
                OH_LOG_ERROR(LOG_APP, "Invalid instance");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_VALUE:
                OH_LOG_ERROR(LOG_APP, "Invalid quality level value");
                break;
            default:
                OH_LOG_ERROR(LOG_APP, "Unknown error");
        }
    }
    
    // 销毁参数格式
    OH_AVFormat_Destroy(parameter);
    
    return ret;
}

/**
 * 执行图片缩放与增强
 * 对输入图片进行缩放并增强细节
 * @param imageProcessor 图片处理实例
 * @param srcImage 输入图片(DMA内存)
 * @param dstImage 输出图片(DMA内存)
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode ProcessImageScaling(OH_ImageProcessing* imageProcessor,
                                              OH_PixelmapNative* srcImage,
                                              OH_PixelmapNative* dstImage) {
    if (imageProcessor == nullptr || srcImage == nullptr || dstImage == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Invalid parameter: null pointer detected");
        return IMAGE_PROCESSING_ERROR_INVALID_PARAMETER;
    }
    
    // 执行缩放与清晰度增强（仅SDR；支持RGBA/BGRA/NV12/NV21；PixelMap须DMA内存）
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_EnhanceDetail(imageProcessor, srcImage, dstImage);
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_INFO(LOG_APP, "Image scaling and enhancement completed successfully");
    } else {
        OH_LOG_ERROR(LOG_APP, "EnhanceDetail failed: %{public}d", ret);
        switch (ret) {
            case IMAGE_PROCESSING_ERROR_INVALID_INSTANCE:
                OH_LOG_ERROR(LOG_APP, "Invalid instance: check instance type");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_PARAMETER:
                OH_LOG_ERROR(LOG_APP, "Invalid parameter: check image buffer");
                break;
            case IMAGE_PROCESSING_ERROR_INVALID_VALUE:
                OH_LOG_ERROR(LOG_APP, "Invalid value: check image properties (resolution/format/memory type)");
                break;
            case IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING:
                OH_LOG_ERROR(LOG_APP, "Unsupported processing: check device capability");
                break;
            case IMAGE_PROCESSING_ERROR_PROCESS_FAILED:
                OH_LOG_ERROR(LOG_APP, "Process failed: timeout or GPU error");
                break;
            case IMAGE_PROCESSING_ERROR_NO_MEMORY:
                OH_LOG_ERROR(LOG_APP, "No memory: try reduce image size");
                break;
            default:
                OH_LOG_ERROR(LOG_APP, "Unknown error: %{public}d", ret);
        }
    }
    
    return ret;
}

/**
 * 降级处理:质量档位自动降级
 * 当高质量档位失败时,自动尝试降低档位
 * @param imageProcessor 图片处理实例
 * @param srcImage 输入图片
 * @param dstImage 输出图片
 * @param startLevel 开始尝试的质量档位
 * @return 最终成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode ProcessWithFallback(OH_ImageProcessing* imageProcessor,
                                              OH_PixelmapNative* srcImage,
                                              OH_PixelmapNative* dstImage,
                                              ImageDetailEnhancer_QualityLevel startLevel) {
    ImageProcessing_ErrorCode ret = IMAGE_PROCESSING_ERROR_UNKNOWN;
    
    // 质量档位降级序列
    ImageDetailEnhancer_QualityLevel levels[] = {
        IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_HIGH,
        IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_MEDIUM,
        IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_LOW,
        IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_NONE
    };
    
    // 找到起始档位索引
    int startIndex = 0;
    for (int i = 0; i < 4; i++) {
        if (levels[i] == startLevel) {
            startIndex = i;
            break;
        }
    }
    
    // 从起始档位开始尝试,失败则降级
    for (int i = startIndex; i < 4; i++) {
        OH_LOG_INFO(LOG_APP, "Trying quality level: %{public}d", levels[i]);
        
        // 设置质量档位
        ret = SetQualityLevel(imageProcessor, levels[i]);
        if (ret != IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_WARN(LOG_APP, "SetQualityLevel failed for level %{public}d", levels[i]);
            continue;
        }
        
        // 执行处理
        ret = ProcessImageScaling(imageProcessor, srcImage, dstImage);
        if (ret == IMAGE_PROCESSING_SUCCESS) {
            OH_LOG_INFO(LOG_APP, "Processing succeeded at quality level %{public}d", levels[i]);
            return ret;
        } else {
            OH_LOG_WARN(LOG_APP, "Processing failed at quality level %{public}d, trying lower level", levels[i]);
        }
    }
    
    // 所有档位都失败
    OH_LOG_ERROR(LOG_APP, "All quality levels failed");
    return ret;
}

/**
 * 销毁图片处理实例
 * @param imageProcessor 图片处理实例
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode DestroyImageProcessor(OH_ImageProcessing* imageProcessor) {
    if (imageProcessor == nullptr) {
        OH_LOG_INFO(LOG_APP, "ImageProcessor is null, skip destroy");
        return IMAGE_PROCESSING_SUCCESS;
    }
    
    ImageProcessing_ErrorCode ret = OH_ImageProcessing_Destroy(imageProcessor);
    if (ret == IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_INFO(LOG_APP, "ImageProcessor destroyed successfully");
    } else {
        OH_LOG_ERROR(LOG_APP, "Destroy ImageProcessor failed: %{public}d", ret);
    }
    
    return ret;
}

/**
 * 完整的图片缩放处理流程
 * 包含初始化、创建、配置、处理、销毁的完整流程
 * @param srcImage 输入图片
 * @param dstImage 输出图片
 * @param qualityLevel 质量档位
 * @param enableFallback 是否启用降级处理
 * @return 成功返回IMAGE_PROCESSING_SUCCESS,失败返回错误码
 */
ImageProcessing_ErrorCode PerformImageScaling(OH_PixelmapNative* srcImage,
                                              OH_PixelmapNative* dstImage,
                                              ImageDetailEnhancer_QualityLevel qualityLevel,
                                              bool enableFallback) {
    OH_LOG_INFO(LOG_APP, "=== Starting Image Scaling Process ===");
    
    // 步骤1:初始化环境(可选)
    OH_LOG_INFO(LOG_APP, "Step 1: Initialize environment (optional)");
    InitImageProcessingEnvironment();
    
    // 步骤2:创建图片处理实例
    OH_LOG_INFO(LOG_APP, "Step 2: Create ImageProcessor instance");
    OH_ImageProcessing* imageProcessor = nullptr;
    ImageProcessing_ErrorCode ret = CreateImageProcessor(&imageProcessor);
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Failed to create ImageProcessor, aborting");
        DeinitImageProcessingEnvironment();
        return ret;
    }
    
    // 步骤3:配置质量档位
    OH_LOG_INFO(LOG_APP, "Step 3: Configure quality level");
    ret = SetQualityLevel(imageProcessor, qualityLevel);
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_WARN(LOG_APP, "Failed to set quality level, using default LOW");
    }
    
    // 步骤4:执行图片缩放
    OH_LOG_INFO(LOG_APP, "Step 4: Process image scaling");
    if (enableFallback) {
        // 使用降级处理
        ret = ProcessWithFallback(imageProcessor, srcImage, dstImage, qualityLevel);
    } else {
        // 直接处理
        ret = ProcessImageScaling(imageProcessor, srcImage, dstImage);
    }
    
    if (ret != IMAGE_PROCESSING_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Image processing failed");
    }
    
    // 步骤5:销毁实例
    OH_LOG_INFO(LOG_APP, "Step 5: Destroy ImageProcessor");
    DestroyImageProcessor(imageProcessor);
    imageProcessor = nullptr;
    
    // 步骤6:反初始化环境
    OH_LOG_INFO(LOG_APP, "Step 6: Deinitialize environment");
    DeinitImageProcessingEnvironment();
    
    OH_LOG_INFO(LOG_APP, "=== Image Scaling Process Completed ===");
    
    return ret;
}

/**
 * NAPI接口:图片缩放
 * 提供给ArkTS调用的接口
 * @param env NAPI环境
 * @param info NAPI回调信息
 * @return 返回处理结果
 */
static napi_value ImageScalingNAPI(napi_env env, napi_callback_info info) {
    OH_LOG_INFO(LOG_APP, "NAPI: ImageScaling called");
    
    // 参数解析(简化示例,实际需要完整解析)
    size_t argc = 3;
    napi_value args[3];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    // 获取参数:srcImage, dstImage, qualityLevel
    // (实际需要从napi_value提取OH_PixelmapNative和int值)
    
    // 执行图片缩放
    ImageProcessing_ErrorCode ret = PerformImageScaling(
        nullptr,  // srcImage (实际从参数获取)
        nullptr,  // dstImage (实际从参数获取)
        IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_HIGH,
        true  // enableFallback
    );
    
    // 返回结果
    napi_value result;
    napi_create_int32(env, ret, &result);
    
    return result;
}

// NAPI模块导出
EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"imageScaling", nullptr, ImageScalingNAPI, nullptr, nullptr, nullptr, napi_default, nullptr}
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
    .nm_modname = "imageProcessing",
    .nm_priv = ((void*)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterModule(void) {
    napi_register_module(&demoModule);
}

/**
 * 使用示例
 */
void ExampleUsage() {
    OH_LOG_INFO(LOG_APP, "=== Example Usage ===");
    
    // 示例1:高质量档位处理
    OH_LOG_INFO(LOG_APP, "Example 1: HIGH quality level");
    PerformImageScaling(nullptr, nullptr, IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_HIGH, true);
    
    // 示例2:中等质量档位处理
    OH_LOG_INFO(LOG_APP, "Example 2: MEDIUM quality level");
    PerformImageScaling(nullptr, nullptr, IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_MEDIUM, false);
    
    // 示例3:默认档位处理(LOW)
    OH_LOG_INFO(LOG_APP, "Example 3: LOW quality level (default)");
    PerformImageScaling(nullptr, nullptr, IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_LOW, false);
    
    // 示例4:仅缩放无增强
    OH_LOG_INFO(LOG_APP, "Example 4: NONE quality level (scaling only)");
    PerformImageScaling(nullptr, nullptr, IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_NONE, false);
}