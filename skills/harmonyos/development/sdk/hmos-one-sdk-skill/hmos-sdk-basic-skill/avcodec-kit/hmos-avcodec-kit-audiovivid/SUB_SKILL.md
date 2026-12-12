---
name: hmos-avcodec-kit-audiovivid
description: Audio Vivid音频编解码与渲染播放全流程（解封装/解码/编码/播放），支持采样率32k-192kHz、声道1-16、位深S16/S24、4种信号格式(mono/stereo/mc/mix)，适用于三维空间音频播放、动态音频对象编码、Audio Vivid MP4文件解封装与解码等场景
---

# Audio Vivid编解码与播放技能

## 功能描述

本技能涵盖Audio Vivid三维音频标准的全链路开发能力，包括解封装、解码、编码、渲染播放四个核心环节。Audio Vivid是中国自主知识产权的三维音频标准，支持多声道音频编解码，可保存音频对象的位置、增益等空间信息。

**核心能力**：
- 解封装：从Audio Vivid封装的MP4文件提取音频帧和轨道信息
- 解码：将Audio Vivid码流解码为PCM数据和Metadata元数据
- 编码：将PCM数据和Metadata编码为Audio Vivid码流，支持音频对象动态更新
- 播放：使用OHAudio渲染Audio Vivid音源，搭配系统空间音频渲染算法

**支持规格**：
| 环节 | 采样率 | 声道数 | 位深 | 码率范围 | API版本 |
|------|--------|--------|------|----------|---------|
| 解码 | 32k/44.1k/48k/96k/192k | 1-16 | S16/S24 | 16k-3075k bps | 11+ |
| 编码 | 32k/44.1k/48k | 1-16 | S16/S24 | 32k-832k bps | 26.0.0+ |
| 解封装 | 由文件决定 | 由文件决定 | - | - | 10+ |
| 播放 | 由音源决定 | 由音源决定 | S16LE | - | 12+ |

## 使用场景

### 触发词
- "Audio Vivid编码"、"Audio Vivid解码"、"Audio Vivid解封装"、"Audio Vivid播放"
- "三维音频编解码"、"空间音频编码"、"3D音频播放"
- "音频对象编码"、"Audio Vivid PCM播放"

### 能做
- 从Audio Vivid MP4文件解封装提取音频帧及轨道参数
- 解码Audio Vivid码流获取PCM数据和Metadata元数据
- 编码PCM+Metadata为Audio Vivid码流，支持4种信号格式(mono/stereo/mc/mix)
- 动态更新音频对象的Metadata信息（位置、增益）
- 渲染播放Audio Vivid音源，支持音乐/电影/有声读物场景
- 获取音频轨道的位深、声道数、声道布局、采样率等参数

### 绝不做
- 不支持非Audio Vivid格式的音频编解码
- 不支持视频编解码
- 不处理网络流媒体资源（解封装仅支持本地文件）
- 不支持超出规格范围的采样率、码率、声道数
- 不直接读取音频文件（播放需先解码获取PCM和元数据）
- 不替代完整的音频处理框架

### 补充
- 编码API版本要求26.0.0+，解码/解封装API 10/11+，播放API 12+
- 编解码均采用异步Buffer模式，通过回调函数处理输入输出
- 输入输出线程需使用队列和条件变量进行数据同步
- 解封装需通过ArkTS层获取文件描述符(FD)传递给Native C++层
- 编码码率设置需符合声道布局对应码率表，否则向下自适应

## 调用规范和规则

### 输入约束
- 文件格式：仅支持Audio Vivid封装的MP4文件
- PCM数据大小：不超过编码器buffer容量，超过会被截断
- Metadata数据大小：不超过10MB（10485760字节）
- 编码采样率：仅32000/44100/48000Hz
- 解码采样率：32000/44100/48000/96000/192000Hz
- 声道数：1-16
- 位深：SAMPLE_S16LE或SAMPLE_S24LE
- 编码类型：必须为OH_AVCODEC_MIMETYPE_AUDIO_VIVID

