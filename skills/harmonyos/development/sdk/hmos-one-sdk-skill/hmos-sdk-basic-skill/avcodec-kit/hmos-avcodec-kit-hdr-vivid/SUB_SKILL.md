---
name: hmos-avcodec-kit-hdr-vivid
description: 实现HDR Vivid标准视频录制、播放和HDR Vivid转SDR色彩空间转换，覆盖HEVC编解码、MP4封装解封装、Surface与Buffer输出模式及HDR元数据获取，录制仅Surface模式且Profile必须MAIN10，HDR2SDR仅硬件解码器Surface模式且输出限BT709_LIMIT，适用于高质量视频录制、HDR视频播放处理及视频分享编辑场景的色彩空间转换
---

# HDR Vivid视频编解码技能

## 功能描述

本技能实现HarmonyOS平台HDR Vivid标准视频的完整处理链路，通过调用AVCodec Kit的Native API接口，覆盖录制、播放和色彩空间转换三大子功能：

**子功能一：HDR Vivid视频播放**：从视频文件中解封装并解析HDR Vivid类型与元数据，创建H.265解码器解码HDR Vivid码流。支持Surface模式（直接渲染）和Buffer模式（获取static/dynamic元数据）两种输出方式。

**子功能二：HDR Vivid视频录制**：创建H.265编码器配置MAIN10 Profile，通过Surface模式接收相机采集的HDR Vivid内容进行编码，再调用Muxer封装成符合HDR Vivid标准的MP4文件。

**子功能三：HDR Vivid转SDR**：通过配置OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE参数，使硬件解码器在解码HDR Vivid码流时自动完成到SDR（BT709_LIMIT）的色彩空间转换，用于视频分享和编辑场景。

## 使用场景

### 触发词

- "HDR Vivid视频播放"
- "HDR视频解码"
- "HDR元数据获取"
- "HDR Vivid录制"
- "HDR视频录制"
- "HDR Vivid编码封装"
- "HDR Vivid转SDR"
- "HDR视频转SDR视频"
- "视频色彩空间转换HDR2SDR"

### 能做

- 解析视频文件，判断是否为HDR Vivid视频并提取元数据
- 创建H.265解码器，解码HDR Vivid视频流（Surface/Buffer两种模式）
- 在Buffer模式下获取HDR static和dynamic元数据
- 创建H.265编码器，配置HDR Vivid编码参数（MAIN10、BT2020、PQ/HLG）
- 从编码器获取Surface并设置给相机，编码生成HDR Vivid码流
- 创建封装器，将HDR Vivid码流封装成MP4文件并设置HDR Vivid标记
- 将HDR Vivid视频解码并转换为SDR格式输出（BT709_LIMIT）
- 查询硬件解码器能力，按名称创建硬件解码器实例

### 绝不做

- 不处理非HDR Vivid视频（应提示用户使用普通视频播放技能）
- 不支持非H.265/HEVC编码的HDR视频
- 不在Surface模式下获取元数据（元数据仅在Buffer模式可获取）
- 不支持录制场景的Buffer模式编码（录制仅支持Surface模式）
- 不支持录制场景Profile非MAIN10的HDR Vivid编码
- 不使用软件解码器进行HDR Vivid转SDR（仅硬件解码器支持）
- 不支持HDR2SDR的Buffer模式（仅Surface模式支持色彩空间转换）
- 不支持HDR2SDR解码过程中码流分辨率动态变化
- 不配置除OH_COLORSPACE_BT709_LIMIT外的其他HDR2SDR输出色彩空间

### 补充

- 播放场景需预置HDR Vivid视频文件（H.265编码）
- Surface模式适合直接播放场景，Buffer模式适合视频处理场景
- 录制场景Color信息可从编码器输出描述中获取，封装器也可从码流自动解析
- PQ和HLG传输特性可根据实际需求选择
- HDR2SDR需API 12及以上（OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE）
- HDR2SDR的Configure后、Start前必须调用Prepare接口
- HDR2SDR调用Reset后需重新执行Configure、Prepare、SetSurface

## 调用规范和规则

### 输入约束

