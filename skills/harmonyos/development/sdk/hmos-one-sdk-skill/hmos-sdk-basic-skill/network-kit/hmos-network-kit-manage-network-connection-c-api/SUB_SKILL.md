---
name: hmos-network-kit-manage-network-connection-c-api
description: 管理网络连接状态查询,支持获取默认网络、查询网络能力集、获取连接信息等,C API实现,适用于Native层网络管理场景
---

# 管理网络连接(C/C++)技能

## 功能描述

本技能实现HarmonyOS网络连接管理功能,通过NetConnection模块的C API提供常用网络信息查询能力。包括查询默认激活网络、获取网络连接属性、查询网络能力集、获取HTTP代理配置、DNS解析等功能。需要创建Native C++工程,通过NAPI封装后供ArkTS层调用,适用于需要精确控制网络状态的Native应用场景。

## 使用场景

### 触发词
- "管理网络连接"
- "查询网络状态"
- "获取默认网络"
- "Native网络管理"
- "C API网络查询"
- "获取网络能力"
- "查询网络连接属性"

### 能做
- 查询设备是否有默认激活网络
- 获取默认激活的数据网络ID
- 查询网络连接属性(链路信息)
- 查询网络能力集
- 获取默认HTTP代理配置
- 通过netId进行DNS解析
- 查询所有激活的数据网络列表
- 注册/注销自定义DNS解析器
- 设置/获取PAC脚本地址
- 查询网络探测结果和跟踪路由

### 绝不做
- 不执行网络连接建立操作
- 不修改网络配置(除代理配置外)
- 不处理非Native层的网络管理
- 不执行网络数据传输操作
- 不替代ArkTS层的网络管理接口

### 补充
- 需要申请ohos.permission.GET_NETWORK_INFO权限(查询网络信息)
- 部分接口需要ohos.permission.INTERNET权限(DNS相关)
- 需要通过NAPI封装才能在ArkTS层调用
- 仅适用于API version 11及以上
- 探测和跟踪路由接口(API 20)需要额外权限

## 调用规范和规则

### 输入约束
- API调用前必须初始化NetConn_NetHandle结构体
- DNS查询host参数必须是有效的域名或IP地址
- 网络探测destination必须是有效的域名或IP
- 探测持续时间duration最大不超过系统限制
- 所有指针参数必须有效且非NULL(除非明确允许)
- 字符长度:host名不超过255字符,serv不超过32字符

### 执行约束
- 单次API调用最大耗时:5秒(网络探测除外)
- 最大迭代次数:1次(不重试,直接返回结果)
- DNS解析结果必须手动释放(调用OH_NetConn_FreeDnsResult)
- 回调注册上限:系统默认限制(参考错误码2101022)
- 网络探测避免在主流程调用,防止UI卡顿
- API调用频次:无限制,但需遵循系统调度规则

### 内容约束
- 禁止生成:网络连接建立、数据传输相关代码
- 禁止使用高危函数:eval、exec、system等
- 禁止操作:修改系统网络配置(除允许的代理配置)
- 必须包含权限检查代码
- 必须包含参数有效性校验
- 必须包含错误码处理逻辑

### 降级约束
- 网络服务不可达(2100002):提示用户检查网络状态并稍后重试
- 缺少权限(201):提示用户申请相应权限并检查权限配置
- 参数错误(401):提示用户检查参数有效性并修正
- 内部错误(2100003):记录日志并提示用户联系技术支持
- DNS解析失败:尝试使用备用DNS或提示用户检查网络连接
- 网络探测超时:减少探测次数或延长超时时间

## 调用流程和步骤

### 步骤1:准备阶段

**前置校验**:
1. 检查是否有默认激活网络(调用OH_NetConn_HasDefaultNet)
2. 验证权限配置(ohos.permission.GET_NETWORK_INFO)
3. 初始化必要的结构体(NetConn_NetHandle等)
4. 准备错误码处理变量

