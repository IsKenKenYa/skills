#include "PreviewKit/open_file_boost.h"
#include <string>
#include <cstring>
#include <vector>

#define MAX_BUFFER_LENGTH 1024
#define LOG_TAG "FileScanBoost"

class FileScanBoostExample {
public:
    FileScanBoostExample() : registered_(false) {}
    
    ~FileScanBoostExample() {
        if (registered_) {
            UnregisterFileScan();
        }
    }
    
    // 注册文件扫描回调（26.0.0+）
    bool Initialize() {
        FileScanBoost_ScanOption* scanOption = nullptr;
        // 创建扫描选项
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanOptionCreate(&scanOption);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Create scan option failed: %d\n", LOG_TAG, res);
            return false;
        }
        
        // 添加支持的文件类型
        std::vector<std::string> fileTypes = {"xlsx", "xls", "docx", "doc"};
        for (const auto& fileType : fileTypes) {
            res = HMS_Preview_FileScanBoost_ScanOptionAddSupportFile(
                scanOption, fileType.c_str(),
                static_cast<uint32_t>(fileType.length()));
            
            if (res != FILE_SCAN_BOOST_SUCCESS) {
                printf("[%s] Add support file %s failed: %d\n",
                       LOG_TAG, fileType.c_str(), res);
                HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
                return false;
            }
            
            printf("[%s] Added support file type: %s\n", LOG_TAG, fileType.c_str());
        }
        
        // 注册文件扫描回调
        res = HMS_Preview_FileScanBoost_RegisterFileScan(OnFileScanCallback, scanOption);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Register file scan failed: %d\n", LOG_TAG, res);
            HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
            return false;
        }
        
        registered_ = true;
        printf("[%s] Register file scan success\n", LOG_TAG);
        
        HMS_Preview_FileScanBoost_ScanOptionDestroy(scanOption);
        
        return true;
    }
    
    void UnregisterFileScan() {
        if (!registered_) {
            return;
        }
        
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_UnregisterFileScan();
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Unregister file scan failed: %d\n", LOG_TAG, res);
        } else {
            printf("[%s] Unregister file scan success\n", LOG_TAG);
            registered_ = false;
        }
    }
    
private:
    bool registered_;
    
    // 文件扫描回调：在回调中同步完成文件扫描，返回SUCCESS表示接受扫描任务
    static FileScanBoost_CbErrCode OnFileScanCallback(int32_t fd,
                                                        const char* path,
                                                        uint32_t pathLen) {
        printf("[%s] OnFileScanCallback called: fd=%d, path=%s\n", LOG_TAG, fd, path);
        
        FileScanBoost_ScanResult* scanResult = nullptr;
        // 创建扫描结果
        FileScanBoost_ErrCode res = HMS_Preview_FileScanBoost_ScanResultCreate(&scanResult);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Create scan result failed: %d\n", LOG_TAG, res);
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        bool scanSuccess = PerformFileScan(fd, path);
        
        // 设置扫描状态为成功
        FileScanBoost_ScanState state = scanSuccess ?
            FILE_SCAN_BOOST_SCAN_STATE_SUCCESS :
            FILE_SCAN_BOOST_SCAN_STATE_PROCESS_ERROR;
        
        res = HMS_Preview_FileScanBoost_ScanResultSetState(scanResult, state);
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Set scan state failed: %d\n", LOG_TAG, res);
            HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        // 设置最大原子耗时（单位：ms）
        int64_t maxAtomicTime = scanSuccess ? 1500 : 0;
        res = HMS_Preview_FileScanBoost_ScanResultSetMaxAtomicTime(scanResult, maxAtomicTime);
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Set max atomic time failed: %d\n", LOG_TAG, res);
            HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        // 设置内存占用（单位：MB）
        int64_t memSize = scanSuccess ? 3 : 0;
        res = HMS_Preview_FileScanBoost_ScanResultSetMemSize(scanResult, memSize);
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Set mem size failed: %d\n", LOG_TAG, res);
            HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        // 向系统报告扫描结果（需准确上报资源消耗）
        res = HMS_Preview_FileScanBoost_ReportScanResult(path, pathLen, scanResult);
        
        if (res != FILE_SCAN_BOOST_SUCCESS) {
            printf("[%s] Report scan result failed: %d\n", LOG_TAG, res);
            HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
            return FILE_SCAN_BOOST_CALLBACK_FAILURE;
        }
        
        printf("[%s] Report scan result success: state=%d, time=%lldms, mem=%lldMB\n",
               LOG_TAG, state, maxAtomicTime, memSize);
        
        HMS_Preview_FileScanBoost_ScanResultDestroy(scanResult);
        
        return FILE_SCAN_BOOST_CALLBACK_SUCCESS;
    }
    
    static bool PerformFileScan(int32_t fd, const char* path) {
        printf("[%s] Performing file scan for: %s\n", LOG_TAG, path);
        
        std::string extension = GetFileExtension(path);
        
        bool isSupported = false;
        std::vector<std::string> supportedTypes = {"xlsx", "xls", "docx", "doc"};
        for (const auto& type : supportedTypes) {
            if (extension == type) {
                isSupported = true;
                break;
            }
        }
        
        if (!isSupported) {
            printf("[%s] Unsupported file type: %s\n", LOG_TAG, extension.c_str());
            return false;
        }
        
        printf("[%s] File scan completed successfully\n", LOG_TAG);
        return true;
    }
    
    static std::string GetFileExtension(const char* path) {
        std::string filePath(path);
        size_t lastDot = filePath.find_last_of('.');
        if (lastDot != std::string::npos && lastDot < filePath.length() - 1) {
            return filePath.substr(lastDot + 1);
        }
        return "";
    }
};

int main() {
    FileScanBoostExample example;
    
    if (!example.Initialize()) {
        printf("Failed to initialize file scan example\n");
        return -1;
    }
    
    printf("File scan example running...\n");
    
    example.UnregisterFileScan();
    
    return 0;
}