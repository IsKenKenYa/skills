---
name: hmos-avcodec-kit-video-decoding
description: 使用AVCodec Kit异步模式解码视频码流为原始像素数据,支持H.264/H.265格式,提供Surface模式和Buffer模式两种输出,适用于视频播放、编辑、预览场景,最大支持分辨率由硬件能力决定
---

# 视频解码技能

## 功能描述

本技能提供使用AVCodec Kit进行异步模式视频解码的完整实现方案,支持将压缩的视频码流(H.264/H.265)解码为原始像素数据。提供两种输出模式:

- **Surface模式**: 解码后的图像帧通过NativeWindow传递输出数据,适用于视频播放、实时预览等需要将画面渲染到屏幕的场景
- **Buffer模式**: 解码后的原始YUV数据通过共享内存输出,适用于视频编辑、YUV原始数据保存等需要获取并处理原始数据的场景

**核心能力**:
- 异步模式视频解码,支持同步和异步两种buffer获取方式
- 支持H.264(AVC)和H.265(HEVC)视频格式解码
- 支持动态切换surface输出
- 支持DRM加密视频解密
- 支持解码参数动态配置
- 提供完整的错误处理和降级方案

## 使用场景

### 触发词
- "视频解码" - 异步模式视频解码
- "解码H.264视频" - AVC格式视频解码
- "解码H.265视频" - HEVC格式视频解码
- "视频播放解码" - Surface模式解码送显
- "视频编辑解码" - Buffer模式获取YUV数据
- "AVCodec视频解码" - AVCodec Kit解码服务
- "异步视频解码" - 异步buffer获取模式

### 能做
- 使用异步模式解码H.264/H.265视频码流
- 配置Surface模式输出解码帧到NativeWindow用于显示
- 配置Buffer模式输出YUV原始数据用于编辑处理
- 动态配置解码参数(旋转角度、帧率等)
- 处理DRM加密视频解密
- 实现解码器状态机完整流程(创建、配置、启动、刷新、重置、停止、销毁)
- 处理码流分辨率变化回调
- 实现音画同步的渲染控制

### 绝不做
- 不处理视频编码(使用视频编码技能)
- 不处理音频编解码(使用音频编解码技能)
- 不处理视频封装解封装(使用音视频解封装技能)
- 不直接使用同步模式解码(参考同步模式技能)
- 不在回调函数中销毁解码器实例
- 不推荐在Surface模式下使用OH_AVBuffer_GetAddr获取虚拟地址

### 补充
- 异步模式通过回调函数获取buffer,需注意多线程同步
- Surface模式下内部默认走HEBC压缩,无法获取widthStride和heightStride
- 播放视频时若码流SPS包含颜色信息,解码器会通过OH_AVCodecOnStreamChanged回调返回
- 推荐优先使用OH_VideoDecoder_RenderOutputBufferAtTime实现音画同步
- 多路解码器绑定同一NativeWindow时需注意释放顺序

## 调用规范和规则

### 输入约束
- **视频格式**: H.264(AVC)或H.265(HEVC)压缩码流
- **分辨率**: 根据硬件解码能力查询接口确定最大支持分辨率
- **像素格式**: NV12、NV21等支持的像素格式
- **码流文件**: 必须包含完整的PPS/SPS参数集(IDR帧开始)
- **DRM加密**: 需提前获取DRM许可证

### 执行约束
- **回调函数**: 必须注册OH_AVCodecOnError、OH_AVCodecOnStreamChanged、OH_AVCodecOnNeedInputBuffer、OH_AVCodecOnNewOutputBuffer四个回调
- **配置顺序**: Configure -> SetSurface(Surface模式) -> Prepare -> Start
- **状态机转换**: 严格遵循Initialized -> Configured -> Prepared -> Executing状态转换
- **Flush后处理**: Flush后必须重新传入PPS/SPS,调用Start重新开始
- **Stop后处理**: Stop后可直接Start继续解码,从IDR帧开始

### 内容约束
- **禁止高危函数**: 不使用eval、exec、os.system等高危函数
- **禁止野指针**: Destroy后必须将videoDec指向nullptr
- **禁止回调内销毁**: 不能在回调函数中调用OH_VideoDecoder_Destroy
- **禁止异步操作**: 回调函数中对数据队列操作需注意多线程同步
- **代码规范**: 遵循C++17标准,增加参数校验和异常捕获

