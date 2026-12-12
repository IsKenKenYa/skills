/**
 * Codec Buffer Queue Header
 * 
 * Thread-safe buffer queue for managing codec input/output buffers
 */

#ifndef CODEC_BUFFER_QUEUE_H
#define CODEC_BUFFER_QUEUE_H

#include <multimedia/player_framework/native_avbuffer.h>
#include <mutex>
#include <condition_variable>
#include <queue>
#include <memory>
#include <chrono>

// Buffer information structure
struct CodecBufferInfo {
    CodecBufferInfo(uint32_t index, OH_AVBuffer *buffer) 
        : index(index), buffer(buffer), isValid(true) {}
    
    OH_AVBuffer *buffer = nullptr;      // Buffer pointer
    uint32_t index = 0;                 // Buffer index
    bool isValid = true;                // Validity flag
};

// Thread-safe buffer queue class
class CodecBufferQueue {
public:
    /**
     * Enqueue buffer info
     * @param bufferInfo Buffer information to enqueue
     */
    void Enqueue(const std::shared_ptr<CodecBufferInfo> bufferInfo) {
        std::unique_lock<std::mutex> lock(mutex_);
        bufferQueue_.push(bufferInfo);
        cond_.notify_all();
    }
    
    /**
     * Dequeue buffer info with timeout
     * @param timeoutMs Timeout in milliseconds (default: 1000ms)
     * @return Buffer information, nullptr if timeout or queue empty
     */
    std::shared_ptr<CodecBufferInfo> Dequeue(int32_t timeoutMs = 1000) {
        std::unique_lock<std::mutex> lock(mutex_);
        
        // Wait for buffer with timeout
        cond_.wait_for(lock, std::chrono::milliseconds(timeoutMs), 
            [this]() { return !bufferQueue_.empty(); });
        
        if (bufferQueue_.empty()) {
            return nullptr;
        }
        
        auto bufferInfo = bufferQueue_.front();
        bufferQueue_.pop();
        return bufferInfo;
    }
    
    /**
     * Flush queue and mark all buffers as invalid
     * Called after Flush/Stop/Reset/Destroy operations
     */
    void Flush() {
        std::unique_lock<std::mutex> lock(mutex_);
        
        while (!bufferQueue_.empty()) {
            auto bufferInfo = bufferQueue_.front();
            bufferInfo->isValid = false;  // Mark as invalid
            bufferQueue_.pop();
        }
    }
    
    /**
     * Get queue size
     * @return Number of buffers in queue
     */
    size_t Size() const {
        std::unique_lock<std::mutex> lock(mutex_);
        return bufferQueue_.size();
    }
    
    /**
     * Check if queue is empty
     * @return true if empty, false otherwise
     */
    bool Empty() const {
        std::unique_lock<std::mutex> lock(mutex_);
        return bufferQueue_.empty();
    }

private:
    std::mutex mutex_;                          // Mutex for thread safety
    std::condition_variable cond_;              // Condition variable for waiting
    std::queue<std::shared_ptr<CodecBufferInfo>> bufferQueue_;  // Buffer queue
};

#endif // CODEC_BUFFER_QUEUE_H