**参数准备**:
```c
// C示例
#include "network/netmanager/net_connection.h"
#include "network/netmanager/net_connection_type.h"
#include "napi/native_api.h"

// 初始化网络句柄
NetConn_NetHandle netHandle;
int32_t result = 0;
int32_t hasDefaultNet = 0;

// 检查默认网络
result = OH_NetConn_HasDefaultNet(&hasDefaultNet);
if (result != NETMANAGER_SUCCESS) {
    // 处理错误
    return result;
}

if (hasDefaultNet == 0) {
    // 无默认网络,处理降级场景(返回业务错误码或走降级逻辑)
    return -1;
}
```

### 步骤2:调用API

**示例代码-获取默认网络**:
```c
// 获取默认网络的函数(NAPI封装)
static napi_value GetDefaultNet(napi_env env, napi_callback_info info)
{
    size_t argc = 1;
    napi_value args[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    
    int32_t param;
    napi_get_value_int32(env, args[0], &param);
    
    NetConn_NetHandle netHandle;
    int32_t result;
    
    if (param == 0) {
        result = OH_NetConn_GetDefaultNet(NULL);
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
    int32_t defaultNetId;
    NetConn_NetHandle netHandle;
    
    int32_t result = OH_NetConn_GetDefaultNet(&netHandle);
    if (result != NETMANAGER_SUCCESS) {
        // 返回错误码
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    defaultNetId = netHandle.netId;
    
    napi_value netIdValue;
    napi_create_int32(env, defaultNetId, &netIdValue);
    return netIdValue;
}
```

**示例代码-查询网络能力**:
```c
// 查询网络能力集
static napi_value GetNetCapabilities(napi_env env, napi_callback_info info)
{
    NetConn_NetHandle netHandle;
    NetConn_NetCapabilities netCapabilities;
    
    // 获取默认网络
    int32_t result = OH_NetConn_GetDefaultNet(&netHandle);
    if (result != NETMANAGER_SUCCESS) {
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    // 查询网络能力
    result = OH_NetConn_GetNetCapabilities(&netHandle, &netCapabilities);
    if (result != NETMANAGER_SUCCESS) {
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    // 返回能力信息(需要转换为napi_value)
    napi_value capabilitiesObj;
    napi_create_object(env, &capabilitiesObj);
    
    // 设置属性...
    // (具体属性根据NetConn_NetCapabilities结构体定义)
    
    return capabilitiesObj;
}
```

**示例代码-查询连接属性**:
```c
// 查询网络连接属性
static napi_value GetConnectionProperties(napi_env env, napi_callback_info info)
{
    NetConn_NetHandle netHandle;
    NetConn_ConnectionProperties prop;
    
    int32_t result = OH_NetConn_GetDefaultNet(&netHandle);
    if (result != NETMANAGER_SUCCESS) {
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    result = OH_NetConn_GetConnectionProperties(&netHandle, &prop);
    if (result != NETMANAGER_SUCCESS) {
        napi_value errorValue;
        napi_create_int32(env, result, &errorValue);
        return errorValue;
    }
    
    // 返回连接属性
    napi_value propertiesObj;
    napi_create_object(env, &propertiesObj);
    
    // 设置属性...
    // (包含linkAddresses, linkRoutes, dnsAddresses等)
    
    return propertiesObj;
}
```

### 步骤3:错误处理

```c
// 错误处理代码(通用)
int32_t handleNetworkError(int32_t errorCode) {
    switch (errorCode) {
        case NETMANAGER_SUCCESS:
            printf("操作成功\n");
            break;
        case NETMANAGER_ERR_PERMISSION_DENIED:
            printf("缺少权限:需要ohos.permission.GET_NETWORK_INFO\n");
            break;
        case NETMANAGER_ERR_PARAMETER_ERROR:
            printf("参数错误:检查参数有效性\n");
            break;
        case NETMANAGER_ERR_OPERATION_FAILED:
            printf("无法连接到网络服务\n");
            break;
        case NETMANAGER_ERR_INTERNAL_ERROR:
            printf("内部系统错误\n");
            break;
        default:
            printf("未知错误:%d\n", errorCode);
            break;
    }
    return errorCode;
}

// ArkTS层错误处理示例
enum ReturnCode {
    SUCCESS = 0,
    MISSING_PERMISSION = 201,
    PARAMETER_ERROR = 401,
    OPERATION_FAILED = 2100002,
    INTERNAL_ERROR = 2100003
}

// 在ArkTS中处理返回码
function handleResult(codeNumber: number): void {
    switch (codeNumber) {
        case ReturnCode.SUCCESS:
            hilog.info(0x0000, 'testTag', '操作成功');
            break;
        case ReturnCode.MISSING_PERMISSION:
            hilog.info(0x0000, 'testTag', '缺少权限,请检查权限配置');
            break;
        case ReturnCode.PARAMETER_ERROR:
            hilog.info(0x0000, 'testTag', '参数错误,请检查参数有效性');
            break;
        case ReturnCode.OPERATION_FAILED:
            hilog.info(0x0000, 'testTag', '无法连接服务,请检查网络');
            break;
        case ReturnCode.INTERNAL_ERROR:
            hilog.info(0x0000, 'testTag', '内部错误,请联系技术支持');
            break;
        default:
            hilog.info(0x0000, 'testTag', '未知错误:' + codeNumber);
            break;
    }
}
```

