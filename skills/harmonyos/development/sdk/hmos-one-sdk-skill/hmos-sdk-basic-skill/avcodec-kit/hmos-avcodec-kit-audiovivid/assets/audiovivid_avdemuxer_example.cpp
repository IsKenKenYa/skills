// Audio Vivid解封装完整示例代码
// 本示例演示如何从Audio Vivid封装的MP4文件中提取音频帧数据

#include "multimedia/player_framework/native_avdemuxer.h"
#include "multimedia/player_framework/native_avsource.h"
#include "multimedia/player_framework/native_avformat.h"
#include "multimedia/player_framework/native_avbuffer.h"
#include "multimedia/player_framework/native_averrors.h"
#include <string.h>
#include <stdio.h>
#include <memory>

// 音频采样信息结构体
struct AudioSampleInfo {
    std::string audioCodecMime = "";
    int32_t audioSampleFormat = 0;      // 位深
    int32_t audioSampleRate = 0;        // 采样率
    int32_t audioChannelCount = 0;      // 声道数
    int64_t audioChannelLayout = 0;     // 声道布局
    uint8_t audioCodecConfig[100] = {0}; // Codec配置信息
    size_t audioCodecSize = 0;          // Codec配置大小
};

// Audio Vivid解封装器类
class AudioVividDemuxer {
public:
    AudioVividDemuxer() : source(nullptr), demuxer(nullptr), audioTrackId(-1) {}

    ~AudioVividDemuxer() {
        Release();
    }

    // 初始化解封装器
    // 解封装调用顺序：CreateWithFD -> SelectTrackByID -> ReadSample -> Destroy
    // 参数：fd - 文件描述符, fileSize - 文件大小
    // 返回：AV_ERR_OK表示成功，其他表示失败
    OH_AVErrCode Initialize(int32_t fd, int64_t fileSize) {
        // 创建资源对象（fd和fileSize需通过ArkTS层获取后传递给Native C++层）
        source = OH_AVSource_CreateWithFD(fd, 0, fileSize);
        if (source == nullptr) {
            printf("Failed to create AVSource\n");
            return AV_ERR_INVALID_VAL;
        }

        // 创建解封装实例
        demuxer = OH_AVDemuxer_CreateWithSource(source);
        if (demuxer == nullptr) {
            printf("Failed to create AVDemuxer\n");
            OH_AVSource_Destroy(source);
            source = nullptr;
            return AV_ERR_INVALID_VAL;
        }

        // 获取源格式信息
        OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
        if (sourceFormat == nullptr) {
            printf("Failed to get source format\n");
            Release();
            return AV_ERR_INVALID_VAL;
        }

        // 获取轨道总数
        int32_t trackCount = 0;
        OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount);
        OH_AVFormat_Destroy(sourceFormat);

        printf("Total tracks: %d\n", trackCount);

        return AV_ERR_OK;
    }

    // 选择音频轨道并获取轨道信息
    // 返回：AV_ERR_OK表示成功，其他表示失败
    OH_AVErrCode SelectAudioTrack() {
        int32_t trackCount = 0;
        OH_AVFormat *sourceFormat = OH_AVSource_GetSourceFormat(source);
        if (sourceFormat == nullptr) {
            return AV_ERR_INVALID_VAL;
        }

        OH_AVFormat_GetIntValue(sourceFormat, OH_MD_KEY_TRACK_COUNT, &trackCount);
        OH_AVFormat_Destroy(sourceFormat);

        // 遍历所有轨道，找到音频轨
        for (int32_t index = 0; index < trackCount; index++) {
            OH_AVFormat *trackFormat = OH_AVSource_GetTrackFormat(source, index);
            if (trackFormat == nullptr) {
                printf("Failed to get track format for index %d\n", index);
                continue;
            }

            int32_t trackType = -1;
            OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_TRACK_TYPE, &trackType);

            // 判断当前轨道为音频轨
            if (trackType == MEDIA_TYPE_AUD) {
                printf("Found audio track at index %d\n", index);

                // 选中音频轨
                OH_AVErrCode ret = OH_AVDemuxer_SelectTrackByID(demuxer, index);
                if (ret != AV_ERR_OK) {
                    printf("Failed to select track %d, error: %d\n", index, ret);
                    OH_AVFormat_Destroy(trackFormat);
                    continue;
                }

                // 获取音频参数
                OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUDIO_SAMPLE_FORMAT,
                                       &audioInfo.audioSampleFormat);
                OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUD_CHANNEL_COUNT,
                                       &audioInfo.audioChannelCount);
                OH_AVFormat_GetLongValue(trackFormat, OH_MD_KEY_CHANNEL_LAYOUT,
                                        &audioInfo.audioChannelLayout);
                OH_AVFormat_GetIntValue(trackFormat, OH_MD_KEY_AUD_SAMPLE_RATE,
                                       &audioInfo.audioSampleRate);

                // 获取Codec配置信息
                uint8_t *addr = nullptr;
                OH_AVFormat_GetBuffer(trackFormat, OH_MD_KEY_CODEC_CONFIG,
                                     &addr, &audioInfo.audioCodecSize);
                if (addr != nullptr && audioInfo.audioCodecSize > 0 &&
                    audioInfo.audioCodecSize <= 100) {
                    memcpy((void *)audioInfo.audioCodecConfig, (void *)addr,
                           audioInfo.audioCodecSize);
                }

                // 获取Codec MIME类型
                const char *audioCodecMime = nullptr;
                OH_AVFormat_GetStringValue(trackFormat, OH_MD_KEY_CODEC_MIME,
                                          &audioCodecMime);
                if (audioCodecMime != nullptr) {
                    audioInfo.audioCodecMime = audioCodecMime;
                }

                audioTrackId = index;

                // 打印音频信息
                printf("Audio Track Info:\n");
                printf("  Codec MIME: %s\n", audioInfo.audioCodecMime.c_str());
                printf("  Sample Format: %d\n", audioInfo.audioSampleFormat);
                printf("  Sample Rate: %d Hz\n", audioInfo.audioSampleRate);
                printf("  Channel Count: %d\n", audioInfo.audioChannelCount);
                printf("  Channel Layout: %lld\n", audioInfo.audioChannelLayout);
                printf("  Codec Config Size: %zu bytes\n", audioInfo.audioCodecSize);

                OH_AVFormat_Destroy(trackFormat);
                return AV_ERR_OK;
            }

            OH_AVFormat_Destroy(trackFormat);
        }

        printf("No audio track found in the file\n");
        return AV_ERR_INVALID_VAL;
    }

    // 读取一帧音频数据
    // 参数：buffer - 用于存储帧数据的buffer
    // 返回：AV_ERR_OK表示成功，AV_ERR_UNKNOWN表示到达文件末尾或其他错误
    OH_AVErrCode ReadFrame(OH_AVBuffer *buffer) {
        if (audioTrackId == -1) {
            printf("Audio track not selected\n");
            return AV_ERR_OPERATE_NOT_PERMIT;
        }

        if (buffer == nullptr) {
            printf("Buffer is null\n");
            return AV_ERR_INVALID_VAL;
        }

        OH_AVErrCode ret = OH_AVDemuxer_ReadSampleBuffer(demuxer, audioTrackId, buffer);

        if (ret == AV_ERR_OK) {
            // 成功读取一帧数据
            // 可以通过OH_AVBuffer_GetBufferAttr获取帧属性
            return AV_ERR_OK;
        } else if (ret == AV_ERR_UNKNOWN) {
            // 无法从文件中读取帧，可能到达文件末尾
            return AV_ERR_UNKNOWN;
        } else {
            printf("Error reading frame: %d\n", ret);
            return ret;
        }
    }

    // 获取音频信息
    const AudioSampleInfo& GetAudioInfo() const {
        return audioInfo;
    }

    // 获取音频轨道ID
    int32_t GetAudioTrackId() const {
        return audioTrackId;
    }

    // 释放资源
    void Release() {
        if (demuxer != nullptr) {
            OH_AVDemuxer_Destroy(demuxer);
            demuxer = nullptr;
        }
        if (source != nullptr) {
            OH_AVSource_Destroy(source);
            source = nullptr;
        }
        audioTrackId = -1;
    }

