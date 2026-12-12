#include <multimedia/player_framework/native_avcodec_videoencoder.h>
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avmuxer.h>
#include <fcntl.h>
#include <condition_variable>
#include <queue>
#include <mutex>
#include <iostream>

struct CodecBufferInfo {
    uint32_t bufferIndex = 0;
    OH_AVBuffer *buffer = nullptr;
    OH_AVCodecBufferAttr attr = {0, 0, 0, AVCODEC_BUFFER_FLAGS_NONE};
};

std::mutex outputMutex_;
std::condition_variable outputCond_;
std::queue<CodecBufferInfo> outputBufferInfoQueue_;

// 设置OH_AVCodecOnNewOutputBuffer回调函数，编码完成帧送入输出队列。
void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    (void)codec;
    (void)userData;
    std::unique_lock<std::mutex> lock(outputMutex_);
    outputBufferInfoQueue_.emplace(index, buffer);
    outputCond_.notify_all();
}

void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    (void)codec;
    (void)userData;
    std::cerr << "Encoder error: " << errorCode << std::endl;
}

void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    (void)codec;
    (void)format;
    (void)userData;
    std::cout << "Stream changed" << std::endl;
}

// HDR Vivid视频录制主要流程：相机采集 > 编码 > 封装成mp4文件。
// 仅在Surface模式下支持HDR Vivid视频编码。
class HDRVividRecorder {
public:
    HDRVividRecorder() : videoEnc_(nullptr), muxer_(nullptr), fd_(-1), videoTrackId_(-1) {}
    
    ~HDRVividRecorder() {
        Release();
    }
    
    int32_t Init(const std::string &outputPath, int32_t width, int32_t height) {
        int32_t ret = CreateEncoder();
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = RegisterCallback();
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = ConfigureEncoder(width, height);
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = GetSurface();
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = PrepareEncoder();
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = CreateMuxer(outputPath);
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        ret = AddVideoTrack(width, height);
        if (ret != AV_ERR_OK) {
            return ret;
        }
        
        return AV_ERR_OK;
    }
    
    int32_t Start() {
        int32_t ret = OH_VideoEncoder_Start(videoEnc_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to start encoder" << std::endl;
            return ret;
        }
        
        ret = OH_AVMuxer_Start(muxer_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to start muxer" << std::endl;
            return ret;
        }
        
        std::cout << "HDR Vivid recording started" << std::endl;
        return AV_ERR_OK;
    }
    
    void ProcessOutputBuffer() {
        std::unique_lock<std::mutex> lock(outputMutex_);
        while (outputBufferInfoQueue_.empty()) {
            outputCond_.wait(lock);
        }
        
        CodecBufferInfo bufferInfo = outputBufferInfoQueue_.front();
        outputBufferInfoQueue_.pop();
        
        // start后，才能开始写入数据。取出回调函数OnNewOutputBuffer送入输出队列的帧buffer。
        int32_t ret = OH_AVMuxer_WriteSampleBuffer(muxer_, videoTrackId_, bufferInfo.buffer);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to write sample buffer" << std::endl;
        }
        
        // 释放已完成写入的数据，index为对应输出队列的下标。
        ret = OH_VideoEncoder_FreeOutputBuffer(videoEnc_, bufferInfo.bufferIndex);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to free output buffer" << std::endl;
        }
    }
    
    int32_t Stop() {
        int32_t ret = OH_VideoEncoder_Stop(videoEnc_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to stop encoder" << std::endl;
        }
        
        ret = OH_AVMuxer_Stop(muxer_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to stop muxer" << std::endl;
        }
        
        std::cout << "HDR Vivid recording stopped" << std::endl;
        return ret;
    }
    
    OHNativeWindow *GetNativeWindow() const {
        return window_;
    }
    