### 步骤4:降级处理

```c
// 降级处理代码
async function fallbackNetworkQuery(): Promise<void> {
    try {
        // 主方案:查询网络信息
        const netId = testNetManager.NetId();
        if (netId <= 0) {
            // 降级方案1:提示用户检查网络连接
            hilog.warn(0x0000, 'testTag', '无法获取网络ID,请检查网络连接');
            return;
        }
        
        // 成功获取网络ID,继续处理
        hilog.info(0x0000, 'testTag', '成功获取网络ID:' + netId);
        
    } catch (error) {
        // 降级方案2:记录错误并提示用户
        hilog.error(0x0000, 'testTag', '网络查询失败:' + error.message);
        
        // 最终降级方案:提示用户稍后重试
        hilog.warn(0x0000, 'testTag', '请稍后重试或联系技术支持');
    }
}

// 网络服务不可达降级处理
function handleServiceUnreachable(): void {
    hilog.warn(0x0000, 'testTag', '网络服务不可达');
    
    // 建议:
    // 1. 检查网络连接状态
    // 2. 等待5-10秒后重试
    // 3. 如果持续失败,重启应用或设备
}

// DNS解析失败降级处理
function handleDnsFailure(): void {
    hilog.warn(0x0000, 'testTag', 'DNS解析失败');
    
    // 降级方案:
    // 1. 使用备用DNS服务器(如8.8.8.8)
    // 2. 直接使用IP地址访问
    // 3. 提示用户检查网络配置
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 0 | 成功 | 正常处理返回结果 |
| 201 | 缺少权限 | 在module.json5中添加ohos.permission.GET_NETWORK_INFO或ohos.permission.INTERNET权限 |
| 401 | 参数错误 | 检查参数有效性,确保指针非NULL,参数类型正确 |
| 2100002 | 无法连接到服务 | 检查网络状态,稍后重试,或重启网络服务 |
| 2100003 | 内部错误 | 记录日志,联系技术支持,检查系统状态 |
| 2101008 | 回调已注册 | 注销旧回调后重新注册,或使用不同的回调ID |
| 2101022 | 请求数超出最大值 | 减少并发请求数量,注销不必要的回调 |
| 2101007 | 回调不存在 | 检查callbackId是否正确,确保回调已注册 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt**(完整可用模板，位于 `entry/src/main/cpp/CMakeLists.txt`):
```cmake
cmake_minimum_required(VERSION 3.5.0)
project(netmanager_native)

set(CMAKE_CXX_STANDARD 17)

include_directories(${CMAKE_CURRENT_SOURCE_DIR})

add_library(netmanager SHARED
    napi_init.cpp
)

