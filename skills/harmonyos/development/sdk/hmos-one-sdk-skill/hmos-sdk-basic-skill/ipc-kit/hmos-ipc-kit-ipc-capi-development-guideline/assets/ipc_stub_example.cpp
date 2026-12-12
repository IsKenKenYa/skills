#include <IPCKit/ipc_kit.h>
#include <IPCKit/ipc_cremote_object.h>
#include <IPCKit/ipc_cparcel.h>
#include <IPCKit/ipc_error_code.h>
#include <cstring>
#include <new>

class IpcStub {
public:
    // 创建OHIPCRemoteStub对象，用于接收远端请求
    IpcStub() {
        ipcStub_ = OH_IPCRemoteStub_Create("NativeChildIPCStubSample",
            IpcStub::OnRemoteRequest, IpcStub::OnRemoteObjectDestroy, this);
        if (ipcStub_ == nullptr) {
            printf("OH_IPCRemoteStub_Create failed\n");
        }
    }
    
    ~IpcStub() {
        // IPC对象使用完毕后需要调用OH_IPCRemoteStub_Destroy释放资源
        if (ipcStub_ != nullptr) {
            OH_IPCRemoteStub_Destroy(ipcStub_);
            ipcStub_ = nullptr;
        }
    }
    
    OHIPCRemoteStub* GetIpcStub() { return ipcStub_; }
    
private:
    OHIPCRemoteStub* ipcStub_{nullptr};
    const char* interfaceToken_ = "NativeChildIPCStubSample";
    
    // Stub端请求处理回调函数
    static int OnRemoteRequest(uint32_t code, const OHIPCParcel* data, 
                               OHIPCParcel* reply, void* userData);
    // Stub对象销毁回调
    static void OnRemoteObjectDestroy(void* userData);
    static void* OnIpcMemAlloc(int32_t len);
    static void ReleaseIpcMem(void* ipcMem);
    bool CheckInterfaceToken(const OHIPCParcel* data);
    int HandleAdd(const OHIPCParcel* data, OHIPCParcel* reply);
    int HandleRequestExitChildProcess(const OHIPCParcel* data, OHIPCParcel* reply);
    
    int32_t Add(int32_t a, int32_t b) { return a + b; }
    bool RequestExitChildProcess(int32_t exitCode) { return true; }
};

void IpcStub::OnRemoteObjectDestroy(void* userData) {
    printf("IpcStub object destroyed\n");
}

// 自定义内存分配器（限制最大128字节）
void* IpcStub::OnIpcMemAlloc(int32_t len) {
    if (len > 128) {
        return nullptr;
    }
    return new (std::nothrow) char[len];
}

void IpcStub::ReleaseIpcMem(void* ipcMem) {
    delete[] reinterpret_cast<char*>(ipcMem);
}

int IpcStub::OnRemoteRequest(uint32_t code, const OHIPCParcel* data, 
                             OHIPCParcel* reply, void* userData) {
    // 参数校验
    if (userData == nullptr) {
        return OH_IPC_CHECK_PARAM_ERROR;
    }
    
    IpcStub* thiz = reinterpret_cast<IpcStub*>(userData);
    
    // 先读取并校验接口描述符，再根据code调用对应的处理方法
    if (!thiz->CheckInterfaceToken(data)) {
        return OH_IPC_CHECK_PARAM_ERROR;
    }
    
    int ret;
    switch (code) {
        case 0x01:  // IPC_ID_ADD
            ret = thiz->HandleAdd(data, reply);
            break;
        case 0x02:  // IPC_ID_REQUEST_EXIT_PROCESS
            ret = thiz->HandleRequestExitChildProcess(data, reply);
            break;
        default:
            ret = OH_IPC_CODE_OUT_OF_RANGE;
            break;
    }
    return ret;
}

// 接口描述符校验，确保通信身份安全
bool IpcStub::CheckInterfaceToken(const OHIPCParcel* data) {
    char* token;
    int32_t tokenLen;
    int ret = OH_IPCParcel_ReadInterfaceToken(data, &token, &tokenLen, OnIpcMemAlloc);
    if (ret != OH_IPC_SUCCESS) {
        return false;
    }
    
    bool tokenCheckRes = strcmp(token, interfaceToken_) == 0;
    ReleaseIpcMem(token);
    return tokenCheckRes;
}

// 处理加法请求：从data中读取参数，执行业务逻辑，将结果写入reply返回给Proxy端
int IpcStub::HandleAdd(const OHIPCParcel* data, OHIPCParcel* reply) {
    // 从data中读取参数
    int32_t a = 0;
    int32_t b = 0;
    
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

int IpcStub::HandleRequestExitChildProcess(const OHIPCParcel* data, OHIPCParcel* reply) {
    int exitCode = 0;
    if (OH_IPCParcel_ReadInt32(data, &exitCode) != OH_IPC_SUCCESS) {
        return OH_IPC_PARCEL_READ_ERROR;
    }
    
    int32_t ret = RequestExitChildProcess(exitCode) ? 1 : 0;
    return OH_IPCParcel_WriteInt32(reply, ret);
}

IpcStub g_ipcStubObj;

extern "C" {
// 必须使用__attribute__((visibility("default")))确保函数导出可见
// 子进程连接回调，返回Stub对象，用于接收来自主进程的IPC消息并响应
__attribute__((visibility("default"))) OHIPCRemoteStub* NativeChildProcess_OnConnect() {
    return g_ipcStubObj.GetIpcStub();
}

// 子进程主函数，相当于子进程的Main函数，实现子进程的业务逻辑
// 函数返回后子进程随即退出
__attribute__((visibility("default"))) void NativeChildProcessMainProc() {
    printf("Child process main proc running\n");
}
}
}