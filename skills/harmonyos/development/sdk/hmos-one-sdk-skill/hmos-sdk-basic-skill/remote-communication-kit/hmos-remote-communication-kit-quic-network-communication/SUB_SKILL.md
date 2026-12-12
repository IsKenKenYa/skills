---
name: hmos-remote-communication-kit-quic-network-communication
description: 使用 Remote Communication Kit 的 QUIC C API 建立 QUIC 长连接并接收服务端消息推送，基于 librcp_quic.so（C/Native 层），支持 h3 ALPN 协议，要求 HarmonyOS 26.0.0 及以上，适用于即时通讯、实时推送、在线协作等端云通信场景
---

# 使用QUIC协议进行网络通信技能

## 功能描述

本技能提供基于 HarmonyOS Remote Communication Kit 的 QUIC（Quick UDP Internet Connections）长连接 C API 调用能力。通过创建 QUIC 会话与连接、注册连接/流事件回调、建立端云连接并监听服务端主动创建的流，实现接收服务端消息推送的功能。

QUIC 长连接相比传统 TCP，具备无队头阻塞的多路复用、更少的握手次数、连接持久性等优势，能有效降低网络延迟和资源消耗。所有 API 为 C 语言接口（`HMS_Rcp_Quic*` 系列），头文件为 `RemoteCommunicationKit/rcp_quic.h`，动态库为 `librcp_quic.so`，系统能力 `SystemCapability.Collaboration.RemoteCommunication`，起始版本 26.0.0。

## 使用场景

### 触发词
- "QUIC长连接" / "QUIC持久连接"
- "QUIC接收消息推送" / "QUIC消息推送"
- "Remote Communication Kit QUIC"
- "rcp_quic" / "HMS_Rcp_Quic"
- "使用QUIC协议进行网络通信"
- "QUIC接收服务端推送"

### 能做
- 创建 QUIC 会话（`HMS_Rcp_QuicCreateSession`）与连接（`HMS_Rcp_QuicConnCreate`），指定 ALPN 协议（如 `h3`）
- 注册连接回调：连接成功（`OnConnected`）、异常（`OnError`）、关闭（`OnClosed`）、入站流（`OnStreamInbound`）
- 发起 QUIC 握手连接（`HMS_Rcp_QuicConnConnect`）
- 为服务端创建的流设置监听事件（`OnStreamEvent`）与数据接收回调（`OnReceiveData`）
- 接收并处理服务端通过流推送的消息数据
- 优雅关闭流（`HMS_Rcp_QuicConnStreamShutdown`）并释放会话/连接资源

### 绝不做
- 不提供 ArkTS/REST 层调用（本技能仅覆盖 C/Native API）
- 不实现服务端 QUIC 逻辑（仅客户端接入）
- 不处理非 QUIC 协议（HTTP/1.1、HTTP/2、TCP 请参考 Remote Communication Kit 其它能力）
- 不在示例中硬编码真实服务器地址与密钥
- 不使用 `system`、`exec` 等高危函数

### 补充
- QUIC 长连接能力自 26.0.0 版本新增，低于此版本不可用（`librcp_quic.so` 与 `rcp_quic.h` 在 26.0.0 以下 SDK 中均不存在）
- 客户端需为被动接收方：流由服务端主动创建，客户端在 `OnStreamInbound` 回调中获取 `streamId` 后再设置该流的选项
- 必须先声明 `ohos.permission.INTERNET` 与 `ohos.permission.GET_NETWORK_INFO` 权限
- 需在 CMakeLists.txt 中链接 `librcp_quic.so` 并配置 sysroot 头文件/库路径
- **跨版本兼容编译**：若工程需在 26.0.0 以下 SDK 上也能编译（如基线 SDK 为 6.1.1/API24 的工程），可采用 `dlopen`/`dlsym` 动态加载 `librcp_quic.so` 的方式，编译期不直接链接该库，运行期再加载并解析符号；加载失败即判定设备/SDK 版本低于 26.0.0，给出明确提示。详见下方“跨版本兼容编译（dlopen 动态加载方案）”