- 视频编码：播放和录制场景必须为HEVC（H.265）
- 文件格式：MP4、MKV等支持HDR Vivid的视频容器
- 文件路径：播放场景文件必须预置且路径可访问；录制场景输出路径必须合法且可写入
- 录制Profile：必须为HEVC_PROFILE_MAIN_10
- 录制颜色空间：原色BT2020、传输特性PQ或HLG、矩阵系数BT2020_CL
- HDR2SDR输入：仅支持HDR Vivid格式HEVC码流，分辨率固定不变
- HDR2SDR输出色彩空间：仅支持OH_COLORSPACE_BT709_LIMIT
- HDR2SDR解码器：必须为硬件解码器（HARDWARE类别）

### 执行约束

- 解码器/编码器创建必须在配置前完成
- 回调函数注册必须在Prepare前完成
- 录制场景Surface获取必须在Configure后Prepare前完成
- 封装器Start必须在AddTrack后WriteSampleBuffer前完成
- HDR2SDR调用顺序：Configure -> Prepare -> SetSurface -> Start（严格顺序）
- HDR2SDR回调注册必须在Prepare前完成
- Buffer队列大小：建议配置合理的输入输出队列避免阻塞
- 内存管理：及时释放OH_AVFormat、OH_AVBuffer和OH_NativeBuffer资源

### 内容约束

- 禁止使用已废弃的API（如OH_VideoDecoder_SetCallback）
- 禁止在解码过程中重复销毁解码器实例
- 禁止访问已失效的buffer索引
- 禁止使用录制场景的Buffer模式进行HDR Vivid编码
- 禁止使用OH_VideoDecoder_CreateByMime创建HDR2SDR软件解码器
- 禁止配置HDR2SDR的Buffer模式参数
- 禁止在HDR2SDR解码过程中更改分辨率相关参数
- 禁止在封装器未启动时写入数据

### 降级约束

- 视频文件不存在：提示用户检查文件路径
- 非HDR Vivid视频：提示用户使用普通视频播放技能
- 编码器创建失败：提示检查MIME类型和系统支持
- 配置失败：提示检查参数合法性（Profile、分辨率、颜色参数等）
- 硬件解码器不可用：提示设备不支持HDR2SDR，建议使用普通解码流程
- 非HDR Vivid输入触发AV_ERR_VIDEO_UNSUPPORTED_COLOR_SPACE_CONVERSION：引导用户使用标准视频解码
- 码流分辨率变化触发AV_ERR_UNSUPPORT：提示重新初始化解码器
- 元数据获取失败：降级为普通解码流程

## 调用流程和步骤

### 子功能一：HDR Vivid视频播放（解析+解码+元数据）

#### 步骤1：创建文件解析器并查询HDR类型

通过OH_AVSource创建资源实例，遍历轨道查询OH_MD_KEY_VIDEO_IS_HDR_VIVID标志判断是否为HDR Vivid视频。

```cpp
#include <fcntl.h>
#include <sys/stat.h>
#include <multimedia/player_framework/native_avsource.h>
#include <multimedia/player_framework/native_avformat.h>

std::string filePath = "test.mp4";
int fd = open(filePath.c_str(), O_RDONLY);
struct stat fileStatus {};
size_t fileSize = 0;
if (stat(filePath.c_str(), &fileStatus) == 0) {
    fileSize = static_cast<size_t>(fileStatus.st_size);
}
OH_AVSource *source = OH_AVSource_CreateWithFD(fd, 0, fileSize);

OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
int32_t trackCount = 0;
OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount);
OH_AVFormat_Destroy(sourceFormat);

uint32_t videoTrackIndex = 0;
bool isHDRVivid = false;
for (uint32_t index = 0; index < static_cast<uint32_t>(trackCount); index++) {
    OH_AVFormat *format = OH_AVSource_GetTrackFormat(source, index);
    int32_t trackType = 0;
    OH_AVFormat_GetIntValue(format, OH_MD_KEY_TRACK_TYPE, &trackType);
    if (trackType == OH_MediaType::MEDIA_TYPE_VID) {
        videoTrackIndex = index;
        int32_t hdrVividFlag = 0;
        if (OH_AVFormat_GetIntValue(format, OH_MD_KEY_VIDEO_IS_HDR_VIVID, &hdrVividFlag)
            && hdrVividFlag != 0) {
            isHDRVivid = true;
        }
    }
    OH_AVFormat_Destroy(format);
}
```

#### 步骤2：创建解封装器和解码器

```cpp
#include <multimedia/player_framework/native_avdemuxer.h>
#include <multimedia/player_framework/native_avcodec_videodecoder.h>

OH_AVDemuxer *demuxer = OH_AVDemuxer_CreateWithSource(source);
OH_AVCodec *videoDec = OH_VideoDecoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
```

