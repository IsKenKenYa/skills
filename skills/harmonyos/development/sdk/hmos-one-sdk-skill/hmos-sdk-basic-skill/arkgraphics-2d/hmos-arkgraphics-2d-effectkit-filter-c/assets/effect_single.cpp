#include "multimedia/image_framework/image/pixelmap_native.h"
#include "multimedia/image_framework/image/image_common.h"
#include "native_effect/effect_filter.h"
#include "native_effect/effect_types.h"
#include <hilog/log.h>
#include <cmath>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x0001
#define LOG_TAG "EffectKitSingle"

void ApplySingleBlurEffect() {
    // 图片宽高分别为 600 * 400
    uint32_t width = 600;
    uint32_t height = 400;
    const uint16_t RGBA_SIZE = 4;
    // 字节长度，RGBA_8888每个像素占4字节
    size_t bufferSize = width * height * RGBA_SIZE;

    uint8_t *pixels = new uint8_t[bufferSize];
    // 遍历并编辑每个像素，从而形成红绿蓝相间的条纹
    for (uint32_t i = 0; i < width * height; ++i) {
        uint32_t n = i / 20 % 3;
        pixels[i * RGBA_SIZE] = 0x00; // 红色通道
        pixels[i * RGBA_SIZE + 1] = 0x00; // +1表示绿色通道
        pixels[i * RGBA_SIZE + 2] = 0x00; // +2表示蓝色通道
        pixels[i * RGBA_SIZE + 3] = 0xFF; // +3表示不透明度通道
        if (n == 0) {
            pixels[i * RGBA_SIZE] = 0xFF;
        } else if (n == 1) {
            pixels[i * RGBA_SIZE + 1] = 0xFF;
        } else {
            pixels[i * RGBA_SIZE + 2] = 0xFF;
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

    float radius = 20.0; // 模糊半径
    EffectErrorCode errCodeBlur = OH_Filter_Blur(filter, radius);
    if (errCodeBlur != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Blur effect failed: %{public}d", errCodeBlur);
        OH_Filter_Release(filter);
        OH_PixelmapNative_Release(pixelMapNative);
        return;
    }

    OH_PixelmapNative* filterResult = nullptr;
    EffectErrorCode errCodeResult = OH_Filter_GetEffectPixelMap(filter, &filterResult);
    if (errCodeResult != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Get result failed: %{public}d", errCodeResult);
    } else {
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Blur effect applied successfully");
    }

    EffectErrorCode errCodeRelease = OH_Filter_Release(filter);
    if (errCodeRelease != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Release filter failed: %{public}d", errCodeRelease);
    }

    OH_PixelmapNative_Release(pixelMapNative);
    OH_PixelmapNative_Release(filterResult);

    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "All resources released");
}

void ApplySingleBrightenEffect() {
    // 图片宽高分别为 600 * 400
    uint32_t width = 600;
    uint32_t height = 400;
    const uint16_t RGBA_SIZE = 4;
    // 字节长度，RGBA_8888每个像素占4字节
    size_t bufferSize = width * height * RGBA_SIZE;

    uint8_t *pixels = new uint8_t[bufferSize];
    for (uint32_t i = 0; i < width * height; ++i) {
        pixels[i * RGBA_SIZE] = 0x80;
        pixels[i * RGBA_SIZE + 1] = 0x80;
        pixels[i * RGBA_SIZE + 2] = 0x80;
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

    float brightness = 0.5; // 提亮程度(0~1)
    EffectErrorCode errCodeBrighten = OH_Filter_Brighten(filter, brightness);
    if (errCodeBrighten != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Brighten effect failed: %{public}d", errCodeBrighten);
        OH_Filter_Release(filter);
        OH_PixelmapNative_Release(pixelMapNative);
        return;
    }

    OH_PixelmapNative* filterResult = nullptr;
    EffectErrorCode errCodeResult = OH_Filter_GetEffectPixelMap(filter, &filterResult);
    if (errCodeResult != EFFECT_SUCCESS) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, "Get result failed: %{public}d", errCodeResult);
    } else {
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Brighten effect applied successfully");
    }

    OH_Filter_Release(filter);
    OH_PixelmapNative_Release(pixelMapNative);
    OH_PixelmapNative_Release(filterResult);
}

int main() {
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Starting single effect test");
    
    ApplySingleBlurEffect();
    ApplySingleBrightenEffect();
    
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, "Single effect test completed");
    return 0;
}