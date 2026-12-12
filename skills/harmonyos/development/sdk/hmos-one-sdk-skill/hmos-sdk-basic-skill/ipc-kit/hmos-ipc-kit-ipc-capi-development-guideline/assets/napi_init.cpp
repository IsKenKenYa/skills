#include "napi/native_api.h"
#include "ipc_proxy.h"

static napi_value CreateNativeChildProcess(napi_env env, napi_callback_info info) {
    int32_t ret = CreateNativeChildProcess();
    napi_value result;
    napi_create_int32(env, ret, &result);
    return result;
}

static napi_value AddViaIpc(napi_env env, napi_callback_info info) {
    size_t argc = 2;
    napi_value args[2];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    int32_t a = 0;
    int32_t b = 0;
    napi_get_value_int32(env, args[0], &a);
    napi_get_value_int32(env, args[1], &b);

    int32_t result = AddViaIpc(a, b);
    napi_value napiResult;
    napi_create_int32(env, result, &napiResult);
    return napiResult;
}

static napi_value IsRemoteDead(napi_env env, napi_callback_info info) {
    bool isDead = IsIpcRemoteDead();
    napi_value result;
    napi_get_boolean(env, isDead, &result);
    return result;
}

static napi_value RequestExitChildProcess(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value args[1];
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

    int32_t exitCode = 0;
    napi_get_value_int32(env, args[0], &exitCode);

    bool success = RequestExitChildProcessViaIpc(exitCode);
    napi_value result;
    napi_get_boolean(env, success, &result);
    return result;
}

static napi_value CleanupIpcResources(napi_env env, napi_callback_info info) {
    CleanupIpcResources();
    napi_value undefined;
    napi_get_undefined(env, &undefined);
    return undefined;
}

static napi_value GetIpcStatus(napi_env env, napi_callback_info info) {
    const char* status = GetIpcStatus();
    napi_value result;
    napi_create_string_utf8(env, status, NAPI_AUTO_LENGTH, &result);
    return result;
}

EXTERN_C_START
// NAPI模块初始化：注册导出函数，供ArkTS侧通过libentry.so导入调用
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"createNativeChildProcess", nullptr, CreateNativeChildProcess, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"addViaIpc", nullptr, AddViaIpc, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"isRemoteDead", nullptr, IsRemoteDead, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"requestExitChildProcess", nullptr, RequestExitChildProcess, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"cleanupIpcResources", nullptr, CleanupIpcResources, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"getIpcStatus", nullptr, GetIpcStatus, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

// nm_modname必须为"entry"，对应ArkTS导入路径libentry.so
static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

// 使用__attribute__((constructor))在库加载时自动注册NAPI模块
extern "C" __attribute__((constructor)) void RegisterEntryModule(void) {
    napi_module_register(&demoModule);
}
