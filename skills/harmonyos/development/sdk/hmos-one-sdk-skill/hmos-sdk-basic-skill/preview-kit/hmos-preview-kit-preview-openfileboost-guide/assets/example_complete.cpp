#include "PreviewKit/open_file_boost.h"
#include <string>
#include <cstring>
#include <vector>
#include <map>
#include <mutex>

#define MAX_BUFFER_LENGTH 1024
#define LOG_TAG "OpenFileBoostComplete"

struct PreloadFileInfo {
    int32_t fd;
    std::string sandboxPath;
    bool isActive;
};

class CompleteOpenFileBoostExample {
public:
    CompleteOpenFileBoostExample()
        : preloadRegistered_(false),
          scanRegistered_(false),
          enabled_(false) {}
    
    ~CompleteOpenFileBoostExample() {
        Cleanup();
    }
    
    bool Initialize() {
        // 查询加速特性是否可用
        enabled_ = HMS_Preview_OpenFileBoost_IsEnabled();
        printf("[%s] OpenFileBoost feature enabled: %s\n", LOG_TAG,
               enabled_ ? "true" : "false");
        
        if (!enabled_) {
            // 服务不可用：降级到普通文件打开流程
            printf("[%s] Feature not available, running in degraded mode\n", LOG_TAG);
            return true;
        }
        
        if (!RegisterPreloadWithOption()) {
            printf("[%s] Failed to register preload\n", LOG_TAG);
            return false;
        }
        
        if (!RegisterFileScan()) {
            printf("[%s] Failed to register file scan\n", LOG_TAG);
            UnregisterPreload();
            return false;
        }
        
        printf("[%s] OpenFileBoost initialized successfully\n", LOG_TAG);
        return true;
    }
    
    void Cleanup() {
        if (preloadRegistered_) {
            UnregisterPreload();
        }
        if (scanRegistered_) {
            UnregisterFileScan();
        }
        
        std::lock_guard<std::mutex> lock(preloadFilesMutex_);
        preloadFiles_.clear();
    }
    
    void OnUserOpenFile(const std::string& filePath) {
        printf("[%s] User opened file: %s\n", LOG_TAG, filePath.c_str());
        
        // 上报文件操作事件
        ReportFileOperation(filePath, "open");
        
        std::lock_guard<std::mutex> lock(preloadFilesMutex_);
        for (auto& pair : preloadFiles_) {
            if (pair.second.sandboxPath == filePath && pair.second.isActive) {
                // 上报预加载命中事件
                NotifyPreloadHit(pair.second.fd, pair.second.sandboxPath);
                break;
            }
        }
    }
    
    void OnUserCloseFile(const std::string& filePath) {
        printf("[%s] User closed file: %s\n", LOG_TAG, filePath.c_str());
        ReportFileOperation(filePath, "close");
    }
    
    void OnUserEditFile(const std::string& filePath) {
        printf("[%s] User editing file: %s\n", LOG_TAG, filePath.c_str());
        ReportFileOperation(filePath, "edit");
    }
    
private:
    bool preloadRegistered_;
    bool scanRegistered_;
    bool enabled_;
    std::map<int32_t, PreloadFileInfo> preloadFiles_;
    std::mutex preloadFilesMutex_;
    
    bool RegisterPreloadWithOption() {
        std::vector<OpenFileBoost_SupportFile*> supportFiles;
        
        struct FileConfig {
            std::string suffix;
            uint64_t lowerLimitKb;
            uint64_t upperLimitKb;
        };
        
        std::vector<FileConfig> configs = {
            {".pptx", 20 * 1024, 2 * 1024 * 1024},
            {".docx", 5 * 1024, 2 * 1024 * 1024},
            {".pdf", 10 * 1024, 5 * 1024 * 1024},
            {".xlsx", 10 * 1024, 3 * 1024 * 1024}
        };
        
        for (const auto& config : configs) {
            OpenFileBoost_SupportFile* supportFile = nullptr;
            // 创建支持文件配置（文件后缀、大小范围）
            OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_SupportFileCreate(
                config.suffix.c_str(),
                static_cast<uint32_t>(config.suffix.length()),
                config.lowerLimitKb,
                config.upperLimitKb,
                &supportFile);
            
            if (ret != OPEN_FILE_BOOST_SUCCESS) {
                printf("[%s] Create support file failed: %d\n", LOG_TAG, ret);
                CleanupSupportFiles(supportFiles);
                return false;
            }
            
            supportFiles.push_back(supportFile);
            printf("[%s] Created support file: %s (%luKB-%luKB)\n", LOG_TAG,
                   config.suffix.c_str(), config.lowerLimitKb, config.upperLimitKb);
        }
        
        OpenFileBoost_Options* options = nullptr;
        // 创建选项
        OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_OptionsCreate(&options);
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

        // 清理资源
        HMS_Preview_OpenFileBoost_OptionsDestroy(options);
        CleanupSupportFiles(supportFiles);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Register preload failed: %d\n", LOG_TAG, ret);
            return false;
        }
        