### 降级约束
- **硬件资源不足**: 创建多路解码器时,优先创建硬件解码器,硬件资源不够时创建软件解码器
- **解码失败**: 通过OH_AVCodecOnError回调获取错误码,进行相应错误处理
- **分辨率不支持**: 通过OH_AVCodec_GetCapability查询支持的分辨率范围
- **DRM解密失败**: 查看DRM接口文档及日志信息,检查许可证申请流程
- **网络失败**: 检查网络连接和API端点可访问性

## 调用流程和步骤

### 步骤1: 添加头文件和链接动态库

**头文件**:
```cpp
#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <native_window/external_window.h> // Surface模式需要
#include <fstream>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <queue>
#include <shared_mutex>
```

**CMake链接动态库**:
```cmake
target_link_libraries(sample PUBLIC libnative_media_codecbase.so)
target_link_libraries(sample PUBLIC libnative_media_core.so)
target_link_libraries(sample PUBLIC libnative_media_vdec.so)
target_link_libraries(sample PUBLIC libnative_window.so) # Surface模式需要
```

### 步骤2: 定义基础数据结构

**CodecBufferInfo结构体**:
```cpp
struct CodecBufferInfo {
    CodecBufferInfo(uint32_t index, OH_AVBuffer *buffer): index(index), buffer(buffer), isValid(true) {}
    OH_AVBuffer *buffer = nullptr;      // 回调buffer
    uint32_t index = 0;                 // 回调buffer对应的index
    bool isValid = true;                // 判断当前buffer信息是否有效
};
```

**CodecBufferQueue队列类**:
```cpp
class CodecBufferQueue {
public:
    void Enqueue(const std::shared_ptr<CodecBufferInfo> bufferInfo) {
        std::unique_lock<std::mutex> lock(mutex_);
        bufferQueue_.push(bufferInfo);
        cond_.notify_all();
    }
    
    std::shared_ptr<CodecBufferInfo> Dequeue(int32_t timeoutMs = 1000) {
        std::unique_lock<std::mutex> lock(mutex_);
        (void)cond_.wait_for(lock, std::chrono::milliseconds(timeoutMs), 
            [this]() { return !bufferQueue_.empty(); });
        if (bufferQueue_.empty()) {
            return nullptr;
        }
        std::shared_ptr<CodecBufferInfo> bufferInfo = bufferQueue_.front();
        bufferQueue_.pop();
        return bufferInfo;
    }
    
    void Flush() {
        std::unique_lock<std::mutex> lock(mutex_);
        while (!bufferQueue_.empty()) {
            std::shared_ptr<CodecBufferInfo> bufferInfo = bufferQueue_.front();
            bufferInfo->isValid = false;
            bufferQueue_.pop();
        }
    }
    
private:
    std::mutex mutex_;
    std::condition_variable cond_;
    std::queue<std::shared_ptr<CodecBufferInfo>> bufferQueue_;
};
```

**全局变量**:
```cpp
int32_t width = 320;                    // 视频帧宽度
int32_t height = 240;                   // 视频帧高度
OH_AVPixelFormat pixelFormat = AV_PIXEL_FORMAT_NV12; // 视频像素格式
int32_t widthStride = 0;                // 视频宽跨距
int32_t heightStride = 0;               // 视频高跨距
OH_AVCodec *videoDec = nullptr;         // 解码器实例指针
std::shared_mutex codecMutex;           // 解码器同步锁
CodecBufferQueue inQueue;               // 解码器输入队列
CodecBufferQueue outQueue;              // 解码器输出队列
```

### 步骤3: 创建解码器实例

**通过codec name创建(推荐用于特殊需求)**:
```cpp
// 查询解码器能力
OH_AVCapability *capability = OH_AVCodec_GetCapability(OH_AVCODEC_MIMETYPE_VIDEO_AVC, false);
const char *name = OH_AVCapability_GetName(capability);
OH_AVCodec *videoDec = OH_VideoDecoder_CreateByName(name);
if (videoDec == nullptr) {
    printf("create video decoder failed");
    return;
}
```

