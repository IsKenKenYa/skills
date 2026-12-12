/**
 * Video Decoder - Buffer Mode Example
 * 
 * This example demonstrates asynchronous video decoding in Buffer mode,
 * suitable for video editing and YUV data processing scenarios.
 * 
 * Key features:
 * - H.264/H.265 video decoding
 * - Buffer output mode for YUV data access
 * - Asynchronous callback-based buffer management
 * - YUV file output
 */

#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <native_buffer/native_buffer.h>
#include <fstream>
#include <iostream>
#include <chrono>

// CodecBufferInfo structure
struct CodecBufferInfo {
    CodecBufferInfo(uint32_t index, OH_AVBuffer *buffer) 
        : index(index), buffer(buffer), isValid(true) {}
    
    OH_AVBuffer *buffer = nullptr;
    uint32_t index = 0;
    bool isValid = true;
};

// Thread-safe buffer queue
class CodecBufferQueue {
public:
    void Enqueue(const std::shared_ptr<CodecBufferInfo> bufferInfo) {
        std::unique_lock<std::mutex> lock(mutex_);
        bufferQueue_.push(bufferInfo);
        cond_.notify_all();
    }
    
    std::shared_ptr<CodecBufferInfo> Dequeue(int32_t timeoutMs = 1000) {
        std::unique_lock<std::mutex> lock(mutex_);
        cond_.wait_for(lock, std::chrono::milliseconds(timeoutMs), 
            [this]() { return !bufferQueue_.empty(); });
        
        if (bufferQueue_.empty()) {
            return nullptr;
        }
        
        auto bufferInfo = bufferQueue_.front();
        bufferQueue_.pop();
        return bufferInfo;
    }
    
    void Flush() {
        std::unique_lock<std::mutex> lock(mutex_);
        while (!bufferQueue_.empty()) {
            auto bufferInfo = bufferQueue_.front();
            bufferInfo->isValid = false;
            bufferQueue_.pop();
        }
    }
    
private:
    std::mutex mutex_;
    std::condition_variable cond_;
    std::queue<std::shared_ptr<CodecBufferInfo>> bufferQueue_;
};

// Global variables
int32_t width = 1920;
int32_t height = 1080;
OH_AVPixelFormat pixelFormat = AV_PIXEL_FORMAT_NV12;
int32_t widthStride = 0;
int32_t heightStride = 0;
int32_t cropTop = 0;
int32_t cropBottom = 0;
int32_t cropLeft = 0;
int32_t cropRight = 0;
bool isFirstFrame = true;

OH_AVCodec *videoDec = nullptr;
std::shared_mutex codecMutex;
CodecBufferQueue inQueue;
CodecBufferQueue outQueue;

std::unique_ptr<std::ofstream> outputFile;

// Callback functions
static void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    std::cerr << "Decoder error: " << errorCode << std::endl;
}

static void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    bool ret = OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_WIDTH, &width) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_HEIGHT, &height) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_STRIDE, &widthStride) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_SLICE_HEIGHT, &heightStride) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_CROP_TOP, &cropTop) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_CROP_BOTTOM, &cropBottom) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_CROP_LEFT, &cropLeft) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_CROP_RIGHT, &cropRight);
    
    if (!ret) {
        std::cerr << "Failed to get video parameters" << std::endl;
    } else {
        std::cout << "Video parameters: " << width << "x" << height 
                  << ", stride: " << widthStride << "x" << heightStride << std::endl;
    }
}

static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    inQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    // Get output description for first frame
    if (isFirstFrame) {
        auto format = std::shared_ptr<OH_AVFormat>(OH_VideoDecoder_GetOutputDescription(codec), OH_AVFormat_Destroy);
        
        if (format != nullptr) {
            bool ret = OH_AVFormat_GetIntValue(format.get(), OH_MD_KEY_VIDEO_PIC_WIDTH, &width) &&
                       OH_AVFormat_GetIntValue(format.get(), OH_MD_KEY_VIDEO_PIC_HEIGHT, &height) &&
                       OH_AVFormat_GetIntValue(format.get(), OH_MD_KEY_VIDEO_STRIDE, &widthStride) &&
                       OH_AVFormat_GetIntValue(format.get(), OH_MD_KEY_VIDEO_SLICE_HEIGHT, &heightStride);
            
            if (ret) {
                std::cout << "Output format: " << width << "x" << height 
                          << ", stride: " << widthStride << "x" << heightStride << std::endl;
            }
        }
        
        isFirstFrame = false;
    }
    
    outQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

// Create decoder
bool CreateDecoder(const char *mimeType) {
    videoDec = OH_VideoDecoder_CreateByMime(mimeType);
    
    if (videoDec == nullptr) {
        std::cerr << "Failed to create decoder" << std::endl;
        return false;
    }
    
    std::cout << "Decoder created successfully" << std::endl;
    return true;
}

// Register callbacks
bool RegisterCallbacks() {
    OH_AVCodecCallback cb = {&OnError, &OnStreamChanged, &OnNeedInputBuffer, &OnNewOutputBuffer};
    
    OH_AVErrCode ret = OH_VideoDecoder_RegisterCallback(videoDec, cb, nullptr);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to register callbacks: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Callbacks registered successfully" << std::endl;
    return true;
}

// Configure decoder
bool ConfigureDecoder() {
    auto format = std::shared_ptr<OH_AVFormat>(OH_AVFormat_Create(), OH_AVFormat_Destroy);
    
    if (format == nullptr) {
        std::cerr << "Failed to create format" << std::endl;
        return false;
    }
    
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_WIDTH, width);
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_HEIGHT, height);
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_PIXEL_FORMAT, pixelFormat);
    
    OH_AVErrCode ret = OH_VideoDecoder_Configure(videoDec, format.get());
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to configure decoder: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Decoder configured successfully" << std::endl;
    return true;
}