## 调用规范和规则

### 输入约束
- 服务器地址 `serverName`：非空字符串（域名或 IP），示例中用 `www.example.com` 占位，实际须替换为真实 QUIC 服务端
- 服务器端口 `port`：`uint16_t`，默认 443
- ALPN 协议 `alpn`：字符串，QUIC 通用为 `"h3"`
- 用户对象 `userObject`：指针，用于回调上下文传递，可为 `NULL`
- `appErr`（流关闭业务状态码）：`uint64_t`，自定义，服务端在流关闭时可接收

### 执行约束
- 连接握手为异步过程，结果通过 `OnConnected`/`OnError` 回调通知，不要在 `HMS_Rcp_QuicConnConnect` 返回后立即操作流
- 必须在 `OnStreamInbound` 回调触发后再对 `streamId` 调用 `HMS_Rcp_QuicStreamSetOpt`，否则流不存在
- 资源释放顺序：先 `HMS_Rcp_QuicConnStreamShutdown` 关闭流 → `HMS_Rcp_QuicConnDestroy` 销毁连接 → `HMS_Rcp_QuicDestroySession` 销毁会话
- 创建的 `Rcp_QuicSession*` 与 `Rcp_QuicConn*` 指针在销毁后必须置 `NULL`，避免悬垂指针

### 内容约束
- 禁止在回调函数中执行死循环、长时间同步阻塞操作（会触发 `1007900042` 回调中止错误）
- 禁止跳过资源释放步骤导致内存/句柄泄漏
- `OnReceiveData` 回调必须返回实际消费的数据字节数（`uint64_t`），返回 0 或错误值可能触发重传或流关闭
- 禁止在 `OnStreamInbound` 之前对未知 `streamId` 设置选项

### 降级约束
- 握手超时（`1007920006`）或网络空闲超时（`1007920007`）：提示检查网络，销毁后重建会话与连接
- 网络不可达（`1007920011`）：提示用户检查 Wi-Fi/蜂窝网络后重试
- 权限不足（`201`）：提示检查 `module.json5` 权限声明
- 内存不足（`1007920004`）：释放非必要资源后重试，必要时引导用户重启应用
- 连接被对端关闭（`1007920005`）：清理本地资源，按业务需要重连

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认设备 HarmonyOS 版本 >= 26.0.0
2. 在 `module.json5` 声明 `ohos.permission.INTERNET` 与 `ohos.permission.GET_NETWORK_INFO` 权限
3. 在 CMakeLists.txt 链接 `librcp_quic.so` 并配置 sysroot 路径
4. 准备真实 QUIC 服务端地址与端口

**权限配置**（详见 [权限与CMake配置示例](assets/module.json5) 与 [CMakeLists配置示例](assets/CMakeLists.txt)）：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.INTERNET" },
      { "name": "ohos.permission.GET_NETWORK_INFO" }
    ]
  }
}
```

**CMake 配置**：
```cmake
target_include_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/include)
target_link_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/lib/aarch64-linux-ohos)
target_link_libraries(entry PUBLIC librcp_quic.so)
```

> 注意：上述直接链接方式要求编译用 SDK >= 26.0.0。若需在更低版本 SDK 上编译，改用 dlopen 方案（见下文“跨版本兼容编译”），此时 CMakeLists.txt 只链接 `libace_napi.z.so`，不链接 `librcp_quic.so`。

### 步骤2：导入模块与定义全局变量

```cpp
#include "RemoteCommunicationKit/rcp_quic.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// 全局变量，用于 QUIC 连接与流配置
static uint64_t g_StreamId = 0;
static uint64_t g_userData = 0;
static const char *g_alpn = "h3";
static const char *g_serverName = "www.example.com"; // 替换为真实 QUIC 服务端
static uint16_t g_serverPort = 443;                   // 替换为真实端口
```

### 步骤3：定义回调函数

依据 API 参考定义回调签名（[rcp_quic.h 头文件参考](references/rcp-quic-h.md)），逐个实现：

```cpp
// 连接成功时触发
static void OnConnectedImpl(Rcp_QuicConn *conn, void *userObject) {
    (void)conn;
    if (userObject == NULL) {
        return;
    }
    printf("[QUIC] Connected.\n");
}

