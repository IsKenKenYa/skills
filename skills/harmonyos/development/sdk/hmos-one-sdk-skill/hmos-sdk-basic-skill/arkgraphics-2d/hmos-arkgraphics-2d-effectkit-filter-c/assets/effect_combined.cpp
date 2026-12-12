#include "multimedia/image_framework/image/pixelmap_native.h"
#include "multimedia/image_framework/image/image_common.h"
#include "native_effect/effect_filter.h"
#include "native_effect/effect_types.h"
#include <hilog/log.h>
#include <cmath>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x0002
#define LOG_TAG "EffectKitCombined"

void ApplyCombinedEffects() {
    uint32_t width = 800;
    uint32_t height = 600;
    const uint16_t RGBA_SIZE = 4;
    // 字节长度，RGBA_8888每个像素占4字节
    size_t bufferSize = width * height * RGBA_SIZE;

    uint8_t *pixels = new uint8_t[bufferSize];
    for (uint32_t i = 0; i < width * height; ++i) {
        uint32_t n = i / 30 % 4;
        pixels[i * RGBA_SIZE] = 0x00;
        pixels[i * RGBA_SIZE + 1] = 0x00;
        pixels[i * RGBA_SIZE + 2] = 0x00;
        pixels[i * RGBA_SIZE + 3] = 0xFF;
        
        switch (n) {
            case 0:
                pixels[i * RGBA_SIZE] = 0xFF;
                break;
            case 1:
                pixels[i * RGBA_SIZE + 1] = 0xFF;
                break;
            case 2:
                pixels[i * RGBA_SIZE + 2] = 0xFF;
                break;
            case 3:
                pixels[i * RGBA_SIZE] = 0xFF;
                pixels[i * RGBA_SIZE + 1] = 0xFF;
                break;
        }
    }

    // 设置位图格式（长、宽、颜色类型、透明度类型）
    OH_Pixelmap_InitializationOptions *createOps = nullptr;
    OH_PixelmapInitializationOptions_Create(&createOps);
    OH_PixelmapInitializationOptions_SetWidth(createOps, width);
    OH_PixelmapInitializationOptions_SetHeight(createOps, height);
    OH_PixelmapInitializationOptions_SetPixelFormat(createOps, PIXEL_FORMAT_RGBA_8888);
    OH_PixelmapInitializationOptions_SetAlphaType(createOps, PIXELMAP_ALPHA_TYPE_UNKNOWN);

    // 创建OH_PixelmapNative对象
    OH_PixelmapNative *pixelMapNative = nullptr;
    Image_ErrorCode errCode = OH_PixelmapNative_CreatePixelmap(pixels, bufferSize, createOps, &pixelMapNative);
    delete[] pixels;
    
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create pixelmap failed: %{public}d", errCode);
        OH_PixelmapInitializationOptions_Release(createOps);
        return;
    }
    OH_PixelmapInitializationOptions_Release(createOps);

    OH_Filter *filter = nullptr;
    EffectErrorCode errCodeCreate = OH_Filter_CreateEffect(pixelMapNative, &filter);
    if (errCodeCreate != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create filter failed: %{public}d", errCodeCreate);
        OH_PixelmapNative_Release(pixelMapNative);
        return;
    }

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Applying blur effect");
    float radius = 15.0; // 模糊半径
    EffectErrorCode err1 = OH_Filter_Blur(filter, radius);
    if (err1 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Blur failed: %{public}d", err1);
    }

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Applying brighten effect");
    float brightness = 0.3; // 提亮程度(0~1)
    EffectErrorCode err2 = OH_Filter_Brighten(filter, brightness);
    if (err2 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Brighten failed: %{public}d", err2);
    }

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Applying grayscale effect");
    EffectErrorCode err3 = OH_Filter_GrayScale(filter);
    if (err3 != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "GrayScale failed: %{public}d", err3);
    }

    OH_PixelmapNative* filterResult = nullptr;
    EffectErrorCode errCodeResult = OH_Filter_GetEffectPixelMap(filter, &filterResult);
    if (errCodeResult != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Get result failed: %{public}d", errCodeResult);
        OH_Filter_Release(filter);
        OH_PixelmapNative_Release(pixelMapNative);
        return;
    }

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Combined effects applied successfully");

    OH_Filter_Release(filter);
    OH_PixelmapNative_Release(pixelMapNative);
    OH_PixelmapNative_Release(filterResult);
}

void ApplyBlurBrightenInvert() {
    uint32_t width = 400;
    uint32_t height = 400;
    const uint16_t RGBA_SIZE = 4;
    // 字节长度，RGBA_8888每个像素占4字节
    size_t bufferSize = width * height * RGBA_SIZE;

    uint8_t *pixels = new uint8_t[bufferSize];
    for (uint32_t i = 0; i < width * height; ++i) {
        uint32_t x = i % width;
        uint32_t y = i / width;
        uint32_t distance = std::sqrt((x - width/2) * (x - width/2) + (y - height/2) * (y - height/2));
        
        pixels[i * RGBA_SIZE] = (distance * 255 / (width/2)) % 256;
        pixels[i * RGBA_SIZE + 1] = 0x80;
        pixels[i * RGBA_SIZE + 2] = 0x40;
        pixels[i * RGBA_SIZE + 3] = 0xFF;
    }

    // 设置位图格式（长、宽、颜色类型、透明度类型）
    OH_Pixelmap_InitializationOptions *createOps = nullptr;
    OH_PixelmapInitializationOptions_Create(&createOps);
    OH_PixelmapInitializationOptions_SetWidth(createOps, width);
    OH_PixelmapInitializationOptions_SetHeight(createOps, height);
    OH_PixelmapInitializationOptions_SetPixelFormat(createOps, PIXEL_FORMAT_RGBA_8888);
    OH_PixelmapInitializationOptions_SetAlphaType(createOps, PIXELMAP_ALPHA_TYPE_UNKNOWN);

    // 创建OH_PixelmapNative对象
    OH_PixelmapNative *pixelMapNative = nullptr;
    Image_ErrorCode errCode = OH_PixelmapNative_CreatePixelmap(pixels, bufferSize, createOps, &pixelMapNative);
    delete[] pixels;
    
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create pixelmap failed: %{public}d", errCode);
        OH_PixelmapInitializationOptions_Release(createOps);
        return;
    }
    OH_PixelmapInitializationOptions_Release(createOps);

    OH_Filter *filter = nullptr;
    EffectErrorCode errCodeCreate = OH_Filter_CreateEffect(pixelMapNative, &filter);
    if (errCodeCreate != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Create filter failed: %{public}d", errCodeCreate);
        OH_PixelmapNative_Release(pixelMapNative);
        return;
    }

    OH_Filter_Blur(filter, 25.0);
    OH_Filter_Brighten(filter, 0.4);
    OH_Filter_Invert(filter);

    OH_PixelmapNative* filterResult = nullptr;
    EffectErrorCode errCodeResult = OH_Filter_GetEffectPixelMap(filter, &filterResult);
    if (errCodeResult == EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Blur-Brighten-Invert combination applied");
    }

    OH_Filter_Release(filter);
    OH_PixelmapNative_Release(pixelMapNative);
    OH_PixelmapNative_Release(filterResult);
}

int main() {
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Starting combined effect test");
    
    ApplyCombinedEffects();
    ApplyBlurBrightenInvert();
    
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Combined effect test completed");
    return 0;
}