### 执行约束
- API调用顺序：Configure -> RegisterCallback -> Prepare -> Start
- 必须在Prepare之前调用Configure和RegisterCallback
- 输出buffer使用完后必须及时调用FreeOutputBuffer释放
- 解封装必须按 CreateWithFD -> SelectTrackByID -> ReadSample -> Destroy 顺序调用
- 播放回调中必须按audioDataSize和metadataSize写入数据
- 音频流创建后必须销毁构造器，音频流释放后需销毁实例

### 内容约束
- 禁止修改解码器输出的PCM数据格式
- 禁止跳过Configure、Prepare、Start等必经步骤
- 禁止重复销毁编解码器/解封装器实例
- 禁止在编解码过程中修改采样率、声道数等关键参数
- 禁止使用高危函数eval、exec、system等
- 禁止直接访问已释放的buffer内存
- 禁止在非法状态下调用音频流控制接口

### 降级约束
- 编解码失败时返回错误码并记录日志
- 参数配置错误返回AV_ERR_INVALID_VAL
- 系统资源不足返回AV_ERR_NO_MEMORY
- 状态错误返回AV_ERR_INVALID_STATE
- 播放PCM数据不足时回调返回错误码，等待下次回调
- 设备不支持Audio Vivid时提示用户并建议升级

## 调用流程和步骤

### 步骤1：开发准备

**依赖库链接**（CMake）：
```cmake
target_link_libraries(sample PUBLIC
    libnative_media_codecbase.so
    libnative_media_core.so
    libnative_media_acodec.so
    libnative_media_avdemuxer.so
    libnative_media_avsource.so
    libohaudio.so
)
```

**头文件引入**：
```cpp
#include <multimedia/player_framework/native_avcodec_audiocodec.h>
#include <multimedia/player_framework/native_avdemuxer.h>
#include <multimedia/player_framework/native_avsource.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <ohaudio/native_audiorenderer.h>
#include <ohaudio/native_audiostreambuilder.h>
#include <mutex>
#include <condition_variable>
#include <queue>
```

### 步骤2：解封装 - 创建资源与轨道选择

**前置校验**：验证文件为Audio Vivid封装的MP4，通过ArkTS层获取FD和文件大小。

```cpp
struct AudioSampleInfo {
    std::string audioCodecMime = "";
    int32_t audioSampleFormat = 0;
    int32_t audioSampleRate = 0;
    int32_t audioChannelCount = 0;
    int64_t audioChannelLayout = 0;
    uint8_t audioCodecConfig[100] = {0};
    size_t audioCodecSize = 0;
};

OH_AVSource *source = OH_AVSource_CreateWithFD(fd, 0, fileSize);
OH_AVDemuxer *demuxer = OH_AVDemuxer_CreateWithSource(source);
OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
int32_t trackCount = 0;
OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount);
```

**遍历轨道选择音频轨**：
```cpp
for (int32_t index = 0; index < trackCount; index++) {
    OH_AVFormat *trackFormat = OH_AVSource_GetTrackFormat(source, index);
    int32_t trackType = -1;
    OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_TRACK_TYPE, &trackType);
    if (trackType == MEDIA_TYPE_AUD) {
        OH_AVDemuxer_SelectTrackByID(demuxer, index);
        OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUDIO_SAMPLE_FORMAT, &info.audioSampleFormat);
        OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUD_CHANNEL_COUNT, &info.audioChannelCount);
        OH_AVFormat_GetLongValue(trackFormat, OH_MD_KEY_CHANNEL_LAYOUT, &info.audioChannelLayout);
        OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUD_SAMPLE_RATE, &info.audioSampleRate);
        uint8_t *addr = nullptr;
        OH_AVFormat_GetBuffer(trackFormat, OH_MD_KEY_CODEC_CONFIG, &addr, &info.audioCodecSize);
        memcpy(info.audioCodecConfig, addr, info.audioCodecSize);
        const char *mime = nullptr;
        OH_AVFormat_GetStringValue(trackFormat, OH_MD_KEY_CODEC_MIME, &mime);
        info.audioCodecMime = mime;
        OH_AVFormat_Destroy(trackFormat);
        break;
    }
    OH_AVFormat_Destroy(trackFormat);
}
```

### 步骤3：解封装 - 读取帧数据