// 异常发生时触发
static void OnErrorImpl(Rcp_QuicConn *conn, void *userObject,
                        Rcp_QuicErrorCode errCode, const char *errDetail) {
    (void)conn;
    if (errCode == 0 || userObject == NULL || errDetail == NULL) {
        return;
    }
    printf("[QUIC] Error: code=%d, detail=%s\n", (int)errCode, errDetail);
}

// 连接关闭时触发
static void OnClosedImpl(Rcp_QuicConn *conn, void *userObject) {
    (void)conn;
    if (userObject == NULL) {
        return;
    }
    printf("[QUIC] Closed.\n");
}

// 接收到对端传输数据时触发，返回消费的数据大小（uint64_t）
static uint64_t OnReceiveDataImpl(Rcp_QuicConn *conn, void *userObject,
                                  uint64_t streamId,
                                  const Rcp_QuicStreamData *streamData) {
    (void)conn;
    (void)streamId;
    (void)userObject;
    if (streamData == NULL || streamData->iov == NULL) {
        return 0;
    }
    uint64_t totalBytes = 0;
    for (uint32_t i = 0; i < streamData->iovLen; i++) {
        // 业务处理：可在此拷贝/解析 streamData->iov[i].data
        totalBytes += streamData->iov[i].length;
    }
    if (streamData->fin) {
        printf("[QUIC] Stream %llu fin received.\n",
               (unsigned long long)streamId);
    }
    return totalBytes;
}

// 接收到流事件时触发
static void OnStreamEventImpl(Rcp_QuicConn *conn, void *userObject,
                              uint64_t streamId, Rcp_QuicErrorCode errCode,
                              const char *errDetail) {
    (void)conn;
    (void)userObject;
    printf("[QUIC] Stream %llu event: code=%d, detail=%s\n",
           (unsigned long long)streamId, (int)errCode,
           errDetail ? errDetail : "(null)");
}

// 接收到对端创建流时触发
static void OnStreamInboundImpl(Rcp_QuicConn *conn, void *userObject,
                                uint64_t streamId) {
    (void)conn;
    (void)userObject;
    g_StreamId = streamId;
    printf("[QUIC] Inbound stream %llu created by peer.\n",
           (unsigned long long)streamId);
}
```

### 步骤4：初始化 QUIC 配置并连接

```cpp
Rcp_QuicErrorCode err = RCP_QUIC_ERROR_CODE_SUCCESS;

// 创建 QUIC 会话对象，管理全局资源
Rcp_QuicSession *session = HMS_Rcp_QuicCreateSession();
if (session == NULL) {
    printf("[QUIC] CreateSession failed.\n");
    return;
}

// 创建 QUIC 连接对象，指定 ALPN 协议与用户对象
Rcp_QuicConn *conn = HMS_Rcp_QuicConnCreate((char *)g_alpn, &g_userData);
if (conn == NULL) {
    printf("[QUIC] ConnCreate failed.\n");
    HMS_Rcp_QuicDestroySession(session);
    return;
}

// 设置连接回调
HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CONNECTED_FUNCTION, &OnConnectedImpl, 0);
HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_ERROR_FUNCTION, &OnErrorImpl, 0);
HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CLOSED_FUNCTION, &OnClosedImpl, 0);
HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_STREAM_INBOUND_FUNCTION, &OnStreamInboundImpl, 0);

