---
name: hmos-ipc-kit-ipc-capi-development-guideline
description: 实现C/C++进程间IPC/RPC通信，支持Stub对象创建、Proxy对象通信、死亡监听，数据序列化大小不超过204800字节，适用于Native子进程通信场景
---

# IPC与RPC通信开发指导(C/C++)技能

## 功能描述

本技能提供基于IPC Kit C API的进程间通信开发能力，实现运行在不同进程间的Proxy和Stub对象互相通信。包含Stub对象创建与销毁、Proxy对象请求发送与响应、数据序列化/反序列化、远端对象死亡监听等核心功能。

**核心能力**：
- 创建和管理OHIPCRemoteStub对象，用于接收远端请求
- 通过OHIPCRemoteProxy发送IPC请求，实现同步/异步通信
- 使用OHIPCParcel进行数据序列化和反序列化
- 注册远端对象死亡监听，感知Stub对象生命周期
- 接口描述符校验，确保通信安全

**适用场景**：Native子进程与主进程通信、跨进程服务调用、进程间数据传递

**技术特点**：C API接口，适用于Native层开发，支持同步和异步请求模式

## 使用场景

### 触发词
- "IPC通信"
- "进程间通信"
- "RPC通信"
- "Native进程通信"
- "Stub和Proxy通信"
- "IPC C API"

### 能做
- 创建OHIPCRemoteStub对象接收远端请求
- 使用OHIPCRemoteProxy发送IPC请求到Stub端
- 序列化/反序列化int8/int16/int32/int64/float/double/string等数据类型
- 监听远端Stub对象死亡状态
- 实现子进程与主进程的IPC通信
- 读写文件描述符进行跨进程文件传递
- 接口描述符校验确保通信身份安全

### 绝不做
- 不支持ArkTS语言开发（仅支持C/C++）
- 不直接提供获取通信代理对象的能力（该功能由Ability Kit提供）
- 不处理超出204800字节的数据序列化
- 不支持超出[0x01, 0x00ffffff]范围的命令字code
- 不替代Ability Kit的Native子进程创建功能

### 补充
- IPC CAPI接口不直接提供获取通信代理对象的能力，需要通过Ability Kit的OH_Ability_CreateNativeChildProcess创建子进程并获取Proxy对象
- Proxy端和Stub端需要使用相同的code定义和接口描述符
- 建议耗时操作转移到独立线程处理，避免长时间阻塞回调线程
- IPC对象使用完毕后需要调用OH_IPCRemoteProxy_Destroy/OH_IPCRemoteStub_Destroy释放资源

## 调用规范和规则

### 输入约束
- 数据序列化大小：最大204800字节
- 命令字code范围：[0x01, 0x00ffffff]
- 用户自定义错误码范围：[1909001, 1909999]
- 接口描述符：不能为空字符串
- OHIPCParcel对象：不能为空指针

### 执行约束
- 最大耗时：根据业务场景设置timeout参数（同步请求时option.timeout）
- 最大迭代次数：避免死循环的请求处理
- API调用频次：建议time.sleep(0.1)间隔避免过频请求
- 内存管理：所有IPC对象使用完毕后必须调用对应的Destroy函数

### 内容约束
- 禁止生成：不生成超出数据大小限制的序列化代码
- 禁止使用高危函数：禁止在回调函数中使用阻塞式IO操作
- 禁止操作：禁止在OnRemoteRequest回调中释放data/reply对象
- 代码规范：必须校验参数非空，必须处理错误码

### 降级约束
- 网络失败：检查远端对象是否死亡（OH_IPCRemoteProxy_IsRemoteDead）
- 数据过大：提示用户分批传输或使用共享内存方案
- 内存分配失败：返回OH_IPC_MEM_ALLOCATOR_ERROR，释放已分配资源
- 远端对象死亡：触发死亡监听回调，清理本地资源

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认子进程动态库文件存在（如libchildprocesssample.so）
2. 确认接口描述符已定义（Proxy和Stub端一致）
3. 确认命令字code定义在[0x01, 0x00ffffff]范围内
4. 确认依赖库已链接：libipc_capi.so和libchild_process.so