target_link_libraries(netmanager PUBLIC
    libace_napi.z.so
    libnet_connection.so
)
```
> 关键点:`add_library` 的目标名(`netmanager`)必须与 napi_module 的 `nm_modname` 一致；ArkTS 层通过 `import netmanager from 'libnetmanager.so'` 导入。SDK 头文件位于 sysroot，无需手动拼凑 NAPI_LIB_PATH。

**头文件**:
```c
#include "napi/native_api.h"
#include "network/netmanager/net_connection.h"
#include "network/netmanager/net_connection_type.h"
```

**权限配置**(module.json5):
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_NETWORK_INFO",
        "reason": "用于查询网络连接状态和信息"
      },
      {
        "name": "ohos.permission.INTERNET",
        "reason": "用于DNS解析和网络探测"
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS SDK: API version 11及以上(基础功能，OH_NetConn_HasDefaultNet/GetDefaultNet/GetNetCapabilities/GetConnectionProperties/GetDefaultHttpProxy/GetAllNets/GetAddrInfo)
- HarmonyOS SDK: API version 12及以上(代理回调、BindSocket、网络状态监听 RegisterNetConnCallback)
- HarmonyOS SDK: API version 13及以上(新版 OH_NetConn_RegisterDnsResolver)
- HarmonyOS SDK: API version 15及以上(PAC脚本 OH_NetConn_SetPacUrl/GetPacUrl)
- HarmonyOS SDK: API version 20及以上(探测 OH_NetConn_QueryProbeResult 和跟踪路由 OH_NetConn_QueryTraceRoute)
- 实测通过版本:DevEco Studio 6.1.1(对应 API 24 / targetSdkVersion 6.1.1(24) / modelVersion 6.1.1)，node v24.14.1
- 首次构建含 ohpm install + hvigor sync + CMake 配置 + ninja 编译，约 20-60 秒

### 路径长度与构建工作流(关键)

**问题**:当工作目录路径较深时，CMake 生成的对象文件路径(.o)会超过 250 字符上限(CMAKE_OBJECT_PATH_MAX)，导致 `BuildNativeWithCmake` 失败，报错 `The object file directory has 271 characters. The maximum full path to an object file is 250 characters`。

**解决方案**(实测有效):
1. 创建 Windows junction 将长路径映射为短路径:`cmd /c mklink /J "C:\xxx" "<长工作目录>"`
2. 在 junction 路径下用 copy-template.mjs 创建工程
3. 将源码镜像到更短的构建路径用于编译:`robocopy "C:\xxx" "C:\xxx" /E /XD .cxx build .hvigor node_modules oh_modules`
4. 在短路径下执行构建(workdir 设为 `C:\xxx`)
5. 构建产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap` 和 `entry/build/default/intermediates/cmake/default/obj/arm64-v8a/libnetmanager.so`

> 源码文件直接写入 junction 路径(等同真实工作目录)，构建在镜像短路径进行，源码改动后重新 robocopy 同步即可。

### Native 模块命名一致性

NAPI 原生模块三处命名必须严格一致:
1. CMakeLists.txt 中 `add_library(netmanager SHARED ...)` 的目标名
2. napi_init.cpp 中 `static napi_module demoModule = { .nm_modname = "netmanager", ... }` 的 nm_modname
3. ArkTS 导入 `import netmanager from 'libnetmanager.so'` 的库名(自动加 `lib` 前缀和 `.so` 后缀)
4. 类型声明文件路径:`entry/src/main/ets/types/libnetmanager.so/libnetmanager.d.ts`

不一致会导致 ArkTS 层 `Cannot read property 'xxx' of undefined` 或链接失败。

### 原生构建配置

`entry/build-profile.json5` 必须添加 `externalNativeOptions` 启用 C++ 编译:
```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": "-std=c++17 -fno-exceptions -fno-rtti",
      "cFlags": ""
    }
  }
}
```

### 结构体字段正确用法(易错点)

`NetConn_NetCapabilities` 和 `NetConn_ConnectionProperties` 的字段多为定长数组+实际长度:
- `bearerTypes[NETCONN_MAX_BEARER_TYPE_SIZE]` + `bearerTypesSize`(不是标量 int32)
- `netCaps[NETCONN_MAX_CAP_SIZE]` + `netCapsSize`
- `netAddrList[NETCONN_MAX_ADDR_SIZE]` + `netAddrListSize`
- `dnsList` + `dnsListSize`、`routeList` + `routeListSize`、`exclusionList` + `exclusionListSize`

遍历时必须用对应的 `*Size` 字段控制循环次数，直接用 `netCapabilities.bearerTypes` 当标量读取是错误用法。完整结构体定义见 `network/netmanager/net_connection_type.h`。

### 推荐返回值模式