**通过MIME TYPE创建(系统推荐)**:
```cpp
// 创建H.264解码器实例
OH_AVCodec *videoDec = OH_VideoDecoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_AVC);
// 创建H.265解码器实例
OH_AVCodec *videoDec = OH_VideoDecoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
if (videoDec == nullptr) {
    printf("create video decoder failed");
    return;
}
```

### 步骤4: 注册回调函数

**定义回调函数**:
```cpp
// 解码异常回调
static void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    (void)codec;
    (void)errorCode;
    (void)userData;
    printf("on error, errorCode: %d", errorCode);
}

// 解码数据流变化回调
static void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    (void)codec;
    (void)userData;
    bool ret = OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_WIDTH, &width) &&
               OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_PIC_HEIGHT, &height);
    if (!ret) {
        printf("get video width and height failed");
    }
}

// 解码输入回调
static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    (void)codec;
    (void)userData;
    inQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}

// 解码输出回调
static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    (void)codec;
    (void)userData;
    outQueue.Enqueue(std::make_shared<CodecBufferInfo>(index, buffer));
}
```

**注册回调**:
```cpp
OH_AVCodecCallback cb = {&OnError, &OnStreamChanged, &OnNeedInputBuffer, &OnNewOutputBuffer};
OH_AVErrCode ret = OH_VideoDecoder_RegisterCallback(videoDec, cb, nullptr);
if (ret != AV_ERR_OK) {
    printf("register callback failed, ret: %d", ret);
    OH_VideoDecoder_Destroy(videoDec);
    videoDec = nullptr;
    return;
}
```

### 步骤5: (可选)配置DRM解密

**添加头文件**:
```cpp
#include <multimedia/drm_framework/native_mediakeysystem.h>
#include <multimedia/drm_framework/native_mediakeysession.h>
#include <multimedia/drm_framework/native_drm_err.h>
#include <multimedia/drm_framework/native_drm_common.h>
```

**链接DRM动态库**:
```cmake
target_link_libraries(sample PUBLIC libnative_drm.so)
```

**安全视频通路配置(硬件级保护)**:
```cpp
MediaKeySystem *system = nullptr;
int32_t ret = OH_MediaKeySystem_Create("com.wiseplay.drm", &system);
if (system == nullptr) {
    printf("create media key system failed");
    return;
}

MediaKeySession *session = nullptr;
DRM_ContentProtectionLevel contentProtectionLevel = CONTENT_PROTECTION_LEVEL_HW_CRYPTO;
ret = OH_MediaKeySystem_CreateMediaKeySession(system, &contentProtectionLevel, &session);
if (ret != DRM_OK || session == nullptr) {
    printf("create media key session failed.");
    return;
}

// 使用安全解码器(创建时codec name拼接.secure)
bool secureVideoPath = true;
ret = OH_VideoDecoder_SetDecryptionConfig(videoDec, session, secureVideoPath);
if (ret != AV_ERR_OK) {
    printf("set decryption config failed, ret: %d", ret);
}
```

### 步骤6: 配置解码器

**创建并配置OH_AVFormat**:
```cpp
auto format = std::shared_ptr<OH_AVFormat>(OH_AVFormat_Create(), OH_AVFormat_Destroy);
if (format == nullptr) {
    printf("create format failed");
    return;
}

// 配置必须参数
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_WIDTH, width);
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_HEIGHT, height);
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_PIXEL_FORMAT, pixelFormat);

// 可选:配置低时延解码
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_VIDEO_ENABLE_LOW_LATENCY, 1);

OH_AVErrCode ret = OH_VideoDecoder_Configure(videoDec, format.get());
if (ret != AV_ERR_OK) {
    printf("configure failed, ret: %d", ret);
    OH_VideoDecoder_Destroy(videoDec);
    videoDec = nullptr;
    return;
}
```

### 步骤7: (Surface模式)设置Surface

**从XComponent获取NativeWindow**:
```cpp
// ArkTS侧获取surfaceId
// Native侧创建NativeWindow
OHNativeWindow* nativeWindow;
OH_NativeWindow_CreateNativeWindowFromSurfaceId(surfaceId, &nativeWindow);
if (nativeWindow == nullptr) {
    printf("create native window failed");
    return;
}

// 设置surface到解码器
OH_AVErrCode ret = OH_VideoDecoder_SetSurface(videoDec, nativeWindow);
if (ret != AV_ERR_OK) {
    printf("set surface failed, ret: %d", ret);
    return;
}

// 配置视频与显示屏匹配模式
OH_NativeWindow_NativeWindowSetScalingModeV2(nativeWindow, OH_SCALING_MODE_SCALE_CROP_V2);
```