**参数准备**：
```cpp
// C++示例
#include <IPCKit/ipc_kit.h>
#include <IPCKit/ipc_cremote_object.h>
#include <IPCKit/ipc_cparcel.h>
#include <IPCKit/ipc_error_code.h>
#include <AbilityKit/native_child_process.h>

// 定义接口描述符（Proxy和Stub端必须一致）
const char* interfaceToken = "testIpc";

// 定义命令字code（范围：[0x01, 0x00ffffff]）
constexpr uint32_t IPC_ID_ADD = 0x01;
constexpr uint32_t IPC_ID_REQUEST_EXIT_PROCESS = 0x02;
constexpr uint32_t IPC_ID_START_NATIVE_CHILD_PROCESS = 0x03;
```

### 步骤2：Stub侧实现（子进程）

**创建Stub对象**：
```cpp
// 创建OHIPCRemoteStub对象
class IpcStub {
public:
    IpcStub() {
        ipcStub_ = OH_IPCRemoteStub_Create("NativeChildIPCStubSample",
            IpcStub::OnRemoteRequest, IpcStub::OnRemoteObjectDestroy, this);
        if (ipcStub_ == nullptr) {
            // 创建失败处理
            printf("OH_IPCRemoteStub_Create failed\n");
        }
    }
    
    ~IpcStub() {
        if (ipcStub_ != nullptr) {
            OH_IPCRemoteStub_Destroy(ipcStub_);
            ipcStub_ = nullptr;
        }
    }
    
    OHIPCRemoteStub* GetIpcStub() { return ipcStub_; }
    
private:
    OHIPCRemoteStub* ipcStub_{nullptr};
    
    // Stub端请求处理回调函数
    static int OnRemoteRequest(uint32_t code, const OHIPCParcel* data, 
                               OHIPCParcel* reply, void* userData);
    
    // Stub对象销毁回调
    static void OnRemoteObjectDestroy(void* userData);
};
```

**实现请求处理回调**：
```cpp
int IpcStub::OnRemoteRequest(uint32_t code, const OHIPCParcel* data, 
                             OHIPCParcel* reply, void* userData) {
    // 参数校验
    if (userData == nullptr) {
        return OH_IPC_CHECK_PARAM_ERROR;
    }
    
    IpcStub* thiz = reinterpret_cast<IpcStub*>(userData);
    
    // 接口描述符校验
    if (!CheckInterfaceToken(data)) {
        return OH_IPC_CHECK_PARAM_ERROR;
    }
    
    int ret;
    switch (code) {
        case IPC_ID_ADD:
            ret = thiz->HandleAdd(data, reply);
            break;
        case IPC_ID_REQUEST_EXIT_PROCESS:
            ret = thiz->HandleRequestExitChildProcess(data, reply);
            break;
        case IPC_ID_START_NATIVE_CHILD_PROCESS:
            ret = thiz->HandleStartNativeChildProcess(data, reply);
            break;
        default:
            ret = OH_IPC_CODE_OUT_OF_RANGE;
            break;
    }
    return ret;
}
```

**接口描述符校验**：
```cpp
bool CheckInterfaceToken(const OHIPCParcel* data) {
    char* token;
    int32_t tokenLen;
    
    // 自定义内存分配器（限制最大128字节）
    auto OnIpcMemAlloc = [](int32_t len) -> void* {
        if (len > 128) {
            return nullptr;
        }
        return new (std::nothrow) char[len];
    };
    
    int ret = OH_IPCParcel_ReadInterfaceToken(data, &token, &tokenLen, OnIpcMemAlloc);
    if (ret != OH_IPC_SUCCESS) {
        return false;
    }
    
    // 校验接口描述符是否匹配
    bool tokenCheckRes = strcmp(token, interfaceToken) == 0;
    
    // 释放内存
    delete[] reinterpret_cast<char*>(token);
    return tokenCheckRes;
}
```

