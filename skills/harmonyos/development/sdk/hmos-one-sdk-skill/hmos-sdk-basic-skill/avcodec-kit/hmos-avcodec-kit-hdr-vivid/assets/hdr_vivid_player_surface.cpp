#include <multimedia/player_framework/native_avdemuxer.h>
#include <multimedia/player_framework/native_avsource.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <string>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <queue>
#include <shared_mutex>

struct CodecBufferInfo {
    CodecBufferInfo(uint32_t index, OH_AVBuffer *buffer): index(index), buffer(buffer), isValid(true) {}
    // 回调buffer。
    OH_AVBuffer *buffer = nullptr;
    // 回调buffer对应的index。
    uint32_t index = 0;
    // 判断当前buffer信息是否有效。
    bool isValid = true;
};

class CodecBufferQueue {
public:
    // 将回调buffer的信息传入队列。
    void Enqueue(const std::shared_ptr<CodecBufferInfo> bufferInfo) {
        std::unique_lock<std::mutex> lock(mutex_);
        bufferQueue_.push(bufferInfo);
        cond_.notify_all();
    }
    
    // 获取回调buffer的信息。
    std::shared_ptr<CodecBufferInfo> Dequeue(int32_t timeoutMs = 1000) {
        std::unique_lock<std::mutex> lock(mutex_);
        (void)cond_.wait_for(lock, std::chrono::milliseconds(timeoutMs), [this]() { return !bufferQueue_.empty(); });
        if (bufferQueue_.empty()) {
            return nullptr;
        }
        std::shared_ptr<CodecBufferInfo> bufferInfo = bufferQueue_.front();
        bufferQueue_.pop();
        return bufferInfo;
    }
    
    // 清空队列，之前的回调buffer设置为不可用。
    void Flush() {
        std::unique_lock<std::mutex> lock(mutex_);
        while (!bufferQueue_.empty()) {
            std::shared_ptr<CodecBufferInfo> bufferInfo = bufferQueue_.front();
            // Flush、Stop、Reset、Destroy操作之后，之前回调的buffer信息设置为无效。
            bufferInfo->isValid = false;
            bufferQueue_.pop();
        }
    }
    
private:
    std::mutex mutex_;
    std::condition_variable cond_;
    std::queue<std::shared_ptr<CodecBufferInfo>> bufferQueue_;
};

// 解码器实例指针。
OH_AVCodec *videoDec = nullptr;
// 解码器同步锁。
std::shared_mutex codecMutex;
// 解码器输入队列。
CodecBufferQueue inQueue;
// 解码器输出队列。
CodecBufferQueue outQueue;

// 解码输入回调OH_AVCodecOnNeedInputBuffer实现。输入帧的数据buffer和对应的index送入inQueue队列。
static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    (void)codec;
    (void)userData;
    inQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    (void)codec;
    (void)userData;
    (void)index;
    (void)buffer;
}

static void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    (void)codec;
    (void)userData;
    printf("Decoder error: %d\n", errorCode);
}

static void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    (void)codec;
    (void)format;
    (void)userData;
    printf("Stream changed\n");
}