复杂结构体(连接属性、能力集)建议用 `std::ostringstream` 拼装 JSON 字符串后通过 `napi_create_string_utf8` 返回，ArkTS 层 `JSON.parse` 解析。相比手动构造 napi_object，此模式更健壮、不易因字段类型不匹配导致崩溃，且便于 UI 展示。原生层无需依赖 hilog，所有诊断信息走 JSON 返回。

### 常见编译问题

**问题1:找不到net_connection.h头文件**
```
fatal error: network/netmanager/net_connection.h: No such file or directory
```
**解决方法**:确保NDK版本正确(r12+),检查HarmonyOS SDK是否包含Network Kit

**问题2:链接libnet_connection.so失败**
```
undefined reference to 'OH_NetConn_GetDefaultNet'
```
**解决方法**:在CMakeLists.txt中添加libnet_connection.so依赖,确保target_link_libraries中包含该库

**问题3:权限缺失导致运行时错误**
```
返回码201:缺少权限
```
**解决方法**:在module.json5中添加ohos.permission.GET_NETWORK_INFO权限配置

**问题4:NAPI封装错误**
```
TypeError: Cannot read property 'NetId' of undefined
```
**解决方法**:确保NAPI模块正确注册(nm_modname与CMakeLists.txt一致),检查Init函数是否正确导出

**问题5:网络服务不可达**
```
返回码2100002:无法连接到服务
```
**解决方法**:检查设备网络连接状态,确保网络服务正常运行,可能需要重启设备

**问题6:CMake 对象文件路径超长**
```
CMake Warning: The object file directory ... has 271 characters.
The maximum full path to an object file is 250 characters (CMAKE_OBJECT_PATH_MAX).
ninja: error: build.ninja:30: loading 'CMakeFiles/rules.ninja'
ERROR: Failed :entry:default@BuildNativeWithCmake... Error Code: 00308018
```
**解决方法**:工作目录路径过深导致。创建 Windows junction 映射为短路径(`mklink /J C:\xxx <长路径>`)，再将源码 robocopy 到 `C:\xxx` 等短路径下执行构建。详见上文"路径长度与构建工作流"。

**问题7:结构体字段误用导致编译错误或运行时崩溃**
```
error: no viable conversion from 'NetConn_NetBearerType[32]' to 'int32_t'
```
**解决方法**:`bearerTypes`、`netCaps` 等是定长数组，必须配合 `bearerTypesSize`/`netCapsSize` 遍历，不能当标量直接 `napi_create_int32`。参考 `net_connection_type.h` 的结构体定义。

**问题8:ArkTS 导入 NAPI 模块报错或 undefined**
```
ArkTS:WARN: Currently module for 'libnetmanager.so' is not verified.
TypeError: Cannot read property 'hasDefaultNet' of undefined
```
**解决方法**:(1)该 WARN 为良性提示，提供 `.d.ts` 即可；(2)若报 undefined，检查 `nm_modname` 与 `add_library` 目标名是否一致，`.d.ts` 是否位于 `ets/types/lib<modname>.so/lib<modname>.d.ts`。

**问题9:entry/build-profile.json5 未配置原生构建**
```
> hvigor Finished :entry:default@BuildJS... 
(缺少 BuildNativeWithCmake / BuildNativeWithNinja 步骤，libnetmanager.so 不生成)
```
**解决方法**:在 `entry/build-profile.json5` 的 `buildOption` 中添加 `externalNativeOptions.path` 指向 `./src/main/cpp/CMakeLists.txt`，并设置 `cppFlags: "-std=c++17 -fno-exceptions -fno-rtti"`。

**问题10:权限缺失导致运行时返回 201**
```
{"status":"error","code":201,"name":"PERMISSION_DENIED"}
```
**解决方法**:在 `module.json5` 的 `requestPermissions` 中声明 `ohos.permission.GET_NETWORK_INFO`(查询网络信息)和 `ohos.permission.INTERNET`(DNS 解析 OH_NetConn_GetAddrInfo)。每个权限需配 `reason`(`$string:xxx`)和 `usedScene`(abilities + when:"inuse")，并在 `string.json` 中添加对应 reason 字符串。

## 常见问题与解决方法

### Q1:如何判断设备是否有网络连接?
**原因**:需要先查询默认网络是否存在
**解决方法**:
- 调用OH_NetConn_HasDefaultNet检查是否有默认激活网络
- 如果返回值为0且hasDefaultNet为1,则设备有网络连接
- 如果hasDefaultNet为0,则设备无网络连接,需提示用户检查网络