**处理具体请求示例**：
```cpp
int HandleAdd(const OHIPCParcel* data, OHIPCParcel* reply) {
    int32_t a = 0;
    int32_t b = 0;
    
    // 从data中读取参数
    if (OH_IPCParcel_ReadInt32(data, &a) != OH_IPC_SUCCESS ||
        OH_IPCParcel_ReadInt32(data, &b) != OH_IPC_SUCCESS) {
        return OH_IPC_PARCEL_READ_ERROR;
    }
    
    // 执行业务逻辑
    int32_t result = Add(a, b);
    
    // 将结果写入reply
    if (OH_IPCParcel_WriteInt32(reply, result) != OH_IPC_SUCCESS) {
        return OH_IPC_PARCEL_WRITE_ERROR;
    }
    
    return OH_IPC_SUCCESS;
}
```

**子进程导出函数**：
```cpp
extern "C" {
// 子进程连接回调，返回Stub对象
OHIPCRemoteStub* NativeChildProcess_OnConnect() {
    return g_ipcStubObj.GetIpcStub();
}

// 子进程主函数
void NativeChildProcessMainProc() {
    // 子进程业务逻辑
    // 函数返回后子进程退出
}
}
```

### 步骤3：主进程实现（Proxy侧）

**启动子进程获取Proxy对象**：
```cpp
#include <AbilityKit/native_child_process.h>

static OHIPCRemoteProxy* g_remoteProxy = nullptr;

void OnNativeChildProcessStarted(int errCode, OHIPCRemoteProxy* remoteProxy) {
    if (errCode != NCP_NO_ERROR) {
        printf("Native child process start failed: %d\n", errCode);
        return;
    }
    
    // 保存remoteProxy对象
    g_remoteProxy = remoteProxy;
    
    // 建议耗时操作转移到独立线程处理
    // IPC对象使用完毕后需要调用OH_IPCRemoteProxy_Destroy释放
}

void CreateNativeChildProcess() {
    // 启动子进程（第一个参数为子进程动态库名称）
    int32_t ret = OH_Ability_CreateNativeChildProcess(
        "libchildprocesssample.so", OnNativeChildProcessStarted);
    
    if (ret != NCP_NO_ERROR) {
        printf("Create native child process failed: %d\n", ret);
    }
}
```

### 步骤4：Proxy端发送IPC请求

**创建请求数据**：
```cpp
// 创建OHIPCParcel对象
OHIPCParcel* data = OH_IPCParcel_Create();
OHIPCParcel* reply = OH_IPCParcel_Create();

if (data == nullptr || reply == nullptr) {
    printf("OH_IPCParcel_Create failed\n");
    if (data) OH_IPCParcel_Destroy(data);
    if (reply) OH_IPCParcel_Destroy(reply);
    return false;
}
```

**写入接口描述符和请求数据**：
```cpp
// 写入接口描述符
if (OH_IPCParcel_WriteInterfaceToken(data, interfaceToken) != OH_IPC_SUCCESS) {
    printf("WriteInterfaceToken failed\n");
    OH_IPCParcel_Destroy(data);
    OH_IPCParcel_Destroy(reply);
    return false;
}

// 写入请求数据（示例：加法操作）
int32_t a = 10;
int32_t b = 20;
if (OH_IPCParcel_WriteInt32(data, a) != OH_IPC_SUCCESS ||
    OH_IPCParcel_WriteInt32(data, b) != OH_IPC_SUCCESS) {
    printf("WriteInt32 failed\n");
    OH_IPCParcel_Destroy(data);
    OH_IPCParcel_Destroy(reply);
    return false;
}
```

**配置消息选项**：
```cpp
OH_IPC_MessageOption ipcOpt;
ipcOpt.mode = OH_IPC_REQUEST_MODE_SYNC;  // 同步模式
ipcOpt.timeout = 0;  // timeout=0表示不限制超时
ipcOpt.reserved = nullptr;
```

**发送IPC请求**：
```cpp
int ret = OH_IPCRemoteProxy_SendRequest(g_remoteProxy, IPC_ID_ADD, 
                                        data, reply, &ipcOpt);

if (ret != OH_IPC_SUCCESS) {
    printf("SendRequest failed: %d\n", ret);
    OH_IPCParcel_Destroy(data);
    OH_IPCParcel_Destroy(reply);
    return false;
}

// 读取响应结果
int32_t result = 0;
if (OH_IPCParcel_ReadInt32(reply, &result) != OH_IPC_SUCCESS) {
    printf("ReadInt32 failed\n");
}

printf("Add result: %d\n", result);

// 销毁OHIPCParcel对象
OH_IPCParcel_Destroy(data);
OH_IPCParcel_Destroy(reply);
```