        preloadRegistered_ = true;
        printf("[%s] Register preload success\n", LOG_TAG);
        return true;
    }
    
    void UnregisterPreload() {
        // 注销文件预加载回调
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_UnregisterFilePreload();
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Unregister preload failed: %d\n", LOG_TAG, ret);
        } else {
            preloadRegistered_ = false;
            printf("[%s] Unregister preload success\n", LOG_TAG);
        }
    }
    
    // 注册文件扫描回调
    bool RegisterFileScan() {
        FileScanBoost_ScanOption* scanOption = nullptr;
        // 创建扫描选项
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanOptionCreate(&scanOption);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Create scan option failed: %d\n", LOG_TAG, res);
            return false;
        }
        
        std::vector<std::string> fileTypes = {"xlsx", "xls", "docx", "doc", "pdf"};
        for (const auto& fileType : fileTypes) {
            // 添加支持的文件类型
            res = HMS_Preview_FileScanBoost_ScanOptionAddSupportFile(
                scanOption, fileType.c_str(),
                static_cast<uint32_t>(fileType.length()));
            
            if (res != FILE_SCAN_BOOST_SUCCESS) {
                printf("[%s] Add support file %s failed: %d\n",
                       LOG_TAG, fileType.c_str(), res);
                HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
                return false;
            }
        }
        
        // 注册文件扫描回调
        res = HMS_Preview_FileScanBoost_RegisterFileScan(OnFileScanCallback, scanOption);

        // 销毁扫描选项
        HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Register file scan failed: %d\n", LOG_TAG, res);
            return false;
        }
        
        scanRegistered_ = true;
        printf("[%s] Register file scan success\n", LOG_TAG);
        return true;
    }
    
    void UnregisterFileScan() {
        // 注销文件扫描回调
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_UnregisterFileScan();
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Unregister file scan failed: %d\n", LOG_TAG, res);
        } else {
            scanRegistered_ = false;
            printf("[%s] Unregister file scan success\n", LOG_TAG);
        }
    }
    
    void ReportFileOperation(const std::string& filePath,
                              const std::string& operationType) {
        if (!enabled_) {
            return;
        }
        
        // 上报文件操作事件：创建文件操作信息并上报
        OpenFileBoost_FileOperationInfo* fileOpInfo = nullptr;
        OpenFileBoost_ErrCode ret = HMS_Preview_OpenFileBoost_FileOperationInfoCreate(
            filePath.c_str(), static_cast<uint32_t>(filePath.length()),
            operationType.c_str(), static_cast<uint32_t>(operationType.length()),
            &fileOpInfo);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Create file operation info failed: %d\n", LOG_TAG, ret);
            return;
        }
        
        // HMS_Preview_OpenFileBoost_NotifyFileOperation上报文件操作事件，优化预测算法
        ret = HMS_Preview_OpenFileBoost_NotifyFileOperation(fileOpInfo);
        HMS_Preview_OpenFileBoost_FileOperationInfoDestroy(fileOpInfo);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Notify file operation failed: %d\n", LOG_TAG, ret);
        }
    }
    
    // 上报预加载命中事件
    void NotifyPreloadHit(int32_t fd, const std::string& sandboxPath) {
        // HMS_OpenFileBoost_NotifyPreloadHit上报预加载命中事件
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_NotifyPreloadHit(
            fd, const_cast<char*>(sandboxPath.c_str()),
            static_cast<int32_t>(sandboxPath.length()));
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            printf("[%s] Notify preload hit failed: %d\n", LOG_TAG, ret);
        } else {
            printf("[%s] Notify preload hit success: %s\n", LOG_TAG, sandboxPath.c_str());
        }
    }
    
    void CleanupSupportFiles(std::vector<OpenFileBoost_SupportFile*>& supportFiles) {
        for (auto* supportFile : supportFiles) {
            HMS_Preview_OpenFileBoost_SupportFileDestroy(supportFile);
        }
        supportFiles.clear();
    }
    
    static OpenFileBoost_AppState QueryAppStateCallback(void) {
        bool canPreload = CheckAppState();
        return canPreload ? OPEN_FILE_BOOST_APP_STATE_ALLOW_PRELOAD :
                            OPEN_FILE_BOOST_APP_STATE_REJECT_PRELOAD;
    }
    
    // 文件预加载回调：fileInfo仅在回调上下文有效，不要保存fileInfo指针供回调外使用
    static OpenFileBoost_CbErrCode OnFilePreloadCallback(void* fileInfo) {
        int32_t fd = 0;
        // HMS_OpenFileBoost_GetFdFromPreloadFileInfo获取预加载文件的文件描述符（仅在回调上下文有效）
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
            fileInfo, &fd);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        char sandboxPath[MAX_BUFFER_LENGTH] = {0};
        // HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo获取预加载文件的沙箱路径
        ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
            fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        printf("[%s] Preload file: fd=%d, path=%s\n", LOG_TAG, fd, sandboxPath);
        
        PreloadFileContent(fd, sandboxPath);
        
        return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
    }
    
    static OpenFileBoost_CbErrCode CancelFilePreloadCallback(void* fileInfo) {
        int32_t fd = 0;
        OpenFileBoost_ErrCode ret = HMS_OpenFileBoost_GetFdFromPreloadFileInfo(
            fileInfo, &fd);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        char sandboxPath[MAX_BUFFER_LENGTH] = {0};
        ret = HMS_OpenFileBoost_GetSandboxPathFromPreloadFileInfo(
            fileInfo, sandboxPath, MAX_BUFFER_LENGTH);
        
        if (ret != OPEN_FILE_BOOST_SUCCESS) {
            return OPEN_FILE_BOOST_CALLBACK_FAILURE;
        }
        
        printf("[%s] Cancel preload: fd=%d, path=%s\n", LOG_TAG, fd, sandboxPath);
        
        CancelFilePreload(fd, sandboxPath);
        
        return OPEN_FILE_BOOST_CALLBACK_SUCCESS;
    }
    
    // 文件扫描回调：在回调中同步完成文件扫描，返回SUCCESS表示接受扫描任务
    static FileScanBoost_CbErrCode OnFileScanCallback(int32_t fd,
                                                        const char* path,
                                                        uint32_t pathLen) {
        printf("[%s] File scan: fd=%d, path=%s\n", LOG_TAG, fd, path);
        
        FileScanBoost_ScanResult* scanResult = nullptr;
        // 创建扫描结果
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanResultCreate(&scanResult);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        bool scanSuccess = PerformFileScan(fd, path);
        
        // 设置扫描状态
        FileScanBoost_ScanState state = scanSuccess ?
            FILE_SCAN_BOOST_SCAN_STATE_SUCCESS :
            FILE_SCAN_BOOST_SCAN_STATE_PROCESS_ERROR;
        
        // 设置扫描状态、最大原子耗时(ms)、内存占用(MB)
        HMS_Preview_FileScanBoost_ScanResultSetState(scanResult, state);
        HMS_Preview_FileScanBoost_ScanResultSetMaxAtomicTime(scanResult, scanSuccess ? 1500 : 0);
        HMS_Preview_FileScanBoost_ScanResultSetMemSize(scanResult, scanSuccess ? 3 : 0);
        
        // 向系统报告扫描结果
        res = HMS_Preview_FileScanBoost_ReportScanResult(path, pathLen, scanResult);
        HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
        
        return (res == FILE_SCAN_BOOST_SUCCESS) ?
            FILE_SCAN_BOOST_CALLBACK_SUCCESS : FILE_SCAN_BOOST_CALLBACK_FAILURE;
    }
    
    static bool CheckAppState() {
        return true;
    }
    
    static void PreloadFileContent(int32_t fd, const char* path) {
        printf("[%s] Preloading file content: %s\n", LOG_TAG, path);
    }
    
    static void CancelFilePreload(int32_t fd, const char* path) {
        printf("[%s] Canceling preload: %s\n", LOG_TAG, path);
    }
    
    static bool PerformFileScan(int32_t fd, const char* path) {
        printf("[%s] Scanning file: %s\n", LOG_TAG, path);
        return true;
    }
};

int main() {
    CompleteOpenFileBoostExample example;
    
    if (!example.Initialize()) {
        printf("Failed to initialize complete example\n");
        return -1;
    }
    
    printf("Complete OpenFileBoost example running...\n");
    
    std::vector<std::string> testFiles = {
        "/data/storage/el2/base/files/document.docx",
        "/data/storage/el2/base/files/presentation.pptx",
        "/data/storage/el2/base/files/spreadsheet.xlsx",
        "/data/storage/el2/base/files/report.pdf"
    };
    
    for (const auto& file : testFiles) {
        example.OnUserOpenFile(file);
        example.OnUserEditFile(file);
        example.OnUserCloseFile(file);
    }
    
    example.Cleanup();
    
    printf("Complete OpenFileBoost example finished\n");
    
    return 0;
}