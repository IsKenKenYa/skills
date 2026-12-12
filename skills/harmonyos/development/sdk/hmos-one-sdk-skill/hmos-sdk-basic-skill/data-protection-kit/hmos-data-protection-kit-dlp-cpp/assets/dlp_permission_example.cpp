// 数据防泄漏（Data Loss Prevention，DLP）服务 C/C++ NDK 接口封装。
// DLP 是系统级数据防泄漏解决方案，提供跨设备文件的权限管理、加密存储、授权访问等能力。
// 库：libohdlp_permission.so；头文件：DataProtectionKit/dlp_permission_api.h；起始版本：14。
#include "napi/native_api.h"
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <string>
#include "DataProtectionKit/dlp_permission_api.h"

// fileName 参数最大长度（含末尾 '\0'），文档约束长度不超过 256 字节
#define DLP_FILE_NAME_MAX_LEN 256

// DLP 错误码信息转换，将错误码枚举转换为中文说明
static const char *GetDlpErrCodeMsg(DLP_ErrCode code)
{
    switch (code) {
        case ERR_OH_SUCCESS:
            return "操作成功"; // 0
        case ERR_OH_INVALID_PARAMETER:
            return "入参错误"; // 19100001
        case ERR_OH_API_ONLY_FOR_SANDBOX:
            return "非DLP沙箱应用"; // 19100006
        case ERR_OH_API_NOT_FOR_SANDBOX:
            return "DLP沙箱应用不允许调用此接口"; // 19100007
        case ERR_OH_SYSTEM_SERVICE_EXCEPTION:
            return "系统服务工作异常"; // 19100011
        case ERR_OH_OUT_OF_MEMORY:
            return "内存申请失败"; // 19100012
        case ERR_OH_APPLICATION_NOT_AUTHORIZED:
            return "应用未授权"; // 19100018
        default:
            return "未知错误";
    }
}

static napi_value CreateErrorCodeResult(napi_env env, DLP_ErrCode code)
{
    napi_value result = nullptr;
    napi_create_int32(env, static_cast<int32_t>(code), &result);
    return result;
}

// 查询当前 DLP 沙箱的权限信息。dlpFileAccess 表示 DLP 文件针对用户的授权类型（只读/编辑/完全控制），
// flags 表示 DLP 文件的详细操作权限。该接口仅在 DLP 沙箱应用中可调用，非沙箱应用返回 19100006。
// flags 权限位：0x00000001 查看, 0x00000002 保存, 0x00000004 另存为, 0x00000008 编辑,
// 0x00000010 截屏, 0x00000020 共享屏幕, 0x00000040 录屏, 0x00000080 复制,
// 0x00000100 打印, 0x00000200 导出, 0x00000400 修改文件权限。
// 返回：0 成功，19100001 入参错误，19100006 非DLP沙箱应用，19100011 系统服务工作异常，19100012 内存申请失败。
static napi_value GetDlpPermissionInfo(napi_env env, napi_callback_info info)
{
    DLP_FileAccess dlpFileAccess = NO_PERMISSION; // 表示 DLP 文件授权类型
    uint32_t flags = 0; // 表示 DLP 文件的详细操作权限

    DLP_ErrCode ret = OH_DLP_GetDlpPermissionInfo(&dlpFileAccess, &flags);
    if (ret != ERR_OH_SUCCESS) {
        return CreateErrorCodeResult(env, ret);
    }

    napi_value result = nullptr;
    napi_value accessValue = nullptr;
    napi_value flagsValue = nullptr;
    napi_create_int32(env, static_cast<int32_t>(dlpFileAccess), &accessValue);
    napi_create_uint32(env, flags, &flagsValue);
    napi_create_array(env, &result);
    napi_set_element(env, result, 0, accessValue);
    napi_set_element(env, result, 1, flagsValue);
    return result;
}

