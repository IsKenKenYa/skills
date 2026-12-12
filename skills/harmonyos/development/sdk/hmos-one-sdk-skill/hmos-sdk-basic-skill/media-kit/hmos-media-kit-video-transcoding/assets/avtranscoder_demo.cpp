/**
 * @file avtranscoder_demo.cpp
 * @brief AVTranscoder视频转码完整示例代码
 * 
 * 本示例展示了如何使用HarmonyOS NDK AVTranscoder API实现视频转码功能
 * 包含完整的流程：创建实例、设置回调、配置参数、转码控制、资源释放
 */

#include <multimedia/player_framework/avtranscoder.h>
#include <multimedia/player_framework/avtranscoder_base.h>
#include <hilog/log.h>
#include <fcntl.h>
#include <unistd.h>
#include <string>
#include <map>
#include <functional>

// 日志标签
#define LOG_TAG "AVTranscoderDemo"
#define LOG_DOMAIN 0x0001

// 日志宏定义
#define LOGI(...) OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, LOG_TAG, __VA_ARGS__)
#define LOGE(...) OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, LOG_TAG, __VA_ARGS__)
#define LOGW(...) OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, LOG_TAG, __VA_ARGS__)

/**
 * 用户数据结构体，用于管理转码过程中的状态和数据
 */
typedef struct NdkAVTransCoderUser {
    using StateChangeFunc = std::function<void()>;
    
    NdkAVTransCoderUser() {}
    NdkAVTransCoderUser(const NdkAVTransCoderUser &other) = delete;
    NdkAVTransCoderUser &operator=(const NdkAVTransCoderUser &other) = delete;
    ~NdkAVTransCoderUser() {}
    
    void OnStateChangeCb(OH_AVTranscoder *transcoder, OH_AVTranscoder_State state);
    void OnErrorCb(OH_AVTranscoder *transcoder, int32_t errorCode, const char *errorMsg);
    void OnProgressUpdateCb(OH_AVTranscoder *transcoder, int32_t progress);
    
    std::map<uint32_t, StateChangeFunc> stateChangeFuncs_;
    OH_AVTranscoder *transcoder = nullptr;
    int32_t errorCode = AV_ERR_OK;
    OH_AVTranscoder_State transCoderState = AVTRANSCODER_PREPARED;
    int32_t avTranscoderProgress = 0;
    bool isTranscodingCompleted = false;
} NdkAVTransCoderUser;

/**
 * 进度更新回调处理
 */
void NdkAVTransCoderUser::OnProgressUpdateCb(OH_AVTranscoder *transcoder, int32_t progress)
{
    LOGI("Transcoding progress: %{public}d%%", progress);
    this->avTranscoderProgress = progress;
    
    // 可以在这里实现进度显示逻辑
    // 例如通知UI线程更新进度条
}

/**
 * 错误回调处理
 */
void NdkAVTransCoderUser::OnErrorCb(OH_AVTranscoder *transcoder, int32_t errorCode, const char *errorMsg)
{
    LOGE("Transcoding error occurred: code=%{public}d, msg=%{public}s", 
         errorCode, errorMsg == nullptr ? "unknown" : errorMsg);
    
    this->errorCode = errorCode;
    
    // 根据错误码提供详细的错误信息和建议
    switch (errorCode) {
        case AV_ERR_NO_MEMORY:
            LOGE("Error: No memory available. Please free memory or reduce transcoding parameters.");
            break;
        case AV_ERR_OPERATE_NOT_PERMIT:
            LOGE("Error: Operation not permitted. Please check current state.");
            break;
        case AV_ERR_INVALID_VAL:
            LOGE("Error: Invalid parameter. Please check all parameters.");
            break;
        case AV_ERR_IO:
            LOGE("Error: IO error. Please check file descriptor and file access.");
            break;
        case AV_ERR_INVALID_STATE:
            LOGE("Error: Invalid state. Please check state transition sequence.");
            break;
        case AV_ERR_UNSUPPORT:
            LOGE("Error: Unsupported format. Please check codec and container format support.");
            break;
        case AV_ERR_SERVICE_DIED:
            LOGE("Error: Media service died. Please restart application.");
            break;
        default:
            LOGE("Error: Unknown error code %{public}d", errorCode);
            break;
    }
    
    // 收到错误后必须调用Release释放资源
    // 注意：这里不应该直接调用Release，应该通知主线程处理
}

