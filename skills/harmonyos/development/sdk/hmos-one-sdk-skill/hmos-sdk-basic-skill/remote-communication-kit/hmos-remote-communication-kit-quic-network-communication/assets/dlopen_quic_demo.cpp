/*
 * 跨版本兼容编译示例：使用 dlopen 动态加载 librcp_quic.so 调用 QUIC C API
 *
 * 适用场景：工程 compatibleSdkVersion 低于 26.0.0（如基线 6.1.1/API24），
 * 但需在同一份代码中调用 Remote Communication Kit 的 QUIC C API。
 *
 * 编译期：不直接链接 librcp_quic.so，仅链接 libace_napi.z.so；
 *         dlopen/dlsym 符号由 musl libc 默认提供，无需链接 libdl.so。
 * 运行期：dlopen("librcp_quic.so") 成功 → 设备 >= 26.0.0，按流程调用 QUIC API；
 *         dlopen 失败 → 设备 < 26.0.0，返回明确的版本不可用提示。
 *
 * 本文件为完整可编译的 NAPI 模块（产出 libquicdemo.so），可在 ArkTS 层通过
 *   import quicdemo from 'libquicdemo.so';
 * 调用 checkQuicAvailable() / runQuicConnection(serverName, port)。
 *
 * 依赖：
 *   - libace_napi.z.so（NAPI 基础库）
 *   - libc（musl，提供 dlopen/dlsym）
 *   - 运行期可选：librcp_quic.so（设备 >= 26.0.0 时由系统提供）
 *
 * 权限：ohos.permission.INTERNET、ohos.permission.GET_NETWORK_INFO
 */

#include "napi/native_api.h"

#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <dlfcn.h>
#include <mutex>
#include <sstream>
#include <string>
#include <unistd.h>

// ===== QUIC API 本地类型声明（依据 references/rcp-quic-h.md，ABI 兼容）=====
typedef void Rcp_QuicConn;
typedef void Rcp_QuicSession;
using QuicErrorCode = int;       // 枚举在 aarch64 上为 int（4 字节）
using QuicConnOpt = int;
using QuicStreamOpt = int;
using QuicStreamShutdown = int;

// Rcp_QuicConnOpt 枚举值
static const QuicConnOpt kConnOnConnectedFunction = 3;
static const QuicConnOpt kConnOnErrorFunction = 4;
static const QuicConnOpt kConnOnClosedFunction = 5;
static const QuicConnOpt kConnStreamInboundFunction = 6;
static const QuicConnOpt kConnConnectTimeoutMs = 7;

// Rcp_QuicStreamOpt 枚举值
static const QuicStreamOpt kStreamEventFunction = 0;
static const QuicStreamOpt kStreamDataFunction = 1;

// Rcp_QuicStreamShutdown 枚举值
static const QuicStreamShutdown kStreamShutdownRead = 1;
static const QuicStreamShutdown kStreamShutdownWrite = 2;

// 错误码
static const QuicErrorCode kQuicSuccess = 0;
static const QuicErrorCode kQuicFailed = 1007920001;
static const QuicErrorCode kQuicHandshakeTimeout = 1007920006;

// 结构体（依据 references/rcp-quic-io-vec.md / rcp-quic-stream-data.md）
struct Rcp_QuicIoVec {
    const uint8_t *data;
    uint64_t length;
};
struct Rcp_QuicStreamData {
    const Rcp_QuicIoVec *iov;
    uint32_t iovLen;
    bool fin;
};

// 回调 typedef（签名严格遵循 rcp_quic.h）
typedef void (*QuicConnectionOnConnected)(Rcp_QuicConn *, void *);
typedef void (*QuicConnectionOnError)(Rcp_QuicConn *, void *, QuicErrorCode, const char *);
typedef void (*QuicConnectionOnClosed)(Rcp_QuicConn *, void *);
typedef void (*QuicConnectionOnStreamInbound)(Rcp_QuicConn *, void *, uint64_t);
typedef void (*QuicStreamOnEvent)(Rcp_QuicConn *, void *, uint64_t, QuicErrorCode, const char *);
typedef uint64_t (*QuicStreamOnReceiveData)(Rcp_QuicConn *, void *, uint64_t,
                                            const Rcp_QuicStreamData *);

