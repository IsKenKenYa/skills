#include "PreviewKit/open_file_boost.h"
#include <vector>
#include <string>
#include <cstring>

#define MAX_BUFFER_LENGTH 1024
#define LOG_TAG "PreloadWithOption"

class PreloadWithOptionExample {
public:
    PreloadWithOptionExample() : registered_(false) {}
    
    ~PreloadWithOptionExample() {
        if (registered_) {
            UnregisterPreload();
        }
    }
    
    bool Initialize() {
        std::vector<OpenFileBoost_SupportFile*> supportFiles;
        
        // 创建.pptx文件配置（20KB-2MB）
        OpenFileBoost_ErrCode ret = CreateSupportFile(".pptx", 5,
            20 * 1024, 2 * 1024 * 1024, supportFiles);
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            CleanupSupportFiles(supportFiles);
            return false;
        }
        
        // 创建.docx文件配置（5KB-2MB）
        ret = CreateSupportFile(".docx", 5,
            5 * 1024, 2 * 1024 * 1024, supportFiles);
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            CleanupSupportFiles(supportFiles);
            return false;
        }
        
        ret = CreateSupportFile(".pdf", 4,
            10 * 1024, 5 * 1024 * 1024, supportFiles);
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            CleanupSupportFiles(supportFiles);
            return false;
        }
        
        OpenFileBoost_Options* options = nullptr;
        // 创建选项
        ret = HMS_Preview_OpenFileBoost_OptionsCreate(&options);
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Create options failed: %d\n", LOG_TAG, ret);
            CleanupSupportFiles(supportFiles);
            return false;
        }
        
        // 添加文件类型到选项
        for (auto* supportFile : supportFiles) {
            ret = HMS_Preview_OpenFileBoost_OptionsAddSupportFile(options, supportFile);
            if (ret != OPEN_FILE_BOOST_SUCCESS) {
                printf("[%s] Add support file failed: %d\n", LOG_TAG, ret);
                HMS_Preview_OpenFileBoost_OptionsDestroy(options);
                CleanupSupportFiles(supportFiles);
                return false;
            }
        }
        
        // 注册预加载回调（带配置选项）
        ret = HMS_Preview_OpenFileBoost_RegisterFilePreloadWithOption(
            QueryAppStateCallback,
            OnFilePreloadCallback,
            CancelFilePreloadCallback,
            options);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Register preload with option failed: %d\n", LOG_TAG, ret);
            HMS_Preview_OpenFileBoost_OptionsDestroy(options);
            CleanupSupportFiles(supportFiles);
            return false;
        }
        
        registered_ = true;
        printf("[%s] Register preload with option success\n", LOG_TAG);
        
        HMS_Preview_OpenFileBoost_OptionsDestroy(options);
        CleanupSupportFiles(supportFiles);
        
        return true;
    }
    
    void UnregisterPreload() {
        if (!registered_) {
            return;
        }
        
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_UnregisterFilePreload();
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Unregister preload failed: %d\n", LOG_TAG, ret);
        } else {
            printf("[%s] Unregister preload success\n", LOG_TAG);
            registered_ = false;
        }
    }
    
    // 查询加速特性是否可用
    bool CheckEnabled() {
        // HMS_Preview_OpenFileBoost_IsEnabled查询文件打开加速特性是否使能
        bool isEnabled = HMS_Preview_OpenFileBoost_IsEnabled();
        printf("[%s] OpenFileBoost enabled: %s\n", LOG_TAG,
               isEnabled ? "true" : "false");
        return isEnabled;
    }
    
    // 上报文件操作事件
    void ReportFileOperation(const std::string& filePath,
                              const std::string& operationType) {
        OpenFileBoost_FileOperationInfo* fileOpInfo = nullptr;
        // 创建文件操作信息并上报
        OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_FileOperationInfoCreate(
            filePath.c_str(), static_cast<uint32_t>(filePath.length()),
            operationType.c_str(), static_cast<uint32_t>(operationType.length()),
            &fileOpInfo);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Create file operation info failed: %d\n", LOG_TAG, ret);
            return;
        }
        
        // HMS_Preview_OpenFileBoost_NotifyFileOperation上报文件操作事件
        ret = HMS_Preview_OpenFileBoost_NotifyFileOperation(fileOpInfo);
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Notify file operation failed: %d\n", LOG_TAG, ret);
        } else {
            printf("[%s] Notify file operation success: %s on %s\n", LOG_TAG,
                   operationType.c_str(), filePath.c_str());
        }
        
        HMS_Preview_OpenFileBoost_FileOperationInfoDestroy(fileOpInfo);
    }
    
private:
    bool registered_;
    
    OpenFileBoost_ErrCode CreateSupportFile(const char* suffix, uint32_t suffixLen,
                                             uint64_t lowerLimitKb, uint64_t upperLimitKb,
                                             std::vector<OpenFileBoost_SupportFile*>& supportFiles) {
        OpenFileBoost_SupportFile* supportFile = nullptr;
        OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_SupportFileCreate(
            suffix, suffixLen, lowerLimitKb, upperLimitKb, &supportFile);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Create support file failed for %s: %d\n",
                   LOG_TAG, suffix, ret);
            return ret;
        }
        
        supportFiles.push_back(supportFile);
        printf("[%s] Created support file: %s (%luKB-%luKB)\n", LOG_TAG,
               suffix, lowerLimitKb, upperLimitKb);
        return OPEN_FILE_BOOST_SUCCESS;
    }
    
    void CleanupSupportFiles(std::vector<OpenFileBoost_SupportFile*>& supportFiles) {
        for (auto* supportFile : supportFiles) {
            HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFile);
        }
        supportFiles.clear();
    }
    
    static OpenFileBoost_AppState QueryAppStateCallback(void) {
        printf("[%s] QueryAppStateCallback called\n", LOG_TAG);
        
        bool canPreload = CheckAppState();
        if (canPreload) {
            return OPEN_FILE_BOOST_APP_STATE_ALLOW_PRELOAD;
        } else {
            return OPEN_FILE_BOOST_APP_STATE_REJECT_PRELOAD;
        }
    }
    
    // 文件预加载回调：fileInfo仅在回调上下文有效
    static OpenFileBoost_CbErrCode OnFilePreloadCallback(void* fileInfo) {
        printf("[%s] OnFilePreloadCallback called\n", LOG_TAG);
        
        int32_t fileDescriptor = 0;
        // HMS_OpenFileBoost_GetFdFromPreloadFileInfo获取预加载文件的文件描述符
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
        
        PreloadFileContent(fileDescriptor, sandboxPath);
        
        return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
    }
    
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
    PreloadWithOptionExample example;
    
    if (!example.CheckEnabled()) {
        printf("OpenFileBoost feature is not enabled, exiting\n");
        return -1;
    }
    
    if (!example.Initialize()) {
        printf("Failed to initialize preload with option example\n");
        return -1;
    }
    
    printf("Preload with option example running...\n");
    
    example.ReportFileOperation("/data/storage/el2/base/files/test.docx", "open");
    
    example.UnregisterPreload();
    
    return 0;
}