/**
 * 状态变化回调处理
 */
void NdkAVTransCoderUser::OnStateChangeCb(OH_AVTranscoder *transcoder, OH_AVTranscoder_State state)
{
    this->transCoderState = state;
    
    if (transcoder == nullptr) {
        LOGE("State change callback: transcoder is nullptr");
        return;
    }
    
    switch (state) {
        case AVTRANSCODER_PREPARED:
            LOGI("Transcoder state: PREPARED - Ready to start transcoding");
            if (this->stateChangeFuncs_.count(AVTRANSCODER_PREPARED) > 0) {
                this->stateChangeFuncs_[AVTRANSCODER_PREPARED]();
            }
            break;
            
        case AVTRANSCODER_STARTED:
            LOGI("Transcoder state: STARTED - Transcoding in progress");
            if (this->stateChangeFuncs_.count(AVTRANSCODER_STARTED) > 0) {
                this->stateChangeFuncs_[AVTRANSCODER_STARTED]();
            }
            break;
            
        case AVTRANSCODER_PAUSED:
            LOGI("Transcoder state: PAUSED - Transcoding paused");
            if (this->stateChangeFuncs_.count(AVTRANSCODER_PAUSED) > 0) {
                this->stateChangeFuncs_[AVTRANSCODER_PAUSED]();
            }
            break;
            
        case AVTRANSCODER_CANCELLED:
            LOGI("Transcoder state: CANCELLED - Transcoding cancelled");
            if (this->stateChangeFuncs_.count(AVTRANSCODER_CANCELLED) > 0) {
                this->stateChangeFuncs_[AVTRANSCODER_CANCELLED]();
            }
            break;
            
        case AVTRANSCODER_COMPLETED:
            LOGI("Transcoder state: COMPLETED - Transcoding completed successfully");
            this->isTranscodingCompleted = true;
            if (this->stateChangeFuncs_.count(AVTRANSCODER_COMPLETED) > 0) {
                this->stateChangeFuncs_[AVTRANSCODER_COMPLETED]();
            }
            break;
            
        default:
            LOGW("Transcoder state: Unknown state %{public}d", state);
            break;
    }
}

/**
 * 状态回调函数(全局)
 */
static void AvTranscoderStateChangeCbImpl(OH_AVTranscoder *transcoder, 
                                          OH_AVTranscoder_State state, 
                                          void *userData)
{
    LOGI("State change callback invoked: state=%{public}d", state);
    
    NdkAVTransCoderUser *ndkAVTransCoderUser = reinterpret_cast<NdkAVTransCoderUser *>(userData);
    if (ndkAVTransCoderUser == nullptr || transcoder == nullptr) {
        LOGE("State callback: ndkAVTransCoderUser or transcoder is nullptr");
        return;
    }
    
    ndkAVTransCoderUser->OnStateChangeCb(transcoder, state);
}

/**
 * 错误回调函数(全局)
 */
static void AvTranscoderErrorCbImpl(OH_AVTranscoder *transcoder, 
                                    int32_t errorCode, 
                                    const char *errorMsg,
                                    void *userData)
{
    LOGE("Error callback invoked: code=%{public}d, msg=%{public}s", 
         errorCode, errorMsg == nullptr ? "unknown" : errorMsg);
    
    NdkAVTransCoderUser *ndkAVTransCoderUser = reinterpret_cast<NdkAVTransCoderUser *>(userData);
    if (ndkAVTransCoderUser == nullptr || transcoder == nullptr) {
        LOGE("Error callback: ndkAVTransCoderUser or transcoder is nullptr");
        return;
    }
    
    ndkAVTransCoderUser->OnErrorCb(transcoder, errorCode, errorMsg);
}

/**
 * 进度回调函数(全局)
 */
static void AvTranscoderProgressUpdateCbImpl(OH_AVTranscoder *transcoder, 
                                             int32_t progress, 
                                             void *userData)
{
    LOGI("Progress update callback invoked: progress=%{public}d%%", progress);
    
    NdkAVTransCoderUser *ndkAVTransCoderUser = reinterpret_cast<NdkAVTransCoderUser *>(userData);
    if (ndkAVTransCoderUser == nullptr || transcoder == nullptr) {
        LOGE("Progress callback: ndkAVTransCoderUser or transcoder is nullptr");
        return;
    }
    
    ndkAVTransCoderUser->OnProgressUpdateCb(transcoder, progress);
}