// 发起连接握手（异步，结果通过 OnConnected/OnError 通知）
err = HMS_Rcp_QuicConnConnect(session, conn, g_serverName, g_serverPort);
if (err != RCP_QUIC_ERROR_CODE_SUCCESS) {
    printf("[QUIC] Connect failed: %d\n", (int)err);
    HMS_Rcp_QuicConnDestroy(conn);
    HMS_Rcp_QuicDestroySession(session);
    return;
}
```

### 步骤5：服务端创建流后设置监听

在 `OnStreamInboundImpl` 回调获得 `g_StreamId` 后，为该流设置事件与数据接收回调：

```cpp
// 假设此处在收到 OnStreamInboundImpl 后调用（业务线程或回调内触发）
HMS_Rcp_QuicStreamSetOpt(conn, g_StreamId, RCP_QUIC_STREAM_EVENT_FUNCTION,
                         &OnStreamEventImpl, 0);
HMS_Rcp_QuicStreamSetOpt(conn, g_StreamId, RCP_QUIC_STREAM_DATA_FUNCTION,
                         &OnReceiveDataImpl, 0);
```

### 步骤6：错误处理

```cpp
try {
    // 业务逻辑...
} catch (const std::exception &e) {
    printf("[QUIC] Exception: %s\n", e.what());
    // 根据错误码分类处理
}

switch (err) {
    case RCP_QUIC_PERMISSION_DENIED:
        printf("[QUIC] Permission denied(201). Check module.json5.\n");
        break;
    case RCP_QUIC_ERROR_CODE_HANDSHAKE_TIMEOUT:
        printf("[QUIC] Handshake timeout(1007920006). Retry or rebuild session.\n");
        break;
    case RCP_QUIC_ERROR_CODE_NETWORK_UNREACHABLE:
        printf("[QUIC] Network unreachable(1007920011). Check Wi-Fi/cellular.\n");
        break;
    case RCP_QUIC_ERROR_CODE_OUT_OF_MEM:
        printf("[QUIC] Out of memory(1007920004).\n");
        break;
    default:
        printf("[QUIC] Error code: %d\n", (int)err);
}
```

### 步骤7：降级与资源释放

业务完成后关闭流并释放资源（顺序不可颠倒）：

```cpp
// 降级处理：连接异常时先关流再销毁
uint64_t appErr = 0; // 自定义业务状态码，服务端可据此判断关闭原因
HMS_Rcp_QuicConnStreamShutdown(conn, g_StreamId, RCP_QUIC_STREAM_SHUTDOWN_WRITE, appErr);
HMS_Rcp_QuicConnStreamShutdown(conn, g_StreamId, RCP_QUIC_STREAM_SHUTDOWN_READ, appErr);