```cpp
OH_AVBuffer *buffer = nullptr;
while (true) {
    OH_AVErrCode ret = OH_AVDemuxer_ReadSampleBuffer(demuxer, trackId, buffer);
    if (ret == AV_ERR_OK) {
        // 处理帧数据，送入解码器
    } else if (ret == AV_ERR_UNKNOWN) {
        break; // 到达文件末尾
    }
}
```

### 步骤4：解码 - 创建解码器与配置参数

```cpp
OH_AVCodec *decoder = OH_AudioCodec_CreateByMime(info.audioCodecMime.c_str(), false);
OH_AVFormat *format = OH_AVFormat_Create();
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUDIO_SAMPLE_FORMAT, info.audioSampleFormat);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUD_CHANNEL_COUNT, info.audioChannelCount);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, info.audioSampleRate);
OH_AVFormat_SetLongValue(format, OH_MD_KEY_BITRATE, info.bitrate);
OH_AVFormat_SetLongValue(format, OH_MD_KEY_CHANNEL_LAYOUT, info.audioChannelLayout);
OH_AVFormat_SetBuffer(format, OH_MD_KEY_CODEC_CONFIG, info.audioCodecConfig, info.audioCodecSize);
OH_AudioCodec_Configure(decoder, format);
OH_AVFormat_Destroy(format);
```

### 步骤5：解码 - 注册回调与启动

回调函数将输入/输出buffer加入队列，通过条件变量通知工作线程：
```cpp
static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    CodecUserData *data = static_cast<CodecUserData *>(userData);
    std::unique_lock<std::mutex> lock(data->inputMutex_);
    data->inputBufferInfoQueue_.emplace(index, buffer);
    data->inputCond_.notify_all();
}
static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    CodecUserData *data = static_cast<CodecUserData *>(userData);
    std::unique_lock<std::mutex> lock(data->outputMutex_);
    data->outputBufferInfoQueue_.emplace(index, buffer);
    data->outputCond_.notify_all();
}

OH_AVCodecCallback callback = {OnCodecError, OnCodecFormatChange, OnNeedInputBuffer, OnNewOutputBuffer};
OH_AudioCodec_RegisterCallback(decoder, callback, codecUserData);
OH_AudioCodec_Prepare(decoder);
OH_AudioCodec_Start(decoder);
```

### 步骤6：解码 - 输入输出线程与释放

**输出线程获取PCM和Metadata**：
```cpp
void AudioDecOutputThread(CodecUserData *codecUserData) {
    while (codecUserData->isStarted_) {
        std::unique_lock<std::mutex> lock(codecUserData->outputMutex_);
        codecUserData->outputCond_.wait_for(lock, std::chrono::seconds(5),
            [codecUserData] { return !codecUserData->isStarted_ || !codecUserData->outputBufferInfoQueue_.empty(); });
        if (!codecUserData->isStarted_ || codecUserData->outputBufferInfoQueue_.empty()) return;
        CodecBufferInfo bufferInfo = codecUserData->outputBufferInfoQueue_.front();
        codecUserData->outputBufferInfoQueue_.pop();
        if (bufferInfo.attr.flags & AVCODEC_BUFFER_FLAGS_EOS) return;
        uint8_t *pcmData = OH_AVBuffer_GetAddr(reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer));
        OH_AVFormat *format = OH_AVBuffer_GetParameter(reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer));
        uint8_t *metadata = nullptr;
        size_t metadataSize = 0;
        OH_AVFormat_GetBuffer(format, OH_MD_KEY_AUDIO_VIVID_METADATA, &metadata, &metadataSize);
        OH_AVFormat_Destroy(format);
        lock.unlock();
        OH_AudioCodec_FreeOutputBuffer(codecUserData->audioDecoder_, bufferInfo.bufferIndex);
    }
}
```

**释放资源**：调用OH_AudioCodec_Stop和OH_AudioCodec_Destroy，再销毁解封装器和AVSource。

### 步骤7：编码 - 创建编码器

```cpp
OH_AVCodec *encoder = OH_AudioCodec_CreateByMime(OH_AVCODEC_MIMETYPE_AUDIO_VIVID, true);
```

### 步骤8：编码 - 配置参数（mix模式示例）