// librcp_quic.so 函数指针类型
typedef Rcp_QuicSession *(*FnCreateSession)();
typedef void (*FnDestroySession)(Rcp_QuicSession *);
typedef Rcp_QuicConn *(*FnConnCreate)(char *, void *);
typedef QuicErrorCode (*FnConnDestroy)(Rcp_QuicConn *);
typedef QuicErrorCode (*FnConnSetOpt)(Rcp_QuicConn *, QuicConnOpt, const void *, uint32_t);
typedef QuicErrorCode (*FnConnConnect)(Rcp_QuicSession *, Rcp_QuicConn *, const char *, uint16_t);
typedef QuicErrorCode (*FnStreamSetOpt)(Rcp_QuicConn *, uint64_t, QuicStreamOpt, const void *,
                                        uint32_t);
typedef QuicErrorCode (*FnConnStreamShutdown)(Rcp_QuicConn *, uint64_t, QuicStreamShutdown,
                                              uint64_t);

struct QuicApi {
    void *handle{nullptr};
    FnCreateSession createSession{nullptr};
    FnDestroySession destroySession{nullptr};
    FnConnCreate connCreate{nullptr};
    FnConnDestroy connDestroy{nullptr};
    FnConnSetOpt connSetOpt{nullptr};
    FnConnConnect connConnect{nullptr};
    FnStreamSetOpt streamSetOpt{nullptr};
    FnConnStreamShutdown connStreamShutdown{nullptr};
};

// ===== 运行期状态（线程安全）=====
static std::atomic<bool> g_connected{false};
static std::atomic<bool> g_closed{false};
static std::atomic<uint64_t> g_streamId{0};
static std::atomic<int> g_lastErrCode{0};
static std::mutex g_errMutex;
static std::string g_lastErrDetail;

// ===== 回调实现 =====
static void OnConnectedImpl(Rcp_QuicConn *conn, void *userObject)
{
    (void)conn;
    if (userObject == nullptr) {
        return;
    }
    g_connected.store(true);
}

static void OnErrorImpl(Rcp_QuicConn *conn, void *userObject, QuicErrorCode errCode,
                        const char *errDetail)
{
    (void)conn;
    if (userObject == nullptr) {
        return;
    }
    g_lastErrCode.store(errCode);
    if (errDetail != nullptr) {
        std::lock_guard<std::mutex> lock(g_errMutex);
        g_lastErrDetail = errDetail;
    }
}

static void OnClosedImpl(Rcp_QuicConn *conn, void *userObject)
{
    (void)conn;
    if (userObject == nullptr) {
        return;
    }
    g_closed.store(true);
    g_connected.store(false);
}

static void OnStreamInboundImpl(Rcp_QuicConn *conn, void *userObject, uint64_t streamId)
{
    (void)conn;
    (void)userObject;
    g_streamId.store(streamId);
}

static uint64_t OnReceiveDataImpl(Rcp_QuicConn *conn, void *userObject, uint64_t streamId,
                                  const Rcp_QuicStreamData *streamData)
{
    (void)conn;
    (void)streamId;
    (void)userObject;
    if (streamData == nullptr || streamData->iov == nullptr) {
        return 0;
    }
    uint64_t total = 0;
    for (uint32_t i = 0; i < streamData->iovLen; i++) {
        total += streamData->iov[i].length;
    }
    return total;
}

// ===== 工具 =====
static std::string JsonEscape(const std::string &s)
{
    std::string out;
    for (char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default: out += c; break;
        }
    }
    return out;
}