// 销毁连接对象，关闭所有流并释放连接资源
if (conn != NULL) {
    HMS_Rcp_QuicConnDestroy(conn);
    conn = NULL;
}
// 销毁会话对象，释放 QUIC 全局资源
if (session != NULL) {
    HMS_Rcp_QuicDestroySession(session);
    session = NULL;
}
```

> 完整可编译示例见 [QUIC长连接完整示例](assets/quic_persistent_connection_example.cpp)。

## 错误码说明

QUIC 特有错误码（`Rcp_QuicErrorCode` 枚举，详见 [rcp_quic.h 头文件参考](references/rcp-quic-h.md)）：

| 错误码 | 枚举名 | 说明 | 解决方法 |
|--------|--------|------|----------|
| 0 | RCP_QUIC_ERROR_CODE_SUCCESS | 成功 | - |
| 201 | RCP_QUIC_PERMISSION_DENIED | 权限不足 | 检查 module.json5 是否声明 INTERNET/GET_NETWORK_INFO 权限 |
| 1007920001 | RCP_QUIC_ERROR_CODE_FAILED | 通用失败 | 查看回调 errDetail，排查连接/配置 |
| 1007920002 | RCP_QUIC_ERROR_CODE_INVALID_PARAM | 参数非法 | 校验 serverName/port/alpn 等入参 |
| 1007920003 | RCP_QUIC_ERROR_CODE_INVALID_STATE | 状态非法 | 确认调用顺序（如先连接再操作流） |
| 1007920004 | RCP_QUIC_ERROR_CODE_OUT_OF_MEM | 内存不足 | 释放非必要资源，必要时重启应用 |
| 1007920005 | RCP_QUIC_ERROR_CODE_CLOSE_FROM_PEER | 对端关闭连接 | 清理本地资源，按需重连 |
| 1007920006 | RCP_QUIC_ERROR_CODE_HANDSHAKE_TIMEOUT | 握手超时 | 检查网络，重建会话与连接 |
| 1007920007 | RCP_QUIC_ERROR_CODE_NETWORK_IDLE_TIMEOUT | 网络空闲超时 | 检查网络连通性，必要时重连 |
| 1007920008 | RCP_QUIC_ERROR_INVALID_FRAME | 非法帧 | 排查服务端协议实现 |
| 1007920009 | RCP_QUIC_ERROR_CODE_SEND_PENDING | 发送挂起 | 等待发送完成或重试 |
| 1007920010 | RCP_QUIC_ERROR_CODE_FINALIZE_PENDING | 结束化挂起 | 等待资源回收完成 |
| 1007920011 | RCP_QUIC_ERROR_CODE_NETWORK_UNREACHABLE | 网络不可达 | 检查 Wi-Fi/蜂窝网络 |
| 1007920012 | RCP_QUIC_ERROR_CODE_ENCRYPT_ERROR | 加密错误 | 检查 TLS/证书配置 |
| 1007920013 | RCP_QUIC_ERROR_CODE_BUFFER_TOO_SMALL | 缓冲区过小 | 增大接收缓冲区 |
| 1007920015 | RCP_QUIC_ERROR_CODE_EAGAIN | 需重试 | 稍后重试当前操作 |
| 1007920018 | RCP_QUIC_ERROR_CODE_STREAM_CLOSED | 流已关闭 | 不要对已关闭流操作 |
| 1007920019 | RCP_QUIC_ERROR_CODE_STREAM_RESET_RECEIVED | 收到流重置 | 对端重置了流，按业务处理 |
| 1007920020 | RCP_QUIC_ERROR_CODE_STREAM_STOP_SENDING_RECEIVED | 收到停止发送 | 对端请求停止发送，按业务处理 |

> 通用 RCP 错误码（1007900xxx 段）见 [API错误码参考](references/rcp-api-error-codes.md)。

## 编译和修复问题

### 依赖声明
- 动态库：`librcp_quic.so`（系统能力库，随 SDK 提供）
- 头文件：`RemoteCommunicationKit/rcp_quic.h`
- 系统能力：`SystemCapability.Collaboration.RemoteCommunication`
- 起始版本：26.0.0

### 环境要求
- HarmonyOS SDK：>= 26.0.0（${HMOS_SDK_NATIVE} 环境变量指向 native sysroot）
- 编译目标架构：`aarch64-linux-ohos`

### 常见编译问题

**问题1：找不到头文件 `RemoteCommunicationKit/rcp_quic.h`**
```
fatal error: RemoteCommunicationKit/rcp_quic.h: No such file or directory
```
**解决方法**：在 CMakeLists.txt 添加 `target_include_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/include)`，确认 SDK 已安装 26.0.0+。

**问题2：链接失败 `undefined reference to HMS_Rcp_Quic*`**
```
undefined reference to `HMS_Rcp_QuicCreateSession`
```
**解决方法**：CMakeLists.txt 添加 `target_link_libraries(entry PUBLIC librcp_quic.so)` 与 `target_link_directories`。

**问题3：运行时权限错误 201**
**解决方法**：确认 `module.json5` 已声明 `ohos.permission.INTERNET` 与 `ohos.permission.GET_NETWORK_INFO`。

**问题4：`OnReceiveDataImpl` 返回类型不匹配**
**解决方法**：回调签名必须返回 `uint64_t`（消费字节数），不可声明为 `void`。

**问题5：C++ 中函数指针传入 `const void*` 参数编译失败**
```
error: cannot initialize a parameter of type 'const void *' with an rvalue of type '<function pointer type>'
```
**原因**：本文档步骤4示例中 `HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CONNECTED_FUNCTION, &OnConnectedImpl, 0)` 直接传入函数指针。该写法在 **C** 中合法（函数指针可隐式转 `void*`），但在 **C++** 中函数指针到对象指针 `void*` 的隐式转换不被允许。
**解决方法**（C++ 工程）：用 `reinterpret_cast` 显式转换，例如：
```cpp
HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CONNECTED_FUNCTION,
                       reinterpret_cast<const void *>(&OnConnectedImpl), 0);