// 获取指定 DLP 文件名的原始文件名。fileName 长度不超过 256 字节，非空且为 UTF-8 编码。
// originalFileName 由系统分配内存，使用后必须调用 free() 释放，否则会内存泄漏。
// 返回：0 成功，19100001 入参错误，19100012 内存申请失败。
static napi_value GetOriginalFileName(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    if (argc < 1) {
        return CreateErrorCodeResult(env, ERR_OH_INVALID_PARAMETER);
    }

    size_t fileNameLen = 0;
    napi_get_value_string_utf8(env, args[0], nullptr, 0, &fileNameLen);
    if (fileNameLen == 0 || fileNameLen >= DLP_FILE_NAME_MAX_LEN) {
        return CreateErrorCodeResult(env, ERR_OH_INVALID_PARAMETER);
    }

    char *fileName = static_cast<char *>(malloc(fileNameLen + 1));
    if (fileName == nullptr) {
        return CreateErrorCodeResult(env, ERR_OH_OUT_OF_MEMORY);
    }
    napi_get_value_string_utf8(env, args[0], fileName, fileNameLen + 1, &fileNameLen);

    char *originalFileName = nullptr;
    DLP_ErrCode ret = OH_DLP_GetOriginalFileName(fileName, &originalFileName);
    free(fileName);

    if (ret != ERR_OH_SUCCESS) {
        return CreateErrorCodeResult(env, ret);
    }

    napi_value result = nullptr;
    napi_create_string_utf8(env, originalFileName, NAPI_AUTO_LENGTH, &result);
    free(originalFileName);
    return result;
}

// 查询当前应用是否运行在 DLP 沙箱环境。isInSandbox 为 true 表示在沙箱，false 表示不在。
// 返回：0 成功，19100011 系统服务工作异常，19100012 内存申请失败。
static napi_value IsInSandbox(napi_env env, napi_callback_info info)
{
    bool isInSandbox = false; // true 表示当前应用在沙箱中，false 表示应用不在沙箱

    DLP_ErrCode ret = OH_DLP_IsInSandbox(&isInSandbox);
    if (ret != ERR_OH_SUCCESS) {
        return CreateErrorCodeResult(env, ret);
    }

    napi_value result = nullptr;
    napi_get_boolean(env, isInSandbox, &result);
    return result;
}

// 设置沙箱应用配置信息。configInfo 为 JSON 格式字符串。该接口在 DLP 沙箱应用中不可调用，沙箱应用返回 19100007。
// 返回：0 成功，19100001 入参错误，19100007 DLP沙箱应用不允许调用此接口，19100011 系统服务工作异常，19100018 应用未授权。
static napi_value SetSandboxAppConfig(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    if (argc < 1) {
        return CreateErrorCodeResult(env, ERR_OH_INVALID_PARAMETER);
    }

    size_t configLen = 0;
    napi_get_value_string_utf8(env, args[0], nullptr, 0, &configLen);
    if (configLen == 0) {
        return CreateErrorCodeResult(env, ERR_OH_INVALID_PARAMETER);
    }

    char *configInfo = static_cast<char *>(malloc(configLen + 1));
    if (configInfo == nullptr) {
        return CreateErrorCodeResult(env, ERR_OH_OUT_OF_MEMORY);
    }
    napi_get_value_string_utf8(env, args[0], configInfo, configLen + 1, &configLen);

    DLP_ErrCode ret = OH_DLP_SetSandboxAppConfig(configInfo);
    free(configInfo);

    return CreateErrorCodeResult(env, ret);
}

// 获取沙箱应用配置信息。configInfo 为输出参数，由系统分配内存，使用后必须调用 free() 释放。
// 返回：0 成功，19100011 系统服务工作异常，19100012 内存申请失败，19100018 应用未授权。
static napi_value GetSandboxAppConfig(napi_env env, napi_callback_info info)
{
    char *configInfo = nullptr; // 输出 JSON 化后的沙箱应用配置信息

    DLP_ErrCode ret = OH_DLP_GetSandboxAppConfig(&configInfo);
    if (ret != ERR_OH_SUCCESS) {
        return CreateErrorCodeResult(env, ret);
    }

    napi_value result = nullptr;
    napi_create_string_utf8(env, configInfo, NAPI_AUTO_LENGTH, &result);
    free(configInfo);
    return result;
}

// 清理沙箱应用配置信息。该接口在 DLP 沙箱应用中不可调用，沙箱应用返回 19100007。
// 返回：0 成功，19100007 DLP沙箱应用不允许调用此接口，19100011 系统服务工作异常，19100018 应用未授权。
static napi_value CleanSandboxAppConfig(napi_env env, napi_callback_info info)
{
    DLP_ErrCode ret = OH_DLP_CleanSandboxAppConfig();
    return CreateErrorCodeResult(env, ret);
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        {"getDlpPermissionInfo", nullptr, GetDlpPermissionInfo, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"getOriginalFileName", nullptr, GetOriginalFileName, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"isInSandbox", nullptr, IsInSandbox, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"setSandboxAppConfig", nullptr, SetSandboxAppConfig, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"getSandboxAppConfig", nullptr, GetSandboxAppConfig, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"cleanSandboxAppConfig", nullptr, CleanSandboxAppConfig, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module dlpModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "dlp",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterDlpModule(void)
{
    napi_module_register(&dlpModule);
}
