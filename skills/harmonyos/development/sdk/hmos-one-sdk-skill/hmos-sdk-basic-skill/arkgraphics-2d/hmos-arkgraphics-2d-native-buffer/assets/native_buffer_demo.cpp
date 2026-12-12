/*
 * Copyright (c) 2024 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

// NativeBuffer头文件，提供共享内存的申请、映射、查询和释放接口
#include <native_buffer/native_buffer.h>
#include <native_buffer/buffer_common.h>
#include <hilog/log.h>
#include <iostream>
#include <cstring>

#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x3200
#define LOG_TAG "NativeBufferDemo"

class NativeBufferWrapper {
public:
    NativeBufferWrapper(int32_t width, int32_t height, int32_t format, int32_t usage)
        : width_(width), height_(height), format_(format), usage_(usage), buffer_(nullptr), virAddr_(nullptr) {}
    
    ~NativeBufferWrapper() {
        release();
    }
    
    bool create() {
        // 创建OH_NativeBuffer实例的配置：宽高、格式、usage
        OH_NativeBuffer_Config config = {
            .width = width_,
            .height = height_,
            .format = format_,
            .usage = usage_,
        };
        
        // 通过config创建OH_NativeBuffer实例，每次调用都会产生一个新的实例；需与Unreference配合使用，否则内存泄露
        buffer_ = OH_NativeBuffer_Alloc(&config);
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Failed to allocate NativeBuffer");
            return false;
        }
        
        LOG_INFO(LOG_TAG, "NativeBuffer created successfully");
        return true;
    }
    
    bool map() {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null, cannot map");
            return false;
        }
        
        // 将OH_NativeBuffer对应的ION内存映射到进程空间
        int32_t ret = OH_NativeBuffer_Map(buffer_, &virAddr_);
        if (ret != 0) {
            LOG_ERROR(LOG_TAG, "Failed to map NativeBuffer, error: %{public}d", ret);
            return false;
        }
        
        LOG_INFO(LOG_TAG, "NativeBuffer mapped successfully, virAddr: %{public}p", virAddr_);
        return true;
    }
    
    bool unmap() {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null, cannot unmap");
            return false;
        }
        
        // 将OH_NativeBuffer对应的ION内存从进程空间移除
        int32_t ret = OH_NativeBuffer_Unmap(buffer_);
        if (ret != 0) {
            LOG_ERROR(LOG_TAG, "Failed to unmap NativeBuffer, error: %{public}d", ret);
            return false;
        }
        
        virAddr_ = nullptr;
        LOG_INFO(LOG_TAG, "NativeBuffer unmapped successfully");
        return true;
    }
    
    void writeData(uint8_t value) {
        if (virAddr_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is not mapped");
            return;
        }
        
        // 使用virAddr读写缓冲区内容
        OH_NativeBuffer_Config config = {};
        // 用于获取OH_NativeBuffer的属性
        OH_NativeBuffer_GetConfig(buffer_, &config);
        
        uint32_t bytesPerPixel = 4;
        uint32_t bufferSize = config.stride * height_ * bytesPerPixel;
        
        memset(virAddr_, value, bufferSize);
        LOG_INFO(LOG_TAG, "Written %{public}d bytes to buffer", bufferSize);
    }
    
    void printInfo() {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null");
            return;
        }
        
        OH_NativeBuffer_Config config = {};
        OH_NativeBuffer_GetConfig(buffer_, &config);
        // 获取OH_NativeBuffer的序列号
        uint32_t seqNum = OH_NativeBuffer_GetSeqNum(buffer_);
        
        LOG_INFO(LOG_TAG, "Buffer Info:");
        LOG_INFO(LOG_TAG, "  Width: %{public}d", config.width);
        LOG_INFO(LOG_TAG, "  Height: %{public}d", config.height);
        LOG_INFO(LOG_TAG, "  Format: %{public}d", config.format);
        LOG_INFO(LOG_TAG, "  Stride: %{public}d", config.stride);
        LOG_INFO(LOG_TAG, "  Usage: %{public}d", config.usage);
        LOG_INFO(LOG_TAG, "  Sequence Number: %{public}u", seqNum);
    }
    
    bool setColorSpace(OH_NativeBuffer_ColorSpace colorSpace) {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null");
            return false;
        }
        
        // 颜色空间设置（API 11+）
        int32_t ret = OH_NativeBuffer_SetColorSpace(buffer_, colorSpace);
        if (ret != 0) {
            LOG_ERROR(LOG_TAG, "Failed to set color space, error: %{public}d", ret);
            return false;
        }
        
        LOG_INFO(LOG_TAG, "Color space set successfully");
        return true;
    }
    
    bool getColorSpace(OH_NativeBuffer_ColorSpace& colorSpace) {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null");
            return false;
        }
        
        int32_t ret = OH_NativeBuffer_GetColorSpace(buffer_, &colorSpace);
        if (ret != 0) {
            LOG_ERROR(LOG_TAG, "Failed to get color space, error: %{public}d", ret);
            return false;
        }
        
        LOG_INFO(LOG_TAG, "Color space: %{public}d", colorSpace);
        return true;
    }
    
    bool addReference() {
        if (buffer_ == nullptr) {
            LOG_ERROR(LOG_TAG, "Buffer is null");
            return false;
        }
        
        // 将OH_NativeBuffer对象的引用计数增加1
        int32_t ret = OH_NativeBuffer_Reference(buffer_);
        if (ret != 0) {
            LOG_ERROR(LOG_TAG, "Failed to add reference, error: %{public}d", ret);
            return false;
        }
        
        LOG_INFO(LOG_TAG, "Reference added successfully");
        return true;
    }
    
    void release() {
        if (buffer_ != nullptr) {
            if (virAddr_ != nullptr) {
                OH_NativeBuffer_Unmap(buffer_);
                virAddr_ = nullptr;
            }
            
            // 将引用计数减1，当引用计数为0时该NativeBuffer对象会被析构掉
            int32_t ret = OH_NativeBuffer_Unreference(buffer_);
            if (ret != 0) {
                LOG_ERROR(LOG_TAG, "Failed to unreference, error: %{public}d", ret);
            }
            
            buffer_ = nullptr;
            LOG_INFO(LOG_TAG, "NativeBuffer released successfully");
        }
    }

private:
    int32_t width_;
    int32_t height_;
    int32_t format_;
    int32_t usage_;
    OH_NativeBuffer* buffer_;
    void* virAddr_;
};

int main() {
    LOG_INFO(LOG_TAG, "=== NativeBuffer Demo ===");
    
    NativeBufferWrapper wrapper(1920, 1080, NATIVEBUFFER_PIXEL_FMT_RGBA_8888,
                                NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_WRITE | NATIVEBUFFER_USAGE_MEM_DMA);
    
    if (!wrapper.create()) {
        LOG_ERROR(LOG_TAG, "Demo failed: cannot create buffer");
        return -1;
    }
    
    wrapper.printInfo();
    
    if (!wrapper.map()) {
        LOG_ERROR(LOG_TAG, "Demo failed: cannot map buffer");
        return -1;
    }
    
    wrapper.writeData(0x80);
    
    if (!wrapper.unmap()) {
        LOG_ERROR(LOG_TAG, "Demo failed: cannot unmap buffer");
        return -1;
    }
    
    if (!wrapper.setColorSpace(OH_COLORSPACE_BT709_FULL)) {
        LOG_ERROR(LOG_TAG, "Demo failed: cannot set color space");
        return -1;
    }
    
    OH_NativeBuffer_ColorSpace colorSpace;
    if (!wrapper.getColorSpace(colorSpace)) {
        LOG_ERROR(LOG_TAG, "Demo failed: cannot get color space");
        return -1;
    }
    
    LOG_INFO(LOG_TAG, "=== Demo completed successfully ===");
    return 0;
}