#include <string>
#include <hilog/log.h>
#include <multimedia/image_framework/image/image_source_native.h>
#include "napi/native_api.h"

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x3200
#define LOG_TAG "IMAGE_EXIF_SAMPLE"

// 属性键须为OHOS_IMAGE_PROPERTY_XXX，属性值长度建议≤1024字节
const int MAX_STRING_LENGTH = 1024;

class ImageSourceNative {
public:
    OH_ImageSource_Info *imageInfo;
    OH_ImageSourceNative *source = nullptr;
    OH_PixelmapNative *resPixMap = nullptr;
    OH_Pixelmap_ImageInfo *pixelmapImageInfo = nullptr;
    uint32_t frameCnt = 0;
    ImageSourceNative() {}
    ~ImageSourceNative() {}
};

static ImageSourceNative *g_thisImageSource = new ImageSourceNative();

napi_value GetJsResult(napi_env env, int result)
{
    napi_value resultNapi = nullptr;
    napi_create_int32(env, result, &resultNapi);
    return resultNapi;
}

napi_value GetImageProperty(napi_env env, napi_callback_info info)
{
    napi_value argValue[1] = {nullptr};
    size_t argCount = 1;
    if (napi_get_cb_info(env, info, &argCount, argValue, nullptr, nullptr) != napi_ok || argCount < 1 ||
        argValue[0] == nullptr) {
        OH_LOG_ERROR(LOG_APP, "GetImageProperty napi_get_cb_info failed!");
        return GetJsResult(env, IMAGE_BAD_PARAMETER);
    }
    
    char key[MAX_STRING_LENGTH];
    size_t keySize = MAX_STRING_LENGTH;
    napi_get_value_string_utf8(env, argValue[0], (char *)key, sizeof(key), &keySize);
    
    Image_String getKey;
    getKey.data = key;
    getKey.size = keySize;
    
    Image_String getValue = {nullptr, 0};
    OH_LOG_INFO(LOG_APP, "OH_ImageSourceNative_GetImageProperty key: %{public}s.", getKey.data);
    
    // 读取Exif属性（推荐使用GetImagePropertyWithNull，返回值带'\0'）
    Image_ErrorCode errCode = OH_ImageSourceNative_GetImagePropertyWithNull(g_thisImageSource->source,
                                                                            &getKey, &getValue);
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageSourceNative_GetImageProperty failed, errCode: %{public}d.", errCode);
        if (getValue.data != nullptr) {
            free(getValue.data);
            getValue.data = nullptr;
        }
        return GetJsResult(env, errCode);
    }
    
    napi_value resultNapi = nullptr;
    napi_create_string_utf8(env, getValue.data, getValue.size, &resultNapi);
    
    free(getValue.data);
    getValue.data = nullptr;
    
    return resultNapi;
}

napi_value ModifyImageProperty(napi_env env, napi_callback_info info)
{
    napi_value argValue[2] = {nullptr};
    size_t argCount = 2;
    const size_t minCount = 2;
    
    if (napi_get_cb_info(env, info, &argCount, argValue, nullptr, nullptr) != napi_ok || argCount < minCount ||
        argValue[0] == nullptr || argValue[1] == nullptr) {
        OH_LOG_ERROR(LOG_APP, "ModifyImageProperty napi_get_cb_info failed!");
        return GetJsResult(env, IMAGE_BAD_PARAMETER);
    }
    
    char key[MAX_STRING_LENGTH];
    size_t keySize = MAX_STRING_LENGTH;
    napi_get_value_string_utf8(env, argValue[0], (char *)key, sizeof(key), &keySize);
    
    Image_String setKey;
    setKey.data = key;
    setKey.size = keySize;
    OH_LOG_INFO(LOG_APP, "ModifyImageProperty key: %{public}s.", setKey.data);
    
    char value[MAX_STRING_LENGTH];
    size_t valueSize;
    napi_get_value_string_utf8(env, argValue[1], (char *)value, MAX_STRING_LENGTH, &valueSize);
    
    Image_String setValue;
    setValue.data = value;
    setValue.size = valueSize;
    OH_LOG_INFO(LOG_APP, "ModifyImageProperty value: %{public}s.", setValue.data);
    
    // 修改Exif属性（需写权限；DNG格式不支持修改）
    Image_ErrorCode errCode = OH_ImageSourceNative_ModifyImageProperty(g_thisImageSource->source, &setKey, &setValue);
    
    return GetJsResult(env, errCode);
}

napi_value CreateImageSource(napi_env env, napi_callback_info info)
{
    napi_value argValue[1] = {nullptr};
    size_t argCount = 1;
    
    if (napi_get_cb_info(env, info, &argCount, argValue, nullptr, nullptr) != napi_ok || argCount < 1 ||
        argValue[0] == nullptr) {
        OH_LOG_ERROR(LOG_APP, "CreateImageSource napi_get_cb_info failed!");
        return GetJsResult(env, IMAGE_BAD_PARAMETER);
    }
    
    char uri[MAX_STRING_LENGTH];
    size_t uriSize;
    napi_get_value_string_utf8(env, argValue[0], (char *)uri, MAX_STRING_LENGTH, &uriSize);
    
    OH_LOG_INFO(LOG_APP, "CreateImageSource uri: %{public}s.", uri);
    
    if (g_thisImageSource->source != nullptr) {
        OH_ImageSourceNative_Release(g_thisImageSource->source);
        g_thisImageSource->source = nullptr;
    }
    
    // 通过URI创建ImageSourceNative
    Image_ErrorCode errCode = OH_ImageSourceNative_CreateFromUri(uri, uriSize, &g_thisImageSource->source);
    
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "OH_ImageSourceNative_CreateFromUri failed, errCode: %{public}d.", errCode);
    }
    
    return GetJsResult(env, errCode);
}

napi_value ReleaseImageSource(napi_env env, napi_callback_info info)
{
    if (g_thisImageSource->source != nullptr) {
        Image_ErrorCode errCode = OH_ImageSourceNative_Release(g_thisImageSource->source);
        if (errCode != IMAGE_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "OH_ImageSourceNative_Release failed, errCode: %{public}d.", errCode);
            return GetJsResult(env, errCode);
        }
        g_thisImageSource->source = nullptr;
        OH_LOG_INFO(LOG_APP, "OH_ImageSourceNative_Release success.");
    }
    
    return GetJsResult(env, IMAGE_SUCCESS);
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        { "createImageSource", nullptr, CreateImageSource, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "getImageProperty", nullptr, GetImageProperty, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "modifyImageProperty", nullptr, ModifyImageProperty, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "releaseImageSource", nullptr, ReleaseImageSource, nullptr, nullptr, nullptr, napi_default, nullptr },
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
    .reserved = { 0 },
};

extern "C" __attribute__((constructor)) void RegisterModule(void)
{
    napi_register_module_v1(&(demoModule));
}