### 步骤5：注册死亡监听

**创建死亡监听对象**：
```cpp
void OnDeathRecipientCallback(void* userData) {
    printf("Remote stub object died\n");
    // 清理资源，如释放g_remoteProxy
    if (g_remoteProxy != nullptr) {
        OH_IPCRemoteProxy_Destroy(g_remoteProxy);
        g_remoteProxy = nullptr;
    }
}

void OnDeathRecipientDestroyCallback(void* userData) {
    printf("Death recipient object destroyed\n");
}

OHIPCDeathRecipient* recipient = OH_IPCDeathRecipient_Create(
    OnDeathRecipientCallback, OnDeathRecipientDestroyCallback, nullptr);

if (recipient == nullptr) {
    printf("OH_IPCDeathRecipient_Create failed\n");
    return;
}
```

**添加死亡监听**：
```cpp
int ret = OH_IPCRemoteProxy_AddDeathRecipient(g_remoteProxy, recipient);
if (ret != OH_IPC_SUCCESS) {
    printf("AddDeathRecipient failed: %d\n", ret);
    OH_IPCDeathRecipient_Destroy(recipient);
    return;
}
```

**移除死亡监听**：
```cpp
int ret = OH_IPCRemoteProxy_RemoveDeathRecipient(g_remoteProxy, recipient);
if (ret != OH_IPC_SUCCESS) {
    printf("RemoveDeathRecipient failed: %d\n", ret);
}
OH_IPCDeathRecipient_Destroy(recipient);
```

### 步骤6：错误处理

**检查远端对象状态**：
```cpp
int isDead = OH_IPCRemoteProxy_IsRemoteDead(g_remoteProxy);
if (isDead == 1) {
    printf("Remote stub object is dead\n");
    // 清理资源，不再发送请求
    return;
}
```

**错误码处理**：
```cpp
switch (ret) {
    case OH_IPC_SUCCESS:
        printf("IPC request succeeded\n");
        break;
    case OH_IPC_CHECK_PARAM_ERROR:
        printf("Parameter check failed\n");
        break;
    case OH_IPC_PARCEL_WRITE_ERROR:
        printf("Parcel write failed\n");
        break;
    case OH_IPC_PARCEL_READ_ERROR:
        printf("Parcel read failed\n");
        break;
    case OH_IPC_MEM_ALLOCATOR_ERROR:
        printf("Memory allocation failed\n");
        break;
    case OH_IPC_CODE_OUT_OF_RANGE:
        printf("Code out of range: [0x01, 0x00ffffff]\n");
        break;
    case OH_IPC_DEAD_REMOTE_OBJECT:
        printf("Remote stub object died\n");
        break;
    case OH_IPC_INNER_ERROR:
        printf("IPC inner error\n");
        break;
    default:
        if (ret >= 1909001 && ret <= 1909999) {
            printf("User defined error: %d\n", ret);
        } else {
            printf("Unknown error: %d\n", ret);
        }
}
```

### 步骤7：降级处理

**远端对象死亡降级**：
```cpp
if (OH_IPCRemoteProxy_IsRemoteDead(g_remoteProxy)) {
    // 降级方案1：重新启动子进程
    printf("Restarting child process...\n");
    OH_IPCRemoteProxy_Destroy(g_remoteProxy);
    g_remoteProxy = nullptr;
    CreateNativeChildProcess();
    
    // 降级方案2：使用其他通信方式（如共享内存）
    // UseSharedMemoryFallback();
}
```

