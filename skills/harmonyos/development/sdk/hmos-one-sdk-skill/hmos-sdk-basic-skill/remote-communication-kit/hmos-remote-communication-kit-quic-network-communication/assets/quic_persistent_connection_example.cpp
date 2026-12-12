/*
 * QUIC 长连接接收消息推送 - 完整可编译示例
 *
 * 依赖：
 *   - 头文件：RemoteCommunicationKit/rcp_quic.h（随 HarmonyOS SDK 26.0.0+ 提供）
 *   - 动态库：librcp_quic.so
 *   - 权限：ohos.permission.INTERNET、ohos.permission.GET_NETWORK_INFO
 *
 * 参考文档：
 *   - 开发指南：../references/quic-persistent-connection-guide.md
 *   - C API 头文件：../references/rcp-quic-h.md
 *   - 开发准备：../references/remote-communication-preparations.md
 *
 * 编译配置见同目录 CMakeLists.txt，权限配置见同目录 module.json5。
 */

#include "RemoteCommunicationKit/rcp_quic.h"

#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <string>

// ===== 全局配置（实际运行请替换为真实 QUIC 服务端地址与端口）=====
static const char *g_serverName = "www.example.com";
static uint16_t g_serverPort = 443;
static const char *g_alpn = "h3";

// ===== 运行期状态（线程安全）=====
static std::atomic<uint64_t> g_streamId{0};
static std::atomic<bool> g_connected{false};
static std::atomic<bool> g_shouldStop{false};
static std::mutex g_streamMutex;

// ===== 回调实现（签名严格遵循 rcp_quic.h 中的 typedef）=====

// quic 连接成功回调
static void OnConnectedImpl(Rcp_QuicConn *conn, void *userObject) {
    (void)conn;
    if (userObject == NULL) {
        return;
    }
    g_connected.store(true);
    printf("[QUIC] Connected to server.\n");
}

// quic 连接失败/异常回调
static void OnErrorImpl(Rcp_QuicConn *conn, void *userObject,
                        Rcp_QuicErrorCode errCode, const char *errDetail) {
    (void)conn;
    if (errCode == 0 || userObject == NULL || errDetail == NULL) {
        return;
    }
    printf("[QUIC] Error: code=%d, detail=%s\n", static_cast<int>(errCode), errDetail);
}

// quic 连接关闭回调
static void OnClosedImpl(Rcp_QuicConn *conn, void *userObject) {
    (void)conn;
    if (userObject == NULL) {
        return;
    }
    g_connected.store(false);
    printf("[QUIC] Connection closed.\n");
}

// quic 流数据接收回调（必须返回实际消费的字节数）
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
        // 业务处理示例：打印接收到的数据长度与内容预览
        uint64_t len = streamData->iov[i].length;
        const uint8_t *data = streamData->iov[i].data;
        if (data != NULL && len > 0) {
            printf("[QUIC] Received %llu bytes on stream %llu\n",
                   static_cast<unsigned long long>(len),
                   static_cast<unsigned long long>(streamId));
            // 此处可拷贝/解析 data，避免在回调内长时间阻塞
        }
        totalBytes += len;
    }

    if (streamData->fin) {
        printf("[QUIC] Stream %llu fin flag received (last data).\n",
               static_cast<unsigned long long>(streamId));
    }
    return totalBytes;
}

// quic 流事件回调
static void OnStreamEventImpl(Rcp_QuicConn *conn, void *userObject,
                              uint64_t streamId, Rcp_QuicErrorCode errCode,
                              const char *errDetail) {
    (void)conn;
    (void)userObject;
    printf("[QUIC] Stream %llu event: code=%d, detail=%s\n",
           static_cast<unsigned long long>(streamId),
           static_cast<int>(errCode),
           (errDetail != NULL) ? errDetail : "(null)");
}

// quic 入站流回调（服务端主动创建流时触发）
static void OnStreamInboundImpl(Rcp_QuicConn *conn, void *userObject,
                                uint64_t streamId) {
    (void)conn;
    (void)userObject;
    {
        std::lock_guard<std::mutex> lock(g_streamMutex);
        g_streamId.store(streamId);
    }
    printf("[QUIC] Inbound stream %llu created by peer.\n",
           static_cast<unsigned long long>(streamId));
}

// ===== 核心流程 =====