/**
 * 检查系统能力是否支持AVTranscoder
 * @return true表示支持，false表示不支持
 */
bool CheckSystemCapability()
{
    // 需要调用canIUse接口检查系统能力
    // 注意：canIUse需要通过其他方式调用，这里仅作示例
    LOGI("Checking system capability: SystemCapability.Multimedia.Media.AVTranscoder");
    
    // 实际使用时应该调用：
    // bool supported = canIUse("SystemCapability.Multimedia.Media.AVTranscoder");
    // 这里假设设备支持
    return true;
}

/**
 * 获取文件大小
 * @param fd 文件描述符
 * @return 文件大小(字节)
 */
int64_t GetFileSize(int32_t fd)
{
    if (fd < 0) {
        LOGE("Invalid file descriptor");
        return -1;
    }
    
    int64_t size = lseek(fd, 0, SEEK_END);
    if (size < 0) {
        LOGE("Failed to get file size");
        return -1;
    }
    
    // 重置文件指针到开头
    lseek(fd, 0, SEEK_SET);
    
    LOGI("File size: %{public}lld bytes", size);
    return size;
}

/**
 * 视频转码示例类
 */
class AVTranscoderDemo {
public:
    AVTranscoderDemo() : transcoder_(nullptr), config_(nullptr), user_(nullptr),
                         srcFd_(-1), dstFd_(-1) {}
    
    ~AVTranscoderDemo() {
        Release();
    }
    
    /**
     * 执行视频转码
     * @param srcFilePath 源视频文件路径
     * @param dstFilePath 目标视频文件路径
     * @param videoCodec 视频编码格式("video/avc"或"video/hevc")
     * @param audioCodec 音频编码格式("audio/mp4a-latm")
     * @param videoBitrate 视频码率(bps)
     * @param audioBitrate 音频码率(bps)
     * @param width 输出视频宽度(px，必须为偶数)
     * @param height 输出视频高度(px，必须为偶数)
     * @return 错误码
     */
    int32_t Transcode(const std::string &srcFilePath,
                      const std::string &dstFilePath,
                      const std::string &videoCodec = "video/avc",
                      const std::string &audioCodec = "audio/mp4a-latm",
                      int32_t videoBitrate = 3000000,
                      int32_t audioBitrate = 200000,
                      int32_t width = 1280,
                      int32_t height = 720)
    {
        LOGI("Starting video transcoding demo");
        LOGI("Source: %{public}s, Destination: %{public}s", srcFilePath.c_str(), dstFilePath.c_str());
        
        // 步骤1: 检查系统能力
        if (!CheckSystemCapability()) {
            LOGE("System capability check failed: AVTranscoder not supported");
            return AV_ERR_UNSUPPORT;
        }
        
        // 步骤2: 打开源视频文件
        srcFd_ = open(srcFilePath.c_str(), O_RDONLY);
        if (srcFd_ < 0) {
            LOGE("Failed to open source file: %{public}s", srcFilePath.c_str());
            return AV_ERR_IO;
        }
        
        int64_t srcOffset = 0;
        int64_t srcLength = GetFileSize(srcFd_);
        if (srcLength < 0) {
            LOGE("Failed to get source file size");
            close(srcFd_);
            srcFd_ = -1;
            return AV_ERR_IO;
        }
        
        LOGI("Source file opened: fd=%{public}d, size=%{public}lld bytes", srcFd_, srcLength);
        
        // 步骤3: 打开目标视频文件
        dstFd_ = open(dstFilePath.c_str(), O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (dstFd_ < 0) {
            LOGE("Failed to open destination file: %{public}s", dstFilePath.c_str());
            close(srcFd_);
            srcFd_ = -1;
            return AV_ERR_IO;
        }
        
        LOGI("Destination file opened: fd=%{public}d", dstFd_);
        
        // 步骤4: 创建转码实例
        transcoder_ = OH_AVTranscoder_Create();
        if (transcoder_ == nullptr) {
            LOGE("Failed to create AVTranscoder instance");
            ReleaseFiles();
            return AV_ERR_NO_MEMORY;
        }
        
        LOGI("AVTranscoder instance created successfully");
        
        // 步骤5: 创建用户数据
        user_ = new NdkAVTransCoderUser();
        if (user_ == nullptr) {
            LOGE("Failed to create user data");
            ReleaseTranscoder();
            ReleaseFiles();
            return AV_ERR_NO_MEMORY;
        }
        
        user_->transcoder = transcoder_;
        
        // 步骤6: 设置回调函数
        int32_t ret = SetCallbacks();
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set callbacks: %{public}d", ret);
            ReleaseAll();
            return ret;
        }
        
        LOGI("Callbacks set successfully");
        
        // 步骤7: 创建配置实例
        config_ = OH_AVTranscoderConfig_Create();
        if (config_ == nullptr) {
            LOGE("Failed to create AVTranscoder config instance");
            ReleaseAll();
            return AV_ERR_NO_MEMORY;
        }
        
        LOGI("AVTranscoder config instance created successfully");
        
        // 步骤8: 配置转码参数
        ret = ConfigureTranscoder(srcFd_, srcOffset, srcLength, dstFd_,
                                  videoCodec, audioCodec,
                                  videoBitrate, audioBitrate,
                                  width, height);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to configure transcoder: %{public}d", ret);
            ReleaseAll();
            return ret;
        }
        
