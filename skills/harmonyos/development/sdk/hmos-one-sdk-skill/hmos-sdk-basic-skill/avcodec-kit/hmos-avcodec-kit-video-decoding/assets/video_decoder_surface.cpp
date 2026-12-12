/**
 * Video Decoder - Surface Mode Example
 * 
 * This example demonstrates asynchronous video decoding in Surface mode,
 * suitable for video playback and real-time preview scenarios.
 * 
 * Key features:
 * - H.264/H.265 video decoding
 * - Surface output mode for rendering to screen
 * - Asynchronous callback-based buffer management
 * - DRM decryption support (optional)
 * - Complete lifecycle management
 */

#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <native_window/external_window.h>
#include <fstream>
#include <iostream>
#include <chrono>

// CodecBufferInfo structure for managing callback buffers
struct CodecBufferInfo {
    CodecBufferInfo(uint32_t index, OH_AVBuffer *buffer) 
        : index(index), buffer(buffer), isValid(true) {}
    
    OH_AVBuffer *buffer = nullptr;      // Callback buffer
    uint32_t index = 0;                 // Buffer index
    bool isValid = true;                // Buffer validity flag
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
OH_AVCodec *videoDec = nullptr;
std::shared_mutex codecMutex;
CodecBufferQueue inQueue;
CodecBufferQueue outQueue;
OHNativeWindow *nativeWindow = nullptr;

// Callback functions
static void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    std::cerr << "Decoder error: " << errorCode << std::endl;
}

static void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    bool ret = OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_WIDTH, &width) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_HEIGHT, &height);
    
    if (!ret) {
        std::cerr << "Failed to get video width and height" << std::endl;
    } else {
        std::cout << "Video resolution changed to: " << width << "x" << height << std::endl;
    }
}

static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    inQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    outQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

// Create decoder instance
bool CreateDecoder(const char *mimeType) {
    // Option 1: Create by MIME type (recommended)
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
    
    // Mandatory parameters
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_WIDTH, width);
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_HEIGHT, height);
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_PIXEL_FORMAT, pixelFormat);
    
    // Optional: Enable low latency decoding
    OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_VIDEO_ENABLE_LOW_LATENCY, 1);
    
    OH_AVErrCode ret = OH_VideoDecoder_Configure(videoDec, format.get());
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to configure decoder: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Decoder configured successfully" << std::endl;
    return true;
}

// Set surface for rendering
bool SetSurface(uint64_t surfaceId) {
    // Create NativeWindow from surface ID
    OH_AVErrCode ret = OH_NativeWindow_CreateNativeWindowFromSurfaceId(surfaceId, &nativeWindow);
    
    if (ret != AV_ERR_OK || nativeWindow == nullptr) {
        std::cerr << "Failed to create native window" << std::endl;
        return false;
    }
    
    // Set surface to decoder
    ret = OH_VideoDecoder_SetSurface(videoDec, nativeWindow);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to set surface: " << ret << std::endl;
        return false;
    }
    
    // Configure scaling mode
    OH_NativeWindow_NativeWindowSetScalingModeV2(nativeWindow, OH_SCALING_MODE_SCALE_CROP_V2);
    
    std::cout << "Surface set successfully" << std::endl;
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
    OH_AVErrCode ret = OH_VideoDecoder_Start(videoDec);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to start decoder: " << ret << std::endl;
        return false;
    }
    
    std::cout << "Decoder started successfully" << std::endl;
    return true;
}

// Push input data to decoder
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

// Handle output frame
void HandleOutputFrame(bool render, bool renderAtTime, int64_t renderTimestamp) {
    auto bufferInfo = outQueue.Dequeue();
    
    std::shared_lock<std::shared_mutex> lock(codecMutex);
    if (bufferInfo == nullptr || !bufferInfo->isValid) {
        std::cerr << "Invalid output buffer" << std::endl;
        return;
    }
    
    OH_AVCodecBufferAttr attr;
    OH_AVErrCode ret = OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &attr);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to get buffer attributes" << std::endl;
        return;
    }
    
    if (render) {
        if (renderAtTime) {
            // Render at specified time (recommended for audio-video sync)
            ret = OH_VideoDecoder_RenderOutputBufferAtTime(videoDec, bufferInfo->index, renderTimestamp);
        } else {
            // Render immediately
            ret = OH_VideoDecoder_RenderOutputBuffer(videoDec, bufferInfo->index);
        }
    } else {
        // Free without rendering
        ret = OH_VideoDecoder_FreeOutputBuffer(videoDec, bufferInfo->index);
    }
    
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to handle output buffer: " << ret << std::endl;
    }
}

// Flush decoder
bool FlushDecoder() {
    std::unique_lock<std::shared_mutex> lock(codecMutex);
    
    OH_AVErrCode ret = OH_VideoDecoder_Flush(videoDec);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to flush decoder: " << ret << std::endl;
        return false;
    }
    
    inQueue.Flush();
    outQueue.Flush();
    
    std::cout << "Decoder flushed successfully" << std::endl;
    return true;
}

// Stop decoder
bool StopDecoder() {
    std::unique_lock<std::shared_mutex> lock(codecMutex);
    
    OH_AVErrCode ret = OH_VideoDecoder_Stop(videoDec);
    if (ret != AV_ERR_OK) {
        std::cerr << "Failed to stop decoder: " << ret << std::endl;
        return false;
    }
    
    inQueue.Flush();
    outQueue.Flush();
    
    std::cout << "Decoder stopped successfully" << std::endl;
    return true;
}

// Destroy decoder
void DestroyDecoder() {
    std::unique_lock<std::shared_mutex> lock(codecMutex);
    
    if (nativeWindow != nullptr) {
        OH_NativeWindow_DestroyNativeWindow(nativeWindow);
        nativeWindow = nullptr;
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
    // Step 1: Create decoder (H.264)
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
    
    // Step 4: Set surface (Surface ID from XComponent)
    uint64_t surfaceId = 0; // Get from XComponent
    if (!SetSurface(surfaceId)) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 5: Prepare decoder
    if (!PrepareDecoder()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 6: Start decoder
    if (!StartDecoder()) {
        DestroyDecoder();
        return -1;
    }
    
    // Step 7: Decode frames (simulation)
    std::ifstream inputFile("input.h264", std::ios::binary);
    if (!inputFile.is_open()) {
        std::cerr << "Failed to open input file" << std::endl;
        DestroyDecoder();
        return -1;
    }
    
    int64_t pts = 0;
    const int32_t frameSize = 10240; // Example frame size
    uint8_t frameData[frameSize];
    
    while (inputFile.read(reinterpret_cast<char*>(frameData), frameSize)) {
        // Push input data
        if (!PushInputData(frameData, frameSize, pts, AVCODEC_BUFFER_FLAGS_NONE)) {
            std::cerr << "Failed to push input data" << std::endl;
            break;
        }
        
        // Handle output frame
        int64_t renderTimestamp = std::chrono::duration_cast<std::chrono::nanoseconds>(
            std::chrono::high_resolution_clock::now().time_since_epoch()).count();
        HandleOutputFrame(true, true, renderTimestamp);
        
        pts += 33333; // Increment PTS (30fps)
    }
    
    // Push EOS frame
    PushInputData(nullptr, 0, pts, AVCODEC_BUFFER_FLAGS_EOS);
    
    inputFile.close();
    
    // Step 8: Stop and destroy decoder
    StopDecoder();
    DestroyDecoder();
    
    std::cout << "Decoding completed successfully" << std::endl;
    return 0;
}