### Q2:获取到的netId为负数或0,是否正常?
**原因**:netId为网络标识符,有效值应为正整数
**解决方法**:
- netId <= 0 表示获取失败或无默认网络
- 先调用OH_NetConn_HasDefaultNet检查网络状态
- 检查权限配置是否正确
- 检查返回码是否为NETMANAGER_SUCCESS(0)

### Q3:如何查询网络类型(WiFi/蜂窝)?
**原因**:需要通过网络能力集判断网络类型
**解决方法**:
- 调用OH_NetConn_GetNetCapabilities获取能力集
- 检查NetConn_NetCapabilities结构体中的网络类型标志
- 参考NetConn_NetCapType定义判断网络类型

### Q4:DNS解析结果如何释放?
**原因**:DNS解析结果由系统分配内存,需手动释放
**解决方法**:
- 调用OH_NetConn_FreeDnsResult释放DNS结果
- 传入addrinfo链表头指针
- 在使用完DNS结果后立即释放,避免内存泄漏

### Q5:如何处理网络探测导致的UI卡顿?
**原因**:网络探测涉及网络IO操作,耗时较长
**解决方法**:
- 避免在主线程/UI线程调用探测接口
- 使用异步线程或Worker线程进行探测
- 设置合理的探测时长duration(建议5-10秒)
- 探测完成后通过回调通知UI更新

### Q6:部分API已废弃,应该使用哪个?
**原因**:API版本更新,旧接口被废弃
**解决方法**:
- OHOS_NetConn_RegisterDnsResolver(废弃)->使用OH_NetConn_RegisterDnsResolver
- OHOS_NetConn_UnregisterDnsResolver(废弃)->使用OH_NetConn_UnregisterDnsResolver
- 查看API文档中的废弃版本和替代接口说明
- 使用最新版本的API,确保兼容性

### Q7:如何正确申请权限?
**原因**:不同接口需要不同权限
**解决方法**:
- 查询网络信息:ohos.permission.GET_NETWORK_INFO
- DNS解析和网络探测:ohos.permission.INTERNET
- PAC脚本设置:ohos.permission.SET_PAC_URL
- 跟踪路由:ohos.permission.LOCATION + ohos.permission.ACCESS_NET_TRACE_INFO
- 在module.json5中添加相应权限配置
- 部分权限需要用户授权(动态权限)

### Q8:NAPI模块注册失败怎么办?
**原因**:模块名称不一致或注册函数错误
**解决方法**:
- 确保demoModule.nm_modname与CMakeLists.txt中的库名一致
- 检查RegisterEntryModule是否正确调用napi_module_register
- 确保Init函数正确导出napi_property_descriptor
- 检查extern "C"声明是否正确(C++工程)

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "networkInfo": {
    "hasDefaultNet": true,
    "defaultNetId": 123,
    "connectionProperties": {
      "linkAddresses": ["192.168.1.100"],
      "dnsAddresses": ["8.8.8.8"],
      "linkRoutes": ["192.168.1.0/24"]
    },
    "netCapabilities": {
      "bearerTypes": ["WiFi"],
      "networkCap": ["INTERNET"]
    }
  },
  "apiUsed": [
    "OH_NetConn_HasDefaultNet",
    "OH_NetConn_GetDefaultNet",
    "OH_NetConn_GetConnectionProperties",
    "OH_NetConn_GetNetCapabilities"
  ],
  "permissions": [
    "ohos.permission.GET_NETWORK_INFO"
  ],
  "executionTime": "0.5s",
  "deviceInfo": {
    "apiVersion": 11,
    "networkStatus": "connected"
  }
}
```

## 参考文档

- [API开发指南](references/native-netmanager-guidelines.md)
- [API参考说明](references/capi-net-connection-h.md)

## 完整示例代码

### 技能资源文件(随技能提供)
- [C++示例(NAPI封装)](assets/native_netmanager_example.cpp)
- [ArkTS调用示例](assets/arkts_netmanager_example.ets)
- [CMakeLists.txt配置](assets/cmakelists_template.txt)
- [权限配置示例](assets/module_json5_template.json)