#### 步骤3：注册异步回调并配置解码器

定义CodecBufferInfo结构和CodecBufferQueue队列管理输入输出buffer，注册OnError、OnStreamChanged、OnNeedInputBuffer、OnNewOutputBuffer四个回调。

```cpp
OH_AVCodecCallback callback = {
    .onError = OnError,
    .onStreamChanged = OnStreamChanged,
    .onNeedInputBuffer = OnNeedInputBuffer,
    .onNewOutputBuffer = OnNewOutputBuffer
};
OH_VideoDecoder_RegisterCallback(videoDec, callback, nullptr);

// Surface模式：设置Surface输出
OHNativeWindow *window = /* 从XComponent获取 */;
OH_VideoDecoder_SetSurface(videoDec, window);
// Buffer模式：无需调用SetSurface

OH_AVFormat *format = OH_AVSource_GetTrackFormat(source, videoTrackIndex);
OH_VideoDecoder_Configure(videoDec, format);
OH_AVFormat_Destroy(format);
OH_VideoDecoder_Prepare(videoDec);
OH_VideoDecoder_Start(videoDec);
```

#### 步骤4：循环解封装解码并获取元数据（Buffer模式）

```cpp
bool videoIsEnd = false;
while (!videoIsEnd) {
    auto bufferInfo = inQueue.Dequeue(1000);
    if (bufferInfo == nullptr || !bufferInfo->isValid) { break; }
    std::shared_lock<std::shared_mutex> lock(codecMutex);
    if (OH_AVDemuxer_ReadSampleBuffer(demuxer, videoTrackIndex, bufferInfo->buffer) == AV_ERR_OK) {
        OH_AVCodecBufferAttr info;
        OH_AVBuffer_GetBufferAttr(bufferInfo->buffer, &info);
        if (info.flags == OH_AVCodecBufferFlags::AVCODEC_BUFFER_FLAGS_EOS) { videoIsEnd = true; }
        OH_VideoDecoder_PushInputBuffer(videoDec, bufferInfo->index);
    }
    // Buffer模式获取元数据
    auto outInfo = outQueue.Dequeue(100);
    if (outInfo != nullptr && outInfo->isValid) {
        OH_NativeBuffer *nativeBuffer = OH_AVBuffer_GetNativeBuffer(outInfo->buffer);
        if (nativeBuffer != nullptr) {
            int32_t size = 0; uint8_t *metadata = nullptr;
            OH_NativeBuffer_GetMetadataValue(nativeBuffer, OH_HDR_STATIC_METADATA, &size, &metadata);
            OH_NativeBuffer_GetMetadataValue(nativeBuffer, OH_HDR_DYNAMIC_METADATA, &size, &metadata);
            OH_NativeBuffer_Unreference(nativeBuffer);
        }
        OH_VideoDecoder_FreeOutputBuffer(videoDec, outInfo->index);
    }
}
```

#### 步骤5：清理资源

依次停止并销毁解码器、解封装器、source，关闭文件描述符，清空输入输出队列。

```cpp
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
```

### 子功能二：HDR Vivid视频录制（编码+封装）

#### 步骤1：创建编码器并配置HDR Vivid参数

```cpp
#include <multimedia/player_framework/native_avcodec_videoencoder.h>
#include <multimedia/player_framework/native_avformat.h>

OH_AVCodec *videoEnc = OH_VideoEncoder_CreateByMime(OH_AVCODEC_MIMETYPE_VIDEO_HEVC);

OH_AVFormat *format = OH_AVFormat_Create();
OH_AVFormat_SetIntValue(format, OH_MD_KEY_PROFILE, static_cast<int32_t>(HEVC_PROFILE_MAIN_10));
OH_AVFormat_SetIntValue(format, OH_MD_KEY_COLOR_PRIMARIES,
    static_cast<int32_t>(OH_ColorPrimary::COLOR_PRIMARY_BT2020));
OH_AVFormat_SetIntValue(format, OH_MD_KEY_TRANSFER_CHARACTERISTICS,
    static_cast<int32_t>(OH_TransferCharacteristic::TRANSFER_CHARACTERISTIC_PQ));
OH_AVFormat_SetIntValue(format, OH_MD_KEY_MATRIX_COEFFICIENTS,
    static_cast<int32_t>(OH_MatrixCoefficient::MATRIX_COEFFICIENT_BT2020_CL));
OH_AVFormat_SetIntValue(format, OH_MD_KEY_I_FRAME_INTERVAL, 100);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_RANGE_FLAG, 1);
OH_VideoEncoder_Configure(videoEnc, format);
OH_AVFormat_Destroy(format);
```