private:
    OH_AVSource *source;
    OH_AVDemuxer *demuxer;
    int32_t audioTrackId;
    AudioSampleInfo audioInfo;
};

// 使用示例
int main() {
    // 注意：在实际应用中，fd和fileSize需要从TS/ArkTS层传递过来
    // 这里仅作为演示，实际使用时需要替换为真实的文件描述符和大小

    int32_t fd = -1;  // 文件描述符，需要通过fs.openSync获取
    int64_t fileSize = 0;  // 文件大小，需要通过fs.statSync获取

    // 示例：假设已经获取了fd和fileSize（实际需要从ArkTS层传递）
    // fd = ...;
    // fileSize = ...;

    AudioVividDemuxer demuxer;

    // 初始化
    OH_AVErrCode ret = demuxer.Initialize(fd, fileSize);
    if (ret != AV_ERR_OK) {
        printf("Failed to initialize demuxer\n");
        return -1;
    }

    // 选择音频轨道
    ret = demuxer.SelectAudioTrack();
    if (ret != AV_ERR_OK) {
        printf("Failed to select audio track\n");
        return -1;
    }

    // 创建buffer用于存储帧数据（实际应用中需要正确创建和管理buffer）
    OH_AVBuffer *buffer = nullptr;  // 需要预先创建buffer
    // buffer = OH_AVBuffer_Create(...);  // 根据实际需求创建

    // 读取帧数据
    int frameCount = 0;
    while (true) {
        ret = demuxer.ReadFrame(buffer);

        if (ret == AV_ERR_OK) {
            frameCount++;
            // 处理帧数据，可以送入解码器
            // ...
        } else if (ret == AV_ERR_UNKNOWN) {
            printf("Reached end of file or failed to read frame\n");
            break;
        } else {
            printf("Error reading frame: %d\n", ret);
            break;
        }

        // 限制读取帧数（仅用于演示）
        if (frameCount >= 100) {
            printf("Read 100 frames for demo\n");
            break;
        }
    }

    printf("Total frames read: %d\n", frameCount);

    // 释放资源
    // if (buffer != nullptr) {
    //     OH_AVBuffer_Destroy(buffer);
    // }

    return 0;
}

/*
 * 编译说明：
 *
 * CMake配置：
 * target_link_libraries(sample PUBLIC
 *     libnative_media_codecbase.so
 *     libnative_media_core.so
 *     libnative_media_acodec.so
 *     libnative_media_avdemuxer.so
 *     libnative_media_avsource.so
 * )
 *
 * 使用说明：
 * 1. 需要先在ArkTS层通过fs.openSync打开文件获取fd
 * 2. 通过fs.statSync获取文件大小
 * 3. 将fd和fileSize传递给Native C++层
 * 4. 调用Initialize创建解封装器
 * 5. 调用SelectAudioTrack选择音频轨并获取信息
 * 6. 调用ReadFrame循环读取帧数据
 * 7. 将帧数据送入Audio Vivid解码器（参考Audio Vivid解码技能）
 * 8. 使用完毕后自动释放资源（析构函数会调用Release）
 */
