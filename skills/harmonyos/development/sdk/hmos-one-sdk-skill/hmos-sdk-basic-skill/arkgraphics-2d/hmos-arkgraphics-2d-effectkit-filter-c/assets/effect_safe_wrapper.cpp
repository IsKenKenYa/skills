#include "multimedia/image_framework/image/pixelmap_native.h"
#include "multimedia/image_framework/image/image_common.h"
#include "native_effect/effect_filter.h"
#include "native_effect/effect_types.h"
#include <hilog/log.h>
#include <memory>
#include <cmath>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x0003
#define LOG_TAG "EffectKitSafe"

class SafeEffectWrapper {
public:
    SafeEffectWrapper() : filter_(nullptr), pixelMap_(nullptr), resultMap_(nullptr) {}
    
    ~SafeEffectWrapper() {
        ReleaseAll();
    }

    EffectErrorCode CreatePixelMap(uint32_t width, uint32_t height, uint8_t* pixels) {
        if (width <= 0 || height <= 0 || pixels == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Invalid pixelmap parameters");
            return EFFECT_BAD_PARAMETER;
        }

        const uint16_t RGBA_SIZE = 4;
        // 字节长度，RGBA_8888每个像素占4字节
        size_t bufferSize = width * height * RGBA_SIZE;

        // 设置位图格式（长、宽、颜色类型、透明度类型）
        OH_Pixelmap_InitializationOptions *createOps = nullptr;
        OH_PixelmapInitializationOptions_Create(&createOps);
        OH_PixelmapInitializationOptions_SetWidth(createOps, width);
        OH_PixelmapInitializationOptions_SetHeight(createOps, height);
        OH_PixelmapInitializationOptions_SetPixelFormat(createOps, PIXEL_FORMAT_RGBA_8888);
        OH_PixelmapInitializationOptions_SetAlphaType(createOps, PIXELMAP_ALPHA_TYPE_UNKNOWN);

        // 创建OH_PixelmapNative对象
        Image_ErrorCode errCode = OH_PixelmapNative_CreatePixelmap(pixels, bufferSize, createOps, &pixelMap_);
        OH_PixelmapInitializationOptions_Release(createOps);
        
        if (errCode != IMAGE_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create pixelmap failed: %{public}d", errCode);
            return EFFECT_BAD_PARAMETER;
        }
        
        return EFFECT_SUCCESS;
    }

    EffectErrorCode CreateFilter() {
        if (pixelMap_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Pixelmap not created");
            return EFFECT_BAD_PARAMETER;
        }

        EffectErrorCode errCode = OH_Filter_CreateEffect(pixelMap_, &filter_);
        if (errCode != EFFECT_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create filter failed: %{public}d", errCode);
        }
        
        return errCode;
    }

    EffectErrorCode ApplyBlur(float radius) {
        if (filter_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Filter not created");
            return EFFECT_BAD_PARAMETER;
        }

        if (radius <= 0.0) {
            OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, LOG_TAG, "Invalid radius, using default 20.0");
            radius = 20.0;
        }
        if (radius > 100.0) {
            OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, LOG_TAG, "Radius too large, capped at 100.0");
            radius = 100.0;
        }

        EffectErrorCode errCode = OH_Filter_Blur(filter_, radius);
        HandleError(errCode, "Blur");
        return errCode;
    }

    EffectErrorCode ApplyBrighten(float brightness) {
        if (filter_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Filter not created");
            return EFFECT_BAD_PARAMETER;
        }

        brightness = std::max(0.0f, std::min(1.0f, brightness));
        if (brightness < 0.0 || brightness > 1.0) {
            OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, LOG_TAG, "Brightness out of range, adjusted to %{public}f", brightness);
        }

        EffectErrorCode errCode = OH_Filter_Brighten(filter_, brightness);
        HandleError(errCode, "Brighten");
        return errCode;
    }

    EffectErrorCode ApplyGrayScale() {
        if (filter_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Filter not created");
            return EFFECT_BAD_PARAMETER;
        }

        EffectErrorCode errCode = OH_Filter_GrayScale(filter_);
        HandleError(errCode, "GrayScale");
        return errCode;
    }

    EffectErrorCode ApplyInvert() {
        if (filter_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Filter not created");
            return EFFECT_BAD_PARAMETER;
        }

        EffectErrorCode errCode = OH_Filter_Invert(filter_);
        HandleError(errCode, "Invert");
        return errCode;
    }

    EffectErrorCode GetResult() {
        if (filter_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Filter not created");
            return EFFECT_BAD_PARAMETER;
        }

        EffectErrorCode errCode = OH_Filter_GetEffectPixelMap(filter_, &resultMap_);
        if (errCode == EFFECT_SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Result pixelmap obtained");
        } else {
            HandleError(errCode, "GetResult");
        }
        
        return errCode;
    }

    void ReleaseAll() {
        if (filter_ != nullptr) {
            EffectErrorCode errCode = OH_Filter_Release(filter_);
            HandleError(errCode, "ReleaseFilter");
            filter_ = nullptr;
        }

        if (pixelMap_ != nullptr) {
            OH_PixelmapNative_Release(pixelMap_);
            pixelMap_ = nullptr;
        }

        if (resultMap_ != nullptr) {
            OH_PixelmapNative_Release(resultMap_);
            resultMap_ = nullptr;
        }

        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "All resources released");
    }

    OH_PixelmapNative* GetResultPixelMap() const {
        return resultMap_;
    }

private:
    void HandleError(EffectErrorCode errCode, const char* operation) {
        switch (errCode) {
            case EFFECT_SUCCESS:
                OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "%{public}s succeeded", operation);
                break;
            case EFFECT_BAD_PARAMETER:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "%{public}s failed: invalid parameter", operation);
                break;
            case EFFECT_UNSUPPORTED_OPERATION:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "%{public}s failed: unsupported operation", operation);
                break;
            case EFFECT_UNKNOWN_ERROR:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "%{public}s failed: unknown error", operation);
                break;
            default:
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "%{public}s failed: %{public}d", operation, errCode);
                break;
        }
    }

    OH_Filter* filter_;
    OH_PixelmapNative* pixelMap_;
    OH_PixelmapNative* resultMap_;
};

int main() {
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Starting safe wrapper test");

    uint32_t width = 500;
    uint32_t height = 500;
    const uint16_t RGBA_SIZE = 4;
    size_t bufferSize = width * height * RGBA_SIZE;

    uint8_t *pixels = new uint8_t[bufferSize];
    for (uint32_t i = 0; i < width * height; ++i) {
        pixels[i * RGBA_SIZE] = (i % 256);
        pixels[i * RGBA_SIZE + 1] = ((i / 2) % 256);
        pixels[i * RGBA_SIZE + 2] = ((i / 3) % 256);
        pixels[i * RGBA_SIZE + 3] = 0xFF;
    }

    SafeEffectWrapper wrapper;

    EffectErrorCode err1 = wrapper.CreatePixelMap(width, height, pixels);
    delete[] pixels;
    
    if (err1 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Test failed at CreatePixelMap");
        return -1;
    }

    EffectErrorCode err2 = wrapper.CreateFilter();
    if (err2 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Test failed at CreateFilter");
        return -1;
    }

    wrapper.ApplyBlur(30.0);
    wrapper.ApplyBrighten(0.6);
    wrapper.ApplyGrayScale();

    EffectErrorCode err3 = wrapper.GetResult();
    if (err3 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Test failed at GetResult");
        return -1;
    }

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Safe wrapper test completed successfully");
    return 0;
}