#include <string>
#include <napi/native_api.h>
#include <hilog/log.h>
#include <ContentEmbedKit/content_embed/content_embed_common.h>
#include <ContentEmbedKit/content_embed/content_embed_document.h>
#include <ContentEmbedKit/content_embed/content_embed_proxy.h>

static napi_ref contextRef = nullptr;

extern void QueryAllFormat(const std::string &locale);
extern void CreateDocumentByOEid(const std::string &oeid);
extern void CreateDocumentByFile(const std::string &filePath, bool isLinking);
extern void LoadDocumentFromFile(const std::string &oeFormatFilePath);
extern void CreateProxy(void* contextPtr, ContentEmbed_Document *oeDocument);
extern void HandleProxy(ContentEmbed_ExtensionProxy* proxy);

static napi_value ReceiveContext(napi_env env, napi_callback_info info)
{
    OH_LOG_INFO(LOG_APP, "ReceiveContext called");
    
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    if (argc < 1) {
        OH_LOG_ERROR(LOG_APP, "ReceiveContext requires 1 argument");
        napi_throw_error(env, nullptr, "ReceiveContext requires 1 argument");
        return nullptr;
    }
    
    // 获取ArkTS传递的UIAbilityContext对象
    napi_value contextObj = argv[0];
    void* contextPtr = nullptr;
    
    // 把ArkTS对象解包为C++指针
    napi_status status = napi_unwrap(env, contextObj, &contextPtr);
    if (status != napi_ok || contextPtr == nullptr) {
        OH_LOG_ERROR(LOG_APP, "Failed to unwrap context");
        napi_throw_error(env, nullptr, "Failed to unwrap context");
        return nullptr;
    }
    
    // 创建强引用，引用计数+1，防止ArkTS垃圾回收把这个Context回收掉
    napi_create_reference(env, contextObj, 1, &contextRef);
    
    OH_LOG_INFO(LOG_APP, "Context received and stored successfully");
    
    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

static napi_value QueryFormats(napi_env env, napi_callback_info info)
{
    OH_LOG_INFO(LOG_APP, "QueryFormats called");
    
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    if (argc < 1) {
        OH_LOG_ERROR(LOG_APP, "QueryFormats requires locale argument");
        napi_throw_error(env, nullptr, "QueryFormats requires locale argument");
        return nullptr;
    }
    
    size_t strSize = 0;
    napi_get_value_string_utf8(env, argv[0], nullptr, 0, &strSize);
    
    char* locale = new char[strSize + 1];
    napi_get_value_string_utf8(env, argv[0], locale, strSize + 1, &strSize);
    
    QueryAllFormat(std::string(locale));
    
    delete[] locale;
    
    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

static napi_value CreateDocument(napi_env env, napi_callback_info info)
{
    OH_LOG_INFO(LOG_APP, "CreateDocument called");
    
    size_t argc = 2;
    napi_value argv[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    if (argc < 2) {
        OH_LOG_ERROR(LOG_APP, "CreateDocument requires oeid/file and type arguments");
        napi_throw_error(env, nullptr, "CreateDocument requires oeid/file and type arguments");
        return nullptr;
    }
    
    size_t strSize = 0;
    napi_get_value_string_utf8(env, argv[0], nullptr, 0, &strSize);
    char* str = new char[strSize + 1];
    napi_get_value_string_utf8(env, argv[0], str, strSize + 1, &strSize);
    
    int32_t type = 0;
    napi_get_value_int32(env, argv[1], &type);
    
    if (type == 0) {
        CreateDocumentByOEid(std::string(str));
    } else if (type == 1) {
        bool isLinking = false;
        CreateDocumentByFile(std::string(str), isLinking);
    } else if (type == 2) {
        LoadDocumentFromFile(std::string(str));
    }
    
    delete[] str;
    
    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

EXTERN_C_START

static napi_value Init(napi_env env, napi_value exports)
{
    OH_LOG_INFO(LOG_APP, "Native module Init called");
    
    napi_property_descriptor desc[] = {
        {"receiveContext", nullptr, ReceiveContext, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"queryFormats", nullptr, QueryFormats, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"createDocument", nullptr, CreateDocument, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    
    OH_LOG_INFO(LOG_APP, "Native module properties defined");
    
    return exports;
}

EXTERN_C_END

static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "contentembeddemo",
    .nm_priv = ((void*)0),
    .reserved = { 0 },
};

// 注意：必须使用extern "C"和napi_module_register（非napi_register）
extern "C" __attribute__((constructor)) void RegisterModule(void)
{
    OH_LOG_INFO(LOG_APP, "RegisterModule called");
    napi_module_register(&demoModule);
}