// Prepare decoder
bool PrepareDecoder() {
    OH_AVErrCode ret = OH_VideoDecoder_Prepare(videoDec);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to prepare decoder: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Decoder prepared successfully" << std::endl;
    return true;
}

// Start decoder
bool StartDecoder() {
    outputFile = std::make_unique<std::ofstream>();
    if (outputFile != nullptr) {
        outputFile->open("output.yuv", std::ios::out | std::ios::binary | std::ios::ate);
    }
    
    OH_AVErrCode ret = OH_VideoDecoder_Start(videoDec);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to start decoder: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Decoder started successfully" << std::endl;
    return true;
}

// Push input data
bool PushInputData(const uint8_t *frameData, int32_t size, int64_t pts, uint32_t flags) {
    auto bufferInfo = inQueue.Dequeue();
    
    std::shared_lock<std::shared_mutex> lock(codecMutex);
    if (bufferInfo == nullptr || !bufferInfo->isValid) {
        std::cerr << "Invalid input buffer" << std::endl;
        return false;
    }
    
    uint8_t *addr = OH_AVBuffer_GetAddr(bufferInfo->buffer);
    if (addr == nullptr) {
        std::cerr << "Failed to get buffer address" << std::endl;
        return false;
    }
    
    int32_t capacity = OH_AVBuffer_GetCapacity(bufferInfo->buffer);
    if (size > capacity) {
        std::cerr << "Data size exceeds buffer capacity" << std::endl;
        return false;
    }
    
    memcpy(addr, frameData, size);
    
    OH_AVCodecBufferAttr attr;
    attr.size = size;
    attr.offset = 0;
    attr.pts = pts;
    attr.flags = flags;
    
    OH_AVErrCode ret = OH_AVBuffer_SetBufferAttr(bufferInfo->buffer, &attr);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to set buffer attributes: " << ret << std::endl;
        return false;
    }
    
    ret = OH_VideoDecoder_PushInputBuffer(videoDec, bufferInfo->index);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to push input buffer: " << ret << std::endl;
        return false;
    }
    
    return true;
}

// Handle output frame and save YUV
void HandleOutputFrame() {
    auto bufferInfo = outQueue.Dequeue();
    
    std::shared_lock<std::shared_mutex> lock(codecMutex);
    if (bufferInfo == nullptr || !bufferInfo->isValid) {
        std::cerr << "Invalid output buffer" << std::endl;
        return;
    }
    
    uint8_t *addr = OH_AVBuffer_GetAddr(bufferInfo->buffer);
    if (addr == nullptr) {
        std::cerr << "Failed to get buffer address" << std::endl;
        return;
    }
    
    OH_AVCodecBufferAttr attr;
    OH_AVErrCode ret = OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &attr);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to get buffer attributes" << std::endl;
        return;
    }
    
    // Write YUV data to file
    if (outputFile != nullptr && outputFile->is_open()) {
        outputFile->write(reinterpret_cast<char*>(addr), attr.size);
        std::cout << "Saved frame: size=" << attr.size << ", pts=" << attr.pts << std::endl;
    }
    
    // Free output buffer
    ret = OH_VideoDecoder_FreeOutputBuffer(videoDec, bufferInfo->index);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to free output buffer: " << ret << std::endl;
    }
}

// Destroy decoder
void DestroyDecoder() {
    std::unique_lock<std::shared_mutex> lock(codecMutex);
    
    if (outputFile != nullptr && outputFile->is_open()) {
        outputFile->close();
    }
    
    if (videoDec != nullptr) {
        OH_AVErrCode ret = OH_VideoDecoder_Destroy(videoDec);
        if (ret != AV_ERR_OK) {
            std::cerr << "Failed to destroy decoder: " << ret << std::endl;
        }
        videoDec = nullptr;
    }
    
    inQueue.Flush();
    outQueue.Flush();
    
    std::cout << "Decoder destroyed successfully" << std::endl;
}

// Main decoding workflow
int main() {
    // Step 1: Create decoder
    if (!CreateDecoder(OH_AVCODEC_MIMETYPE_VIDEO_AVC)) {
        return -1;
    }
    
    // Step 2: Register callbacks
    if (!RegisterCallbacks()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 3: Configure decoder
    if (!ConfigureDecoder()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 4: Prepare decoder
    if (!PrepareDecoder()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 5: Start decoder
    if (!StartDecoder()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 6: Decode frames
    std::ifstream inputFile("input.h264", std::ios::binary);
    if (!inputFile.is_open()) {
        std::cerr << "Failed to open input file" << std::endl;
        DestroyDecoder();
        return -1;
    }
    
    int64_t pts = 0;
    const int32_t frameSize = 10240;
    uint8_t frameData[frameSize];
    
    while (inputFile.read(reinterpret_cast<char*>(frameData), frameSize)) {
        if (!PushInputData(frameData, frameSize, pts, AVCODEC_BUFFER_FLAGS_NONE)) {
            std::cerr << "Failed to push input data" << std::endl;
            break;
        }
        
        HandleOutputFrame();
        pts += 33333;
    }
    
    // Push EOS frame
    PushInputData(nullptr, 0, pts, AVCODEC_BUFFER_FLAGS_EOS);
    
    inputFile.close();
    
    // Step 7: Destroy decoder
    DestroyDecoder();
    
    std::cout << "Decoding completed, YUV saved to output.yuv" << std::endl;
    return 0;
}