```cpp
OH_AVFormat *format = OH_AVFormat_Create();
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUDIO_VIVID_SIGNAL_FORMAT, OH_AUDIO_VIVID_SIGNAL_FORMAT_MIX);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUDIO_SAMPLE_FORMAT, SAMPLE_S24LE);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, sampleRate);
OH_AVFormat_SetLongValue(format, OH_MD_KEY_AUDIO_SOUNDBED_LAYOUT, channelLayout);
OH_AVFormat_SetLongValue(format, OH_MD_KEY_AUDIO_SOUNDBED_BITRATE, 128000);
OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUDIO_OBJECT_NUMBER, 2);
OH_AVFormat_SetLongValue(format, OH_MD_KEY_AUDIO_OBJECT_BITRATE, 64000);
OH_AudioCodec_Configure(encoder, format);
OH_AVFormat_Destroy(format);
```

**信号格式选择**：
- mono：设置SIGNAL_FORMAT、SAMPLE_FORMAT、SAMPLE_RATE、BITRATE
- stereo：同mono，信号格式改为STEREO
- mc：增加CHANNEL_LAYOUT参数，信号格式改为MC
- mix：支持声床和对象混合，需设置声床和对象参数

### 步骤9：编码 - 注册回调、输入数据与释放

**回调注册**：onNeedInputBuffer将index和buffer入队，onNewOutputBuffer拷贝编码数据并FreeOutputBuffer。

**输入PCM和Metadata**：
```cpp
void AttachMetadataToBuffer(OH_AVBuffer *buffer, uint8_t *metadata, int32_t metadataSize) {
    OH_AVFormat *meta = OH_AVFormat_Create();
    OH_AVFormat_SetBuffer(meta, OH_MD_KEY_AUDIO_VIVID_METADATA, metadata, metadataSize);
    OH_AVBuffer_SetParameter(buffer, meta);
    OH_AVFormat_Destroy(meta);
}
// PushInputBuffer: 获取输入buffer -> memcpy PCM -> AttachMetadata -> OH_AudioCodec_PushInputBuffer
```

**释放**：OH_AudioCodec_Stop -> OH_AudioCodec_Flush -> OH_AudioCodec_Destroy。

### 步骤10：播放 - 创建音频流构造器与配置参数

```cpp
OH_AudioStreamBuilder *builder;
OH_AudioStreamBuilder_Create(&builder, AUDIOSTREAM_TYPE_RENDERER);
OH_AudioStreamBuilder_SetSamplingRate(builder, 48000);
OH_AudioStreamBuilder_SetChannelCount(builder, 10);
OH_AudioStreamBuilder_SetChannelLayout(builder, CH_LAYOUT_5POINT1POINT2);
OH_AudioStreamBuilder_SetSampleFormat(builder, AUDIOSTREAM_SAMPLE_S16LE);
OH_AudioStreamBuilder_SetEncodingType(builder, AUDIOSTREAM_ENCODING_TYPE_AUDIOVIVID);
OH_AudioStreamBuilder_SetRendererInfo(builder, AUDIOSTREAM_USAGE_MUSIC);
```

### 步骤11：播放 - 设置回调与构造音频流

**Audio Vivid专用回调**（同时写入PCM和元数据）：
```cpp
int32_t MyOnWriteDataWithMetadata(OH_AudioRenderer *renderer, void *userData,
    void *audioData, int32_t audioDataSize, void *metadata, int32_t metadataSize) {
    AudioVividData *data = (AudioVividData *)userData;
    if (data->pcmDataSize < audioDataSize || data->metadataSize < metadataSize) return -1;
    memcpy(audioData, data->pcmBuffer, audioDataSize);
    memcpy(metadata, data->metadataBuffer, metadataSize);
    data->pcmBuffer = (char*)data->pcmBuffer + audioDataSize;
    data->pcmDataSize -= audioDataSize;
    data->metadataBuffer = (char*)data->metadataBuffer + metadataSize;
    data->metadataSize -= metadataSize;
    return 0;
}
OH_AudioRenderer_Callbacks callbacks = {nullptr, MyOnStreamEvent, MyOnInterruptEvent, MyOnError};
OH_AudioStreamBuilder_SetRendererCallback(builder, callbacks, nullptr);
OH_AudioStreamBuilder_SetWriteDataWithMetadataCallback(builder, MyOnWriteDataWithMetadata, &userData);
OH_AudioRenderer *audioRenderer;
OH_AudioStreamBuilder_GenerateRenderer(builder, &audioRenderer);
OH_AudioStreamBuilder_Destroy(builder); // 构造器不再使用
```