        LOGI("Transcoder configured successfully");
        
        // 步骤9: 准备转码
        ret = OH_AVTranscoder_Prepare(transcoder_, config_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to prepare transcoder: %{public}d", ret);
            ReleaseAll();
            return ret;
        }
        
        LOGI("Transcoder prepared successfully, state: PREPARED");
        
        // 步骤10: 开始转码
        ret = OH_AVTranscoder_Start(transcoder_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to start transcoder: %{public}d", ret);
            ReleaseAll();
            return ret;
        }
        
        LOGI("Transcoder started successfully, state: STARTED");
        
        // 步骤11: 等待转码完成
        // 注意：实际应用中应该使用异步方式等待，这里仅作演示
        while (!user_->isTranscodingCompleted && user_->errorCode == AV_ERR_OK) {
            LOGI("Transcoding in progress: %{public}d%%", user_->avTranscoderProgress);
            usleep(500000); // 等待500ms
        }
        
        if (user_->errorCode != AV_ERR_OK) {
            LOGE("Transcoding failed with error: %{public}d", user_->errorCode);
            ReleaseAll();
            return user_->errorCode;
        }
        
        LOGI("Transcoding completed successfully");
        
        // 步骤12: 释放资源
        Release();
        
        LOGI("Video transcoding demo finished successfully");
        return AV_ERR_OK;
    }
    
    /**
     * 暂停转码
     * @return 错误码
     */
    int32_t Pause()
    {
        if (transcoder_ == nullptr || user_ == nullptr) {
            LOGE("Pause: transcoder or user is nullptr");
            return AV_ERR_INVALID_VAL;
        }
        
        if (user_->transCoderState != AVTRANSCODER_STARTED) {
            LOGE("Pause: current state %{public}d is not STARTED", user_->transCoderState);
            return AV_ERR_OPERATE_NOT_PERMIT;
        }
        
        int32_t ret = OH_AVTranscoder_Pause(transcoder_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to pause transcoder: %{public}d", ret);
            return ret;
        }
        
        LOGI("Transcoder paused successfully");
        return AV_ERR_OK;
    }
    
    /**
     * 恢复转码
     * @return 错误码
     */
    int32_t Resume()
    {
        if (transcoder_ == nullptr || user_ == nullptr) {
            LOGE("Resume: transcoder or user is nullptr");
            return AV_ERR_INVALID_VAL;
        }
        
        if (user_->transCoderState != AVTRANSCODER_PAUSED) {
            LOGE("Resume: current state %{public}d is not PAUSED", user_->transCoderState);
            return AV_ERR_OPERATE_NOT_PERMIT;
        }
        
        int32_t ret = OH_AVTranscoder_Resume(transcoder_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to resume transcoder: %{public}d", ret);
            return ret;
        }
        
        LOGI("Transcoder resumed successfully");
        return AV_ERR_OK;
    }
    
    /**
     * 取消转码
     * @return 错误码
     */
    int32_t Cancel()
    {
        if (transcoder_ == nullptr || user_ == nullptr) {
            LOGE("Cancel: transcoder or user is nullptr");
            return AV_ERR_INVALID_VAL;
        }
        
        if (user_->transCoderState != AVTRANSCODER_STARTED && 
            user_->transCoderState != AVTRANSCODER_PAUSED) {
            LOGE("Cancel: current state %{public}d is not STARTED or PAUSED", user_->transCoderState);
            return AV_ERR_OPERATE_NOT_PERMIT;
        }
        
        int32_t ret = OH_AVTranscoder_Cancel(transcoder_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to cancel transcoder: %{public}d", ret);
            return ret;
        }
        
        LOGI("Transcoder cancelled successfully");
        return AV_ERR_OK;
    }
    
    /**
     * 获取当前进度
     * @return 转码进度百分比(0-100)
     */
    int32_t GetProgress()
    {
        if (user_ == nullptr) {
            return 0;
        }
        return user_->avTranscoderProgress;
    }
    
    /**
     * 获取当前状态
     * @return 转码状态
     */
    OH_AVTranscoder_State GetState()
    {
        if (user_ == nullptr) {
            return AVTRANSCODER_PREPARED;
        }
        return user_->transCoderState;
    }
    
    /**
     * 释放所有资源
     */
    void Release()
    {
        LOGI("Releasing all resources");
        ReleaseConfig();
        ReleaseTranscoder();
        ReleaseUser();
        ReleaseFiles();
        LOGI("All resources released");
    }

