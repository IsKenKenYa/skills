#include <sys/poll.h>
#include <sys/mman.h>
#include <unistd.h>
#include <ace/xcomponent/native_interface_xcomponent.h>
#include <native_window/external_window.h>
#include <native_window/graphic_error_code.h>
#include <native_window/buffer_handle.h>
#include <iostream>
#include <cstring>

#define LOGI(...) std::cout << "[INFO] " << __VA_ARGS__ << std::endl
#define LOGE(...) std::cerr << "[ERROR] " << __VA_ARGS__ << std::endl

class NativeWindowRenderer {
public:
    NativeWindowRenderer() : nativeWindow_(nullptr), width_(1920), height_(1080) {}
    ~NativeWindowRenderer() {
        if (nativeWindow_ != nullptr) {
            OH_NativeWindow_DestroyNativeWindow(nativeWindow_);
            nativeWindow_ = nullptr;
        }
    }

    bool Initialize(void* window) {
        nativeWindow_ = static_cast<OHNativeWindow*>(window);
        if (nativeWindow_ == nullptr) {
            LOGE("NativeWindow is null");
            return false;
        }

        if (!SetBufferGeometry(width_, height_)) {
            return false;
        }

        LOGI("NativeWindow initialized successfully");
        return true;
    }

    bool RenderFrame(uint32_t colorValue) {
        if (nativeWindow_ == nullptr) {
            LOGE("NativeWindow not initialized");
            return false;
        }

        int fenceFd = -1;
        OHNativeWindowBuffer* nativeWindowBuffer = nullptr;

        // 通过OHNativeWindow对象申请一块OHNativeWindowBuffer，用以内容生产
        int32_t ret = OH_NativeWindow_NativeWindowRequestBuffer(nativeWindow_, &nativeWindowBuffer, &fenceFd);
        if (ret != NATIVE_ERROR_OK || nativeWindowBuffer == nullptr) {
            LOGE("Request buffer failed: " << ret);
            return false;
        }

        // 获取BufferHandle用于后续mmap
        BufferHandle* bufferHandle = OH_NativeWindow_GetBufferHandleFromNative(nativeWindowBuffer);
        if (bufferHandle == nullptr) {
            LOGE("Get buffer handle failed");
            OH_NativeWindow_NativeWindowAbortBuffer(nativeWindow_, nativeWindowBuffer);
            if (fenceFd != -1) close(fenceFd);
            return false;
        }

        // 内存映射mmap，获取虚拟地址用于CPU写入
        void* mappedAddr = mmap(bufferHandle->virAddr, bufferHandle->size,
                                PROT_READ | PROT_WRITE, MAP_SHARED,
                                bufferHandle->fd, 0);
        if (mappedAddr == MAP_FAILED) {
            LOGE("mmap failed");
            OH_NativeWindow_NativeWindowAbortBuffer(nativeWindow_, nativeWindowBuffer);
            if (fenceFd != -1) close(fenceFd);
            return false;
        }

        if (!WaitForFenceFd(fenceFd)) {
            munmap(mappedAddr, bufferHandle->size);
            OH_NativeWindow_NativeWindowAbortBuffer(nativeWindow_, nativeWindowBuffer);
            return false;
        }

        if (fenceFd != -1) {
            close(fenceFd);
        }

        uint32_t* pixel = static_cast<uint32_t*>(mappedAddr);
        for (uint64_t x = 0; x < bufferHandle->width; x++) {
            for (uint64_t y = 0; y < bufferHandle->height; y++) {
                *pixel++ = colorValue;
            }
        }

        Region* region = new Region();
        region->rects = nullptr;
        region->rectNumber = 0;

        // acquireFenceFd不可以和RequestBuffer获取的releaseFenceFd相同，CPU渲染场景可传入默认值-1
        // FlushBuffer将生产好内容的Buffer放回Buffer队列，用以内容消费
        int32_t acquireFenceFd = -1;
        ret = OH_NativeWindow_NativeWindowFlushBuffer(nativeWindow_, nativeWindowBuffer,
                                                       acquireFenceFd, *region);
        delete region;

        if (ret != NATIVE_ERROR_OK) {
            LOGE("Flush buffer failed: " << ret);
            OH_NativeWindow_NativeWindowAbortBuffer(nativeWindow_, nativeWindowBuffer);
            munmap(mappedAddr, bufferHandle->size);
            return false;
        }

        // 提交后使用munmap取消内存映射
        if (munmap(mappedAddr, bufferHandle->size) < 0) {
            LOGE("munmap failed");
            return false;
        }

        LOGI("Frame rendered successfully");
        return true;
    }

private:
    OHNativeWindow* nativeWindow_;
    int32_t width_;
    int32_t height_;

