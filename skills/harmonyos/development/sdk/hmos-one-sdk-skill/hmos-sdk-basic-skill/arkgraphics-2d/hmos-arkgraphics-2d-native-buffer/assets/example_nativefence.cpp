#include <native_fence/native_fence.h>
#include <iostream>
#include <cstring>
#include <chrono>
#include <signal.h>
#include <sys/signalfd.h>
#include <unistd.h>

class NativeFenceManager {
public:
    NativeFenceManager() : fenceFd_(-1) {}
    
    ~NativeFenceManager() {
        if (fenceFd_ >= 0) {
            OH_NativeFence_Close(fenceFd_);
            std::cout << "FenceFd closed in destructor" << std::endl;
        }
    }
    
    bool createFenceFd() {
        // 使用signalfd()接口创建fenceFd
        sigset_t mask;
        sigemptyset(&mask);
        sigaddset(&mask, SIGINT);
        sigaddset(&mask, SIGURG);
        
        if (sigprocmask(SIG_BLOCK, &mask, NULL) < 0) {
            std::cerr << "Failed to set signal mask" << std::endl;
            return false;
        }
        
        fenceFd_ = signalfd(-1, &mask, 0);
        if (fenceFd_ < 0) {
            std::cerr << "Failed to create signalfd: " << strerror(errno) << std::endl;
            return false;
        }
        
        std::cout << "FenceFd created: " << fenceFd_ << std::endl;
        return true;
    }
    
    bool validateFenceFd() {
        // 判断传入的fenceFd是否合法
        bool isValid = OH_NativeFence_IsValid(fenceFd_);
        if (!isValid) {
            std::cerr << "FenceFd is invalid: " << fenceFd_ << std::endl;
            return false;
        }
        std::cout << "FenceFd is valid" << std::endl;
        return true;
    }
    
    bool waitForCompletion(uint32_t timeoutMs) {
        auto startTime = std::chrono::steady_clock::now();
        // 阻塞传入的fenceFd，超时参数指定允许等待的最长时间，等待fence完成后进行下一步操作
        bool result = OH_NativeFence_Wait(fenceFd_, timeoutMs);
        auto endTime = std::chrono::steady_clock::now();
        
        auto duration = std::chrono::duration_cast<std::chrono::milliseconds>(
            endTime - startTime).count();
        
        if (result) {
            std::cout << "Fence completed within " << timeoutMs << "ms, actual: " 
                      << duration << "ms" << std::endl;
        } else {
            std::cerr << "Fence wait failed after " << duration << "ms" << std::endl;
        }
        
        return result;
    }
    
    bool waitForever() {
        std::cout << "Starting forever wait..." << std::endl;
        auto startTime = std::chrono::steady_clock::now();
        // 永久阻塞传入的fenceFd
        bool result = OH_NativeFence_WaitForever(fenceFd_);
        auto endTime = std::chrono::steady_clock::now();
        
        auto duration = std::chrono::duration_cast<std::chrono::milliseconds>(
            endTime - startTime).count();
        
        if (result) {
            std::cout << "Fence completed, duration: " << duration << "ms" << std::endl;
        } else {
            std::cerr << "Fence wait forever failed, duration: " << duration << "ms" << std::endl;
        }
        
        return result;
    }
    
    void closeFenceFd() {
        if (fenceFd_ >= 0) {
            // 关闭fenceFd
            OH_NativeFence_Close(fenceFd_);
            std::cout << "FenceFd closed: " << fenceFd_ << std::endl;
            fenceFd_ = -1;
        }
    }
    
    int getFenceFd() const { return fenceFd_; }

private:
    int fenceFd_;
};

int demonstrateBasicUsage() {
    std::cout << "\n=== Basic Usage Demo ===" << std::endl;
    
    NativeFenceManager manager;
    
    if (!manager.createFenceFd()) {
        return -1;
    }
    
    if (!manager.validateFenceFd()) {
        return -2;
    }
    
    constexpr uint32_t TIMEOUT_MS = 3000;
    manager.waitForCompletion(TIMEOUT_MS);
    
    manager.closeFenceFd();
    
    return 0;
}

int demonstrateWaitForever() {
    std::cout << "\n=== Wait Forever Demo ===" << std::endl;
    
    NativeFenceManager manager;
    
    if (!manager.createFenceFd()) {
        return -1;
    }
    
    if (!manager.validateFenceFd()) {
        return -2;
    }
    
    manager.waitForever();
    
    manager.closeFenceFd();
    
    return 0;
}

int demonstrateErrorHandling() {
    std::cout << "\n=== Error Handling Demo ===" << std::endl;
    
    int invalidFd = -1;
    
    bool isValid = OH_NativeFence_IsValid(invalidFd);
    std::cout << "Invalid fenceFd (-1) validation: " << (isValid ? "true" : "false") 
              << std::endl;
    
    constexpr uint32_t TIMEOUT_MS = 1000;
    bool waitResult = OH_NativeFence_Wait(invalidFd, TIMEOUT_MS);
    std::cout << "Wait on invalid fenceFd: " << (waitResult ? "success" : "failed") 
              << std::endl;
    
    return 0;
}

int demonstrateFallbackStrategy() {
    std::cout << "\n=== Fallback Strategy Demo ===" << std::endl;
    
    NativeFenceManager manager;
    
    if (!manager.createFenceFd()) {
        std::cerr << "Primary approach failed, using alternative sync mechanism" 
                  << std::endl;
        return -1;
    }
    
    if (!manager.validateFenceFd()) {
        std::cerr << "Validation failed, skip wait operation" << std::endl;
        manager.closeFenceFd();
        return -2;
    }
    
    constexpr uint32_t PRIMARY_TIMEOUT_MS = 1000;
    bool result = manager.waitForCompletion(PRIMARY_TIMEOUT_MS);
    
    if (!result) {
        std::cout << "Primary timeout failed, trying extended timeout..." << std::endl;
        
        constexpr uint32_t FALLBACK_TIMEOUT_MS = 5000;
        result = manager.waitForCompletion(FALLBACK_TIMEOUT_MS);
        
        if (!result) {
            std::cerr << "All wait attempts failed, proceeding without sync" << std::endl;
            manager.closeFenceFd();
            return 1;
        }
    }
    
    std::cout << "Sync completed successfully" << std::endl;
    manager.closeFenceFd();
    
    return 0;
}

int main() {
    std::cout << "NativeFence Demo Application" << std::endl;
    std::cout << "API Version: 20" << std::endl;
    std::cout << "SystemCapability: SystemCapability.Graphic.Graphic2D.NativeWindow" 
              << std::endl;
    
    int ret1 = demonstrateBasicUsage();
    std::cout << "Basic usage result: " << ret1 << std::endl;
    
    int ret2 = demonstrateErrorHandling();
    std::cout << "Error handling result: " << ret2 << std::endl;
    
    int ret3 = demonstrateFallbackStrategy();
    std::cout << "Fallback strategy result: " << ret3 << std::endl;
    
    std::cout << "\n=== All demos completed ===" << std::endl;
    
    return 0;
}