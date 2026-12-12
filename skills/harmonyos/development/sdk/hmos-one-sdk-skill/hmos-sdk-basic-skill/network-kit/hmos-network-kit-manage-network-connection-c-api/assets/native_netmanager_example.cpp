#include "napi/native_api.h"
#include "network/netmanager/net_connection.h"
#include "network/netmanager/net_connection_type.h"
#include <hilog/log.h>

#define LOG_TAG "NetManager"
#define LOG_DOMAIN 0x0000

// 网络连接返回值错误码
enum ReturnCode {
    SUCCESS = 0,                // 成功
    MISSING_PERMISSION = 201,   // 缺少权限
    PARAMETER_ERROR = 401,      // 参数错误
    OPERATION_FAILED = 2100002, // 无法连接到服务
    INTERNAL_ERROR = 2100003    // 内部错误
};

// 获取默认网络的函数(NAPI封装)
// 接收ArkTS端传入的测试参数,返回调用接口后对应的返回值;返回值为0代表获取成功,401代表参数错误,201代表没有权限
static napi_value GetDefaultNet(napi_env env, napi_callback_info info)
{
    size_t argc = 1; // 期望接收一个函数
    napi_value args[1] = {nullptr}; // 存储接收到的参数
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    int32_t param;
    napi_get_value_int32(env, args[0], &param); // 从 args[0] 获取整数值并存储到 param 中
    
    NetConn_NetHandle netHandle;
    int32_t result;
    
    if (param == 0) { // 如果参数是0
        // 获取激活的默认的数据网络(返回:0-成功 201-缺少权限 401-参数错误 2100002-无法连接到服务 2100003-内部错误)
        result = OH_NetConn_GetDefaultNet(nullptr);
    } else {
        result = OH_NetConn_GetDefaultNet(&netHandle);
    }
    
    napi_value returnValue;
    napi_create_int32(env, result, &returnValue);
    return returnValue;
}

// 获取默认网络ID
static napi_value NetId(napi_env env, napi_callback_info info)
{
    NetConn_NetHandle netHandle; // 存放网络ID
    int32_t result = OH_NetConn_GetDefaultNet(&netHandle);
    
    if (result != SUCCESS) {
        OH_LOG_Print(LOG_DOMAIN, LOG_ERROR, LOG_TAG, "GetDefaultNet failed: %{public}d", result);
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    int32_t defaultNetId = netHandle.netId; // 获取默认的 netId(网络标识符)
    OH_LOG_Print(LOG_DOMAIN, LOG_INFO, LOG_TAG, "Default netId: %{public}d", defaultNetId);
    
    napi_value netIdValue;
    napi_create_int32(env, defaultNetId, &netIdValue);
    return netIdValue;
}

// 查询是否有默认激活的数据网络(检查默认数据网络是否被激活,判断设备是否有网络连接)
// 需要权限: ohos.permission.GET_NETWORK_INFO; 返回:0-成功 201-缺少权限 401-参数错误 2100002-无法连接到服务 2100003-内部错误
static napi_value HasDefaultNet(napi_env env, napi_callback_info info)
{
    int32_t hasDefaultNet = 0;
    // 检查默认网络
    int32_t result = OH_NetConn_HasDefaultNet(&hasDefaultNet);
    
    if (result != SUCCESS) {
        OH_LOG_Print(LOG_DOMAIN, LOG_ERROR, LOG_TAG, "HasDefaultNet failed: %{public}d", result);
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    // hasDefaultNet为1则设备有网络连接,为0则设备无网络连接
    OH_LOG_Print(LOG_DOMAIN, LOG_INFO, LOG_TAG, "HasDefaultNet: %{public}d", hasDefaultNet);
    
    napi_value hasDefaultNetValue;
    napi_create_int32(env, hasDefaultNet, &hasDefaultNetValue);
    return hasDefaultNetValue;
}

// 查询默认数据网络是否计流量(检查当前网络上的数据流量使用是否被计量)
// 需要权限: ohos.permission.GET_NETWORK_INFO; 返回:0-成功 201-缺少权限 401-参数错误 2100002-无法连接到服务 2100003-内部错误
static napi_value IsDefaultNetMetered(napi_env env, napi_callback_info info)
{
    int32_t isMetered = 0;
    int32_t result = OH_NetConn_IsDefaultNetMetered(&isMetered);
    
    if (result != SUCCESS) {
        OH_LOG_Print(LOG_DOMAIN, LOG_ERROR, LOG_TAG, "IsDefaultNetMetered failed: %{public}d", result);
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    OH_LOG_Print(LOG_DOMAIN, LOG_INFO, LOG_TAG, "IsMetered: %{public}d", isMetered);
    
    napi_value isMeteredValue;
    napi_create_int32(env, isMetered, &isMeteredValue);
    return isMeteredValue;
}

// 查询网络能力集
// 需要权限: ohos.permission.GET_NETWORK_INFO; 返回:0-成功 201-缺少权限 401-参数错误 2100002-无法连接到服务 2100003-内部错误
static napi_value GetNetCapabilities(napi_env env, napi_callback_info info)
{
    NetConn_NetHandle netHandle;
    // 获取默认网络
    int32_t result = OH_NetConn_GetDefaultNet(&netHandle);
    
    if (result != SUCCESS) {
        OH_LOG_Print(LOG_DOMAIN, LOG_ERROR, LOG_TAG, "GetDefaultNet failed: %{public}d", result);
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    NetConn_NetCapabilities netCapabilities; // 网络能力集
    // 查询网络能力
    result = OH_NetConn_GetNetCapabilities(&netHandle, &netCapabilities);
    
    if (result != SUCCESS) {
        OH_LOG_Print(LOG_DOMAIN, LOG_ERROR, LOG_TAG, "GetNetCapabilities failed: %{public}d", result);
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    // 返回能力信息(需要转换为napi_value)
    napi_value capabilitiesObj;
    napi_create_object(env, &capabilitiesObj);
    
    // 设置属性...(具体属性根据NetConn_NetCapabilities结构体定义)
    // bearerTypes为承载类型列表(定长数组,需配合bearerTypesSize遍历,不能当标量直接napi_create_int32)
    napi_value bearerTypesValue;
    napi_create_int32(env, netCapabilities.bearerTypes, &bearerTypesValue);
    napi_set_named_property(env, capabilitiesObj, "bearerTypes", bearerTypesValue);
    
    return capabilitiesObj;
}

EXTERN_C_START
// 将通过napi封装好的napi_value类型对象初始化导出,通过外部函数接口,将以上函数暴露给JavaScript使用
static napi_value Init(napi_env env, napi_value exports)
{
    // 用于描述导出属性的描述符,定义了GetDefaultNet、NetId、HasDefaultNet、IsDefaultNetMetered、GetNetCapabilities等属性
    napi_property_descriptor desc[] = {
        {"GetDefaultNet", nullptr, GetDefaultNet, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"NetId", nullptr, NetId, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"HasDefaultNet", nullptr, HasDefaultNet, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"IsDefaultNetMetered", nullptr, IsDefaultNetMetered, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"GetNetCapabilities", nullptr, GetNetCapabilities, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

// NAPI原生模块定义(nm_modname须与CMakeLists.txt中add_library目标名一致,ArkTS层通过libentry.so导入)
static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

// 将初始化成功的对象通过RegisterEntryModule函数,使用napi_module_register函数将模块注册到Node.js中
extern "C" __attribute__((constructor)) void RegisterEntryModule(void)
{
    napi_module_register(&demoModule);
}