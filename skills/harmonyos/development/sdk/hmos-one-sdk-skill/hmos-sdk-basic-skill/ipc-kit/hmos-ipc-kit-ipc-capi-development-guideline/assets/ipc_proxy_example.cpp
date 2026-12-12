#include <IPCKit/ipc_kit.h>
#include <IPCKit/ipc_cremote_object.h>
#include <IPCKit/ipc_cparcel.h>
#include <IPCKit/ipc_error_code.h>
#include <AbilityKit/native_child_process.h>
#include <memory>

// Proxy端用于向远端Stub发送IPC请求
class IpcProxy {
public:
    IpcProxy(OHIPCRemoteProxy* ipcProxy) : ipcProxy_(ipcProxy) {}
    
    ~IpcProxy() {
        // IPC对象使用完毕后需要调用OH_IPCRemoteProxy_Destroy释放
        if (ipcProxy_ != nullptr) {
            OH_IPCRemoteProxy_Destroy(ipcProxy_);
            ipcProxy_ = nullptr;
        }
    }
    
    // 加法请求：写入接口描述符和请求数据，发送IPC请求，从reply中读取处理结果
    int32_t Add(int32_t a, int32_t b) {
        if (ipcProxy_ == nullptr) {
            return INT32_MIN;
        }
        
        int32_t result = INT32_MIN;
        
        // 创建OHIPCParcel对象
        OHIPCParcel* data = OH_IPCParcel_Create();
        OHIPCParcel* reply = OH_IPCParcel_Create();
        
        if (data == nullptr || reply == nullptr) {
            if (data) OH_IPCParcel_Destroy(data);
            if (reply) OH_IPCParcel_Destroy(reply);
            return result;
        }
        
        // 写入接口描述符和请求数据，不同操作通过不同的code值进行区分
        if (!WriteInterfaceToken(data) ||
            OH_IPCParcel_WriteInt32(data, a) != OH_IPC_SUCCESS ||
            OH_IPCParcel_WriteInt32(data, b) != OH_IPC_SUCCESS) {
            OH_IPCParcel_Destroy(data);
            OH_IPCParcel_Destroy(reply);
            return result;
        }
        
        OH_IPC_MessageOption ipcOpt;
        ipcOpt.mode = OH_IPC_REQUEST_MODE_SYNC;  // 同步模式
        ipcOpt.timeout = 0;  // timeout=0表示不限制超时
        ipcOpt.reserved = nullptr;
        
        int ret = OH_IPCRemoteProxy_SendRequest(ipcProxy_, 0x01, data, reply, &ipcOpt);
        
        if (ret == OH_IPC_SUCCESS) {
            OH_IPCParcel_ReadInt32(reply, &result);
        }
        
        // 销毁OHIPCParcel对象
        OH_IPCParcel_Destroy(data);
        OH_IPCParcel_Destroy(reply);
        return result;
    }
    
    bool RequestExitChildProcess(int32_t exitCode) {
        if (ipcProxy_ == nullptr) {
            return false;
        }
        
        OHIPCParcel* data = OH_IPCParcel_Create();
        OHIPCParcel* reply = OH_IPCParcel_Create();
        
        if (data == nullptr || reply == nullptr) {
            if (data) OH_IPCParcel_Destroy(data);
            if (reply) OH_IPCParcel_Destroy(reply);
            return false;
        }
        
        if (!WriteInterfaceToken(data) ||
            OH_IPCParcel_WriteInt32(data, exitCode) != OH_IPC_SUCCESS) {
            OH_IPCParcel_Destroy(data);
            OH_IPCParcel_Destroy(reply);
            return false;
        }
        
        OH_IPC_MessageOption ipcOpt;
        ipcOpt.mode = OH_IPC_REQUEST_MODE_SYNC;  // 同步模式
        ipcOpt.timeout = 0;  // timeout=0表示不限制超时
        ipcOpt.reserved = nullptr;
        
        int ret = OH_IPCRemoteProxy_SendRequest(ipcProxy_, 0x02, data, reply, &ipcOpt);
        
        // 销毁OHIPCParcel对象
        OH_IPCParcel_Destroy(data);
        OH_IPCParcel_Destroy(reply);
        
        return ret == OH_IPC_SUCCESS;
    }
    