    bool SetBufferGeometry(int32_t width, int32_t height) {
        // 设置OHNativeWindowBuffer的属性，必须先设置宽高（SET_BUFFER_GEOMETRY）再申请Buffer
        int code = SET_BUFFER_GEOMETRY;
        int32_t ret = OH_NativeWindow_NativeWindowHandleOpt(nativeWindow_, code, width, height);
        if (ret != NATIVE_ERROR_OK) {
            LOGE("Set buffer geometry failed: " << ret);
            return false;
        }
        LOGI("Buffer geometry set to " << width << "x" << height);
        return true;
    }

    bool WaitForFenceFd(int fenceFd) {
        // releaseFenceFd不等于-1才需要调用poll；若不等待POLLIN可能造成花屏、裂屏、HEBC fault
        // releaseFenceFd是消费者进程创建的文件句柄，代表消费者消费buffer完毕，buffer可读，生产者可开始填充
        if (fenceFd == -1) {
            return true;
        }

        int retCode = -1;
        uint32_t timeout = 3000;
        struct pollfd pollfds = {0};
        pollfds.fd = fenceFd;
        pollfds.events = POLLIN;

        do {
            retCode = poll(&pollfds, 1, timeout);
        } while (retCode == -1 && (errno == EINTR || errno == EAGAIN));

        if (retCode <= 0) {
            LOGE("Poll fenceFd failed: " << retCode);
            return false;
        }

        return true;
    }
};

NativeWindowRenderer* renderer = nullptr;

// 通过OH_NativeXComponent_Callback接口获取OHNativeWindow
void OnSurfaceCreatedCB(OH_NativeXComponent* component, void* window) {
    LOGI("Surface created");
    if (renderer == nullptr) {
        renderer = new NativeWindowRenderer();
    }
    renderer->Initialize(window);
    renderer->RenderFrame(0xFF00FF00);
}

void OnSurfaceChangedCB(OH_NativeXComponent* component, void* window) {
    LOGI("Surface changed");
    if (renderer != nullptr) {
        renderer->Initialize(window);
    }
}

void OnSurfaceDestroyedCB(OH_NativeXComponent* component, void* window) {
    LOGI("Surface destroyed");
    if (renderer != nullptr) {
        delete renderer;
        renderer = nullptr;
    }
}

void DispatchTouchEventCB(OH_NativeXComponent* component, void* window) {
    LOGI("Touch event received");
}

bool RegisterCallback(napi_env env, napi_value exports) {
    OH_NativeXComponent* nativeXComponent = nullptr;
    napi_value exportInstance = nullptr;

    napi_status status = napi_get_named_property(env, exports, OH_NATIVE_XCOMPONENT_OBJ, &exportInstance);
    if (status != napi_ok) {
        LOGE("Get OH_NATIVE_XCOMPONENT_OBJ failed");
        return false;
    }

    status = napi_unwrap(env, exportInstance, reinterpret_cast<void**>(&nativeXComponent));
    if (status != napi_ok) {
        LOGE("Unwrap NativeXComponent failed");
        return false;
    }

    char idStr[OH_XCOMPONENT_ID_LEN_MAX + 1] = {};
    uint64_t idSize = OH_XCOMPONENT_ID_LEN_MAX + 1;
    int32_t ret = OH_NativeXComponent_GetXComponentId(nativeXComponent, idStr, &idSize);
    if (ret != OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
        LOGE("GetXComponentId failed: " << ret);
        return false;
    }

    OH_NativeXComponent_Callback callback;
    callback.OnSurfaceCreated = OnSurfaceCreatedCB;
    callback.OnSurfaceChanged = OnSurfaceChangedCB;
    callback.OnSurfaceDestroyed = OnSurfaceDestroyedCB;
    callback.DispatchTouchEvent = DispatchTouchEventCB;

    ret = OH_NativeXComponent_RegisterCallback(nativeXComponent, &callback);
    if (ret != OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
        LOGE("RegisterCallback failed: " << ret);
        return false;
    }

    LOGI("Callback registered successfully for XComponent: " << idStr);
    return true;
}

extern "C" __attribute__((visibility("default"))) napi_value NapiRegister(napi_env env, napi_value exports) {
    if (!RegisterCallback(env, exports)) {
        return nullptr;
    }
    return exports;
}