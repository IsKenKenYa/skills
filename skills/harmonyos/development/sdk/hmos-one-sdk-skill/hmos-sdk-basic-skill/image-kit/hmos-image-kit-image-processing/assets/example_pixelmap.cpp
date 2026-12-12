#include <hilog/log.h>
#include <multimedia/image_effect/image_effect.h>
#include <multimedia/image_effect/image_effect_filter.h>
#include <multimedia/image_effect/image_effect_errors.h>
#include <multimedia/image_framework/image_pixelmap_napi.h>

void ApplyBrightnessFilterWithPixelmap(OH_PixelmapNative *inputPixelmap, OH_PixelmapNative *outputPixelmap) {
    // 创建效果器并添加滤镜（可多次AddFilter组成滤镜链）
    OH_ImageEffect *imageEffect = OH_ImageEffect_Create("PixelmapExample");
    if (imageEffect == nullptr) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_Create failed!");
        return;
    }

    OH_EffectFilter *filter = OH_ImageEffect_AddFilter(imageEffect, OH_EFFECT_BRIGHTNESS_FILTER);
    if (filter == nullptr) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_AddFilter failed!");
        OH_ImageEffect_Release(imageEffect);
        return;
    }

    ImageEffect_Any value;
    value.dataType = ImageEffect_DataType::EFFECT_DATA_TYPE_FLOAT;
    value.dataValue.floatValue = 50.0f;

    ImageEffect_ErrorCode errorCode = OH_EffectFilter_SetValue(filter, OH_EFFECT_FILTER_INTENSITY_KEY, &value);
    if (errorCode != ImageEffect_ErrorCode::EFFECT_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_EffectFilter_SetValue failed! Error code: %{public}d", errorCode);
        OH_ImageEffect_Release(imageEffect);
        return;
    }

    // 设置输入输出（支持Pixelmap/NativeBuffer/URI/纹理/NativeWindow；输入输出类型须一致，纹理输入与输出不能为同一块纹理）
    errorCode = OH_ImageEffect_SetInputPixelmap(imageEffect, inputPixelmap);
    if (errorCode != ImageEffect_ErrorCode::EFFECT_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_SetInputPixelmap failed!");
        OH_ImageEffect_Release(imageEffect);
        return;
    }

    errorCode = OH_ImageEffect_SetOutputPixelmap(imageEffect, outputPixelmap);
    if (errorCode != ImageEffect_ErrorCode::EFFECT_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_SetOutputPixelmap failed!");
        OH_ImageEffect_Release(imageEffect);
        return;
    }

    // 启动效果器并释放
    errorCode = OH_ImageEffect_Start(imageEffect);
    if (errorCode != ImageEffect_ErrorCode::EFFECT_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_Start failed! Error code: %{public}d", errorCode);
        OH_ImageEffect_Release(imageEffect);
        return;
    }

    OH_LOG_INFO(LOG_APP, "Brightness filter applied successfully!");

    errorCode = OH_ImageEffect_Release(imageEffect);
    if (errorCode != ImageEffect_ErrorCode::EFFECT_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageEffect_Release failed!");
    }
}