private:
    int32_t CreateEncoder() {
        // 通过mimetype创建H.265编码器实例。OH_AVCODEC_MIMETYPE_VIDEO_HEVC：HEVC格式视频编解码器。
        videoEnc_ = OH_VideoEncoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
        if (videoEnc_ == nullptr) {
            std::cerr << "Failed to create encoder" << std::endl;
            return AV_ERR_NO_MEMORY;
        }
        return AV_ERR_OK;
    }
    
    int32_t RegisterCallback() {
        OH_AVCodecCallback callback;
        callback.onError = OnError;
        callback.onStreamChanged = OnStreamChanged;
        callback.onNeedInputBuffer = nullptr;
        callback.onNewOutputBuffer = OnNewOutputBuffer;
        
        int32_t ret = OH_VideoEncoder_RegisterCallback(videoEnc_, callback, nullptr);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to register callback" << std::endl;
        }
        return ret;
    }
    
    int32_t ConfigureEncoder(int32_t width, int32_t height) {
        OH_AVFormat *format = OH_AVFormat_Create();
        
        // 配置编码Profile为MAIN10（必须）。
        int32_t profile = static_cast<int32_t>(HEVC_PROFILE_MAIN_10);
        // 配置视频原色。
        int32_t primary = static_cast<int32_t>(OH_ColorPrimary::COLOR_PRIMARY_BT2020);
        // 配置传输特性。PQ或者HLG。
        int32_t transfer = static_cast<int32_t>(OH_TransferCharacteristic::TRANSFER_CHARACTERISTIC_PQ);
        // 配置最大矩阵系数。
        int32_t matrix = static_cast<int32_t>(OH_MatrixCoefficient::MATRIX_COEFFICIENT_BT2020_CL);
        // 配置关键帧的间隔，单位为毫秒。
        int32_t iFrameInterval = 100;
        
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_PROFILE, profile);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_COLOR_PRIMARIES, primary);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_TRANSFER_CHARACTERISTICS, transfer);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_MATRIX_COEFFICIENTS, matrix);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_I_FRAME_INTERVAL, iFrameInterval);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_RANGE_FLAG, 1);
        
        // 配置编码器。
        int32_t ret = OH_VideoEncoder_Configure(videoEnc_, format);
        OH_AVFormat_Destroy(format);
        
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to configure encoder" << std::endl;
        }
        return ret;
    }
    
    int32_t GetSurface() {
        int32_t ret = OH_VideoEncoder_GetSurface(videoEnc_, &window_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to get surface" << std::endl;
        }
        return ret;
    }
    
    int32_t PrepareEncoder() {
        int32_t ret = OH_VideoEncoder_Prepare(videoEnc_);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to prepare encoder" << std::endl;
        }
        return ret;
    }
    
    int32_t CreateMuxer(const std::string &outputPath) {
        // 以读写方式创建fd。
        fd_ = open(outputPath.c_str(), O_CREAT | O_RDWR | O_TRUNC, S_IRUSR | S_IWUSR);
        if (fd_ < 0) {
            std::cerr << "Failed to create file" << std::endl;
            return AV_ERR_INVALID_VAL;
        }
        
        // 设置封装格式为mp4。
        muxer_ = OH_AVMuxer_Create(fd_, AV_OUTPUT_FORMAT_MPEG_4);
        if (muxer_ == nullptr) {
            std::cerr << "Failed to create muxer" << std::endl;
            close(fd_);
            return AV_ERR_NO_MEMORY;
        }
        
        return AV_ERR_OK;
    }
    
    int32_t AddVideoTrack(int32_t width, int32_t height) {
        OH_AVFormat *formatVideo = OH_AVFormat_Create();
        
        // 必填。
        OH_AVFormat_SetStringValue(formatVideo, OH_MD_KEY_CODEC_MIME, OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
        // 必填。
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_WIDTH, width);
        // 必填。
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_HEIGHT, height);
        // (可选)HDR Vivid视频封装时必填，指定为HDR Vivid视频。
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_VIDEO_IS_HDR_VIVID, 1);
        
        // （可不设置，封装器从编码码流xps自动解析） 设置Color信息，如下。
        // 这些信息也可以通过调用OH_VideoEncoder_GetOutputDescription(OH_AVCodec *codec)接口从编码器中获取。
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_RANGE_FLAG, 1);
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_COLOR_PRIMARIES, 
                                OH_ColorPrimary::COLOR_PRIMARY_BT2020);
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_TRANSFER_CHARACTERISTICS, 
                                OH_TransferCharacteristic::TRANSFER_CHARACTERISTIC_PQ);
        OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_MATRIX_COEFFICIENTS, 
                                OH_MatrixCoefficient::MATRIX_COEFFICIENT_BT2020_CL);
        
        int32_t ret = OH_AVMuxer_AddTrack(muxer_, &videoTrackId_, formatVideo);
        OH_AVFormat_Destroy(formatVideo);
        
        if (ret != AV_ERR_OK || videoTrackId_ < 0) {
            std::cerr << "Failed to add video track" << std::endl;
            return AV_ERR_OPERATE_NOT_PERMIT;
        }
        
        return AV_ERR_OK;
    }
    
    void Release() {
        if (muxer_ != nullptr) {
            OH_AVMuxer_Destroy(muxer_);
            muxer_ = nullptr;
        }
        
        if (videoEnc_ != nullptr) {
            OH_VideoEncoder_Destroy(videoEnc_);
            videoEnc_ = nullptr;
        }
        
        if (fd_ >= 0) {
            close(fd_);
            fd_ = -1;
        }
        
        if (window_ != nullptr) {
            OH_NativeWindow_DestroyNativeWindow(window_);
            window_ = nullptr;
        }
    }
    
private:
    OH_AVCodec *videoEnc_;
    OH_AVMuxer *muxer_;
    OHNativeWindow *window_;
    int32_t fd_;
    int32_t videoTrackId_;
};

int main() {
    HDRVividRecorder recorder;
    
    int32_t ret = recorder.Init("test.mp4", 1280, 720);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to init recorder" << std::endl;
        return -1;
    }
    
    OHNativeWindow *window = recorder.GetNativeWindow();
    std::cout << "Native window obtained: " << window << std::endl;
    std::cout << "Please set this window to camera for preview and recording" << std::endl;
    
    ret = recorder.Start();
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to start recorder" << std::endl;
        return -1;
    }
    
    std::cout << "Recording for 10 seconds..." << std::endl;
    for (int i = 0; i < 300; i++) {
        recorder.ProcessOutputBuffer();
        std::this_thread::sleep_for(std::chrono::milliseconds(33));
    }
    
    ret = recorder.Stop();
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to stop recorder" << std::endl;
        return -1;
    }
    
    std::cout << "HDR Vivid recording completed: test.mp4" << std::endl;
    return 0;
}