#### 步骤2：注册回调、获取Surface并启动编码器

注册OH_AVCodecCallback，通过OH_VideoEncoder_GetSurface获取OHNativeWindow并设置给相机，随后Prepare和Start。

```cpp
OH_AVCodecCallback callback;
callback.onNewOutputBuffer = OnNewOutputBuffer;  // 编码完成帧送入输出队列
callback.onError = OnError;
callback.onStreamChanged = OnStreamChanged;
OH_VideoEncoder_RegisterCallback(videoEnc, callback, nullptr);

OHNativeWindow *window = nullptr;
OH_VideoEncoder_GetSurface(videoEnc, &window);  // Configure后Prepare前调用
OH_VideoEncoder_Prepare(videoEnc);
OH_VideoEncoder_Start(videoEnc);
```

#### 步骤3：创建封装器并添加HDR Vivid视频轨

```cpp
#include <multimedia/player_framework/native_avmuxer.h>
#include <fcntl.h>

int32_t fd = open("test.mp4", O_CREAT | O_RDWR | O_TRUNC, S_IRUSR | S_IWUSR);
OH_AVMuxer *muxer = OH_AVMuxer_Create(fd, AV_OUTPUT_FORMAT_MPEG_4);

int32_t videoTrackId = -1;
OH_AVFormat *formatVideo = OH_AVFormat_Create();
OH_AVFormat_SetStringValue(formatVideo, OH_MD_KEY_CODEC_MIME, OH_AVCODEC_MIMETYPE_VIDEO_HEVC);
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_WIDTH, 1280);
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_HEIGHT, 720);
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_VIDEO_IS_HDR_VIVID, 1);  // HDR Vivid必填
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_RANGE_FLAG, 1);
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_COLOR_PRIMARIES,
    static_cast<int32_t>(OH_ColorPrimary::COLOR_PRIMARY_BT2020));
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_TRANSFER_CHARACTERISTICS,
    static_cast<int32_t>(OH_TransferCharacteristic::TRANSFER_CHARACTERISTIC_PQ));
OH_AVFormat_SetIntValue(formatVideo, OH_MD_KEY_MATRIX_COEFFICIENTS,
    static_cast<int32_t>(OH_MatrixCoefficient::MATRIX_COEFFICIENT_BT2020_CL));
OH_AVMuxer_AddTrack(muxer, &videoTrackId, formatVideo);
OH_AVFormat_Destroy(formatVideo);
OH_AVMuxer_Start(muxer);
```

#### 步骤4：写入封装数据并释放资源

从输出队列取出编码帧，调用OH_AVMuxer_WriteSampleBuffer写入封装器，再调用OH_VideoEncoder_FreeOutputBuffer释放。录制结束后依次Stop和Destroy封装器与编码器，关闭fd。

```cpp
std::unique_lock<std::mutex> lock(outputMutex_);
while (outputBufferInfoQueue_.empty()) { outputCond_.wait(lock); }
CodecBufferInfo bufferInfo = outputBufferInfoQueue_.front();
outputBufferInfoQueue_.pop();
OH_AVMuxer_WriteSampleBuffer(muxer, videoTrackId, bufferInfo.buffer);
OH_VideoEncoder_FreeOutputBuffer(videoEnc, bufferInfo.bufferIndex);

// 录制结束清理
OH_VideoEncoder_Stop(videoEnc);
OH_AVMuxer_Stop(muxer);
OH_AVMuxer_Destroy(muxer);
OH_VideoEncoder_Destroy(videoEnc);
close(fd);
```

### 子功能三：HDR Vivid转SDR（色彩空间转换解码）

#### 步骤1：查询硬件解码器能力并创建实例

```cpp
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_videodecoder.h>

OH_AVCapability *capability = OH_AVCodec_GetCapabilityByCategory(
    OH_AVCODEC_MIMETYPE_VIDEO_HEVC, false, HARDWARE);  // 必须硬件类别
const char *decoderName = OH_AVCapability_GetName(capability);
OH_AVCodec *videoDec = OH_VideoDecoder_CreateByName(decoderName);  // 必须用CreateByName
```