// 初始化会话与连接，并注册回调
static bool SetupQuic(Rcp_QuicSession **outSession, Rcp_QuicConn **outConn) {
    if (outSession == NULL || outConn == NULL) {
        return false;
    }

    // 1. 创建会话
    Rcp_QuicSession *session = HMS_Rcp_QuicCreateSession();
    if (session == NULL) {
        printf("[QUIC] CreateSession failed (out of memory).\n");
        return false;
    }

    // 2. 创建连接
    uint64_t userData = 1; // 非零，使回调中的 userObject 校验通过
    Rcp_QuicConn *conn = HMS_Rcp_QuicConnCreate(const_cast<char *>(g_alpn), &userData);
    if (conn == NULL) {
        printf("[QUIC] ConnCreate failed.\n");
        HMS_Rcp_QuicDestroySession(session);
        return false;
    }

    // 3. 注册连接回调
    HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CONNECTED_FUNCTION,
                           reinterpret_cast<const void *>(&OnConnectedImpl), 0);
    HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_ERROR_FUNCTION,
                           reinterpret_cast<const void *>(&OnErrorImpl), 0);
    HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_ON_CLOSED_FUNCTION,
                           reinterpret_cast<const void *>(&OnClosedImpl), 0);
    HMS_Rcp_QuicConnSetOpt(conn, RCP_QUIC_CONN_STREAM_INBOUND_FUNCTION,
                           reinterpret_cast<const void *>(&OnStreamInboundImpl), 0);

    *outSession = session;
    *outConn = conn;
    return true;
}

// 为入站流设置监听（在 OnStreamInboundImpl 触发后调用）
static Rcp_QuicErrorCode AttachStreamListeners(Rcp_QuicConn *conn, uint64_t streamId) {
    if (conn == NULL) {
        return RCP_QUIC_ERROR_CODE_INVALID_PARAM;
    }
    Rcp_QuicErrorCode err = HMS_Rcp_QuicStreamSetOpt(
        conn, streamId, RCP_QUIC_STREAM_EVENT_FUNCTION,
        reinterpret_cast<const void *>(&OnStreamEventImpl), 0);
    if (err != RCP_QUIC_ERROR_CODE_SUCCESS) {
        return err;
    }
    err = HMS_Rcp_QuicStreamSetOpt(
        conn, streamId, RCP_QUIC_STREAM_DATA_FUNCTION,
        reinterpret_cast<const void *>(&OnReceiveDataImpl), 0);
    return err;
}

// 优雅关闭流并释放全部资源
static void TeardownQuic(Rcp_QuicSession *session, Rcp_QuicConn *conn, uint64_t streamId) {
    // 1. 关闭流（先写后读）
    if (conn != NULL && streamId != 0) {
        uint64_t appErr = 0;
        HMS_Rcp_QuicConnStreamShutdown(conn, streamId, RCP_QUIC_STREAM_SHUTDOWN_WRITE, appErr);
        HMS_Rcp_QuicConnStreamShutdown(conn, streamId, RCP_QUIC_STREAM_SHUTDOWN_READ, appErr);
    }
    // 2. 销毁连接
    if (conn != NULL) {
        HMS_Rcp_QuicConnDestroy(conn);
    }
    // 3. 销毁会话
    if (session != NULL) {
        HMS_Rcp_QuicDestroySession(session);
    }
}

// 入口：演示完整连接-接收-释放流程
int RunQuicPersistentConnection() {
    Rcp_QuicSession *session = NULL;
    Rcp_QuicConn *conn = NULL;

    // 步骤1：初始化
    if (!SetupQuic(&session, &conn)) {
        return static_cast<int>(RCP_QUIC_ERROR_CODE_FAILED);
    }

    // 步骤2：发起握手（异步，结果通过 OnConnected/OnError 回调）
    Rcp_QuicErrorCode err = HMS_Rcp_QuicConnConnect(session, conn, g_serverName, g_serverPort);
    if (err != RCP_QUIC_ERROR_CODE_SUCCESS) {
        printf("[QUIC] Connect failed: %d\n", static_cast<int>(err));
        TeardownQuic(session, conn, 0);
        return static_cast<int>(err);
    }

    // 步骤3：等待连接建立（实际工程中应使用条件变量，此处简化为轮询）
    while (!g_connected.load() && !g_shouldStop.load()) {
        // 业务可在此处理其他逻辑或等待回调
    }
    if (!g_connected.load()) {
        printf("[QUIC] Not connected, abort.\n");
        TeardownQuic(session, conn, 0);
        return static_cast<int>(RCP_QUIC_ERROR_CODE_FAILED);
    }

    // 步骤4：等待服务端创建流并为其设置监听
    // 实际工程中应在 OnStreamInboundImpl 回调内/后触发 AttachStreamListeners
    uint64_t sid = g_streamId.load();
    if (sid != 0) {
        err = AttachStreamListeners(conn, sid);
        if (err != RCP_QUIC_ERROR_CODE_SUCCESS) {
            printf("[QUIC] AttachStreamListeners failed: %d\n", static_cast<int>(err));
        }
    }

    // 步骤5：业务运行期...（此处由回调持续接收推送数据）
    // 步骤6：退出时释放资源
    TeardownQuic(session, conn, g_streamId.load());
    g_connected.store(false);
    g_streamId.store(0);
    return static_cast<int>(RCP_QUIC_ERROR_CODE_SUCCESS);
}

#ifdef QUIC_DEMO_MAIN
int main() {
    return RunQuicPersistentConnection();
}
#endif