### 步骤8: 解码器就绪

```cpp
OH_AVErrCode ret = OH_VideoDecoder_Prepare(videoDec);
if (ret != AV_ERR_OK) {
    printf("prepare failed, ret: %d", ret);
    OH_VideoDecoder_Destroy(videoDec);
    videoDec = nullptr;
    return;
}
```

### 步骤9: 启动解码器

```cpp
OH_AVErrCode ret = OH_VideoDecoder_Start(videoDec);
if (ret != AV_ERR_OK) {
    printf("start failed, ret: %d", ret);
    OH_VideoDecoder_Destroy(videoDec);
    videoDec = nullptr;
    return;
}
```

### 步骤10: (可选)动态配置解码参数

```cpp
auto format = std::shared_ptr<OH_AVFormat>(OH_AVFormat_Create(), OH_AVFormat_Destroy);
if (format == nullptr) {
    printf("create format failed");
    return;
}

// 配置显示旋转角度
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_ROTATION, 90);
OH_AVErrCode ret = OH_VideoDecoder_SetParameter(videoDec, format.get());
if (ret != AV_ERR_OK) {
    printf("set parameter failed, ret: %d", ret);
}
```

### 步骤11: (可选)配置CencInfo(DRM解密)

```cpp
#include <multimedia/player_framework/native_cencinfo.h>

target_link_libraries(sample PUBLIC libnative_media_avcencinfo.so)
```

```cpp
uint8_t keyId[] = {0xd4, 0xb2, 0x01, 0xe4, 0x61, 0xc8, 0x98, 0x96,
                   0xcf, 0x05, 0x22, 0x39, 0x8d, 0x09, 0xe6, 0x28};
uint8_t iv[] = {0xbf, 0x77, 0xed, 0x51, 0x81, 0xde, 0x36, 0x3e,
                0x52, 0xf7, 0x20, 0x4f, 0x72, 0x14, 0xa3, 0x95};
DrmSubsample subsamples[1] = { {0x10, 0x16} };

OH_AVCencInfo *cencInfo = OH_AVCencInfo_Create();
OH_AVCencInfo_SetAlgorithm(cencInfo, DRM_ALG_CENC_AES_CTR);
OH_AVCencInfo_SetKeyIdAndIv(cencInfo, keyId, DRM_KEY_ID_SIZE, iv, DRM_KEY_IV_SIZE);
OH_AVCencInfo_SetSubsampleInfo(cencInfo, 0, 0, 0, 1, subsamples);
OH_AVCencInfo_SetMode(cencInfo, DRM_CENC_INFO_KEY_IV_SUBSAMPLES_SET);
OH_AVCencInfo_SetAVBuffer(cencInfo, buffer);
OH_AVCencInfo_Destroy(cencInfo);
```

### 步骤12: 写入解码码流

```cpp
std::shared_ptr<CodecBufferInfo> bufferInfo = inQueue.Dequeue();
std::shared_lock<std::shared_mutex> lock(codecMutex);

if (bufferInfo == nullptr || !bufferInfo->isValid) {
    printf("get input buffer failed or buffer invalid");
    return;
}

uint8_t *addr = OH_AVBuffer_GetAddr(bufferInfo->buffer);
if (addr == nullptr) {
    printf("get buffer address failed");
    return;
}

int32_t capacity = OH_AVBuffer_GetCapacity(bufferInfo->buffer);
if (size > capacity) {
    printf("size exceeds capacity");
    return;
}

memcpy(addr, frameData, size);

OH_AVCodecBufferAttr info;
info.size = size;
info.offset = offset;
info.pts = pts;
info.flags = flags;

OH_AVErrCode setBufferRet = OH_AVBuffer_SetBufferAttr(bufferInfo->buffer, &info);
if (setBufferRet != AV_ERR_OK) {
    printf("set buffer attr failed, ret: %d", setBufferRet);
    return;
}

OH_AVErrCode pushInputRet = OH_VideoDecoder_PushInputBuffer(videoDec, bufferInfo->index);
if (pushInputRet != AV_ERR_OK) {
    printf("push input buffer failed, ret: %d", pushInputRet);
}
```