private:
    OH_AVTranscoder *transcoder_;
    OH_AVTranscoder_Config *config_;
    NdkAVTransCoderUser *user_;
    int32_t srcFd_;
    int32_t dstFd_;
    
    /**
     * 设置回调函数
     * @return 错误码
     */
    int32_t SetCallbacks()
    {
        // 设置状态回调（必须在Prepare之前）
        int32_t ret = OH_AVTranscoder_SetStateCallback(transcoder_, 
                                                        AvTranscoderStateChangeCbImpl, 
                                                        user_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set state callback: %{public}d", ret);
            return ret;
        }
        
        LOGI("State callback set successfully");
        
        // 设置错误回调
        ret = OH_AVTranscoder_SetErrorCallback(transcoder_, 
                                               AvTranscoderErrorCbImpl, 
                                               user_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set error callback: %{public}d", ret);
            return ret;
        }
        
        LOGI("Error callback set successfully");
        
        // 设置进度回调
        ret = OH_AVTranscoder_SetProgressUpdateCallback(transcoder_, 
                                                        AvTranscoderProgressUpdateCbImpl, 
                                                        user_);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set progress callback: %{public}d", ret);
            return ret;
        }
        
        LOGI("Progress callback set successfully");
        
        return AV_ERR_OK;
    }
    
    /**
     * 配置转码参数
     * @return 错误码
     */
    int32_t ConfigureTranscoder(int32_t srcFd, int64_t srcOffset, int64_t srcLength,
                                int32_t dstFd,
                                const std::string &videoCodec,
                                const std::string &audioCodec,
                                int32_t videoBitrate,
                                int32_t audioBitrate,
                                int32_t width,
                                int32_t height)
    {
        // 设置源视频FD
        int32_t ret = OH_AVTranscoderConfig_SetSrcFD(config_, srcFd, srcOffset, srcLength);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set source FD: %{public}d", ret);
            return ret;
        }
        
        LOGI("Source FD set: fd=%{public}d, offset=%{public}lld, length=%{public}lld", 
             srcFd, srcOffset, srcLength);
        
        // 设置目标视频FD
        ret = OH_AVTranscoderConfig_SetDstFD(config_, dstFd);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set destination FD: %{public}d", ret);
            return ret;
        }
        
        LOGI("Destination FD set: fd=%{public}d", dstFd);
        
        // 设置视频编码格式
        ret = OH_AVTranscoderConfig_SetDstVideoType(config_, videoCodec.c_str());
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set video codec: %{public}d, codec=%{public}s", ret, videoCodec.c_str());
            return ret;
        }
        
        LOGI("Video codec set: %{public}s", videoCodec.c_str());
        
        // 设置音频编码格式
        ret = OH_AVTranscoderConfig_SetDstAudioType(config_, audioCodec.c_str());
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set audio codec: %{public}d, codec=%{public}s", ret, audioCodec.c_str());
            return ret;
        }
        
        LOGI("Audio codec set: %{public}s", audioCodec.c_str());
        
        // 设置封装格式(仅支持MP4)
        ret = OH_AVTranscoderConfig_SetDstFileType(config_, AV_OUTPUT_FORMAT_MPEG_4);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set file type: %{public}d", ret);
            return ret;
        }
        
        LOGI("File type set: MP4");
        
        // 设置音频码率
        ret = OH_AVTranscoderConfig_SetDstAudioBitrate(config_, audioBitrate);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set audio bitrate: %{public}d, bitrate=%{public}d", ret, audioBitrate);
            return ret;
        }
        
        LOGI("Audio bitrate set: %{public}d bps", audioBitrate);
        
        // 设置视频码率
        ret = OH_AVTranscoderConfig_SetDstVideoBitrate(config_, videoBitrate);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set video bitrate: %{public}d, bitrate=%{public}d", ret, videoBitrate);
            return ret;
        }
        
        LOGI("Video bitrate set: %{public}d bps", videoBitrate);
        
        // 设置视频分辨率(必须为偶数)
        if (width % 2 != 0 || height % 2 != 0) {
            LOGE("Invalid resolution: width and height must be even numbers");
            return AV_ERR_INVALID_VAL;
        }
        
        ret = OH_AVTranscoderConfig_SetDstVideoResolution(config_, width, height);
        if (ret != AV_ERR_OK) {
            LOGE("Failed to set video resolution: %{public}d, width=%{public}d, height=%{public}d", 
                 ret, width, height);
            return ret;
        }
        
        LOGI("Video resolution set: %{public}d x %{public}d", width, height);
        
        return AV_ERR_OK;
    }
    
    /**
     * 释放配置实例
     */
    void ReleaseConfig()
    {
        if (config_ != nullptr) {
            int32_t ret = OH_AVTranscoderConfig_Release(config_);
            if (ret != AV_ERR_OK) {
                LOGE("Failed to release config: %{public}d", ret);
            } else {
                config_ = nullptr;
                LOGI("Config released successfully");
            }
        }
    }
    
    /**
     * 释放转码实例
     */
    void ReleaseTranscoder()
    {
        if (transcoder_ != nullptr) {
            int32_t ret = OH_AVTranscoder_Release(transcoder_);
            if (ret != AV_ERR_OK) {
                LOGE("Failed to release transcoder: %{public}d", ret);
            } else {
                transcoder_ = nullptr;
                LOGI("Transcoder released successfully");
            }
        }
    }
    
    /**
     * 释放用户数据
     */
    void ReleaseUser()
    {
        if (user_ != nullptr) {
            delete user_;
            user_ = nullptr;
            LOGI("User data released");
        }
    }
    
    /**
     * 释放文件描述符
     */
    void ReleaseFiles()
    {
        if (srcFd_ >= 0) {
            close(srcFd_);
            srcFd_ = -1;
            LOGI("Source FD closed");
        }
        
        if (dstFd_ >= 0) {
            close(dstFd_);
            dstFd_ = -1;
            LOGI("Destination FD closed");
        }
    }
    
    /**
     * 释放所有资源(内部使用)
     */
    void ReleaseAll()
    {
        ReleaseConfig();
        ReleaseTranscoder();
        ReleaseUser();
        ReleaseFiles();
    }
};

/**
 * 主函数示例
 */
int main(int argc, char *argv[])
{
    LOGI("AVTranscoder Demo starting");
    
    // 示例参数
    std::string srcFile = "/data/local/tmp/input.mp4";
    std::string dstFile = "/data/local/tmp/output.mp4";
    
    // 创建转码示例对象
    AVTranscoderDemo demo;
    
    // 执行转码
    int32_t ret = demo.Transcode(srcFile, dstFile,
                                 "video/avc",          // 视频编码: H.264
                                 "audio/mp4a-latm",    // 音频编码: AAC
                                 3000000,              // 视频码率: 3Mbps
                                 200000,               // 音频码率: 200Kbps
                                 1280,                 // 视频宽度: 1280px
                                 720);                 // 视频高度: 720px
    
    if (ret == AV_ERR_OK) {
        LOGI("Transcoding completed successfully!");
        LOGI("Output file: %{public}s", dstFile.c_str());
    } else {
        LOGE("Transcoding failed with error: %{public}d", ret);
        return ret;
    }
    
    LOGI("AVTranscoder Demo finished");
    return 0;
}