**数据过大降级**：
```cpp
int dataSize = OH_IPCParcel_GetDataSize(data);
if (dataSize > 204800) {
    printf("Data size exceeds limit: %d > 204800\n", dataSize);
    
    // 降级方案：分批传输
    printf("Using batch transmission...\n");
    // SplitDataIntoBatches(data);
    
    // 或使用共享内存
    // UseSharedMemoryForLargeData();
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| OH_IPC_SUCCESS (0) | 执行成功 | 继续后续流程 |
| OH_IPC_CHECK_PARAM_ERROR (1901000) | 参数错误 | 检查参数是否为空、是否在有效范围内 |
| OH_IPC_PARCEL_WRITE_ERROR (1901001) | 序列化对象写入数据失败 | 检查数据大小是否超过204800字节，检查OHIPCParcel对象是否有效 |
| OH_IPC_PARCEL_READ_ERROR (1901002) | 序列化对象读取数据失败 | 检查读取位置是否超出数据范围，检查数据类型是否匹配 |
| OH_IPC_MEM_ALLOCATOR_ERROR (1901003) | 内存分配失败 | 检查内存分配器是否正确实现，检查内存是否充足 |
| OH_IPC_CODE_OUT_OF_RANGE (1901004) | 命令字超出定义范围 | 确保code在[0x01, 0x00ffffff]范围内 |
| OH_IPC_DEAD_REMOTE_OBJECT (1901005) | 远端对象死亡 | 检查远端进程是否存活，注册死亡监听及时感知 |
| OH_IPC_INVALID_USER_ERROR_CODE (1901006) | 用户自定义错误码超出范围 | 确保自定义错误码在[1909001, 1909999]范围内 |
| OH_IPC_INNER_ERROR (1901007) | IPC内部错误 | 检查IPC服务是否正常，重启进程或清理资源 |

**用户自定义错误码范围**：[1909001, 1909999]

## 工程结构与NAPI集成

### 完整工程目录结构

IPC CAPI是C/C++接口，在HarmonyOS工程中需通过NAPI桥接ArkTS与Native层。完整工程结构如下：

```
SkillDemo/
├── build-profile.json5              # 应用级构建配置
├── oh-package.json5
├── hvigorfile.ts
├── AppScope/
└── entry/                           # Entry模块
    ├── build-profile.json5          # 模块级构建配置（含Native C++配置）
    ├── oh-package.json5             # 模块依赖（注册libentry.so类型声明）
    ├── hvigorfile.ts
    └── src/main/
        ├── module.json5
        ├── cpp/                     # Native C++源码目录
        │   ├── CMakeLists.txt       # CMake构建配置
        │   ├── napi_init.cpp        # NAPI注册与导出函数
        │   ├── ipc_stub.h           # Stub头文件
        │   ├── ipc_stub.cpp          # Stub实现（子进程侧）
        │   ├── ipc_proxy.h          # Proxy头文件
        │   ├── ipc_proxy.cpp        # Proxy实现（主进程侧）
        │   ├── ipc_common.h         # 共享定义（接口描述符、命令字）
        │   └── types/
        │       └── libentry/        # NAPI类型声明
        │           ├── Index.d.ts   # 导出函数的TypeScript类型声明
        │           └── oh-package.json5  # 类型声明包配置
        ├── ets/
        │   ├── entryability/
        │   │   └── EntryAbility.ets
        │   └── pages/
        │       └── Index.ets        # ArkTS页面，调用NAPI函数
        └── resources/
```

### build-profile.json5配置（entry模块）

在`entry/build-profile.json5`中添加`externalNativeOptions`以启用CMake构建：

```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": "",
      "abiFilters": [
        "arm64-v8a"
      ]
    }
  },
  "buildOptionSet": [
    {
      "name": "release",
      "arkOptions": {
        "obfuscation": {
          "ruleOptions": {
            "enable": false,
            "files": ["./obfuscation-rules.txt"]
          }
        }
      }
    }
  ],
  "targets": [
    { "name": "default" },
    { "name": "ohosTest" }
  ]
}
```

### NAPI类型声明注册

**步骤1**：在`entry/src/main/cpp/types/libentry/`下创建`Index.d.ts`：

```typescript
export function createNativeChildProcess(): number;
export function addViaIpc(a: number, b: number): number;
export function isRemoteDead(): boolean;
export function requestExitChildProcess(exitCode: number): boolean;
export function cleanupIpcResources(): void;
export function getIpcStatus(): string;
```

**步骤2**：在同目录下创建`oh-package.json5`：

```json5
{
  "name": "libentry.so",
  "version": "1.0.0",
  "description": "Native IPC CAPI module type declarations",
  "main": "Index.d.ts",
  "author": "",
  "license": "Apache-2.0"
}
```

**步骤3**：在`entry/oh-package.json5`中注册依赖：

```json5
{
  "name": "entry",
  "version": "1.0.0",
  "description": "Entry module",
  "main": "",
  "author": "",
  "license": "",
  "dependencies": {
    "libentry.so": "file:./src/main/cpp/types/libentry"
  }
}
```

**步骤4**：在ArkTS中导入NAPI函数：

```typescript
import { createNativeChildProcess, addViaIpc, isRemoteDead } from 'libentry.so';
```

> **重要**：若缺少NAPI类型声明注册，ArkTS编译器会将导入的函数视为`any`类型，在严格模式下报`arkts-no-any-unknown`错误。

### NAPI模块注册代码

在`napi_init.cpp`中注册NAPI模块，`nm_modname`必须为`"entry"`（对应`libentry.so`）：

```cpp
#include "napi/native_api.h"
#include "ipc_proxy.h"