### 步骤13: 输出解码帧处理

**Surface模式 - 送显并释放**:
```cpp
std::shared_ptr<CodecBufferInfo> bufferInfo = outQueue.Dequeue();
std::shared_lock<std::shared_mutex> lock(codecMutex);

if (bufferInfo == nullptr || !bufferInfo->isValid) {
    printf("get output buffer failed or buffer invalid");
    return;
}

OH_AVCodecBufferAttr info;
OH_AVErrCode getBufferRet = OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &info);
if (getBufferRet != AV_ERR_OK) {
    printf("get buffer attr failed");
    return;
}

OH_AVErrCode ret = AV_ERR_OK;
if (isRender) {
    if (isNeedRenderAtTime) {
        int64_t renderTimestamp = std::chrono::duration_cast<std::chrono::nanoseconds>(
            std::chrono::high_resolution_clock::now().time_since_epoch()).count();
        ret = OH_VideoDecoder_RenderOutputBufferAtTime(videoDec, bufferInfo->index, renderTimestamp);
    } else {
        ret = OH_VideoDecoder_RenderOutputBuffer(videoDec, bufferInfo->index);
    }
} else {
    ret = OH_VideoDecoder_FreeOutputBuffer(videoDec, bufferInfo->index);
}

if (ret != AV_ERR_OK) {
    printf("render/free output buffer failed, ret: %d", ret);
}
```

**Buffer模式 - 保存YUV数据**:
```cpp
std::shared_ptr<CodecBufferInfo> bufferInfo = outQueue.Dequeue();
std::shared_lock<std::shared_mutex> lock(codecMutex);

if (bufferInfo == nullptr || !bufferInfo->isValid) {
    printf("get output buffer failed or buffer invalid");
    return;
}

uint8_t *addr = OH_AVBuffer_GetAddr(bufferInfo->buffer);
if (addr == nullptr) {
    printf("get buffer address failed");
    return;
}

// 获取解码后信息
OH_AVCodecBufferAttr info;
OH_AVErrCode getBufferRet = OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &info);
if (getBufferRet != AV_ERR_OK) {
    printf("get buffer attr failed");
    return;
}

// 写入YUV文件
if (outputFile != nullptr && outputFile->is_open()) {
    outputFile->write(reinterpret_cast<char*>(addr), info.size);
}

// 释放输出buffer
OH_AVErrCode ret = OH_VideoDecoder_FreeOutputBuffer(videoDec, bufferInfo->index);
if (ret != AV_ERR_OK) {
    printf("free output buffer failed, ret: %d", ret);
}
```

### 步骤14: (可选)刷新解码器

```cpp
std::unique_lock<std::shared_mutex> lock(codecMutex);

OH_AVErrCode flushRet = OH_VideoDecoder_Flush(videoDec);
if (flushRet != AV_ERR_OK) {
    printf("flush failed, ret: %d", flushRet);
    return;
}

inQueue.Flush();
outQueue.Flush();

// 重新开始解码
OH_AVErrCode startRet = OH_VideoDecoder_Start(videoDec);
if (startRet != AV_ERR_OK) {
    printf("restart failed, ret: %d", startRet);
    return;
}

// 重传PPS/SPS
std::shared_ptr<CodecBufferInfo> bufferInfo = inQueue.Dequeue();
if (bufferInfo == nullptr || !bufferInfo->isValid) {
    printf("get input buffer failed");
    return;
}

uint8_t *addr = OH_AVBuffer_GetAddr(bufferInfo->buffer);
memcpy(addr, xpsData, xpsSize);

OH_AVCodecBufferAttr info;
info.flags = AVCODEC_BUFFER_FLAG_CODEC_DATA;
OH_AVBuffer_SetBufferAttr(bufferInfo->buffer, &info);

OH_VideoDecoder_PushInputBuffer(videoDec, bufferInfo->index);
```

### 步骤15: (可选)重置解码器