#### 步骤2：注册回调并配置色彩空间转换

注册OnError等回调，重点关注AV_ERR_VIDEO_UNSUPPORTED_COLOR_SPACE_CONVERSION和AV_ERR_UNSUPPORT错误码。配置解码器时设置OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE为OH_COLORSPACE_BT709_LIMIT。

```cpp
OH_AVCodecCallback callback = {
    .onError = OnError,
    .onStreamChanged = OnStreamChanged,
    .onNeedInputBuffer = OnNeedInputBuffer,
    .onNewOutputBuffer = OnNewOutputBuffer
};
OH_VideoDecoder_RegisterCallback(videoDec, callback, userData);

OH_AVFormat *format = OH_AVFormat_Create();
OH_AVFormat_SetIntValue(format, OH_MD_KEY_WIDTH, 1920);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_HEIGHT, 1080);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_PIXEL_FORMAT, AV_PIXEL_FORMAT_NV12);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE,
    OH_COLORSPACE_BT709_LIMIT);  // 关键：指定输出为SDR
OH_VideoDecoder_Configure(videoDec, format);
OH_AVFormat_Destroy(format);
```

#### 步骤3：Prepare、SetSurface、Start并处理数据

严格按Configure -> Prepare -> SetSurface -> Start顺序调用。Prepare失败返回AV_ERR_OPERATE_NOT_PERMIT表示Buffer模式不支持。输出buffer已转换为SDR，在OnNewOutputBuffer中调用OH_VideoDecoder_RenderOutputBuffer渲染。

```cpp
OH_VideoDecoder_Prepare(videoDec);   // Configure后Start前必须调用
OH_VideoDecoder_SetSurface(videoDec, window);  // Surface模式必须
OH_VideoDecoder_Start(videoDec);

// OnNewOutputBuffer回调中：
// OH_VideoDecoder_RenderOutputBuffer(codec, index);  // 渲染SDR输出
```

#### 步骤4：Reset场景处理

调用OH_VideoDecoder_Reset后解码器回到初始状态，必须重新执行Configure（含色彩空间参数）、Prepare、SetSurface、Start，顺序不可改变。

```cpp
OH_VideoDecoder_Reset(videoDec);
// Reset后必须重新执行以下步骤：
OH_AVFormat *format = OH_AVFormat_Create();
OH_AVFormat_SetIntValue(format, OH_MD_KEY_WIDTH, width);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_HEIGHT, height);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_PIXEL_FORMAT, AV_PIXEL_FORMAT_NV12);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE,
    OH_COLORSPACE_BT709_LIMIT);
OH_VideoDecoder_Configure(videoDec, format);
OH_AVFormat_Destroy(format);
OH_VideoDecoder_Prepare(videoDec);
OH_VideoDecoder_SetSurface(videoDec, window);
OH_VideoDecoder_Start(videoDec);
```

#### 步骤5：停止和销毁解码器

