#include <ohaudio/native_audiorenderer.h>
#include <ohaudio/native_audiostreambuilder.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

struct AudioVividData {
    void* pcmBuffer;
    int32_t pcmDataSize;
    void* metadataBuffer;
    int32_t metadataSize;
};

int32_t MyOnStreamEvent(
    OH_AudioRenderer* renderer,
    void* userData,
    OH_AudioStream_Event event)
{
    printf("音频流事件：%d\n", event);
    switch (event) {
        case OH_AudioStream_Event::AUDIOSTREAM_EVENT_UNKNOWN:
            printf("未知事件\n");
            break;
        default:
            printf("其他事件\n");
            break;
    }
    return 0;
}

int32_t MyOnInterruptEvent(
    OH_AudioRenderer* renderer,
    void* userData,
    OH_AudioInterrupt_ForceType type,
    OH_AudioInterrupt_Hint hint)
{
    printf("音频中断事件，类型：%d，提示：%d\n", type, hint);

    if (type == OH_AudioInterrupt_ForceType::AUDIOSTREAM_INTERRUPT_FORCE_TYPE) {
        printf("强制中断，需保存状态\n");
        switch (hint) {
            case OH_AudioInterrupt_Hint::AUDIOSTREAM_INTERRUPT_HINT_PAUSE:
                printf("提示暂停\n");
                break;
            case OH_AudioInterrupt_Hint::AUDIOSTREAM_INTERRUPT_HINT_STOP:
                printf("提示停止\n");
                break;
            default:
                break;
        }
    } else {
        printf("共享中断，可恢复播放\n");
        switch (hint) {
            case OH_AudioInterrupt_Hint::AUDIOSTREAM_INTERRUPT_HINT_RESUME:
                printf("提示恢复\n");
                break;
            default:
                break;
        }
    }

    return 0;
}

int32_t MyOnError(
    OH_AudioRenderer* renderer,
    void* userData,
    OH_AudioStream_Result error)
{
    printf("音频异常，错误码：%d\n", error);
    switch (error) {
        case OH_AudioStream_Result::AUDIOSTREAM_ERROR_INVALID_PARAM:
            printf("参数无效\n");
            break;
        case OH_AudioStream_Result::AUDIOSTREAM_ERROR_ILLEGAL_STATE:
            printf("状态异常\n");
            break;
        case OH_AudioStream_Result::AUDIOSTREAM_ERROR_SYSTEM:
            printf("系统错误\n");
            break;
        default:
            printf("其他错误\n");
            break;
    }
    return 0;
}

// Audio Vivid专用回调：同时写入PCM数据和元数据（metadata）
int32_t MyOnWriteDataWithMetadata(
    OH_AudioRenderer* renderer,
    void* userData,
    void* audioData,
    int32_t audioDataSize,
    void* metadata,
    int32_t metadataSize)
{
    AudioVividData* data = (AudioVividData*)userData;

    if (data == nullptr) {
        printf("用户数据为空\n");
        return -1;
    }

    if (data->pcmDataSize < audioDataSize || data->metadataSize < metadataSize) {
        printf("数据不足，PCM需要：%d，实际：%d；元数据需要：%d，实际：%d\n",
               audioDataSize, data->pcmDataSize, metadataSize, data->metadataSize);
        return -1;
    }

    if (audioData != nullptr && data->pcmBuffer != nullptr) {
        memcpy(audioData, data->pcmBuffer, audioDataSize);
    }

    if (metadata != nullptr && data->metadataBuffer != nullptr) {
        memcpy(metadata, data->metadataBuffer, metadataSize);
    }

    data->pcmBuffer = (char*)data->pcmBuffer + audioDataSize;
    data->pcmDataSize -= audioDataSize;
    data->metadataBuffer = (char*)data->metadataBuffer + metadataSize;
    data->metadataSize -= metadataSize;

    printf("写入PCM数据：%d字节，元数据：%d字节\n", audioDataSize, metadataSize);

    return 0;
}