```cpp
std::unique_lock<std::shared_mutex> lock(codecMutex);

OH_AVErrCode resetRet = OH_VideoDecoder_Reset(videoDec);
if (resetRet != AV_ERR_OK) {
    printf("reset failed, ret: %d", resetRet);
    return;
}

inQueue.Flush();
outQueue.Flush();

// 重新配置解码器参数
auto format = std::shared_ptr<OH_AVFormat>(OH_AVFormat_Create(), OH_AVFormat_Destroy);
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_WIDTH, width);
OH_AVFormat_SetIntValue(format.get(), OH_MD_KEY_HEIGHT, height);

OH_AVErrCode configRet = OH_VideoDecoder_Configure(videoDec, format.get());
if (configRet != AV_ERR_OK) {
    printf("reconfigure failed");
    return;
}

// Surface模式重新设置surface
OH_VideoDecoder_SetSurface(videoDec, nativeWindow);

OH_VideoDecoder_Prepare(videoDec);
```

### 步骤16: (可选)停止解码器

```cpp
std::unique_lock<std::shared_mutex> lock(codecMutex);

OH_AVErrCode ret = OH_VideoDecoder_Stop(videoDec);
if (ret != AV_ERR_OK) {
    printf("stop failed, ret: %d", ret);
    return;
}

inQueue.Flush();
outQueue.Flush();
```

### 步骤17: 销毁解码器实例

```cpp
std::unique_lock<std::shared_mutex> lock(codecMutex);

// 释放NativeWindow实例(Surface模式)
if (nativeWindow != nullptr) {
    OH_NativeWindow_DestroyNativeWindow(nativeWindow);
    nativeWindow = nullptr;
}

// 销毁解码器实例
if (videoDec != nullptr) {
    OH_AVErrCode ret = OH_VideoDecoder_Destroy(videoDec);
    if (ret != AV_ERR_OK) {
        printf("destroy failed, ret: %d", ret);
    }
    videoDec = nullptr;
}

inQueue.Flush();
outQueue.Flush();
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| AV_ERR_OK | 操作成功 | 无需处理 |
| AV_ERR_NO_MEMORY | 内存不足 | 检查系统内存,释放不必要的资源 |
| AV_ERR_OPERATE_NOT_PERMIT | 操作不允许 | 检查解码器当前状态,确保状态机转换正确 |
| AV_ERR_INVALID_VAL | 参数无效 | 检查传入参数是否符合要求 |
| AV_ERR_UNKNOWN | 未知错误 | 查看日志信息,进行针对性处理 |
| DRM_ERR_OK | DRM操作成功 | 无需处理 |
| DRM_ERR_UNKNOWN | DRM未知错误 | 检查DRM许可证申请流程 |

## 编译和修复问题

### 依赖声明
```cmake
target_link_libraries(sample PUBLIC libnative_media_codecbase.so)
target_link_libraries(sample PUBLIC libnative_media_core.so)
target_link_libraries(sample PUBLIC libnative_media_vdec.so)
target_link_libraries(sample PUBLIC libnative_window.so)        # Surface模式
target_link_libraries(sample PUBLIC libnative_drm.so)           # DRM解密
target_link_libraries(sample PUBLIC libnative_media_avcencinfo.so) # CencInfo配置
```

### 环境要求
- HarmonyOS API版本: 12+
- C++标准: C++17
- 开发环境: DevEco Studio

### 常见编译问题

**问题1: 找不到native_avcodec_videodecoder.h**
```
fatal error: multimedia/player_framework/native_avcodec_videodecoder.h: No such file or directory
```
**解决方法**: 检查HarmonyOS SDK是否正确安装,确保API版本>=12

**问题2: 链接libnative_media_vdec.so失败**
```
undefined reference to 'OH_VideoDecoder_CreateByMime'
```
**解决方法**: 在CMakeLists.txt中添加动态库链接声明

**问题3: OH_AVBuffer_GetAddr返回nullptr(Surface模式)**
```
Surface模式下无法获取图像虚拟地址
```
**解决方法**: Surface模式内部走HEBC压缩,推荐使用Buffer模式获取YUV数据

**问题4: 多路解码器绑定同一NativeWindow画面卡住**
```
2号解码器Running状态时,1号解码器Destroy导致画面卡住
```
**解决方法**: 
1. 等1号解码器完全释放后,再启动2号解码器
2. 使用临时surface,等1号释放后再绑定surface1

## 常见问题与解决方法

### Q1: 如何选择Surface模式或Buffer模式?
**原因**: 两种模式适用于不同场景
**解决方法**:
- **Surface模式**: 适用于视频播放、实时预览等需要渲染到屏幕的场景
- **Buffer模式**: 适用于视频编辑、YUV数据保存等需要处理原始数据的场景

### Q2: 如何获取视频的宽高跨距?
**原因**: Buffer模式需要正确的跨距信息来处理YUV数据
**解决方法**:
- Buffer模式通过OH_AVCodecOnStreamChanged回调或OH_VideoDecoder_GetOutputDescription获取
- Surface模式内部走HEBC压缩,无法获取跨距值

### Q3: Flush后如何继续解码?
**原因**: Flush会清除解码器缓存的输入输出数据及PPS/SPS
**解决方法**:
- Flush后必须重新传入PPS/SPS参数集
- 调用OH_VideoDecoder_Start重新开始解码
- 从IDR帧开始送入码流

### Q4: 如何实现音画同步?
**原因**: 简单的RenderOutputBuffer无法控制显示时间
**解决方法**:
- 推荐使用OH_VideoDecoder_RenderOutputBufferAtTime接口
- 通过renderTimestamp参数控制显示时间点
- 结合音频播放时间戳实现同步

### Q5: 如何处理DRM加密视频?
**原因**: DRM加密视频需要解密配置
**解决方法**:
- 获取DRM信息后创建MediaKeySystem和MediaKeySession
- 根据保护级别选择安全/非安全视频通路
- 调用OH_VideoDecoder_SetDecryptionConfig配置解密
- 安全视频通路需要创建安全解码器(codec name拼接.secure)

### Q6: 回调函数中如何处理多线程同步?
**原因**: 异步模式下回调函数在多线程环境执行
**解决方法**:
- 使用std::mutex保护数据队列操作
- CodecBufferQueue类已实现线程安全的队列操作
- Flush/Stop/Reset/Destroy操作需要加锁

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "decoderInstance": "OH_AVCodec*",
  "inputFormat": {
    "width": "320",
    "height": "240",
    "pixelFormat": "AV_PIXEL_FORMAT_NV12"
  },
  "outputMode": "Surface/Buffer",
  "frameCount": "0",
  "drmEnabled": "true/false",
  "apiUsed": [
    "OH_VideoDecoder_CreateByMime",
    "OH_VideoDecoder_RegisterCallback",
    "OH_VideoDecoder_Configure",
    "OH_VideoDecoder_SetSurface",
    "OH_VideoDecoder_Prepare",
    "OH_VideoDecoder_Start",
    "OH_VideoDecoder_PushInputBuffer",
    "OH_VideoDecoder_RenderOutputBuffer",
    "OH_VideoDecoder_FreeOutputBuffer",
    "OH_VideoDecoder_Destroy"
  ]
}
```