```cpp
OH_VideoDecoder_Stop(videoDec);
OH_VideoDecoder_Destroy(videoDec);
videoDec = nullptr;
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| AV_ERR_OK | 操作成功 | 继续下一步流程 |
| AV_ERR_NO_MEMORY | 内存不足或编解码器实例异常 | 检查内存资源，确保实例有效 |
| AV_ERR_INVALID_VAL | 参数无效或指针为空 | 检查参数合法性（分辨率、Profile等），确保指针非空 |
| AV_ERR_OPERATE_NOT_PERMIT | 操作顺序错误 | 检查调用顺序（Configure->Prepare->Start）；HDR2SDR确认使用Surface模式 |
| AV_ERR_INVALID_STATE | 编解码器状态不支持当前操作 | 检查当前状态，确保在正确状态下调用接口 |
| AV_ERR_UNSUPPORT | 不支持的格式/参数或分辨率变化 | 检查MIME类型、封装格式；HDR2SDR确保码流分辨率不变 |
| AV_ERR_UNKNOWN | 未知错误 | 查看系统日志，排查具体原因 |
| AV_ERR_DRM_DECRYPT_FAILED | DRM解密失败 | 检查DRM配置和密钥 |
| AV_ERR_VIDEO_UNSUPPORTED_COLOR_SPACE_CONVERSION | 视频不支持色彩空间转换 | 检查输入是否为HDR Vivid视频，确认设备支持该功能 |

## 编译和修复问题

### 依赖声明

**播放场景CMake配置（解析+解码）**：
```cmake
target_link_libraries(sample PUBLIC libnative_media_codecbase.so)
target_link_libraries(sample PUBLIC libnative_media_avdemuxer.so)
target_link_libraries(sample PUBLIC libnative_media_avsource.so)
target_link_libraries(sample PUBLIC libnative_media_core.so)
target_link_libraries(sample PUBLIC libnative_media_vdec.so)
```

**录制场景CMake配置（编码+封装）**：
```cmake
target_link_libraries(sample PUBLIC libnative_media_codecbase.so)
target_link_libraries(sample PUBLIC libnative_media_avsource.so)
target_link_libraries(sample PUBLIC libnative_media_core.so)
target_link_libraries(sample PUBLIC libnative_media_venc.so)
target_link_libraries(sample PUBLIC libnative_media_avmuxer.so)
```

**HDR2SDR和元数据获取额外依赖**：
```cmake
# HDR2SDR场景
target_link_libraries(sample PUBLIC libnative_media_avsource.so)
target_link_libraries(sample PUBLIC libnative_media_vdec.so)
target_link_libraries(sample PUBLIC libnative_media_core.so)
# Buffer模式获取元数据
target_link_libraries(sample PUBLIC libnative_buffer.so)
```

### 环境要求

- HarmonyOS API版本：播放场景OH_AVSource需API 10及以上，OH_VideoDecoder需API 9及以上；录制场景编码器API 9及以上，封装器API 10及以上；HDR2SDR的OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE需API 12及以上
- C++标准：C++17及以上
- 编译工具：CMake 3.10及以上
- 系统能力：SystemCapability.Multimedia.Media.VideoDecoder、VideoEncoder、Muxer、Spliter
- 设备要求：HDR2SDR需支持HDR Vivid解码的硬件解码器

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: multimedia/player_framework/native_avsource.h: No such file or directory
```
解决方法：确保HarmonyOS Native SDK正确安装，在CMakeLists.txt中正确配置include路径。

**问题2：动态库链接失败**
```
undefined reference to 'OH_AVSource_CreateWithFD'
undefined reference to 'OH_VideoDecoder_CreateByName'
```
解决方法：检查CMake配置，确保链接了libnative_media_avsource.so、libnative_media_vdec.so等对应动态库。

**问题3：API版本不兼容**
```
error: 'OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE' was not declared in this scope
error: 'OH_VideoDecoder_RegisterCallback' was not declared in this scope
```
解决方法：HDR2SDR需使用API 12及以上版本并更新SDK；RegisterCallback需API 11，低版本使用SetCallback替代。

**问题4：颜色参数枚举未定义**
```
'HEVC_PROFILE_MAIN_10' was not declared in this scope
```
解决方法：确保包含native_avcodec_base.h头文件，枚举定义在此文件中。

## 常见问题与解决方法

### Q1：如何判断视频是否为HDR Vivid？

使用OH_AVSource_GetTrackFormat获取轨道格式，通过OH_AVFormat_GetIntValue查询OH_MD_KEY_VIDEO_IS_HDR_VIVID参数，非零值表示HDR Vivid视频。非HDR Vivid视频应引导用户使用普通视频播放技能。

### Q2：播放场景Surface模式和Buffer模式如何选择？

Surface模式解码输出直接渲染到屏幕，性能更好，适合直接播放场景。Buffer模式可获取解码后的帧数据和HDR元数据（static/dynamic），适合视频处理场景。根据应用需求选择，注意元数据仅在Buffer模式可获取。

### Q3：录制场景为何必须使用MAIN10 Profile？

HDR Vivid标准要求10bit位深，HEVC_PROFILE_MAIN_10是支持10bit的Profile。非MAIN10 Profile（如HEVC_PROFILE_MAIN）仅支持8bit，无法承载HDR Vivid的动态范围信息，配置会被拒绝。

### Q4：录制场景Color信息如何传递给封装器？

两种方式：一是通过OH_VideoEncoder_GetOutputDescription从编码器输出描述中获取Color信息再设置给封装器；二是可不设置Color信息，封装器可从编码码流xps自动解析。

### Q5：HDR2SDR为何必须用硬件解码器？