int main() {
    // 创建文件操作符 fd，打开时对文件实例必须有读权限（filePath 为待解封装文件路径，需预置文件，保证路径指向的文件存在）。
    std::string filePath = "test.mp4";
    int fd = open(filePath.c_str(), O_RDONLY);
    if (fd < 0) {
        printf("Open file failed\n");
        return -1;
    }
    
    struct stat fileStatus {};
    // 获取fileSize。
    size_t fileSize = 0;
    if (stat(filePath.c_str(), &fileStatus) == 0) {
        fileSize = static_cast<size_t>(fileStatus.st_size);
    } else {
        printf("Get file stat failed\n");
        close(fd);
        return -1;
    }
    
    // 为 fd 资源文件创建 source 资源实例。
    OH_AVSource *source = OH_AVSource_CreateWithFD(fd, 0, fileSize);
    if (source == nullptr) {
        printf("Create source failed\n");
        close(fd);
        return -1;
    }
    
    OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
    if (sourceFormat == nullptr) {
        printf("Get source format failed\n");
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    int32_t trackCount = 0;
    // 从文件 source 信息获取文件轨道数。
    if (!OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount)) {
        printf("Get track count failed\n");
        OH_AVFormat_Destroy(sourceFormat);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    OH_AVFormat_Destroy(sourceFormat);
    
    uint32_t videoTrackIndex = 0;
    bool isHDRVivid = false;
    
    for (uint32_t index = 0; index < static_cast<uint32_t>(trackCount); index++) {
        // 获取轨道信息。
        OH_AVFormat *format = OH_AVSource_GetTrackFormat(source, index);
        if (format == nullptr) {
            continue;
        }
        
        // 判断轨道类型。
        int32_t trackType = 0;
        OH_AVFormat_GetIntValue(format, OH_MD_KEY_TRACK_TYPE, &trackType);
        
        if (trackType == OH_MediaType::MEDIA_TYPE_VID) {
            videoTrackIndex = index;
            
            // 查询文件HDR类型，是否为HDR Vivid视频。
            int32_t hdrVividFlag = 0;
            if (OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_IS_HDR_VIVID, &hdrVividFlag) && hdrVividFlag != 0) {
                isHDRVivid = true;
                printf("Found HDR Vivid video track at index %d\n", index);
            }
        }
        
        OH_AVFormat_Destroy(format);
    }
    
    if (!isHDRVivid) {
        printf("Video is not HDR Vivid\n");
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    // 为资源实例创建对应的解封装器。
    OH_AVDemuxer *demuxer = OH_AVDemuxer_CreateWithSource(source);
    if (demuxer == nullptr) {
        printf("Create demuxer failed\n");
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    // 通过mimetype创建H.265解码器实例。OH_AVCODEC_MIMETYPE_VIDEO_HEVC：HEVC格式视频编解码器。
    videoDec = OH_VideoDecoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
    if (videoDec == nullptr) {
        printf("Create video decoder failed\n");
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    OH_AVCodecCallback callback = {
        .onError = OnError,
        .onStreamChanged = OnStreamChanged,
        .onNeedInputBuffer = OnNeedInputBuffer,
        .onNewOutputBuffer = OnNewOutputBuffer
    };
    
    OH_AVErrCode ret = OH_VideoDecoder_RegisterCallback(videoDec, callback, nullptr);
    if (ret != AV_ERR_OK) {
        printf("Register callback failed: %d\n", ret);
        OH_VideoDecoder_Destroy(videoDec);
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    OHNativeWindow *window = nullptr;
    // Surface模式下，应用在解码器就绪前，必须调用OH_VideoDecoder_SetSurface接口设置OHNativeWindow。
    ret = OH_VideoDecoder_SetSurface(videoDec, window);
    if (ret != AV_ERR_OK) {
        printf("Set surface failed: %d\n", ret);
        OH_VideoDecoder_Destroy(videoDec);
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    OH_AVFormat *format = OH_AVSource_GetTrackFormat(source, videoTrackIndex);
    ret = OH_VideoDecoder_Configure(videoDec, format);
    if (ret != AV_ERR_OK) {
        printf("Configure decoder failed: %d\n", ret);
        OH_AVFormat_Destroy(format);
        OH_VideoDecoder_Destroy(videoDec);
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    OH_AVFormat_Destroy(format);
    
    ret = OH_VideoDecoder_Prepare(videoDec);
    if (ret != AV_ERR_OK) {
        printf("Prepare decoder failed: %d\n", ret);
        OH_VideoDecoder_Destroy(videoDec);
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    ret = OH_VideoDecoder_Start(videoDec);
    if (ret != AV_ERR_OK) {
        printf("Start decoder failed: %d\n", ret);
        OH_VideoDecoder_Destroy(videoDec);
        OH_AVDemuxer_Destroy(demuxer);
        OH_AVSource_Destroy(source);
        close(fd);
        return -1;
    }
    
    bool videoIsEnd = false;
    while (!videoIsEnd) {
        std::shared_ptr<CodecBufferInfo> bufferInfo = inQueue.Dequeue(1000);
        if (bufferInfo == nullptr || !bufferInfo->isValid) {
            printf("Get input buffer timeout\n");
            break;
        }
        
        std::shared_lock<std::shared_mutex> lock(codecMutex);
        
        // 解封装帧数据。
        ret = OH_AVDemuxer_ReadSampleBuffer(demuxer, videoTrackIndex, bufferInfo->buffer);
        if (ret == AV_ERR_OK) {
            // 可通过buffer获取并处理视频帧数据。
            OH_AVCodecBufferAttr info;
            if (OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &info) == AV_ERR_OK) {
                if (info.flags == OH_AVCodecBufferFlags::AVCODEC_BUFFER_FLAGS_EOS) {
                    videoIsEnd = true;
                    printf("Video end of stream\n");
                }
            }
            
            // 送入解码输入队列进行解码，index为对应队列下标。
            ret = OH_VideoDecoder_PushInputBuffer(videoDec, bufferInfo->index);
            if (ret != AV_ERR_OK) {
                printf("Push input buffer failed: %d\n", ret);
                break;
            }
        } else {
            printf("Demuxer read sample failed: %d\n", ret);
            break;
        }
    }
    
    OH_VideoDecoder_Stop(videoDec);
    OH_VideoDecoder_Destroy(videoDec);
    videoDec = nullptr;
    
    OH_AVDemuxer_Destroy(demuxer);
    demuxer = nullptr;
    
    OH_AVSource_Destroy(source);
    source = nullptr;
    
    close(fd);
    fd = -1;
    
    inQueue.Flush();
    outQueue.Flush();
    
    printf("HDR Vivid video playback completed (Surface mode)\n");
    return 0;
}