static napi_value CreateNativeChildProcess(napi_env env, napi_callback_info info) {
    int32_t ret = CreateNativeChildProcess();
    napi_value result;
    napi_create_int32(env, ret, &result);
    return result;
}

// ... 其他NAPI包装函数 ...

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"createNativeChildProcess", nullptr, CreateNativeChildProcess, nullptr, nullptr, nullptr, napi_default, nullptr},
        // ... 其他导出函数 ...
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterEntryModule(void) {
    napi_module_register(&demoModule);
}
```

### 子进程动态库导出函数

子进程动态库（如`libchildprocesssample.so`）必须导出`NativeChildProcess_OnConnect`和`NativeChildProcessMainProc`函数。使用`__attribute__((visibility("default")))`确保导出可见性：

```cpp
extern "C" {
__attribute__((visibility("default"))) OHIPCRemoteStub* NativeChildProcess_OnConnect() {
    return g_ipcStubObj.GetIpcStub();
}

__attribute__((visibility("default"))) void NativeChildProcessMainProc() {
    printf("Child process main proc running\n");
}
}
```

## 编译和修复问题

### 依赖声明

**CMakeLists.txt配置**：

IPC CAPI项目需构建两个动态库：NAPI主库（含Proxy代码）和子进程库（含Stub代码）。完整CMakeLists.txt如下：

```cmake
cmake_minimum_required(VERSION 3.5.2)
project(ipc_capi_demo)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

include_directories(${NATIVERENDER_ROOT_PATH})

# NAPI主库（主进程侧：Proxy + NAPI导出）
add_library(entry SHARED
    napi_init.cpp
    ipc_proxy.cpp
)

target_link_libraries(entry PUBLIC
    libace_napi.z.so        # NAPI运行时库（必需）
    libipc_capi.so          # IPC C API库
    libchild_process.so     # 子进程管理库
)

# 子进程动态库（Stub侧）
add_library(childprocesssample SHARED
    ipc_stub.cpp
)