```

**问题6：链接 `libdl.so` 报“找不到库”**
```
error: cannot find -ldl / cannot find libdl.so
```
**原因**：HarmonyOS 使用 musl libc，`dlopen`/`dlsym`/`dlerror`/`dlclose` 符号已内置于 libc（默认链接），SDK sysroot 中不存在独立的 `libdl.so`。
**解决方法**：CMakeLists.txt 中不要 `target_link_libraries(... libdl.so)`，仅链接 `libace_napi.z.so` 即可使用 dlopen 系列函数。

### 跨版本兼容编译（dlopen 动态加载方案）

当工程的 `compatibleSdkVersion` 低于 26.0.0（如基线 6.1.1/API24），但仍需在同一份代码中调用 QUIC C API 时，采用本方案：编译期不直接链接 `librcp_quic.so`，运行期用 `dlopen` 加载并按 `dlsym` 取函数指针后调用。该方式可在低版本 SDK 上顺利编译，并在 26.0.0+ 设备上正常运行。

**CMakeLists.txt（仅链接 NAPI 基础库，dlopen 符号由 libc 提供）**：
```cmake
add_library(quicdemo SHARED napi_init.cpp)
target_link_libraries(quicdemo PUBLIC libace_napi.z.so)   # 不链接 librcp_quic.so / libdl.so
```

**本地类型声明（依据 references/rcp_quic.h，ABI 兼容）**：
```cpp
#include <dlfcn.h>
typedef void Rcp_QuicConn;
typedef void Rcp_QuicSession;
using QuicErrorCode = int;            // 枚举在 aarch64 上为 int（4 字节）
using QuicConnOpt = int;
// ...按头文件声明枚举值、结构体 Rcp_QuicIoVec / Rcp_QuicStreamData、回调 typedef
typedef Rcp_QuicSession *(*FnCreateSession)();
typedef Rcp_QuicErrorCode (*FnConnConnect)(Rcp_QuicSession *, Rcp_QuicConn *,
                                           const char *, uint16_t);
// ...其余 HMS_Rcp_Quic* 函数指针类型
```

**动态加载与调用**：
```cpp
void *h = dlopen("librcp_quic.so", RTLD_NOW | RTLD_LOCAL);
if (h == nullptr) {
    // 设备/SDK 版本低于 26.0.0，QUIC 不可用，给出明确提示后返回
    return MakeJson("unavailable", "QUIC requires HarmonyOS >= 26.0.0 (API 26)");
}
auto createSession = reinterpret_cast<FnCreateSession>(dlsym(h, "HMS_Rcp_QuicCreateSession"));
auto connConnect   = reinterpret_cast<FnConnConnect>(dlsym(h, "HMS_Rcp_QuicConnConnect"));
// ...解析其余符号后按步骤2~步骤7调用
// 退出时 dlclose(h);
```

**回调注册（C++ 工程必须用 reinterpret_cast）**：
```cpp
QuicConnectionOnConnected onConnected = &OnConnectedImpl;
connSetOpt(conn, kConnOnConnectedFunction,
           reinterpret_cast<const void *>(&onConnected), sizeof(onConnected));
