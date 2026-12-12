#include "PreviewKit/open_file_boost.h"
#include <string>
#include <cstring>

// 缓冲区大小，建议使用MAX_BUFFER_LENGTH(1024)
#define MAX_BUFFER_LENGTH 1024
#define LOG_TAG "OpenFileBoost"

class BasicPreloadExample {
public:
    BasicPreloadExample() : registered_(false) {}
    
    // 应用退出前必须注销回调
    ~BasicPreloadExample() {
        if (registered_) {
            UnregisterPreload();
        }
    }
    
    // 注册文件预加载回调（基础版本）
    bool Initialize() {
        // HMS_OpenFileBoost_RegisterFilePreload注册文件预加载回调（应用启动后尽早注册）
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_RegisterFilePreload(
            QueryAppStateCallback,
            OnFilePreloadCallback,
            CancelFilePreloadCallback);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Register preload failed: %d\n", LOG_TAG, ret);
            return false;
        }
        
        registered_ = true;
        printf("[%s] Register preload success\n", LOG_TAG);
        return true;
    }
    
    void UnregisterPreload() {
        if (!registered_) {
            return;
        }
        
        // 注销文件预加载回调
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_UnregisterFilePreload();
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Unregister preload failed: %d\n", LOG_TAG, ret);
        } else {
            printf("[%s] Unregister preload success\n", LOG_TAG);
            registered_ = false;
        }
    }
    
    // 上报预加载命中事件
    static void NotifyPreloadHit(int32_t fd, const std::string& sandboxPath) {
        // HMS_OpenFileBoost_NotifyPreloadHit上报预加载命中事件
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_NotifyPreloadHit(
            fd, const_cast<char*>(sandboxPath.c_str()),
            static_cast<int32_t>(sandboxPath.length()));
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Notify preload hit failed: %d\n", LOG_TAG, ret);
        } else {
            printf("[%s] Notify preload hit success\n", LOG_TAG);
        }
    }
    
private:
    bool registered_;
    
    // 应用状态查询回调：返回是否允许预加载
    static OpenFileBoost_AppState QueryAppStateCallback(void) {
        printf("[%s] QueryAppStateCallback called\n", LOG_TAG);
        
        bool canPreload = CheckAppState();
        if (canPreload) {
            return OPEN_FILE_BOOST_APP_STATE_ALLOW_PRELOAD;
        } else {
            return OPEN_FILE_BOOST_APP_STATE_REJECT_PRELOAD;
        }
    }
    
    // 文件预加载回调：fileInfo仅在回调上下文有效，不要保存fileInfo指针供回调外使用
    static OpenFileBoost_CbErrCode OnFilePreloadCallback(void* fileInfo) {
        printf("[%s] OnFilePreloadCallback called\n", LOG_TAG);
        
        int32_t fileDescriptor = 0;
        // HMS_OpenFileBoost_GetFdFromPreloadFileInfo获取预加载文件的文件描述符（仅在回调上下文有效）
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
            fileInfo, &fileDescriptor);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Get fd failed: %d\n", LOG_TAG, ret);
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        char sandboxPath[MAX_BUFFER_LENGTH] = {0};
        // HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo获取预加载文件的沙箱路径
        ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
            fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Get sandbox path failed: %d\n", LOG_TAG, ret);
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        printf("[%s] Preload file: fd=%d, path=%s\n", LOG_TAG,
               fileDescriptor, sandboxPath);
        
        // 同步预加载文件（回调必须同步完成，建议<100ms）
        PreloadFileContent(fileDescriptor, sandboxPath);
        
        return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
    }
    
    // 取消预加载回调：系统在内存不足时可能取消预加载，需正确清理预加载资源
    static OpenFileBoost_CbErrCode CancelFilePreloadCallback(void* fileInfo) {
        printf("[%s] CancelFilePreloadCallback called\n", LOG_TAG);
        
        int32_t fileDescriptor = 0;
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
            fileInfo, &fileDescriptor);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Get fd failed: %d\n", LOG_TAG, ret);
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        char sandboxPath[MAX_BUFFER_LENGTH] = {0};
        ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
            fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Get sandbox path failed: %d\n", LOG_TAG, ret);
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        printf("[%s] Cancel preload file: fd=%d, path=%s\n", LOG_TAG,
               fileDescriptor, sandboxPath);
        
        CancelFilePreload(fileDescriptor, sandboxPath);
        
        return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
    }
    
    static bool CheckAppState() {
        return true;
    }
    
    static void PreloadFileContent(int32_t fd, const char* path) {
        printf("[%s] Preloading file content for: %s\n", LOG_TAG, path);
    }
    
    static void CancelFilePreload(int32_t fd, const char* path) {
        printf("[%s] Canceling preload for: %s\n", LOG_TAG, path);
    }
};

int main() {
    BasicPreloadExample example;
    
    if (!example.Initialize()) {
        printf("Failed to initialize basic preload example\n");
        return -1;
    }
    
    printf("Basic preload example running...\n");
    
    example.UnregisterPreload();
    
    return 0;
}