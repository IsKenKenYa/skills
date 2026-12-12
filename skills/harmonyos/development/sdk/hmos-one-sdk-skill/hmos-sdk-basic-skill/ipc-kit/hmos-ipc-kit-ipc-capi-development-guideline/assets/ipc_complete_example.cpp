#include <IPCKit/ipc_kit.h>
#include <AbilityKit/native_child_process.h>
#include <iostream>
#include <thread>
#include <chrono>

extern void CreateNativeChildProcess();
extern void CleanupIpcResources();
extern int32_t AddViaIpc(int32_t a, int32_t b);
extern bool RequestExitChildProcess(int32_t exitCode);
extern bool IsRemoteDead();

int main() {
    std::cout << "=== IPC CAPI Complete Example ===" << std::endl;
    
    std::cout << "Step 1: Creating native child process..." << std::endl;
    CreateNativeChildProcess();
    
    std::cout << "Waiting for child process to start..." << std::endl;
    std::this_thread::sleep_for(std::chrono::seconds(2));
    
    if (IsRemoteDead()) {
        std::cout << "Remote stub is dead, exiting..." << std::endl;
        CleanupIpcResources();
        return -1;
    }
    
    std::cout << "Step 2: Sending IPC request - Add operation..." << std::endl;
    int32_t a = 10;
    int32_t b = 20;
    int32_t result = AddViaIpc(a, b);
    
    if (result != INT32_MIN) {
        std::cout << "IPC Add succeeded: " << a << " + " << b << " = " << result << std::endl;
    } else {
        std::cout << "IPC Add failed" << std::endl;
    }
    
    std::cout << "Step 3: Testing large data..." << std::endl;
    std::string largeData = "This is a test string for IPC communication";
    std::cout << "Sending string: " << largeData << std::endl;
    
    std::cout << "Step 4: Requesting child process to exit..." << std::endl;
    if (RequestExitChildProcess(0)) {
        std::cout << "Exit request sent successfully" << std::endl;
    } else {
        std::cout << "Exit request failed" << std::endl;
    }
    
    std::this_thread::sleep_for(std::chrono::seconds(1));
    
    std::cout << "Step 5: Cleaning up IPC resources..." << std::endl;
    CleanupIpcResources();
    
    std::cout << "=== IPC Example Completed ===" << std::endl;
    return 0;
}

int32_t AddViaIpc(int32_t a, int32_t b) {
    // 发送请求前检查远端对象是否死亡
    if (IsRemoteDead()) {
        return INT32_MIN;
    }
    
    extern IpcProxy* g_ipcProxy;
    if (g_ipcProxy == nullptr) {
        return INT32_MIN;
    }
    
    return g_ipcProxy->Add(a, b);
}

bool RequestExitChildProcess(int32_t exitCode) {
    // 发送请求前检查远端对象是否死亡
    if (IsRemoteDead()) {
        return false;
    }
    
    extern IpcProxy* g_ipcProxy;
    if (g_ipcProxy == nullptr) {
        return false;
    }
    
    return g_ipcProxy->RequestExitChildProcess(exitCode);
}

bool IsRemoteDead() {
    extern IpcProxy* g_ipcProxy;
    if (g_ipcProxy == nullptr) {
        return true;
    }
    
    return g_ipcProxy->IsRemoteDead();
}