target_link_libraries(childprocesssample PUBLIC
    libipc_c_api.so
)
```

> **注意**：不要使用`add_executable`，HarmonyOS Native只支持共享库（`add_library(... SHARED ...)`）。NAPI主库必须链接`libace_napi.z.so`。

**头文件引用**：
```cpp
#include <IPCKit/ipc_kit.h>           // IPC Kit入口头文件
#include <IPCKit/ipc_cremote_object.h> // 远程对象相关
#include <IPCKit/ipc_cparcel.h>        // 数据序列化相关
#include <IPCKit/ipc_error_code.h>     // 错误码定义
#include <AbilityKit/native_child_process.h> // Native子进程
#include "napi/native_api.h"          // NAPI头文件（主进程侧必需）
```

### 环境要求
- HarmonyOS API版本：12及以上（IPC CAPI从API 12开始提供）
- DevEco Studio：需支持Native C++开发
- 运行环境：HarmonyOS设备或模拟器（IPC通信需要真实运行环境）
- ABI架构：建议`arm64-v8a`

### 常见编译问题

**问题1：找不到IPC Kit头文件**
```
error: 'IPCKit/ipc_kit.h' file not found
```
**解决方法**：确保HarmonyOS SDK已正确安装，且在CMakeLists.txt中配置了正确的SDK路径。

**问题2：链接libipc_capi.so失败**
```
error: cannot find -lipc_capi
```
**解决方法**：确认HarmonyOS SDK版本不低于12，libipc_capi.so仅在API 12及以上提供。

**问题3：OH_Ability_CreateNativeChildProcess未定义**
```
error: undefined reference to 'OH_Ability_CreateNativeChildProcess'
```
**解决方法**：在CMakeLists.txt中添加libchild_process.so链接，并确保Ability Kit SDK正确安装。

**问题4：子进程动态库加载失败**
```
Child process start failed: NCP_ERR_LOAD_SO_FAILED
```
**解决方法**：
- 检查子进程动态库名称是否正确（如libchildprocesssample.so）
- 确认动态库已正确打包到应用中
- 检查动态库是否导出了NativeChildProcess_OnConnect和NativeChildProcessMainProc函数
- 确保使用`__attribute__((visibility("default")))`导出函数

**问题5：ArkTS导入NAPI函数报"any"类型错误**
```
Error: Use explicit types instead of "any", "unknown" (arkts-no-any-unknown)
```
**解决方法**：
- 在`entry/src/main/cpp/types/libentry/`下创建`Index.d.ts`类型声明文件
- 在同目录创建`oh-package.json5`（包含`name`、`main`等字段）
- 在`entry/oh-package.json5`的`dependencies`中注册：`"libentry.so": "file:./src/main/cpp/types/libentry"`
- 确保`napi_init.cpp`中`nm_modname`为`"entry"`，与导入路径`libentry.so`对应

**问题6：ohpm install失败（找不到oh-package.json5）**
```
ohpm ERROR: Fetch local folder package error, ...types/libentry/oh-package.json5 does not exist
```
**解决方法**：
- 在`cpp/types/libentry/`目录下必须创建`oh-package.json5`文件
- 文件需包含`name`（必须为`libentry.so`）、`main`（指向`Index.d.ts`）等字段

**问题7：ArkTS导入模块解析失败（useNormalizedOHMUrl）**
```
Failed to resolve OhmUrl for "...napi/IpcNative.d.ts"
```
**解决方法**：
- 不要在`ets/`目录下手动创建`.d.ts`文件并通过相对路径导入
- 必须使用`cpp/types/libentry/Index.d.ts`标准位置
- 在ArkTS中使用`import { func } from 'libentry.so'`直接导入
- 确保`build-profile.json5`中`useNormalizedOHMUrl`为`true`时，类型声明按标准路径放置

**问题8：使用add_executable导致构建失败**
```
error: ... add_executable not supported
```
**解决方法**：
- HarmonyOS Native只支持共享库，将`add_executable`改为`add_library(name SHARED ...)`
- NAPI主库还需链接`libace_napi.z.so`

## 常见问题与解决方法

### Q1：如何确保Proxy和Stub端通信匹配？
**原因**：Proxy和Stub端需要使用相同的接口描述符和命令字code定义。
**解决方法**：
- 定义共享的头文件，包含接口描述符和code定义
- Proxy端使用OH_IPCParcel_WriteInterfaceToken写入接口描述符
- Stub端使用OH_IPCParcel_ReadInterfaceToken校验接口描述符
- 双方使用相同的code值区分不同请求

### Q2：数据序列化失败怎么办？
**原因**：数据大小超过204800字节或读写位置不正确。
**解决方法**：
- 使用OH_IPCParcel_GetDataSize检查数据大小
- 使用OH_IPCParcel_GetWritableBytes/GetReadableBytes检查可用空间
- 使用OH_IPCParcel_RewindReadPosition/RewindWritePosition重置读写位置
- 大数据建议分批传输或使用共享内存

### Q3：如何感知远端Stub对象死亡？
**原因**：需要及时清理本地资源，避免后续请求失败。
**解决方法**：
- 创建OHIPCDeathRecipient对象，注册死亡监听回调
- 使用OH_IPCRemoteProxy_AddDeathRecipient添加监听
- 在死亡回调中清理资源，如销毁Proxy对象
- 使用OH_IPCRemoteProxy_IsRemoteDead主动检查远端状态

### Q4：同步请求超时怎么办？
**原因**：Stub端处理耗时较长或远端进程阻塞。
**解决方法**：
- 设置合理的timeout参数（OH_IPC_MessageOption.timeout）
- Stub端避免在OnRemoteRequest回调中执行耗时操作
- 耗时操作转移到独立线程处理
- 使用异步请求模式（OH_IPC_REQUEST_MODE_ASYNC）

### Q5：内存泄漏如何避免？
**原因**：IPC对象未正确释放或内存分配器管理不当。
**解决方法**：
- 所有OHIPCParcel对象使用完毕后调用OH_IPCParcel_Destroy
- OHIPCRemoteProxy对象使用完毕后调用OH_IPCRemoteProxy_Destroy
- OHIPCRemoteStub对象使用完毕后调用OH_IPCRemoteStub_Destroy
- OHIPCDeathRecipient对象使用完毕后调用OH_IPCDeathRecipient_Destroy
- 自定义内存分配器分配的内存需要在使用后主动释放

### Q6：子进程创建失败怎么办？
**原因**：动态库未正确打包或导出函数缺失。
**解决方法**：
- 检查动态库是否正确打包到应用的libs目录
- 确认动态库名称与OH_Ability_CreateNativeChildProcess传入的名称一致
- 确保导出了NativeChildProcess_OnConnect和NativeChildProcessMainProc函数
- 检查动态库是否依赖其他未打包的库

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "ipcObjectsCreated": {
    "stub": "OHIPCRemoteStub对象已创建",
    "proxy": "OHIPCRemoteProxy对象已获取",
    "parcel": "OHIPCParcel对象已创建并使用"
  },
  "communicationEstablished": {
    "childProcess": "子进程已启动",
    "proxyObtained": "Proxy对象已通过OnNativeChildProcessStarted回调获取",
    "requestSent": "IPC请求已发送并收到响应"
  },
  "apiUsed": [
    "OH_IPCRemoteStub_Create",
    "OH_IPCRemoteStub_Destroy",
    "OH_IPCRemoteProxy_SendRequest",
    "OH_IPCRemoteProxy_Destroy",
    "OH_IPCParcel_Create",
    "OH_IPCParcel_Destroy",
    "OH_IPCParcel_WriteInterfaceToken",
    "OH_IPCParcel_ReadInterfaceToken",
    "OH_IPCParcel_WriteInt32",
    "OH_IPCParcel_ReadInt32",
    "OH_IPCDeathRecipient_Create",
    "OH_IPCDeathRecipient_Destroy",
    "OH_IPCRemoteProxy_AddDeathRecipient",
    "OH_IPCRemoteProxy_RemoveDeathRecipient",
    "OH_IPCRemoteProxy_IsRemoteDead",
    "OH_Ability_CreateNativeChildProcess"
  ],
  "errorCodesHandled": [
    "OH_IPC_SUCCESS",
    "OH_IPC_CHECK_PARAM_ERROR",
    "OH_IPC_PARCEL_WRITE_ERROR",
    "OH_IPC_PARCEL_READ_ERROR",
    "OH_IPC_DEAD_REMOTE_OBJECT",
    "OH_IPC_CODE_OUT_OF_RANGE"
  ]
}
```

## 参考文档

- [IPC与RPC通信开发指导(C/C++)](references/ipc-capi-development-guideline.md)
- [IPCKit API参考](references/capi-ipckit.md)
- [OHIPCRemoteObject API](references/capi-ohipcremoteobject.md)
- [OHIPCParcel API](references/capi-ohipcparcel.md)
- [IPC错误码定义](references/capi-ipc-error-code-h.md)

## 完整示例代码

- [共享头文件](assets/ipc_common.h)
- [子进程Stub实现示例](assets/ipc_stub_example.cpp)
- [主进程Proxy实现示例](assets/ipc_proxy_example.cpp)
- [完整IPC通信示例](assets/ipc_complete_example.cpp)
- [NAPI注册与导出示例](assets/napi_init.cpp)
- [CMakeLists.txt配置示例](assets/CMakeLists.txt)