### 步骤12：播放 - 控制与释放

```cpp
OH_AudioRenderer_Start(audioRenderer);
// OH_AudioRenderer_Pause / Stop / Flush 可选
OH_AudioRenderer_Release(audioRenderer);
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| AV_ERR_OK (0) | 操作成功 | 无需处理 |
| AV_ERR_NO_MEMORY (1) | 内存不足 | 检查系统资源，释放不必要的内存 |
| AV_ERR_OPERATE_NOT_PERMIT (2) | 操作不允许 | 检查实例是否正确初始化，轨道是否被选中 |
| AV_ERR_INVALID_VAL (3) | 参数无效或为nullptr | 检查输入参数是否合法，确保不为空指针 |
| AV_ERR_IO (4) | IO错误 | 检查文件描述符是否有效，文件是否可读 |
| AV_ERR_UNKNOWN (6) | 内部未知错误 | 检查文件格式，查看系统日志，检查buffer配置 |
| AV_ERR_INVALID_STATE (8) | 状态错误 | 检查调用顺序，确保Configure->Prepare->Start |
| AV_ERR_TRY_AGAIN_LATER | 超时获取不到buffer | 检查编码器状态，适当延长等待时间 |
| AUDIOSTREAM_SUCCESS | 播放操作成功 | 正常流程继续 |
| AUDIOSTREAM_ERROR_INVALID_PARAM | 播放参数无效 | 检查参数是否为nullptr，参数值是否合法 |
| AUDIOSTREAM_ERROR_ILLEGAL_STATE | 播放状态异常 | 检查音频流当前状态 |
| AUDIOSTREAM_ERROR_SYSTEM | 系统错误 | 检查系统音频服务状态 |

## 编译和修复问题

### 环境要求
- 编码API版本：>= 26.0.0，解码API版本：>= 11，解封装API版本：>= 10，播放API版本：>= 12
- 系统能力：SystemCapability.Multimedia.Media.AudioCodec / Media.Spliter / Audio.Core
- 编译工具：CMake 3.4.1+，C++11+
- 运行设备：支持Audio Vivid的HarmonyOS设备

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: multimedia/player_framework/native_avcodec_audiocodec.h: No such file or directory
```
解决方法：确保HarmonyOS SDK正确安装，检查头文件路径配置。

**问题2：链接库失败**
```
undefined reference to 'OH_AudioCodec_CreateByMime'
```
解决方法：在CMakeLists.txt中添加libnative_media_acodec.so等库的链接。

**问题3：API版本不兼容**
```
error: 'OH_AVCODEC_MIMETYPE_AUDIO_VIVID' was not declared in this scope
```
解决方法：编码需升级SDK到API 26.0.0+，解码需API 11+。

**问题4：Audio Vivid编码类型未定义（播放）**
```
'AUDIOSTREAM_ENCODING_TYPE_AUDIOVIVID' undeclared
```
解决方法：确认HarmonyOS API版本为12及以上。

**问题5：系统能力不支持**
```
AV_ERR_INVALID_STATE: 编解码器服务不可用
```
解决方法：检查设备是否支持SystemCapability.Multimedia.Media.AudioCodec系统能力。

## 常见问题与解决方法

### Q1：解封装器创建返回NULL
原因：文件描述符无效、文件格式不支持或参数错误。
解决方法：确认文件已打开且fd有效；确保offset=0且size为实际文件大小；检查文件是否为Audio Vivid封装的MP4。

### Q2：解码器Configure返回AV_ERR_INVALID_VAL
原因：参数配置错误或Format无效。
解决方法：检查采样率在32000-192000范围；检查声道数在1-16范围；检查位深为SAMPLE_S16LE或SAMPLE_S24LE；确保audioCodecConfig和audioCodecSize已正确设置。