## 参考文档

- [视频解码开发指南](references/video-decoding-guide.md)
- [视频解码同步模式](references/synchronous-video-decoding.md)
- [OH_VideoDecoder API参考](references/capi-native-avcodec-videodecoder-h.md)
- [OH_AVCodecCallback API参考](references/capi-native-avcodec-base-h.md)
- [OH_AVBuffer API参考](references/capi-native-avbuffer-h.md)
- [OH_AVFormat API参考](references/capi-native-avformat-h.md)
- [媒体数据键值对](references/capi-codecbase.md)
- [OH_AVCodecBufferFlags](references/capi-native-avbuffer-info-h.md)
- [音视频解封装](references/audio-video-demuxer.md)
- [获取支持的编解码能力](references/obtain-supported-codecs.md)
- [视频解码格式支持](references/avcodec-support-formats.md)
- [创建视频解码器和NativeWindow初始化并行](references/parallel-decoding-nativewindow.md)

## 完整示例代码

- [Surface模式完整示例(C++)](assets/video_decoder_surface.cpp)
- [Buffer模式完整示例(C++)](assets/video_decoder_buffer.cpp)
- [基础数据结构定义](assets/codec_buffer_queue.h)
- [DRM解密配置示例](assets/drm_decryption_config.cpp)
- [CMake配置示例](assets/CMakeLists.txt)