static bool LoadQuicApi(QuicApi &api, std::string &errDetail)
{
    api.handle = dlopen("librcp_quic.so", RTLD_NOW | RTLD_LOCAL);
    if (api.handle == nullptr) {
        const char *e = dlerror();
        errDetail = (e != nullptr) ? std::string(e) : "dlopen librcp_quic.so failed";
        return false;
    }
    dlerror();
    auto load = [&](const char *name) -> void * {
        dlerror();
        void *p = dlsym(api.handle, name);
        const char *e = dlerror();
        if (e != nullptr) {
            errDetail = std::string("dlsym ") + name + " failed: " + e;
            return nullptr;
        }
        return p;
    };
    api.createSession = reinterpret_cast<FnCreateSession>(load("HMS_Rcp_QuicCreateSession"));
    api.destroySession = reinterpret_cast<FnDestroySession>(load("HMS_Rcp_QuicDestroySession"));
    api.connCreate = reinterpret_cast<FnConnCreate>(load("HMS_Rcp_QuicConnCreate"));
    api.connDestroy = reinterpret_cast<FnConnDestroy>(load("HMS_Rcp_QuicConnDestroy"));
    api.connSetOpt = reinterpret_cast<FnConnSetOpt>(load("HMS_Rcp_QuicConnSetOpt"));
    api.connConnect = reinterpret_cast<FnConnConnect>(load("HMS_Rcp_QuicConnConnect"));
    api.streamSetOpt = reinterpret_cast<FnStreamSetOpt>(load("HMS_Rcp_QuicStreamSetOpt"));
    api.connStreamShutdown =
        reinterpret_cast<FnConnStreamShutdown>(load("HMS_Rcp_QuicConnStreamShutdown"));
    return api.createSession && api.destroySession && api.connCreate && api.connDestroy &&
           api.connSetOpt && api.connConnect && api.streamSetOpt && api.connStreamShutdown;
}

// ===== 核心流程：返回 JSON 字符串 =====
static std::string RunQuicConnection(const std::string &serverName, uint16_t port)
{
    const std::string alpn = "h3";
    g_connected.store(false);
    g_closed.store(false);
    g_streamId.store(0);
    g_lastErrCode.store(0);
    {
        std::lock_guard<std::mutex> lock(g_errMutex);
        g_lastErrDetail.clear();
    }

    std::ostringstream oss;

    // 1. 动态加载（失败即版本不可用）
    QuicApi api;
    std::string errDetail;
    if (!LoadQuicApi(api, errDetail)) {
        oss << "{\"status\":\"unavailable\",\"serverName\":\"" << JsonEscape(serverName)
            << "\",\"port\":" << static_cast<int>(port) << ",\"alpn\":\"" << alpn
            << "\",\"connected\":false,\"lastErrorCode\":0,\"lastErrorName\":\"API_NOT_AVAILABLE\""
            << ",\"message\":\"librcp_quic.so 不可用，需 HarmonyOS >= 26.0.0 (API 26)。"
            << JsonEscape(errDetail) << "\"}";
        if (api.handle != nullptr) {
            dlclose(api.handle);
        }
        return oss.str();
    }

    // 2. 创建会话
    Rcp_QuicSession *session = api.createSession();
    if (session == nullptr) {
        oss << "{\"status\":\"error\",\"message\":\"HMS_Rcp_QuicCreateSession 返回空\"}";
        dlclose(api.handle);
        return oss.str();
    }

    // 3. 创建连接
    uint64_t userData = 1;
    std::string alpnMut = alpn;
    Rcp_QuicConn *conn = api.connCreate(const_cast<char *>(alpnMut.c_str()), &userData);
    if (conn == nullptr) {
        oss << "{\"status\":\"error\",\"message\":\"HMS_Rcp_QuicConnCreate 返回空\"}";
        api.destroySession(session);
        dlclose(api.handle);
        return oss.str();
    }

    // 4. 注册回调（C++ 工程必须用 reinterpret_cast 转换函数指针到 const void*）
    QuicConnectionOnConnected onConnected = &OnConnectedImpl;
    api.connSetOpt(conn, kConnOnConnectedFunction,
                   reinterpret_cast<const void *>(&onConnected), sizeof(onConnected));
    QuicConnectionOnError onError = &OnErrorImpl;
    api.connSetOpt(conn, kConnOnErrorFunction, reinterpret_cast<const void *>(&onError),
                   sizeof(onError));
    QuicConnectionOnClosed onClosed = &OnClosedImpl;
    api.connSetOpt(conn, kConnOnClosedFunction, reinterpret_cast<const void *>(&onClosed),
                   sizeof(onClosed));
    QuicConnectionOnStreamInbound onInbound = &OnStreamInboundImpl;
    api.connSetOpt(conn, kConnStreamInboundFunction, reinterpret_cast<const void *>(&onInbound),
                   sizeof(onInbound));

    // 设置握手超时，避免对不可达服务端长时间阻塞
    uint32_t connectTimeoutMs = 3000;
    api.connSetOpt(conn, kConnConnectTimeoutMs,
                   reinterpret_cast<const void *>(&connectTimeoutMs), sizeof(connectTimeoutMs));

    // 5. 发起握手（异步）
    QuicErrorCode err = api.connConnect(session, conn, serverName.c_str(), port);
    if (err != kQuicSuccess) {
        oss << "{\"status\":\"error\",\"lastErrorCode\":" << err
            << ",\"message\":\"HMS_Rcp_QuicConnConnect 同步返回失败\"}";
        api.connDestroy(conn);
        api.destroySession(session);
        dlclose(api.handle);
        return oss.str();
    }

    // 6. 等待握手结果（最长 4 秒）
    for (int i = 0; i < 40 && !g_connected.load() && g_lastErrCode.load() == 0 &&
                        !g_closed.load();
         i++) {
        usleep(100 * 1000);
    }

    // 7. 入站流监听
    uint64_t sid = g_streamId.load();
    if (g_connected.load() && sid != 0) {
        QuicStreamOnEvent onStreamEvent = &OnStreamInboundImpl;
        api.streamSetOpt(conn, sid, kStreamEventFunction,
                         reinterpret_cast<const void *>(&onStreamEvent), sizeof(onStreamEvent));
        QuicStreamOnReceiveData onReceiveData = &OnReceiveDataImpl;
        api.streamSetOpt(conn, sid, kStreamDataFunction,
                         reinterpret_cast<const void *>(&onReceiveData), sizeof(onReceiveData));
    }

    // 8. 优雅关闭与释放（顺序不可颠倒：关流 → 销毁连接 → 销毁会话）
    if (sid != 0) {
        uint64_t appErr = 0;
        api.connStreamShutdown(conn, sid, kStreamShutdownWrite, appErr);
        api.connStreamShutdown(conn, sid, kStreamShutdownRead, appErr);
    }
    api.connDestroy(conn);
    api.destroySession(session);

    int lastErr = g_lastErrCode.load();
    std::string detail;
    {
        std::lock_guard<std::mutex> lock(g_errMutex);
        detail = g_lastErrDetail;
    }
    oss << "{\"status\":\"" << (g_connected.load() ? "success" : "timeout_or_error")
        << "\",\"connected\":" << (g_connected.load() ? "true" : "false")
        << ",\"lastErrorCode\":" << lastErr
        << ",\"lastErrorDetail\":\"" << JsonEscape(detail) << "\"}";
    dlclose(api.handle);
    return oss.str();
}