    // 检查远端对象是否死亡
    bool IsRemoteDead() {
        if (ipcProxy_ == nullptr) {
            return true;
        }
        return OH_IPCRemoteProxy_IsRemoteDead(ipcProxy_) == 1;
    }
    
    OHIPCRemoteProxy* GetProxy() { return ipcProxy_; }
    
private:
    OHIPCRemoteProxy* ipcProxy_{nullptr};
    const char* interfaceToken_ = "NativeChildIPCStubSample";
    
    // 写入接口描述符
    bool WriteInterfaceToken(OHIPCParcel* data) {
        return OH_IPCParcel_WriteInterfaceToken(data, interfaceToken_) == OH_IPC_SUCCESS;
    }
};

static IpcProxy* g_ipcProxy = nullptr;
static OHIPCDeathRecipient* g_deathRecipient = nullptr;

// 死亡监听回调，远端Stub对象死亡时触发，清理本地资源
void OnDeathRecipientCallback(void* userData) {
    printf("Remote stub object died\n");
    if (g_ipcProxy != nullptr) {
        delete g_ipcProxy;
        g_ipcProxy = nullptr;
    }
}

// 死亡监听对象销毁回调
void OnDeathRecipientDestroyCallback(void* userData) {
    printf("Death recipient destroyed\n");
}

// 子进程启动回调，获取与子进程Stub对象对应的remoteProxy
void OnNativeChildProcessStarted(int errCode, OHIPCRemoteProxy* remoteProxy) {
    if (errCode != NCP_NO_ERROR) {
        printf("Native child process start failed: %d\n", errCode);
        return;
    }
    
    // 保存remoteProxy对象，后续基于IPC Kit提供的API同子进程间进行IPC通信
    g_ipcProxy = new IpcProxy(remoteProxy);
    
    // 创建用于监听远端OHIPCRemoteStub对象死亡的通知对象
    g_deathRecipient = OH_IPCDeathRecipient_Create(
        OnDeathRecipientCallback, OnDeathRecipientDestroyCallback, nullptr);
    
    if (g_deathRecipient != nullptr) {
        // 向OHIPCRemoteProxy对象注册死亡监听
        int ret = OH_IPCRemoteProxy_AddDeathRecipient(remoteProxy, g_deathRecipient);
        if (ret != OH_IPC_SUCCESS) {
            printf("AddDeathRecipient failed: %d\n", ret);
            OH_IPCDeathRecipient_Destroy(g_deathRecipient);
            g_deathRecipient = nullptr;
        }
    }
    
    printf("IPC proxy created and death recipient registered\n");
}

// 主进程调用OH_Ability_CreateNativeChildProcess启动子进程
void CreateNativeChildProcess() {
    // 第一个参数为实现了子进程必要导出方法的动态库文件名称
    int32_t ret = OH_Ability_CreateNativeChildProcess(
        "libchildprocesssample.so", OnNativeChildProcessStarted);
    
    if (ret != NCP_NO_ERROR) {
        printf("Create native child process failed: %d\n", ret);
    }
}

// 清理IPC资源：移除并销毁死亡监听对象，销毁Proxy对象
void CleanupIpcResources() {
    if (g_ipcProxy != nullptr) {
        if (g_deathRecipient != nullptr) {
            // 移除死亡监听
            OH_IPCRemoteProxy_RemoveDeathRecipient(
                g_ipcProxy->GetProxy(), g_deathRecipient);
            OH_IPCDeathRecipient_Destroy(g_deathRecipient);
            g_deathRecipient = nullptr;
        }
        delete g_ipcProxy;
        g_ipcProxy = nullptr;
    }
}