色彩空间转换功能依赖硬件解码器的专用处理单元，软件解码器不支持。必须通过OH_AVCodec_GetCapabilityByCategory获取HARDWARE类别解码器，用OH_AVCapability_GetName获取名称，再用OH_VideoDecoder_CreateByName创建（不可用CreateByMime）。

### Q6：HDR2SDR调用顺序为何必须严格？

色彩空间转换需要硬件编解码器在Prepare阶段完成内部资源初始化和色彩转换管线配置。Configure -> Prepare -> SetSurface -> Start的顺序不可改变，否则会返回AV_ERR_OPERATE_NOT_PERMIT或AV_ERR_INVALID_STATE。Reset后必须重新执行完整流程。

### Q7：HDR2SDR收到AV_ERR_UNSUPPORT错误怎么办？

该错误通常因码流分辨率发生变化导致，HDR Vivid转SDR不支持解码过程中分辨率动态变化。需确保输入码流分辨率固定不变；若遇分辨率变化，需Reset解码器并重新Configure。

### Q8：解码过程中出现内存泄漏？

确保每次使用OH_AVFormat后调用OH_AVFormat_Destroy释放；使用完OH_NativeBuffer后调用OH_NativeBuffer_Unreference释放；使用完输出buffer后调用OH_VideoDecoder_FreeOutputBuffer释放。Flush、Stop、Reset、Destroy操作后之前回调的buffer信息设置为无效。

### Q9：封装器添加视频轨失败如何排查？

检查必填参数是否齐全：OH_MD_KEY_CODEC_MIME必须为OH_AVCODEC_MIMETYPE_VIDEO_HEVC，OH_MD_KEY_WIDTH和OH_MD_KEY_HEIGHT必须设置。HDR Vivid封装时OH_MD_KEY_VIDEO_IS_HDR_VIVID必须设置为1。Color信息可不设置，封装器会从码流xps自动解析，也可通过OH_VideoEncoder_GetOutputDescription从编码器获取后设置。

### Q10：如何查询设备是否支持HDR2SDR色彩空间转换？

通过OH_AVCapability_IsFeatureSupported查询是否支持VIDEO_DECODER_COLOR_SPACE_CONVERSION特性。如果不支持，建议使用普通视频解码流程，不配置OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE参数。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "subFunction": "playback | recording | hdr2sdr",
  "videoFile": "test.mp4",
  "isHDRVivid": true,
  "videoTrackIndex": 0,
  "outputMode": "surface | buffer",
  "frameCount": 150,
  "metadataType": ["static", "dynamic"],
  "codec": "HEVC",
  "profile": "MAIN10",
  "colorInfo": { "primaries": "BT2020", "transfer": "PQ", "matrix": "BT2020_CL" },
  "hdr2sdr": { "decoderType": "hardware", "outputColorspace": "OH_COLORSPACE_BT709_LIMIT", "mode": "surface" },
  "apiUsed": [
    "OH_AVSource_CreateWithFD", "OH_AVDemuxer_CreateWithSource",
    "OH_VideoDecoder_CreateByMime", "OH_VideoEncoder_CreateByMime",
    "OH_AVMuxer_Create", "OH_NativeBuffer_GetMetadataValue",
    "OH_AVCodec_GetCapabilityByCategory"
  ]
}
```

## 参考文档

- [HDR Vivid视频播放开发指南](references/hdr-vivid-video-player-guide.md)
- [HDR Vivid视频录制开发指南](references/hdr-vivid-video-recorder.md)
- [视频解码支持HDRVivid2SDR开发指南](references/hdrvivid2sdr.md)
- [视频解码器API参考](references/capi-videodecoder.md)
- [视频编码器API参考](references/capi-native-avcodec-videoencoder-h.md)
- [视频封装器API参考](references/capi-native-avmuxer-h.md)
- [AVSource API参考](references/capi-avsource.md)
- [视频解码指南](references/video-decoding.md)
- [视频编码Surface模式指南](references/video-encoding.md)
- [错误码定义](references/capi-native-averrors-h.md)

## 完整示例代码

- [C++示例 - 播放Surface模式](assets/hdr_vivid_player_surface.cpp)
- [C++示例 - 播放Buffer模式（含元数据获取）](assets/hdr_vivid_player_buffer.cpp)
- [C++示例 - HDR Vivid录制](assets/hdr_vivid_recorder.cpp)
- [C++示例 - HDR Vivid转SDR解码](assets/hdrvivid2sdr_decoder.cpp)
- [CMake配置示例](assets/cmake_config.txt)