### Q3：编码器创建失败返回nullptr
原因：系统能力不支持或API版本过低。
解决方法：检查设备API版本>=26.0.0；检查系统能力包含AudioCodec；检查MIME类型为OH_AVCODEC_MIMETYPE_AUDIO_VIVID；检查isEncoder参数为true。

### Q4：编码PushInputBuffer失败提示No input buffer available
原因：输入buffer队列为空，等待超时。
解决方法：检查编码器已正确Start；检查回调函数正确注册；延长等待时间（默认100ms）；检查onNeedInputBuffer回调正常触发。

### Q5：编码码率设置不符合表格导致自适应
原因：设置的码率不在声道布局对应的码率范围内。
解决方法：参考声道布局码率表——mono: 32k-192k bps；stereo: 32k-320k bps；5.1: 96k-720k bps；7.1: 128k-640k bps。码率会向下自适应，建议选择标准码率。

### Q6：Metadata数据过大导致编码失败
原因：Metadata超过10MB限制。
解决方法：检查Metadata大小不超过10485760字节；优化Metadata数据结构；分批处理Metadata，动态更新。

### Q7：播放设置编码类型失败
原因：设备不支持Audio Vivid编码类型。
解决方法：检查设备HarmonyOS版本为12及以上；尝试设置Audio Vivid编码类型，如返回错误则不支持；提供降级方案。

### Q8：播放回调中PCM数据和元数据写入时机控制
原因：Audio Vivid播放需同时写入PCM数据和元数据。
解决方法：使用OH_AudioRenderer_WriteDataWithMetadataCallback回调；根据audioDataSize和metadataSize确定写入大小；数据不足时返回错误码等待下次回调。

### Q9：获取解码Metadata失败
原因：OH_MD_KEY_AUDIO_VIVID_METADATA键不存在。
解决方法：确保解码器已成功输出数据；使用OH_AVBuffer_GetParameter获取format；检查format中是否包含OH_MD_KEY_AUDIO_VIVID_METADATA键；Metadata生命周期与format绑定。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "pipeline": "demux -> decode -> play / encode",
  "demuxResult": {
    "trackId": 0,
    "codecMime": "audio/vnd.huawei.audiovivid",
    "sampleRate": 48000,
    "channelCount": 6,
    "channelLayout": 3,
    "codecConfigSize": 32,
    "frameCount": 1500
  },
  "decodeResult": {
    "inputFrameCount": 1234,
    "outputFrameCount": 1234,
    "sampleFormat": "S24LE",
    "metadataSize": 256,
    "pcmDataSize": 4096
  },
  "encodeResult": {
    "encoderCreated": true,
    "signalFormat": "OH_AUDIO_VIVID_SIGNAL_FORMAT_MIX",
    "sampleRate": 48000,
    "channelCount": 8,
    "bitrate": 256000,
    "encodedSize": 2048,
    "eos": false
  },
  "playResult": {
    "audioRendererCreated": true,
    "encodingType": "AUDIOSTREAM_ENCODING_TYPE_AUDIOVIVID",
    "samplingRate": 48000,
    "channelCount": 10,
    "channelLayout": "CH_LAYOUT_5POINT1POINT2",
    "playbackStarted": true
  }
}
```

## 参考文档

- [Audio Vivid解封装开发指南](references/audiovivid-avdemuxer.md)
- [Audio Vivid解码开发指南](references/audiovivid-audiodecoder.md)
- [Audio Vivid播放开发指南](references/audiovivid-audiorenderer-guide.md)
- [AudioCodec模块API参考](references/capi-audiocodec.md)
- [AVDemuxer API参考](references/capi-native-avdemuxer-h.md)
- [AVSource API参考](references/capi-native-avsource-h.md)

## 完整示例代码

- [Audio Vivid编码器完整实现](assets/audiovivid_encoder.cpp)
- [Audio Vivid解码器完整示例](assets/example_audiovivid_decoder.cpp)
- [Audio Vivid解封装器完整示例](assets/audiovivid_avdemuxer_example.cpp)
- [Audio Vivid播放器完整示例](assets/audiovivid_audiorenderer_example.cpp)
- [CMake配置示例](assets/cmake_config.txt)