```

> 完整 dlopen 方案示例见 [assets/dlopen_quic_demo.cpp]（可编译 NAPI 模块）；直接链接方案见 [assets/quic_persistent_connection_example.cpp](assets/quic_persistent_connection_example.cpp)。

## 常见问题与解决方法

### Q1：连接建立后收不到服务端推送
**原因**：未注册 `RCP_QUIC_CONN_STREAM_INBOUND_FUNCTION` 回调，或未在 `OnStreamInboundImpl` 后为 `streamId` 设置 `RCP_QUIC_STREAM_DATA_FUNCTION`。
**解决方法**：
1. 确认已调用 `HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_STREAM_INBOUND_FUNCTION, ...)`
2. 在 `OnStreamInboundImpl` 中保存 `streamId`
3. 调用 `HMS_Rcp_QuicStreamSetOpt(conn, streamId, RCP_QUIC_STREAM_DATA_FUNCTION, ...)`

### Q2：握手超时（1007920006）
**原因**：网络不通畅、服务端不可达、ALPN 协议不匹配。
**解决方法**：
1. 检查 Wi-Fi/蜂窝网络连通性
2. 确认服务端支持 `h3` ALPN 与 QUIC
3. 销毁会话与连接后重建

### Q3：回调函数中崩溃或收到 1007900042 错误
**原因**：回调内存在死循环、长时间阻塞、空指针解引用。
**解决方法**：
1. 回调内仅做轻量处理，耗时任务投递到业务线程
2. 校验 `streamData`、`iov` 等指针非空
3. 避免在回调内同步调用销毁接口

### Q4：内存/句柄泄漏
**原因**：退出时未按顺序释放资源。
**解决方法**：
1. 先 `HMS_Rcp_QuicConnStreamShutdown` 关流
2. 再 `HMS_Rcp_QuicConnDestroy` 销毁连接
3. 最后 `HMS_Rcp_QuicDestroySession` 销毁会话
4. 销毁后指针置 `NULL`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "serverName": "连接的服务端地址",
  "port": 443,
  "alpn": "h3",
  "connected": true,
  "receivedStreams": 0,
  "lastErrorCode": 0,
  "apiUsed": [
    "HMS_Rcp_QuicCreateSession",
    "HMS_Rcp_QuicConnCreate",
    "HMS_Rcp_QuicConnSetOpt",
    "HMS_Rcp_QuicConnConnect",
    "HMS_Rcp_QuicStreamSetOpt",
    "HMS_Rcp_QuicConnStreamShutdown",
    "HMS_Rcp_QuicConnDestroy",
    "HMS_Rcp_QuicDestroySession"
  ]
}
```

## 参考文档

- [QUIC协议进行网络通信-指南总览](references/quic-guide-overview.md)
- [QUIC长连接接收消息推送-开发指南](references/quic-persistent-connection-guide.md)
- [Remote Communication Kit 开发准备](references/remote-communication-preparations.md)
- [rcp_quic.h 头文件参考（C API）](references/rcp-quic-h.md)
- [Rcp_QuicStreamData 结构体参考](references/rcp-quic-stream-data.md)
- [Rcp_QuicIoVec 结构体参考](references/rcp-quic-io-vec.md)
- [API错误码参考](references/rcp-api-error-codes.md)

## 完整示例代码

- [QUIC长连接完整示例（C++）](assets/quic_persistent_connection_example.cpp)
- [跨版本兼容编译示例（dlopen 动态加载，C++）](assets/dlopen_quic_demo.cpp)
- [CMakeLists.txt 配置示例](assets/CMakeLists.txt)
- [module.json5 权限配置示例](assets/module.json5)