int PlayAudioVivid(void* pcmData, int32_t pcmDataSize, void* metadata, int32_t metadataSize)
{
    OH_AudioStream_Result result;
    OH_AudioStreamBuilder* builder = nullptr;
    OH_AudioRenderer* audioRenderer = nullptr;

    printf("=== 步骤1：创建音频流构造器 ===\n");
    result = OH_AudioStreamBuilder_Create(&builder, AUDIOSTREAM_TYPE_RENDERER);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("创建音频流构造器失败，错误码：%d\n", result);
        return result;
    }
    printf("创建音频流构造器成功\n");

    printf("\n=== 步骤2：配置音频流参数 ===\n");
    int32_t samplingRate = 48000;
    result = OH_AudioStreamBuilder_SetSamplingRate(builder, samplingRate);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置采样率失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置采样率：%dHz\n", samplingRate);

    int32_t channelCount = 10;
    result = OH_AudioStreamBuilder_SetChannelCount(builder, channelCount);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置声道数失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置声道数：%d\n", channelCount);

    OH_AudioChannelLayout channelLayout = CH_LAYOUT_5POINT1POINT2;
    result = OH_AudioStreamBuilder_SetChannelLayout(builder, channelLayout);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置声道布局失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置声道布局：CH_LAYOUT_5POINT1POINT2\n");

    OH_AudioStream_SampleFormat sampleFormat = AUDIOSTREAM_SAMPLE_S16LE;
    result = OH_AudioStreamBuilder_SetSampleFormat(builder, sampleFormat);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置采样格式失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置采样格式：AUDIOSTREAM_SAMPLE_S16LE\n");

    // 设置Audio Vivid专用编码类型（需HarmonyOS API 12+）
    OH_AudioStream_EncodingType encodingType = AUDIOSTREAM_ENCODING_TYPE_AUDIOVIVID;
    result = OH_AudioStreamBuilder_SetEncodingType(builder, encodingType);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置编码类型失败，错误码：%d\n", result);
        printf("可能设备不支持Audio Vivid编码类型\n");
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置编码类型：AUDIOSTREAM_ENCODING_TYPE_AUDIOVIVID\n");

    OH_AudioStream_Usage usage = AUDIOSTREAM_USAGE_MUSIC;
    result = OH_AudioStreamBuilder_SetRendererInfo(builder, usage);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置工作场景失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置工作场景：AUDIOSTREAM_USAGE_MUSIC\n");

    printf("\n=== 步骤3：设置音频回调函数 ===\n");
    OH_AudioRenderer_Callbacks callbacks;
    callbacks.OH_AudioRenderer_OnWriteData = nullptr;
    callbacks.OH_AudioRenderer_OnStreamEvent = MyOnStreamEvent;
    callbacks.OH_AudioRenderer_OnInterruptEvent = MyOnInterruptEvent;
    callbacks.OH_AudioRenderer_OnError = MyOnError;

    AudioVividData userData;
    userData.pcmBuffer = pcmData;
    userData.pcmDataSize = pcmDataSize;
    userData.metadataBuffer = metadata;
    userData.metadataSize = metadataSize;

    result = OH_AudioStreamBuilder_SetRendererCallback(builder, callbacks, nullptr);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置音频流回调失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置音频流回调成功\n");

    // 设置Audio Vivid专用回调，回调中按audioDataSize和metadataSize写入数据，数据不足时返回错误码等待下次回调
    OH_AudioRenderer_WriteDataWithMetadataCallback metadataCallback = MyOnWriteDataWithMetadata;
    result = OH_AudioStreamBuilder_SetWriteDataWithMetadataCallback(builder, metadataCallback, &userData);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("设置元数据回调失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("设置元数据回调成功\n");

    printf("\n=== 步骤4：构造播放音频流 ===\n");
    result = OH_AudioStreamBuilder_GenerateRenderer(builder, &audioRenderer);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("构造音频流失败，错误码：%d\n", result);
        OH_AudioStreamBuilder_Destroy(builder);
        return result;
    }
    printf("音频流构造成功\n");

    // 音频流创建后必须销毁构造器
    OH_AudioStreamBuilder_Destroy(builder);
    builder = nullptr;
    printf("构造器已销毁\n");

    printf("\n=== 步骤5：开始播放 ===\n");
    result = OH_AudioRenderer_Start(audioRenderer);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("开始播放失败，错误码：%d\n", result);
        OH_AudioRenderer_Release(audioRenderer);
        return result;
    }
    printf("开始播放\n");

    OH_AudioStream_State state;
    result = OH_AudioRenderer_GetCurrentState(audioRenderer, &state);
    if (result == AUDIOSTREAM_SUCCESS) {
        printf("当前音频流状态：%d\n", state);
    }

    printf("\n=== 播放中，等待数据写入... ===\n");
    printf("按回车键停止播放...\n");
    getchar();

    printf("\n=== 步骤6：停止播放 ===\n");
    result = OH_AudioRenderer_Stop(audioRenderer);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("停止播放失败，错误码：%d\n", result);
    } else {
        printf("停止播放\n");
    }

    printf("\n=== 步骤7：释放资源 ===\n");
    result = OH_AudioRenderer_Release(audioRenderer);
    if (result != AUDIOSTREAM_SUCCESS) {
        printf("释放音频流失败，错误码：%d\n", result);
        return result;
    }
    audioRenderer = nullptr;
    printf("音频流已释放\n");

    printf("\n=== Audio Vivid播放完成 ===\n");
    return AUDIOSTREAM_SUCCESS;
}

int main()
{
    printf("=== Audio Vivid播放示例 ===\n\n");

    int32_t pcmDataSize = 1024 * 1024;
    int32_t metadataSize = 2048;

    void* pcmData = malloc(pcmDataSize);
    void* metadata = malloc(metadataSize);

    if (pcmData == nullptr || metadata == nullptr) {
        printf("内存分配失败\n");
        if (pcmData != nullptr) free(pcmData);
        if (metadata != nullptr) free(metadata);
        return -1;
    }

    memset(pcmData, 0, pcmDataSize);
    memset(metadata, 0, metadataSize);

    printf("PCM数据大小：%d字节\n", pcmDataSize);
    printf("元数据大小：%d字节\n", metadataSize);

    int result = PlayAudioVivid(pcmData, pcmDataSize, metadata, metadataSize);

    free(pcmData);
    free(metadata);

    if (result == AUDIOSTREAM_SUCCESS) {
        printf("\n播放成功！\n");
    } else {
        printf("\n播放失败，错误码：%d\n", result);
    }

    return result;
}