// ===== NAPI 导出 =====
static napi_value CreateString(napi_env env, const std::string &s)
{
    napi_value v = nullptr;
    napi_create_string_utf8(env, s.c_str(), NAPI_AUTO_LENGTH, &v);
    return v;
}

static napi_value NapiCheckQuicAvailable(napi_env env, napi_callback_info info)
{
    (void)info;
    QuicApi api;
    std::string err;
    bool ok = LoadQuicApi(api, err);
    std::ostringstream oss;
    oss << "{\"status\":\"success\",\"available\":" << (ok ? "true" : "false")
        << ",\"sinceVersion\":\"26.0.0\",\"message\":\""
        << (ok ? "QUIC C API available (device >= 26.0.0)"
               : ("unavailable: " + JsonEscape(err)))
        << "\"}";
    if (api.handle != nullptr) {
        dlclose(api.handle);
    }
    return CreateString(env, oss.str());
}

static napi_value NapiRunQuicConnection(napi_env env, napi_callback_info info)
{
    size_t argc = 2;
    napi_value args[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
    std::string host = "www.example.com";
    uint16_t port = 443;
    if (argc >= 1) {
        char buf[256] = {0};
        size_t len = 0;
        napi_get_value_string_utf8(env, args[0], buf, sizeof(buf) - 1, &len);
        if (len > 0) {
            host = std::string(buf);
        }
    }
    if (argc >= 2) {
        int32_t p = 443;
        napi_get_value_int32(env, args[1], &p);
        if (p > 0 && p <= 65535) {
            port = static_cast<uint16_t>(p);
        }
    }
    return CreateString(env, RunQuicConnection(host, port));
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports)
{
    napi_property_descriptor desc[] = {
        {"checkQuicAvailable", nullptr, NapiCheckQuicAvailable, nullptr, nullptr, nullptr,
         napi_default, nullptr},
        {"runQuicConnection", nullptr, NapiRunQuicConnection, nullptr, nullptr, nullptr,
         napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module quicModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "quicdemo",
    .nm_priv = ((void *)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterQuicModule(void)
{
    napi_module_register(&quicModule);
}
